extends Node

# Zero-dependency headless Godot WebSocket room relay server for Realm Survivor.
# Supports browser (iPad Safari) and desktop Godot clients over port 8081.
# Run with: Godot_v4.8-stable_win64_console.exe --headless --path . res://scenes/relay_server.tscn

const PORT := 8081
const CODE_CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"

var tcp := TCPServer.new()
var next_peer_id := 1
var clients: Dictionary = {} # peer_id -> {ws: WebSocketPeer, room: String, name: String}
var rooms: Dictionary = {}   # room_code -> {host: int, peers: Array[int]}


func _ready() -> void:
	var err := tcp.listen(PORT, "0.0.0.0")
	if err != OK:
		push_error("Failed to listen on port %d (err=%d)" % [PORT, err])
		get_tree().quit(1)
		return
	print("Realm Survivor WebSocket Relay listening on ws://0.0.0.0:%d" % PORT)


func _process(_delta: float) -> void:
	while tcp.is_connection_available():
		var stream := tcp.take_connection()
		if stream != null:
			var ws := WebSocketPeer.new()
			var err := ws.accept_stream(stream)
			if err == OK:
				var pid := next_peer_id
				next_peer_id += 1
				clients[pid] = {"ws": ws, "room": "", "name": "Hero"}
				print("Client connected: peer %d" % pid)

	var closed_ids: Array[int] = []
	for pid: int in clients.keys():
		var info: Dictionary = clients[pid]
		var ws: WebSocketPeer = info["ws"]
		ws.poll()
		var st := ws.get_ready_state()
		if st == WebSocketPeer.STATE_OPEN:
			while ws.get_available_packet_count() > 0:
				var raw := ws.get_packet().get_string_from_utf8()
				var parsed: Variant = JSON.parse_string(raw)
				if parsed is Dictionary:
					_handle_msg(pid, parsed)
		elif st == WebSocketPeer.STATE_CLOSED:
			closed_ids.append(pid)

	for pid in closed_ids:
		_remove_client(pid)


func _make_room_code() -> String:
	var code := ""
	for _i in range(4):
		code += CODE_CHARS[randi() % CODE_CHARS.length()]
	while rooms.has(code):
		code = ""
		for _i in range(4):
			code += CODE_CHARS[randi() % CODE_CHARS.length()]
	return code


func _send(pid: int, msg: Dictionary) -> void:
	if not clients.has(pid):
		return
	var ws: WebSocketPeer = clients[pid]["ws"]
	if ws.get_ready_state() == WebSocketPeer.STATE_OPEN:
		ws.send_text(JSON.stringify(msg))


func _broadcast_room(room_code: String, msg: Dictionary, exclude_pid: int = -1) -> void:
	if not rooms.has(room_code):
		return
	for pid: int in rooms[room_code]["peers"]:
		if pid != exclude_pid:
			_send(pid, msg)


func _handle_msg(pid: int, msg: Dictionary) -> void:
	var t := str(msg.get("type", ""))
	var info: Dictionary = clients[pid]

	if t == "host":
		var code := _make_room_code()
		info["room"] = code
		info["name"] = str(msg.get("name", "Host"))
		rooms[code] = {"host": pid, "peers": [pid]}
		_send(pid, {"type": "welcome", "peer_id": pid, "room": code, "is_host": true})
		print("Room %s hosted by peer %d (%s)" % [code, pid, info["name"]])
	elif t == "join":
		var code := str(msg.get("room", "")).strip_edges().to_upper()
		if not rooms.has(code):
			_send(pid, {"type": "error", "reason": "ROOM NOT FOUND"})
			return
		var rm: Dictionary = rooms[code]
		if rm["peers"].size() >= 4:
			_send(pid, {"type": "error", "reason": "ROOM FULL"})
			return
		info["room"] = code
		info["name"] = str(msg.get("name", "Guest"))
		for other_pid: int in rm["peers"]:
			_send(pid, {"type": "peer_joined", "peer_id": other_pid, "name": clients[other_pid]["name"]})
		rm["peers"].append(pid)
		_send(pid, {"type": "welcome", "peer_id": pid, "room": code, "is_host": false})
		_broadcast_room(code, {"type": "peer_joined", "peer_id": pid, "name": info["name"]}, pid)
		print("Peer %d (%s) joined room %s" % [pid, info["name"], code])
	else:
		var code := str(info["room"])
		if code == "" or not rooms.has(code):
			return
		msg["peer_id"] = pid
		_broadcast_room(code, msg, pid)


func _remove_client(pid: int) -> void:
	if not clients.has(pid):
		return
	var code := str(clients[pid]["room"])
	clients.erase(pid)
	if code != "" and rooms.has(code):
		var rm: Dictionary = rooms[code]
		rm["peers"].erase(pid)
		if rm["peers"].is_empty():
			rooms.erase(code)
			print("Room %s closed" % code)
		else:
			if int(rm["host"]) == pid:
				rm["host"] = rm["peers"][0]
			_broadcast_room(code, {"type": "peer_left", "peer_id": pid, "new_host": int(rm["host"])})
	print("Client disconnected: peer %d" % pid)
