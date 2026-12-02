extends Node3D

const Campaign := preload("res://puzzles/campaign.gd")
const Board := preload("res://puzzles/board.gd")
const Kit := preload("res://scripts/level_kit.gd")
const Vent := preload("res://scripts/vent.gd")
const PROFILE := "user://puzzle_campaign.cfg"

var world_index := 0
var level_index := 0
var board: Board
var state: Array
var stage: Node3D
var slime: Node3D
var crate: Node3D
var gate: Node3D
var plate: MeshInstance3D
var movement: Tween
var camera := Camera3D.new()
var environment := Environment.new()
var title: Label
var hint: Label
var status: Label
var next_button: Button
var picker: OptionButton
var music := AudioStreamPlayer.new()
var progress := ConfigFile.new()
var finished := false

func _ready() -> void:
	progress.load(PROFILE)
	music.stream = preload("res://audio/Harmony in Space.wav")
	music.volume_db = -26.0
	music.finished.connect(music.play)
	add_child(music)
	var world := WorldEnvironment.new()
	world.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#fff1dc")
	environment.ambient_light_energy = 0.75
	add_child(world)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color("#fff1d2")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	get_viewport().size_changed.connect(frame_board)
	build_interface()
	load_level(0, 0)

func build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var top := VBoxContainer.new()
	layer.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 18
	title = label(top, 26)
	hint = label(top, 15)
	var settings := HBoxContainer.new()
	settings.alignment = BoxContainer.ALIGNMENT_CENTER
	top.add_child(settings)
	picker = OptionButton.new()
	picker.focus_mode = Control.FOCUS_NONE
	settings.add_child(picker)
	for world in Campaign.WORLDS:
		for level in world.levels:
			picker.add_item("%s · %02d" % [world.name, world.levels.find(level) + 1])
	picker.item_selected.connect(select_level)
	button(settings, "Neustart", func(): load_level(world_index, level_index))
	var audio := button(settings, "Musik", func():
		progress.set_value("settings", "music", not music.playing)
		if music.playing:
			music.stop()
		else:
			music.play()
		progress.save(PROFILE)
	)
	audio.toggle_mode = true
	audio.button_pressed = progress.get_value("settings", "music", true)
	if audio.button_pressed:
		music.play()

	var bottom := VBoxContainer.new()
	layer.add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_left = 18
	bottom.offset_right = -18
	bottom.offset_bottom = -18
	status = label(bottom, 16)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var controls := HBoxContainer.new()
	controls.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(controls)
	for index in Board.DIRECTIONS.size():
		var direction: Vector2i = Board.DIRECTIONS[index]
		button(controls, ["↘", "↙", "↖", "↗"][index], move.bind(direction))
	var pages := HBoxContainer.new()
	pages.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_child(pages)
	button(pages, "Klassisches Spiel", func():
		music.stop()
		get_tree().change_scene_to_file("res://main.tscn")
	)
	next_button = button(pages, "Weiter", advance)

func label(parent: Control, font_size: int) -> Label:
	var item := Label.new()
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.add_theme_font_size_override("font_size", font_size)
	item.add_theme_color_override("font_color", Color("#263638"))
	parent.add_child(item)
	return item

func button(parent: Control, caption: String, action: Callable) -> Button:
	var item := Button.new()
	item.text = caption
	item.focus_mode = Control.FOCUS_NONE
	item.custom_minimum_size = Vector2(48, 37)
	item.pressed.connect(action)
	parent.add_child(item)
	return item

func select_level(index: int) -> void:
	for world in Campaign.WORLDS.size():
		var count: int = Campaign.WORLDS[world].levels.size()
		if index < count:
			load_level(world, index)
			return
		index -= count

