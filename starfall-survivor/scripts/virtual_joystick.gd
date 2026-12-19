class_name TouchJoystick
extends Control

const BASE_RADIUS := 74.0
const KNOB_RADIUS := 30.0
const DEADZONE := 0.12

var enabled: bool = false:
	set(value):
		enabled = value
		if not enabled:
			reset()

var output: Vector2 = Vector2.ZERO
var _touch_index: int = -1
var _origin: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _fade: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func reset() -> void:
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	queue_redraw()


func _process(delta: float) -> void:
	var target := 1.0 if (_touch_index != -1 and enabled) else 0.0
	if absf(_fade - target) > 0.005:
		_fade = lerpf(_fade, target, clampf(delta * 18.0, 0.0, 1.0))
		queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if _touch_index == -1:
				_touch_index = touch.index
				_origin = touch.position
				_knob_offset = Vector2.ZERO
				output = Vector2.ZERO
				queue_redraw()
		elif touch.index == _touch_index:
			reset()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			_update_knob(drag.position)


func _update_knob(pos: Vector2) -> void:
	var delta := pos - _origin
	var dist := delta.length()
	if dist > BASE_RADIUS:
		_knob_offset = delta / dist * BASE_RADIUS
	else:
		_knob_offset = delta
	var raw := _knob_offset / BASE_RADIUS
	if raw.length() < DEADZONE:
		output = Vector2.ZERO
	else:
		output = raw
	queue_redraw()


func _draw() -> void:
	if _fade <= 0.01:
		return
	var base_alpha := 0.28 * _fade
	var ring_alpha := 0.52 * _fade
	draw_circle(_origin, BASE_RADIUS, Color(0.1, 0.16, 0.28, base_alpha))
	draw_arc(_origin, BASE_RADIUS, 0.0, TAU, 48, Color(0.45, 0.85, 1.0, ring_alpha), 3.0, true)
	draw_arc(_origin, BASE_RADIUS * 0.42, 0.0, TAU, 32, Color(0.45, 0.85, 1.0, ring_alpha * 0.45), 1.5, true)
	var knob_pos := _origin + _knob_offset
	draw_circle(knob_pos, KNOB_RADIUS + 4.0, Color(0.28, 0.82, 1.0, 0.22 * _fade))
	draw_circle(knob_pos, KNOB_RADIUS, Color(0.68, 0.94, 1.0, 0.68 * _fade))
	draw_circle(knob_pos, KNOB_RADIUS * 0.48, Color(1.0, 1.0, 1.0, 0.72 * _fade))
