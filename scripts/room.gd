class_name Room
extends Node2D
## The living room with the tree. Shows what the model says and reports clicks.
## Coordinates are pixels of the picture assets/art/room.jpg.

signal ornament_pressed(slot: int)

const SIZE := Vector2(864, 1152)
const GLOW := preload("res://assets/art/glow.png")

## Centre and radius of the ornaments, ordered so that the first n are always
## spread over the whole tree. Based on docs/reference.jpg.
const SLOTS: Array[Vector3] = [
	Vector3(413, 662, 39),
	Vector3(716, 938, 37),
	Vector3(153, 937, 36),
	Vector3(365, 288, 34),
	Vector3(663, 645, 34),
	Vector3(252, 518, 34),
	Vector3(566, 358, 31),
	Vector3(461, 833, 39),
	Vector3(253, 814, 39),
	Vector3(388, 440, 38),
	Vector3(715, 789, 34),
	Vector3(202, 650, 34),
	Vector3(613, 514, 33),
	Vector3(562, 917, 34),
	Vector3(301, 917, 34),
	Vector3(492, 586, 34),
	Vector3(343, 572, 34),
	Vector3(150, 791, 33),
	Vector3(537, 765, 34),
	Vector3(485, 298, 34),
	Vector3(622, 824, 38),
	Vector3(299, 362, 33),
	Vector3(350, 796, 37),
	Vector3(575, 667, 37),
	Vector3(531, 484, 37),
	Vector3(282, 657, 37),
]

## Fairy lights in the picture (found by tools/prepare_art.py).
const BULBS: Array[Vector2] = [
	Vector2(448, 247), Vector2(518, 258), Vector2(381, 271), Vector2(425, 282),
	Vector2(392, 332), Vector2(445, 346), Vector2(481, 359), Vector2(349, 361),
	Vector2(472, 401), Vector2(302, 416), Vector2(576, 419), Vector2(406, 434),
	Vector2(451, 439), Vector2(327, 442), Vector2(327, 521), Vector2(570, 527),
	Vector2(465, 534), Vector2(516, 544), Vector2(376, 555), Vector2(478, 562),
	Vector2(335, 610), Vector2(231, 614), Vector2(616, 618), Vector2(518, 637),
	Vector2(236, 679), Vector2(627, 679), Vector2(333, 685), Vector2(528, 696),
	Vector2(248, 701), Vector2(614, 706), Vector2(486, 715), Vector2(440, 737),
	Vector2(396, 746), Vector2(305, 765), Vector2(401, 775), Vector2(572, 783),
	Vector2(670, 799), Vector2(194, 801), Vector2(612, 815), Vector2(263, 823),
	Vector2(198, 829), Vector2(458, 832), Vector2(670, 841), Vector2(561, 846),
	Vector2(307, 848), Vector2(472, 853), Vector2(214, 858), Vector2(514, 863),
	Vector2(374, 866), Vector2(418, 874),
]

## False while something else (animation, dialog) has the player's attention.
var enabled := true

var _ornaments := {}  # slot -> Ornament
var _lights: Array[Sprite2D] = []
var _time := 0.0
var _hovered: Ornament


func _ready() -> void:
	var picture := Sprite2D.new()
	picture.texture = preload("res://assets/art/room.jpg")
	picture.centered = false
	picture.material = ShaderMaterial.new()
	picture.material.shader = preload("res://shaders/room.gdshader")
	add_child(picture)

	for bulb in BULBS:
		_add_light(bulb, 62, Color(1, 0.72, 0.3))
	_add_light(Vector2(432, 118), 330, Color(1, 0.75, 0.3, 0.55))   # star
	_add_light(Vector2(36, 745), 420, Color(1, 0.45, 0.12, 0.6))    # fire
	_add_light(Vector2(108, 422), 130, Color(1, 0.7, 0.3, 0.6))     # candles
	_add_light(Vector2(153, 396), 150, Color(1, 0.7, 0.3, 0.6))
	_add_smoke()


func _add_light(at: Vector2, diameter: float, color: Color) -> void:
	var light := Sprite2D.new()
	light.texture = GLOW
	light.position = at
	light.scale = Vector2.ONE * diameter / GLOW.get_width()
	light.modulate = color
	light.material = CanvasItemMaterial.new()
	light.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.set_meta("alpha", color.a)
	_lights.append(light)
	add_child(light)