func load_level(world: int, level: int) -> void:
	if movement != null and movement.is_valid():
		movement.kill()
	if stage != null:
		stage.hide()
		stage.queue_free()
	world_index = world
	level_index = level
	var theme: Dictionary = Campaign.WORLDS[world]
	var entry: Dictionary = theme.levels[level]
	board = Board.new(entry)
	state = board.initial_state()
	finished = false
	next_button.hide()
	var selection := level
	for earlier in world:
		selection += Campaign.WORLDS[earlier].levels.size()
	picker.select(selection)
	title.text = "%s · %02d   %s" % [theme.name, level + 1, entry.name]
	hint.text = "WASD / Pfeile oder Richtung antippen"
	status.text = "Erreiche das goldene Licht."
	environment.background_color = Color(theme.sky)
	stage = Node3D.new()
	add_child(stage)
	crate = null
	gate = null
	plate = null
	for cell in board.tiles:
		draw_tile(cell, Color(theme.stone), Color(theme.accent))
	draw_slime()
	update_objects()
	frame_board()

func frame_board() -> void:
	if board == null:
		return
	var maximum := Vector2i.ZERO
	for cell in board.tiles:
		maximum.x = maxi(maximum.x, cell.x)
		maximum.y = maxi(maximum.y, cell.y)
	var center := Vector3(maximum.x * 0.5, 0.0, maximum.y * 0.5)
	camera.position = center + Vector3(12, 12, 12)
	camera.look_at(center)
	var size := get_viewport().get_visible_rect().size
	var projected_width := (maximum.x + maximum.y + 2.0) / sqrt(2.0)
	camera.size = maxf(8.5, projected_width * maxf(1.0, size.y / maxf(size.x, 1.0)) * 1.18)

func point(cell: Vector2i) -> Vector3:
	return Vector3(cell.x, board.heights[cell], cell.y)

func voxel(parent: Node3D, at: Vector3, size: Vector3, tint: Color, glow := false) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.roughness = 0.95
	material.emission_enabled = glow
	material.emission = tint
	material.emission_energy_multiplier = 0.36
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	parent.add_child(instance)
	instance.position = at
	return instance

func draw_tile(cell: Vector2i, stone: Color, accent: Color) -> void:
	var at := point(cell)
	var depth := 0.63 + at.y
	voxel(stage, at - Vector3.UP * depth / 2.0, Vector3(0.98, depth, 0.98), stone.darkened(0.22))
	var shade := 0.04 * ((cell.x + 2 * cell.y) % 4)
	voxel(stage, at - Vector3.UP * 0.06, Vector3(0.98, 0.12, 0.98), stone.lightened(shade))
	match board.tiles[cell]:
		"E":
			voxel(stage, at + Vector3.UP * 0.055, Vector3(0.76, 0.11, 0.76), accent, true)
			voxel(stage, at + Vector3(-0.3, 0.49, 0.3), Vector3(0.13, 0.97, 0.13), accent, true)
			voxel(stage, at + Vector3(-0.3, 0.78, 0.3), Vector3(0.39, 0.12, 0.13), accent, true)
		"B":
			crate = Kit.place(stage, Kit.Piece.PALLET, at, Vector3(0.7, 0.64, 0.7))
		"T":
			plate = voxel(stage, at + Vector3.UP * 0.04, Vector3(0.69, 0.08, 0.69), Color("#e6bc78"))
		"K":
			voxel(stage, at + Vector3.UP * 0.065, Vector3(0.49, 0.13, 0.49), Color("#edb875"), true)
		"G":
			gate = voxel(stage, at + Vector3.UP * 0.46, Vector3(0.23, 0.92, 0.9), Color("#8d665a"))
			voxel(stage, at + Vector3(-0.32, 0.12, 0.32), Vector3(0.16, 0.24, 0.16), Color("#8d665a"))
		"F":
			var fan := Vent.new()
			stage.add_child(fan)
			fan.position = at
			fan.configure(Vent.Direction.UP, board.links[cell])
		"P", "b":
			voxel(stage, at + Vector3.UP * 0.045, Vector3(0.67, 0.09, 0.67), Color("#ae8fef"), true)
		"a":
			voxel(stage, at + Vector3.UP * 0.035, Vector3(0.59, 0.07, 0.59), Color("#94e1dc"), true)
		"X":
			voxel(stage, at + Vector3(0.31, 0.035, 0.31), Vector3(0.19, 0.07, 0.14), Color("#f8ecd5"))
			decoration(at)
		"S":
			decoration(at)

