class_name Ornament
extends Node2D
## One ornament on its wire hook. The node's origin is the point it swings around.

const SHEET := preload("res://assets/art/ornaments.png")
const CELL := 144
const COLUMNS := 8
## Measures inside a cell of the sheet.
const BALL_RADIUS := 46.5
const BALL_CENTRE := Vector2(72, 85)
const HOOK_LENGTH := 92.0  # from the branch to the middle of the ball

var slot: int
var design: int
var highlighted := false

var _unit: float  # size on screen relative to the sheet
var _phase := randf() * TAU
var _swing := 0.0
var _flying := false


## A picture of the ornament for use in the UI.
static func texture_of(index: int) -> AtlasTexture:
	var atlas := AtlasTexture.new()
	atlas.atlas = SHEET
	@warning_ignore("integer_division")
	atlas.region = Rect2(index % COLUMNS * CELL, index / COLUMNS * CELL, CELL, CELL)
	return atlas


func _init(at_slot: int, which: int, spot: Vector3) -> void:
	slot = at_slot
	design = which
	_unit = spot.z / BALL_RADIUS
	position = Vector2(spot.x, spot.y - HOOK_LENGTH * _unit)


func _ready() -> void:
	var shadow := Sprite2D.new()
	shadow.texture = Room.GLOW
	shadow.modulate = Color(0, 0.03, 0, 0.75)
	shadow.position = Vector2(8, HOOK_LENGTH + 10) * _unit
	shadow.scale = Vector2.ONE * _unit * 1.15
	add_child(shadow)
	var ball := Sprite2D.new()
	ball.texture = texture_of(design)
	ball.centered = false
	ball.scale = Vector2.ONE * _unit
	ball.position = (Vector2(0, HOOK_LENGTH) - BALL_CENTRE) * _unit
	add_child(ball)


func _draw() -> void:
	var wire := PackedVector2Array()
	for point: Vector2 in [Vector2(-1, 29), Vector2(3, 24), Vector2(1, 14), Vector2(0, 5), Vector2(3, -2),
			Vector2(8, -4), Vector2(12, -1), Vector2(13, 5)]:
		wire.append(point * _unit)
	draw_polyline(wire, Color(0.16, 0.15, 0.14), 3.2, true)
	draw_polyline(wire, Color(0.66, 0.65, 0.62), 1.4, true)


func _process(delta: float) -> void:
	if _flying:
		return
	_phase += delta * (5.5 if highlighted else 1.3)
	_swing = lerpf(_swing, 0.13 if highlighted else 0.022, minf(1, delta * 5))
	rotation = sin(_phase) * _swing


func appear() -> void:
	scale = Vector2.ZERO
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.7) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.15)


## Lifts the ball off the branch and carries its middle to target.
func fly_to(target: Vector2) -> void:
	_flying = true
	var grown := 2.4
	var tween := create_tween()
	tween.tween_property(self, "position", position + Vector2(0, -14), 0.16).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position", target - Vector2(0, HOOK_LENGTH * _unit * grown), 0.75) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(self, "scale", Vector2.ONE * grown, 0.75) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(self, "rotation", 0.0, 0.5)
	tween.tween_interval(0.12)
	await tween.finished
