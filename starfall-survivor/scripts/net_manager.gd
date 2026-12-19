class_name NetManager
extends Node

signal status_changed(text: String, connected: bool, room_code: String)
signal peer_joined(peer_id: int, info: Dictionary)
signal peer_left(peer_id: int)
signal message_received(msg: Dictionary)

var ws: WebSocketPeer = null
var connected: bool = false
var connecting: bool = false
var peer_id: int = 0
var is_host: bool = false
var room_code: String = ""
var player_name: String = "Hero"
var server_url: String = ""
var peers: Dictionary = {} # peer_id -> state dict

var _pending_action: String = "" # "host" or "join"
var _pending_room: String = ""


static func get_default_server_url() -> String:
	if OS.has_feature("web"):
		var proto := str(JavaScriptBridge.eval("window.location.protocol"))
		var host := str(JavaScriptBridge.eval("window.location.hostname"))
		if host != "" and host != "null":
			var scheme := "wss" if proto == "https:" else "ws"
			return "%s://%s:8081" % [scheme, host]
	return "ws://127.0.0.1:8081"


func get_player_count() -> int:
	if not connected:
		return 1
	return 1 + peers.size()


func host_room(url: String, p_name: String) -> void:
	disconnect_net()
	server_url = url if url != "" else get_default_server_url()
	player_name = p_name if p_name != "" else "Host"
	_pending_action = "host"
	_pending_room = ""
	_connect_ws()


func join_room(url: String, code: String, p_name: String) -> void:
	disconnect_net()
	var clean_code := code.strip_edges().to_upper()
	if clean_code.length() < 2:
		status_changed.emit("ENTER ROOM CODE", false, "")
		return
	server_url = url if url != "" else get_default_server_url()
	player_name = p_name if p_name != "" else "Guest"
	_pending_action = "join"
	_pending_room = clean_code
	_connect_ws()


func disconnect_net() -> void:
	if ws != null:
		ws.close()
	ws = null
	connected = false
	connecting = false
	peer_id = 0
	is_host = false
	room_code = ""
	peers.clear()
	status_changed.emit("SOLO MODE", false, "")


func send_msg(msg: Dictionary) -> void:
	if not connected or ws == null:
		return
	if ws.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return
	ws.send_text(JSON.stringify(msg))


func _connect_ws() -> void:
	ws = WebSocketPeer.new()
	var err := ws.connect_to_url(server_url)
	if err != OK:
		ws = null
		status_changed.emit("CONNECT FAILED", false, "")
		return
	connecting = true
	status_changed.emit("CONNECTING...", false, _pending_room)


func _process(_delta: float) -> void:
	if ws == null:
		return
	ws.poll()
	var st := ws.get_ready_state()

	if st == WebSocketPeer.STATE_OPEN:
		if connecting:
			connecting = false
			connected = true
			if _pending_action == "host":
				send_msg({"type": "host", "name": player_name})
			else:
				send_msg({"type": "join", "room": _pending_room, "name": player_name})
		while ws.get_available_packet_count() > 0:
			var raw := ws.get_packet().get_string_from_utf8()
			var parsed: Variant = JSON.parse_string(raw)
			if parsed is Dictionary:
				_handle_message(parsed)
	elif st == WebSocketPeer.STATE_CLOSED:
		if connected or connecting:
			disconnect_net()
			status_changed.emit("DISCONNECTED", false, "")


func _handle_message(msg: Dictionary) -> void:
	var t := str(msg.get("type", ""))
	match t:
		"welcome":
			peer_id = int(msg.get("peer_id", 0))
			is_host = bool(msg.get("is_host", false))
			room_code = str(msg.get("room", ""))
			peers.clear()
			var role := "HOST" if is_host else "CO-OP"
			status_changed.emit("%s %s • %dP" % [role, room_code, get_player_count()], true, room_code)
		"error":
			var reason := str(msg.get("reason", "ERROR"))
			disconnect_net()
			status_changed.emit(reason, false, "")
		"peer_joined":
			var pid := int(msg.get("peer_id", 0))
			if pid != 0 and pid != peer_id:
				peers[pid] = {"name": str(msg.get("name", "Hero")), "pos": Vector2.ZERO, "class_id": "elf", "hp": 100.0, "max_hp": 100.0, "facing_left": false}
				var role := "HOST" if is_host else "CO-OP"
				status_changed.emit("%s %s • %dP" % [role, room_code, get_player_count()], true, room_code)
				peer_joined.emit(pid, peers[pid])
		"peer_left":
			var pid := int(msg.get("peer_id", 0))
			peers.erase(pid)
			if int(msg.get("new_host", -1)) == peer_id:
				is_host = true
			var role := "HOST" if is_host else "CO-OP"
			status_changed.emit("%s %s • %dP" % [role, room_code, get_player_count()], true, room_code)
			peer_left.emit(pid)
		"state":
			var pid := int(msg.get("peer_id", 0))
			if pid != 0 and pid != peer_id:
				peers[pid] = {
					"name": str(msg.get("name", "Hero")),
					"pos": Vector2(float(msg.get("x", 0.0)), float(msg.get("y", 0.0))),
					"class_id": str(msg.get("class_id", "elf")),
					"hp": float(msg.get("hp", 100.0)),
					"max_hp": float(msg.get("max_hp", 100.0)),
					"facing_left": bool(msg.get("flip", false)),
					"walk": float(msg.get("walk", 0.0)),
				}
		_:
			message_received.emit(msg)