func decoration(at: Vector3) -> void:
	var corner := at + Vector3(-0.31, 0.0, -0.31)
	if world_index == 0:
		voxel(stage, corner + Vector3.UP * 0.19, Vector3(0.13, 0.38, 0.13), Color("#85674e"))
		voxel(stage, corner + Vector3.UP * 0.47, Vector3(0.36, 0.27, 0.35), Color("#6a8b69"))
		voxel(stage, corner + Vector3(-0.07, 0.62, 0.02), Vector3(0.21, 0.11, 0.21), Color("#8dab78"))
	else:
		voxel(stage, corner + Vector3.UP * 0.15, Vector3(0.26, 0.3, 0.24), Color("#727480"))
		voxel(stage, corner + Vector3.UP * 0.44, Vector3(0.06, 0.41, 0.06), Color("#727480"))
		voxel(stage, corner + Vector3.UP * 0.62, Vector3(0.24, 0.06, 0.09), Color("#abacb7"))
		voxel(stage, corner + Vector3(0.13, 0.08, 0.10), Vector3(0.09, 0.16, 0.09), Color("#8da979"))


func draw_slime() -> void:
	slime = Node3D.new()
	stage.add_child(slime)
	slime.position = point(board.start)
	voxel(slime, Vector3(0, 0.18, 0), Vector3(0.63, 0.36, 0.61), Color("#83d6ac"))
	voxel(slime, Vector3(0, 0.35, 0), Vector3(0.46, 0.17, 0.45), Color("#a5ecc5"))
	for z in [-0.12, 0.12]:
		voxel(slime, Vector3(0.318, 0.24, z), Vector3(0.022, 0.075, 0.052), Color("#2d5454"))

func update_objects() -> void:
	if gate != null:
		gate.visible = not board.gate_open(state)
	if plate != null:
		plate.position.y = 0.015 if board.gate_open(state) else 0.04

func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var key: int = event.physical_keycode
	match key:
		KEY_RIGHT, KEY_D: move(Vector2i.RIGHT)
		KEY_DOWN, KEY_S: move(Vector2i.DOWN)
		KEY_LEFT, KEY_A: move(Vector2i.LEFT)
		KEY_UP, KEY_W: move(Vector2i.UP)
		KEY_R: load_level(world_index, level_index)

func move(direction: Vector2i) -> void:
	if finished or (movement != null and movement.is_running()):
		return
	var previous := state
	state = board.step(previous, direction)
	if state == previous:
		return
	var origin: Vector2i = previous[0]
	var entered := origin + direction
	var destination: Vector2i = state[0]
	var target := point(destination)
	movement = create_tween().set_parallel(true)
	slime.rotation.y = -atan2(float(direction.y), float(direction.x))
	if board.tiles[entered] == "F":
		var peak := (point(origin) + target) * 0.5 + Vector3.UP * 1.55
		movement.tween_property(slime, "position", peak, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		movement.chain().tween_property(slime, "position", target, 0.20).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	elif board.tiles[entered] == "P":
		slime.position = target
		slime.scale = Vector3.ONE * 0.35
		movement.tween_property(slime, "scale", Vector3.ONE, 0.23).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		movement.tween_property(slime, "position", target, 0.18).set_trans(Tween.TRANS_SINE)
		slime.scale = Vector3(1.09, 0.78, 1.09)
		movement.tween_property(slime, "scale", Vector3.ONE, 0.18)
		if crate != null and state[1] != previous[1]:
			movement.tween_property(crate, "position", point(state[1]), 0.18)
	update_objects()
	movement.finished.connect(on_landed)

func on_landed() -> void:
	var cell: Vector2i = state[0]
	if board.tiles[cell] == "X":
		status.text = Campaign.WORLDS[world_index].levels[level_index].note
	if cell == board.exit:
		finished = true
		var final_level: bool = world_index + 1 == Campaign.WORLDS.size() and level_index + 1 == Campaign.WORLDS[world_index].levels.size()
		status.text = "Das Licht bleibt an." if final_level else "Das goldene Licht ist erreicht."
		next_button.visible = not final_level

func advance() -> void:
	if level_index + 1 < Campaign.WORLDS[world_index].levels.size():
		load_level(world_index, level_index + 1)
	elif world_index + 1 < Campaign.WORLDS.size():
		load_level(world_index + 1, 0)
