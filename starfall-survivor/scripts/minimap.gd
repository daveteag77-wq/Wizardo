class_name Minimap
extends Control

var _data: Dictionary = {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(132, 132)


func set_data(data: Dictionary) -> void:
	_data = data
	queue_redraw()


func _draw() -> void:
	if _data.is_empty():
		return
	var w: int = int(_data.get("w", 34))
	var h: int = int(_data.get("h", 34))
	var grid: PackedByteArray = _data["grid"]
	var explored: PackedByteArray = _data["explored"]

	draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.05, 0.1, 0.86))
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f7c844"), false, 2.0)

	var pad := 5.0
	var cw := (size.x - pad * 2.0) / float(w)
	var ch := (size.y - pad * 2.0) / float(h)

	for y in range(h):
		for x in range(w):
			var idx := y * w + x
			if grid[idx] == 1:
				var col := Color(0.32, 0.44, 0.38, 0.92) if explored[idx] == 1 else Color(0.2, 0.18, 0.28, 0.55)
				draw_rect(Rect2(pad + x * cw, pad + y * ch, cw + 0.5, ch + 0.5), col)

	# Chests (gold dots)
	for ct: Vector2i in _data.get("chests", []):
		draw_rect(Rect2(pad + ct.x * cw - 1.5, pad + ct.y * ch - 1.5, cw + 3.0, ch + 3.0), Color("#f7c844"))

	# Boss (pulsing red dot)
	var bt: Vector2i = _data.get("boss", Vector2i(-1, -1))
	if bt.x >= 0:
		draw_rect(Rect2(pad + bt.x * cw - 2.5, pad + bt.y * ch - 2.5, cw + 5.0, ch + 5.0), Color("#ff4757"))

	# Exit Portal (bright cyan dot)
	var pt: Vector2i = _data.get("portal", Vector2i(-1, -1))
	if pt.x >= 0:
		draw_rect(Rect2(pad + pt.x * cw - 2.5, pad + pt.y * ch - 2.5, cw + 5.0, ch + 5.0), Color("#44d6ff"))

	# Teammates (bright emerald dots)
	for ally: Vector2i in _data.get("allies", []):
		draw_rect(Rect2(pad + ally.x * cw - 2.0, pad + ally.y * ch - 2.0, cw + 4.0, ch + 4.0), Color("#4ef28a"))

	# Player (bright white square)
	var pl: Vector2i = _data.get("player", Vector2i(0, 0))
	draw_rect(Rect2(pad + pl.x * cw - 2.0, pad + pl.y * ch - 2.0, cw + 4.0, ch + 4.0), Color("#ffffff"))