func _add_smoke() -> void:
	var smoke := CPUParticles2D.new()
	smoke.position = Vector2(322, 992)
	smoke.texture = GLOW
	smoke.local_coords = true
	smoke.amount = 14
	smoke.lifetime = 3.5
	smoke.preprocess = 3.5
	smoke.direction = Vector2(0.5, -1)
	smoke.spread = 14
	smoke.gravity = Vector2(5, -3)
	smoke.initial_velocity_min = 9
	smoke.initial_velocity_max = 16
	smoke.scale_amount_min = 0.14
	smoke.scale_amount_max = 0.26
	var fade := Gradient.new()
	fade.set_color(0, Color(0.9, 0.86, 0.84, 0.3))
	fade.set_color(1, Color(0.9, 0.86, 0.84, 0))
	smoke.color_ramp = fade
	add_child(smoke)


func _process(delta: float) -> void:
	_time += delta
	for i in _lights.size():
		# Two slow waves that never line up look livelier than one.
		var wave := sin(_time * (1.1 + i % 7 * 0.23) + i * 2.4) * sin(_time * (0.7 + i % 5 * 0.31) + i)
		_lights[i].modulate.a = _lights[i].get_meta("alpha") * (0.62 + 0.38 * wave)
	_hover(ornament_at(get_local_mouse_position()) if enabled and not DisplayServer.is_touchscreen_available() else null)


func _hover(ornament: Ornament) -> void:
	if ornament == _hovered:
		return
	if is_instance_valid(_hovered):
		_hovered.highlighted = false
	_hovered = ornament
	if ornament:
		ornament.highlighted = true
	Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if ornament else Input.CURSOR_ARROW)


func _unhandled_input(event: InputEvent) -> void:
	if enabled and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var ornament := ornament_at(make_input_local(event).position)
		if ornament:
			get_viewport().set_input_as_handled()
			ornament_pressed.emit(ornament.slot)


func ornament_at(point: Vector2) -> Ornament:
	var best: Ornament = null
	var best_distance := INF
	for ornament: Ornament in _ornaments.values():
		var spot := SLOTS[ornament.slot]
		var distance := point.distance_to(Vector2(spot.x, spot.y))
		if distance < spot.z * 1.25 and distance < best_distance:
			best = ornament
			best_distance = distance
	return best


## Makes the hanging ornaments match tree (slot -> design). Returns true if new ones appeared.
func show_tree(tree: Dictionary, animate: bool) -> bool:
	for slot: int in _ornaments.keys():
		if tree.get(slot, -1) != _ornaments[slot].design:
			_ornaments[slot].queue_free()
			_ornaments.erase(slot)
	var appeared := false
	for slot: int in tree:
		if not _ornaments.has(slot):
			var ornament := Ornament.new(slot, tree[slot], SLOTS[slot])
			_ornaments[slot] = ornament
			add_child(ornament)
			if animate:
				ornament.appear()
				appeared = true
	return appeared


## Takes the ornament off the tree and moves it to the middle of the picture.
func pick(slot: int) -> void:
	var ornament: Ornament = _ornaments[slot]
	_ornaments.erase(slot)
	_hover(null)
	ornament.z_index = 10
	var spot := SLOTS[slot]
	_sparkle(Vector2(spot.x, spot.y))
	await ornament.fly_to(SIZE / 2 + Vector2(0, -90))
	ornament.queue_free()


func _sparkle(at: Vector2) -> void:
	var sparks := CPUParticles2D.new()
	sparks.position = at
	sparks.texture = GLOW
	sparks.material = CanvasItemMaterial.new()
	sparks.material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sparks.one_shot = true
	sparks.explosiveness = 0.9
	sparks.amount = 28
	sparks.lifetime = 1.1
	sparks.spread = 180
	sparks.gravity = Vector2(0, 160)
	sparks.initial_velocity_min = 50
	sparks.initial_velocity_max = 170
	sparks.scale_amount_min = 0.06
	sparks.scale_amount_max = 0.18
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 0.85, 0.45))
	fade.set_color(1, Color(1, 0.6, 0.2, 0))
	sparks.color_ramp = fade
	sparks.finished.connect(sparks.queue_free)
	add_child(sparks)
	sparks.emitting = true
