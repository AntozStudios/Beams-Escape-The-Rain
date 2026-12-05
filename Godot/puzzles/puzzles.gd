extends Node3D

const Campaign := preload("res://puzzles/campaign.gd")
const Board := preload("res://puzzles/board.gd")
const Kit := preload("res://scripts/level_kit.gd")
const Section := preload("res://scripts/section.gd")
const PlayerProfile := preload("res://scripts/profile.gd")
const Vent := preload("res://scripts/vent.gd")
const CubeFace := preload("res://puzzles/cube_face.gd")
const CUBE_ROLL_TIME := 90.0 / 800.0

var world_index := 0
var level_index := 0
var board: Board
var state: Array
var stage: Node3D
var slime: MeshInstance3D
var faces: Array[CubeFace] = []
var last_hover := Vector2i(-1, -1)
var seen_transports := {}
var player_root: Node3D
var split_companion: MeshInstance3D
var split_root: Node3D
var split_active := false
var player_positions: Array[Vector2i] = []
var active_player_index := 0
var player_lamps: Array[OmniLight3D] = []
var split_transition: Tween
var plank_press := false
var plank_press_pos := Vector2.ZERO
var crate: Node3D
var gates := {}
var fragile_decks := {}
var pickable_props: Dictionary[Vector2i, MeshInstance3D] = {}
var switches: Dictionary[Vector2i, Node3D] = {}

var pressed_switches := {}
var movement: Tween
var camera := Camera3D.new()
var camera_target := Vector3.ZERO
var camera_yaw := PI / 4.0
var camera_pitch := atan(1.0 / sqrt(2.0))
var camera_orbit_distance := 20.78
var zoom_factor := 1.0
var initial_view_width := 0.0
var orbit_dragging := false
var sun := DirectionalLight3D.new()
var environment := Environment.new()
var backdrop_material := ShaderMaterial.new()
var backdrop: MeshInstance3D
var hold_timer: Timer
var restart_hold_timer: Timer
var hold_player_index := -1
var hold_start_position := Vector2.ZERO
var touch_start := Vector2.ZERO
var touch_index := -1
var touch_swiped := false
const NO_CELL := Vector2i(-1, -1)
var hover_ring := MeshInstance3D.new()
var context_option: PanelContainer
var level_menu := MenuButton.new()
var settings_panel: PanelContainer
var music_setting: HSlider
var sound_setting: HSlider
var music_enabled := true
var sfx_enabled := true
var sound_effect_gain_db := -6.0
var music := AudioStreamPlayer.new()
var ambience := AudioStreamPlayer.new()
var wildlife := AudioStreamPlayer.new()
var call_timer := Timer.new()
var species := ""
var last_call := -1
var nature_rng := RandomNumberGenerator.new()
const WILDLIFE := {
	"02": "bird", "03": "dove", "04": "bird", "05": "cricket",
	"06": "owl", "08": "peck", "09": "frog", "12": "bee",
	"14": "swallow", "15": "cricket", "17": "dove", "20": "owl",
}
var finished := false

func _ready() -> void:
	music.volume_db = -26.0
	music.finished.connect(music.play)
	add_child(music)
	add_child(ambience)
	add_child(wildlife)
	add_child(call_timer)
	call_timer.one_shot = true
	call_timer.timeout.connect(play_wildlife)
	var world := WorldEnvironment.new()
	world.environment = environment
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#786987")
	environment.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 0.9
	environment.glow_enabled = false
	environment.glow_intensity = 0.18
	environment.glow_strength = 0.45
	environment.glow_bloom = 0.06
	environment.glow_hdr_threshold = 1.35
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.08
	environment.adjustment_saturation = 1.04
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#fff1dc")
	environment.ambient_light_energy = 0.75
	add_child(world)
	add_child(sun)
	sun.rotation_degrees = Vector3(-58, -35, 0)
	sun.light_color = Color("#fff1d2")
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.08
	sun.shadow_normal_bias = 1.2
	sun.shadow_blur = 1.0
	sun.directional_shadow_max_distance = 32.0
	add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.current = true
	var background_mesh := QuadMesh.new()
	backdrop = MeshInstance3D.new()
	backdrop.name = "LevelBackdrop"
	backdrop.mesh = background_mesh
	backdrop.material_override = backdrop_material
	backdrop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	backdrop_material.shader = preload("res://puzzles/level_sky.gdshader")
	camera.add_child(backdrop)
	backdrop.position = Vector3(0, 0, -50)
	hold_timer = Timer.new()
	hold_timer.one_shot = true
	hold_timer.wait_time = 0.52
	hold_timer.timeout.connect(on_player_hold_timeout)
	add_child(hold_timer)
	restart_hold_timer = Timer.new()
	restart_hold_timer.one_shot = true
	restart_hold_timer.wait_time = 0.65
	restart_hold_timer.timeout.connect(func(): load_level(world_index, level_index))
	add_child(restart_hold_timer)
	get_viewport().size_changed.connect(frame_board)
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var rim := ShaderMaterial.new()
	rim.shader = preload("res://puzzles/hover_ring.gdshader")
	hover_ring.mesh = plane
	hover_ring.material_override = rim
	var outline := MeshInstance3D.new()
	outline.mesh = preload("res://art/models/field_outline.obj")
	var porcelain := StandardMaterial3D.new()
	porcelain.albedo_color = Color.WHITE
	porcelain.roughness = 0.55
	porcelain.emission_enabled = true
	porcelain.emission = Color.WHITE
	porcelain.emission_energy_multiplier = 0.42
	outline.material_override = porcelain
	outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_ring.add_child(outline)
	hover_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hover_ring.hide()
	add_child(hover_ring)
	build_level_menu()
	load_level(0, 0)

func build_level_menu() -> void:
	var overlay := CanvasLayer.new()
	add_child(overlay)
	overlay.add_child(level_menu)
	build_settings_menu(overlay)
	level_menu.text = "Level"
	level_menu.flat = false
	level_menu.position = Vector2(14, 14)
	level_menu.custom_minimum_size = Vector2(64, 34)
	level_menu.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#304940e8")
	frame.set_corner_radius_all(10)
	level_menu.add_theme_stylebox_override("normal", frame)
	var popup := level_menu.get_popup()
	popup.add_item("Level neu starten")
	var restart_index := popup.item_count - 1
	for world in Campaign.WORLDS.size():
		var chapter: Dictionary = Campaign.WORLDS[world]
		popup.add_separator("Kapitel %d · %s" % [world + 1, chapter.name])
		for level in chapter.levels.size():
			popup.add_radio_check_item("%s %d · %s" % [chapter.name, level + 1, chapter.levels[level].name])
			popup.set_item_metadata(popup.item_count - 1, Vector2i(world, level))
			var hints := PackedStringArray()
			var markers := "".join(chapter.levels[level].rows)
			if "A" in markers: hints.append("Runde Siegel wechseln die Sperren ihrer Farbe. Besetzte Sperren bleiben gesichert.")
			if "H" in markers: hints.append("Schiebe den Steinblock in den Graben." if world > 0 else "Schiebe das Holzbrett in die Lücke.")
			if "L" in markers: hints.append("Betritt den goldenen Hebel, um die freie Insel zu drehen.")
			if "O" in markers: hints.append("Stoße die Kugel in die runde Mulde, um das Tor zu öffnen.")
			if "R" in markers: hints.append("Der türkise Hebel lenkt den Regen ins Becken und hebt den Steg.")
			if "U" in markers: hints.append("Betritt den Lift, um die Etage zu wechseln.")
			if "P" in markers: hints.append("Betritt den Ring erneut für die Rückreise.")
			popup.set_item_tooltip(popup.item_count - 1, "\n".join(hints))
	level_menu.about_to_popup.connect(func():
		hide_player_option()
		hold_timer.stop()
		hold_player_index = -1
		for index in popup.item_count:
			if index == restart_index or popup.is_item_separator(index):
				continue
			popup.set_item_checked(index, popup.get_item_metadata(index) == Vector2i(world_index, level_index))
	)
	popup.index_pressed.connect(func(index: int):
		if index == restart_index:
			load_level(world_index,level_index)
			return
		var destination: Vector2i = popup.get_item_metadata(index)
		load_level(destination.x, destination.y)
	)

func build_settings_menu(overlay: CanvasLayer) -> void:
	var button := Button.new()
	button.text = "Einstellungen"
	button.position = Vector2(92, 14)
	button.custom_minimum_size = Vector2(112, 34)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_stylebox_override("normal", level_menu.get_theme_stylebox("normal"))
	overlay.add_child(button)
	settings_panel = PanelContainer.new()
	settings_panel.position = Vector2(14, 58)
	settings_panel.custom_minimum_size = Vector2(270, 0)
	settings_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#304940ee")
	style.set_corner_radius_all(12)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	settings_panel.add_theme_stylebox_override("panel", style)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	settings_panel.add_child(column)
	var heading := Label.new()
	heading.text = "Musik und VFX"
	column.add_child(heading)
	var music_row := HBoxContainer.new()
	column.add_child(music_row)
	var music_label := Label.new()
	music_label.text = "Musik"
	music_label.custom_minimum_size.x = 64
	music_row.add_child(music_label)
	music_setting = HSlider.new()
	music_setting.min_value = -40
	music_setting.max_value = 0
	music_setting.step = 1
	music_setting.value = music.volume_db
	music_setting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	music_row.add_child(music_setting)
	var music_toggle := CheckButton.new()
	music_toggle.button_pressed = true
	music_toggle.tooltip_text = "Musik ein oder aus"
	music_row.add_child(music_toggle)
	music_setting.value_changed.connect(func(value: float):
		if music_enabled:
			music.volume_db = value
	)
	music_toggle.toggled.connect(func(enabled: bool):
		music_enabled = enabled
		music.volume_db = music_setting.value if enabled else -80.0
	)
	var sound_row := HBoxContainer.new()
	column.add_child(sound_row)
	var sound_label := Label.new()
	sound_label.text = "VFX"
	sound_label.custom_minimum_size.x = 64
	sound_row.add_child(sound_label)
	sound_setting = HSlider.new()
	sound_setting.min_value = -30
	sound_setting.max_value = 0
	sound_setting.step = 1
	sound_setting.value = sound_effect_gain_db
	sound_setting.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sound_row.add_child(sound_setting)
	var sound_toggle := CheckButton.new()
	sound_toggle.button_pressed = true
	sound_toggle.tooltip_text = "VFX ein oder aus"
	sound_row.add_child(sound_toggle)
	sound_setting.value_changed.connect(func(value: float):
		sound_effect_gain_db = value
		update_sound_mix()
	)
	sound_toggle.toggled.connect(func(enabled: bool):
		sfx_enabled = enabled
		update_sound_mix()
	)
	var close := Button.new()
	close.text = "Fertig"
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	column.add_child(close)
	close.pressed.connect(func(): settings_panel.hide())
	overlay.add_child(settings_panel)
	button.pressed.connect(func():
		settings_panel.visible = not settings_panel.visible
	)
	update_sound_mix()

func play_wildlife() -> void:
	if sfx_enabled and not species.is_empty():
		last_call = nature_rng.randi_range(0, 2) if last_call < 0 else (last_call + nature_rng.randi_range(1, 2)) % 3
		wildlife.stream = load("res://audio/vfx/calls/%s%d.wav" % [species, last_call])
		wildlife.pitch_scale = nature_rng.randf_range(0.94, 1.03)
		wildlife.play()
	call_timer.start(nature_rng.randf_range(50.0, 110.0))

func update_sound_mix() -> void:
	ambience.volume_db = -15.0 + sound_effect_gain_db if sfx_enabled else -80.0
	wildlife.volume_db = ambience.volume_db - 2.0
	if not sfx_enabled:
		wildlife.stop()
	for player in get_tree().get_nodes_in_group("mechanism_sounds"):
		if player is AudioStreamPlayer3D:
			player.volume_db = player.get_meta("base_volume_db", -12.0) + sound_effect_gain_db if sfx_enabled else -80.0

func load_level(world: int, level: int) -> void:
	if movement != null and movement.is_valid():
		movement.kill()
	if split_transition != null and split_transition.is_valid():
		split_transition.kill()
	if stage != null:
		stage.hide()
		stage.queue_free()
	context_option = null
	world_index = world
	level_index = level
	var theme: Dictionary = Campaign.WORLDS[world]
	var entry: Dictionary = theme.levels[level]
	var track := load("res://audio/%s.wav" % entry.song) as AudioStream
	var ambience_track := load("res://audio/vfx/%s.wav" % entry.vfx) as AudioStreamWAV
	ambience_track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	ambience_track.loop_begin = 0
	ambience_track.loop_end = roundi(ambience_track.get_length() * ambience_track.mix_rate)
	if ambience.stream != ambience_track or not ambience.playing:
		wildlife.stop()
		call_timer.stop()
		species = WILDLIFE.get(String(entry.vfx).left(2), "")
		last_call = -1
		if not species.is_empty():
			call_timer.start(nature_rng.randf_range(25.0, 60.0))
		ambience.stop()
		ambience.stream = ambience_track
		update_sound_mix()
		ambience.play(nature_rng.randf() * ambience_track.get_length())
	if music.stream != track or not music.playing:
		music.stream = track
		music.play()
	board = Board.new(entry)
	state = board.initial_state()
	state.append([])
	player_positions = [board.start]
	active_player_index = 0
	player_lamps.clear()
	finished = false
	hold_timer.stop()
	hold_player_index = -1
	backdrop_material.set_shader_parameter("top_color", Color(entry.get("sky_top", theme.sky)))
	backdrop_material.set_shader_parameter("horizon_color", Color(entry.get("sky_horizon", theme.sky)))
	backdrop_material.set_shader_parameter("bottom_color", Color(entry.get("sky_bottom", Color(theme.sky).darkened(0.38))))
	environment.background_color = Color(entry.get("sky_bottom", theme.sky))
	stage = Node3D.new()
	add_child(stage)
	plank_press = false
	crate = null
	faces.clear()
	seen_transports.clear()
	last_hover = NO_CELL
	slime = null
	player_root = null
	split_companion = null
	split_root = null
	split_active = false
	split_transition = null
	gates.clear()
	fragile_decks.clear()
	switches.clear()
	pickable_props.clear()
	machinery.clear()
	shutters.clear()
	
	pressed_switches.clear()
	var garden: bool = entry.get("garden", false)
	sun.rotation_degrees = Vector3(-46, -128, 0) if garden else Vector3(-58, -35, 0)
	sun.light_energy = 0.34 if garden else 0.62
	environment.ambient_light_color = Color("#d6e5ea") if garden else Color("#fff1dc")
	environment.ambient_light_energy = 0.48 if garden else 0.56
	if entry.get("dusk", false):
		sun.light_energy = 0.13
		environment.ambient_light_color = Color("#99a6cb")
		environment.ambient_light_energy = 0.29
	var motif: String = entry.get("landmark", "")
	backdrop_material.set_shader_parameter("stars", motif in ["orbit", "well", "sleep"])
	backdrop_material.set_shader_parameter("cloud_sea", motif in ["window", "shelter"])
	backdrop_material.set_shader_parameter("sun_disc", motif in ["sunset", "arch"])
	backdrop_material.set_shader_parameter("moon_disc", entry.get("moon", false))
	sun.light_color = Color("#ffc483") if motif in ["sunset", "arch", "apple"] else Color("#fff1d2")
	if garden:
		var courtyard: Node3D
		if level_index == 0:
			courtyard = preload("res://puzzles/spring_garden.gd").new()
		else:
			courtyard = preload("res://puzzles/eden2_garden.gd").new()
		stage.add_child(courtyard)
		courtyard.song_garden = entry.get("landscape",entry.landmark)
		courtyard.build(board)
		if level_index == 0:
			draw_tile(board.initial_box,level_stone(theme),level_accent(theme))
		for cell: Vector2i in board.tiles:
			if board.tiles[cell] == "H":
				# A recessed bed and rim make an empty socket readable on grass and water.
				var at := point(cell)
				voxel(stage,at+Vector3.DOWN*0.14,Vector3(0.94,0.045,0.94),Color("#394953"))
				for side in [-1,1]:
					voxel(stage,at+Vector3(side*0.46,-0.085,0),Vector3(0.055,0.08,0.95),Color("#84785b"))
					voxel(stage,at+Vector3(0,-0.085,side*0.46),Vector3(0.88,0.08,0.055),Color("#84785b"))
		if level_index > 0:
			for cell: Vector2i in board.tiles:
				if board.tiles[cell] == "." and courtyard.timber_crossing(cell):
					continue
				draw_tile(cell,level_stone(theme),level_accent(theme))
	else:
		for cell in board.tiles:
			draw_tile(cell, level_stone(theme), level_accent(theme))
		var terrain := preload("res://puzzles/chapter_garden.gd").new()
		stage.add_child(terrain)
		terrain.landscape(board, entry, world, level)
		for cell in board.tiles:
			build_mechanism(cell)
	var goal := point(board.exit)
	if entry.get("lantern", false):
		pickable_props[board.exit] = Kit.place_garden_lantern(stage, goal + Vector3(0.30, 0, -0.30))
	else:
		var inlay := voxel(stage, goal + Vector3.UP * 0.008, Vector3(0.42, 0.014, 0.42), Color("#88785e"))
		inlay.rotation.y = PI / 4
		var inset := voxel(stage, goal + Vector3.UP * 0.017, Vector3(0.31, 0.008, 0.31), Color("#e6d9ac"))
		inset.rotation.y = PI / 4
	draw_slime()
	update_objects()
	frame_board()

func level_stone(theme: Dictionary) -> Color:
	if world_index == 0:
		match level_index:
			1: return Color("#dbc9a0")
			2: return Color("#9aab8a")
			3: return Color("#c7b38f")
			4: return Color("#b5a9c5")
			5: return Color("#c9c18e")
			6: return Color("#b5c29a")
	return Color(theme.stone)

func level_accent(theme: Dictionary) -> Color:
	if world_index == 0:
		match level_index:
			1: return Color("#f1c96e")
			2: return Color("#e0a96a")
			3: return Color("#77d7d0")
			4: return Color("#b9a2ff")
			5: return Color("#f1d77d")
			6: return Color("#f4e3a1")
	return Color(theme.accent)

func place_scenery(piece: int, at: Vector3, size: Vector3 = Vector3.ONE, angles: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return Kit.place(stage, piece, at, size, angles)


func board_bounds() -> Vector4i:
	var bounds := Vector4i(9999, 9999, -9999, -9999)
	for cell: Vector2i in board.tiles:
		bounds.x = mini(bounds.x, cell.x)
		bounds.y = mini(bounds.y, cell.y)
		bounds.z = maxi(bounds.z, cell.x)
		bounds.w = maxi(bounds.w, cell.y)
	return bounds

func build_level_landscape(theme: Dictionary) -> void:
	var bounds := board_bounds()
	var center_x := (bounds.x + bounds.z) * 0.5
	var center_z := (bounds.y + bounds.w) * 0.5
	var width := float(bounds.z - bounds.x + 1)
	var depth := float(bounds.w - bounds.y + 1)
	# A single island foundation gives every puzzle a believable place in the world.
	voxel(stage, Vector3(center_x, -0.83, center_z), Vector3(width + 2.45, 0.42, depth + 2.45), Color("#765d4b" if world_index == 0 else "#504e5a"))
	voxel(stage, Vector3(center_x, -0.61, center_z), Vector3(width + 2.38, 0.08, depth + 2.38), Color("#638843" if world_index == 0 else "#668244"))
	place_meadow_border(bounds)
	place_level_landmarks(bounds, theme)

func place_meadow_border(bounds: Vector4i) -> void:
	var grass_mesh: Mesh = preload("res://art/models/coastal_grass.obj")
	var daisy_mesh: Mesh = preload("res://art/models/coastal_daisy.obj")
	var grass_transforms: Array[Transform3D] = []
	var flower_transforms: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 19841 + level_index * 913
	for i in range(20):
		var t := (float(i) + 0.5) / 20.0
		for side in [-1, 1]:
			var x := lerpf(bounds.x - 1.12, bounds.z + 1.12, t) + rng.randf_range(-0.09, 0.09)
			var z := float(bounds.y if side < 0 else bounds.w) + float(side) * 1.12
			append_border_plant(grass_transforms, flower_transforms, grass_mesh, daisy_mesh, Vector3(x, -0.57, z), rng)
			var side_x := float(bounds.x if side < 0 else bounds.z) + float(side) * 1.12
			var side_z := lerpf(bounds.y - 1.12, bounds.w + 1.12, t) + rng.randf_range(-0.09, 0.09)
			append_border_plant(grass_transforms, flower_transforms, grass_mesh, daisy_mesh, Vector3(side_x, -0.57, side_z), rng)
	for x in range(bounds.x, bounds.z + 1):
		for z in range(bounds.y, bounds.w + 1):
			var cell := Vector2i(x,z)
			if board.tiles.has(cell) or cell.distance_to(board.rotor) < 2.0:
				continue
			for j in 9:
				var spot := Vector3(x+rng.randf_range(-0.32,0.32),-0.57,z+rng.randf_range(-0.32,0.32))
				append_border_plant(grass_transforms, flower_transforms, grass_mesh, daisy_mesh, spot, rng)
	var grass_batch := MultiMesh.new()
	grass_batch.transform_format = MultiMesh.TRANSFORM_3D
	grass_batch.mesh = grass_mesh
	grass_batch.instance_count = grass_transforms.size()
	for i in grass_transforms.size():
		grass_batch.set_instance_transform(i, grass_transforms[i])
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.multimesh = grass_batch
	var wind := ShaderMaterial.new()
	wind.shader = preload("res://puzzles/spring_meadow.gdshader")
	wind.set_shader_parameter("low", Color("#557f32"))
	wind.set_shader_parameter("green", Color("#86ae3c"))
	wind.set_shader_parameter("gold", Color("#d5ca55"))
	grass_instance.material_override = wind
	stage.add_child(grass_instance)
	var flower_batch := MultiMesh.new()
	flower_batch.transform_format = MultiMesh.TRANSFORM_3D
	flower_batch.mesh = daisy_mesh
	flower_batch.instance_count = flower_transforms.size()
	for i in flower_transforms.size():
		flower_batch.set_instance_transform(i, flower_transforms[i])
	var flowers := MultiMeshInstance3D.new()
	flowers.multimesh = flower_batch
	stage.add_child(flowers)
	place_wind_tree(Vector3(bounds.x + 2.06, -0.57, bounds.y - 1.06), 0.76)

func append_border_plant(grass_transforms: Array[Transform3D], flower_transforms: Array[Transform3D], grass_mesh: Mesh, flower_mesh: Mesh, at: Vector3, rng: RandomNumberGenerator) -> void:
	var rotation := rng.randf_range(-PI, PI)
	grass_transforms.append(Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3(0.56, rng.randf_range(0.58, 0.88), 0.56)), at))
	if rng.randf() < 0.19:
		flower_transforms.append(Transform3D(Basis(Vector3.UP, rotation).scaled(Vector3.ONE * rng.randf_range(0.78, 1.05)), at + Vector3(0, -0.02, 0)))

func place_wind_tree(at: Vector3, scale_factor: float) -> void:
	var tree: Node3D = preload("res://art/quaternius_trees/CommonTree_1.gltf").instantiate()
	tree.position = at + Vector3(0, 0.08 * scale_factor, 0)
	tree.scale = Vector3.ONE * 0.36 * scale_factor
	apply_tree_wind(tree)
	stage.add_child(tree)

func apply_tree_wind(node: Node) -> void:
	for child in node.get_children():
		if child is MeshInstance3D:
			var mesh_node := child as MeshInstance3D
			for surface in mesh_node.mesh.get_surface_count():
				var source := mesh_node.get_active_material(surface) as StandardMaterial3D
				if source == null or source.albedo_texture == null:
					continue
				var wind := ShaderMaterial.new()
				wind.shader = preload("res://puzzles/tree_wind.gdshader")
				wind.set_shader_parameter("albedo_texture", source.albedo_texture)
				wind.set_shader_parameter("wind_amount", 0.018 if source.resource_name.contains("Leaves") else 0.006)
				mesh_node.set_surface_override_material(surface, wind)
		apply_tree_wind(child)

func place_level_landmarks(bounds: Vector4i, theme: Dictionary) -> void:
	var left := float(bounds.x) - 1.12
	var right := float(bounds.z) + 1.12
	var back := float(bounds.y) - 1.12
	var front := float(bounds.w) + 1.12
	if world_index == 0:
		match level_index:
			1:
				var gate_cell: Vector2i = board.tiles.find_key("G")
				place_scenery(Kit.Piece.STONE_ARCH, Vector3(gate_cell.x, board.heights[gate_cell] + 1.78, gate_cell.y - 0.51), Vector3(0.78, 0.78, 0.78), Vector3(0, PI / 2, 0))
				place_wind_tree(Vector3(right, -0.57, back), 0.31)
			2:
				place_scenery(Kit.Piece.PAVILION, Vector3(left, -0.58, front), Vector3(0.42, 0.42, 0.42))
				place_scenery(Kit.Piece.MEADOW_ROCK, Vector3(right, -0.57, back), Vector3(0.52, 0.52, 0.52))
			3:
				# Water sits visibly below the fan jump where the path has a real gap.
				voxel(stage, Vector3(2.8, -0.49, 0.0), Vector3(1.72, 0.055, 0.72), Color("#45bcb5"))
				voxel(stage, Vector3(2.8, -0.455, -0.31), Vector3(1.45, 0.018, 0.035), Color("#a4eee0"))
				place_scenery(Kit.Piece.MEADOW_ROCK, Vector3(left, -0.56, front), Vector3(0.66, 0.66, 0.66))
				place_wind_tree(Vector3(right, -0.57, front), 0.28)
			4:
				place_scenery(Kit.Piece.PAVILION, Vector3(left, -0.57, back), Vector3(0.38, 0.38, 0.38))
				place_wind_tree(Vector3(right, -0.57, front), 0.28)
			5:
				place_scenery(Kit.Piece.PAVILION, Vector3(left, -0.57, back), Vector3(0.40, 0.40, 0.40))
				place_wind_tree(Vector3(right, -0.57, front), 0.28)
			6:
				place_scenery(Kit.Piece.RUIN, Vector3(right, -0.57, front), Vector3(0.34, 0.34, 0.34))
				place_wind_tree(Vector3(left, -0.57, back), 0.27)
				voxel(stage, Vector3(3.0, -0.48, 1.0), Vector3(2.6, 0.07, 1.35), Color("#50bcb1"))
	else:
		match level_index:
			0:
				place_scenery(Kit.Piece.RUIN, Vector3(left, -0.57, back), Vector3(0.44, 0.44, 0.44))
				voxel(stage, Vector3(right, -0.53, front), Vector3(0.72, 0.025, 0.50), Color("#678b91"))
			1:
				place_scenery(Kit.Piece.STONE_ARCH, Vector3(left, -0.57, back), Vector3(0.66, 0.75, 0.66))
				place_scenery(Kit.Piece.STONE_COLUMN, Vector3(right, -0.57, front), Vector3(0.86, 1.0, 0.86))
			2:
				place_scenery(Kit.Piece.RUIN, Vector3(left, -0.57, back), Vector3(0.48, 0.48, 0.48))
				place_scenery(Kit.Piece.RAILS, Vector3(right, -0.57, front), Vector3(1.0, 1.0, 0.7))
			3:
				place_scenery(Kit.Piece.STONE_COLUMN, Vector3(left, -0.57, back), Vector3(0.80, 0.92, 0.80))
				place_scenery(Kit.Piece.STONE_COLUMN, Vector3(right, -0.57, front), Vector3(0.80, 0.92, 0.80))
func frame_board() -> void:
	if board == null:
		return
	var bounds := board_bounds()
	var center := Vector3((bounds.x + bounds.z) * 0.5, 0.0, (bounds.y + bounds.w) * 0.5)
	var garden: bool = Campaign.WORLDS[world_index].levels[level_index].get("garden", false)
	if garden and level_index == 0:
		center = Vector3(3.05, 0.45, 0.42)
	if garden and level_index > 0:
		center += Vector3(0,0.6,-0.95)
	camera_target = center
	var size := get_viewport().get_visible_rect().size
	if world_index > 0:
		initial_view_width = Vector2(bounds.z-bounds.x+3.5,bounds.w-bounds.y+3.5).length()
	elif initial_view_width == 0.0 or initial_view_width > 15.0:
		initial_view_width = 10.1 if garden and level_index == 0 else (bounds.z - bounds.x + bounds.w - bounds.y + 2.0) / sqrt(2.0) + 3.3
	camera.size = maxf(8.5, initial_view_width * maxf(1.0, size.y / maxf(size.x, 1.0)) * 1.13) * zoom_factor
	if garden:
		camera.size *= 1.36
	var quad := backdrop.mesh as QuadMesh
	quad.size = Vector2(camera.size * size.x / maxf(size.y, 1.0), camera.size) * 1.15
	position_camera()

func position_camera() -> void:
	var flat_distance := camera_orbit_distance * cos(camera_pitch)
	var offset := Vector3(sin(camera_yaw) * flat_distance, sin(camera_pitch) * camera_orbit_distance, cos(camera_yaw) * flat_distance)
	camera.position = camera_target + offset
	camera.look_at(camera_target)
	for face in faces:
		face.orient(camera_yaw)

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
	if board.tiles[cell] == "~":
		var deck := Node3D.new()
		stage.add_child(deck)
		deck.position = point(cell)
		fragile_decks[cell] = deck
		for i in 5:
			var slat := voxel(deck,Vector3((i-2)*0.19,-0.05,0),Vector3(0.16,0.10,0.89 if i%2 else 0.96),Color("#8c674a").darkened(i%3*0.095))
			slat.rotation.y = 0.035 if i%2 else -0.035
		voxel(deck,Vector3(0,-0.11,0.32),Vector3(0.96,0.09,0.12),Color("#60452e"))
		return
	if board.tiles[cell] in ["H","T","t","D","U"]:
		return
	var at := point(cell)
	if board.tiles[cell] == "+":
		var stair := MeshInstance3D.new()
		stair.mesh = preload("res://art/models/eden_stair.obj")
		stage.add_child(stair)
		stair.position = at - Vector3.UP * 0.5
		return
	if at.y <= 0.0:
		voxel(stage, at - Vector3.UP * 0.415, Vector3(0.98, 0.43, 0.98), stone.darkened(0.24))
	else:
		add_height_supports(cell, at.y)
	var tile := Kit.place(stage, Kit.Piece.STONE_WALKWAY, at)
	var authored := tile.mesh.duplicate() as Mesh
	for surface in authored.get_surface_count():
		var source := authored.surface_get_material(surface) as StandardMaterial3D
		if source == null:
			continue
		var material := source.duplicate() as StandardMaterial3D
		var is_trim := source.resource_name.to_lower().contains("trim")
		var variation := 0.035 * float((cell.x + 2 * cell.y) % 3)
		material.albedo_color = accent.lightened(variation) if is_trim else stone.lightened(variation)
		material.roughness = 0.92
		authored.surface_set_material(surface, material)
	tile.mesh = authored
	if board.has_box and cell == board.initial_box:
		if board.has_bridge_gap and world_index > 0:
			crate = voxel(stage, at + Vector3.UP * 0.24, Vector3(0.95,0.48,0.95), stone.darkened(0.21))
			voxel(crate,Vector3.UP*0.231,Vector3(0.86,0.02,0.86),stone)
		elif board.has_bridge_gap:
			crate = Kit.place(stage, Kit.Piece.TIMBER_BRIDGE, at + Vector3.UP * 0.2, Vector3.ONE, Vector3(0, PI / 2, 0))
		else:
			crate = Kit.place(stage, Kit.Piece.PALLET, at, Vector3(0.7, 0.64, 0.7))
	match board.tiles[cell]:
		"K","k":
			var switch_button := Node3D.new()
			stage.add_child(switch_button)
			switch_button.position = at
			switches[cell] = switch_button
			pickable_props[cell] = Kit.place(switch_button, Kit.Piece.GARDEN_SWITCH, Vector3.ZERO, Vector3.ONE * 0.78)
			if board.tiles[cell] == "k":
				voxel(switch_button, Vector3(0, 0.12, 0), Vector3(0.21, 0.035, 0.08), JADE, true)
		"G","g":
			var gate := Node3D.new()
			gates[cell] = gate
			stage.add_child(gate)
			gate.position = at + Vector3(0, 0, -0.45)
			pickable_props[cell] = Kit.place(gate, Kit.Piece.GARDEN_GATE, Vector3.ZERO)
			if board.tiles[cell] == "g":
				voxel(gate, Vector3(0, 0.72, 0.035), Vector3(0.27, 0.07, 0.075), JADE, true)
		"F":
			var fan := Vent.new()
			stage.add_child(fan)
			fan.position = at
			fan.configure(Vent.Direction.UP, board.links[cell])
		"P", "b":
			var portal := MeshInstance3D.new()
			var ring := TorusMesh.new()
			ring.inner_radius = 0.23
			ring.outer_radius = 0.40
			ring.rings = 32
			ring.ring_segments = 8
			portal.mesh = ring
			portal.scale.y = 0.5
			var enamel := StandardMaterial3D.new()
			enamel.albedo_color = Color("#80549b")
			enamel.emission_enabled = true
			enamel.emission = Color("#d8aaff")
			portal.material_override = enamel
			stage.add_child(portal)
			portal.position = at + Vector3.UP * 0.05
			var pulse := portal.create_tween().set_loops()
			pulse.tween_property(enamel, "emission_energy_multiplier", 0.45, 1.1)
			pulse.tween_property(enamel, "emission_energy_multiplier", 1.0, 1.1)
		"a":
			voxel(stage, at + Vector3.UP * 0.035, Vector3(0.59, 0.07, 0.59), Color("#94e1dc"), true)
		"X":
			voxel(stage, at + Vector3(0.31, 0.035, 0.31), Vector3(0.19, 0.07, 0.14), Color("#f8ecd5"))
			decoration(at)

func add_height_supports(cell: Vector2i, height: float) -> void:
	var sides := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	for side: Vector2i in sides:
		var neighbor := cell + side
		if board.tiles.has(neighbor) and board.heights[neighbor] >= height:
			continue
		var offset := Vector3(side.x, 0, side.y) * 0.37
		place_scenery(Kit.Piece.STONE_COLUMN, Vector3(cell.x, height, cell.y) + offset, Vector3(0.36, (height + 0.63) / 1.34, 0.36))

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
	var color := PlayerProfile.new().color("playerSkin", 0)
	player_root = Node3D.new()
	stage.add_child(player_root)
	player_root.position = point(board.start) + Vector3.UP * 0.5
	slime = Section.box(player_root, Vector3.ZERO, Vector3.ONE, color)
	set_cube_glow(slime, color)
	attach_face(slime)
	var lamp := OmniLight3D.new()
	lamp.light_color = color
	lamp.light_energy = 1.47
	lamp.omni_range = 6.44
	player_root.add_child(lamp)
	lamp.position.y = 0.25
	player_positions = [board.start]
	player_lamps = [lamp]

func attach_face(cube: MeshInstance3D) -> void:
	var face := CubeFace.new()
	cube.add_child(face)
	face.orient(camera_yaw)
	faces.append(face)

func set_cube_glow(cube: MeshInstance3D, color: Color) -> void:
	var material := cube.mesh.surface_get_material(0) as StandardMaterial3D
	if material != null:
		material.emission_enabled = true
		material.emission = color

func set_player_split(enabled: bool) -> void:
	if enabled == split_active:
		return
	if not enabled and player_positions.size() == 2 and player_positions[0] != player_positions[1]:
		return
	split_active = enabled
	var color := PlayerProfile.new().color("playerSkin", 0)
	if enabled:
		player_positions = [state[0], state[0]]
		active_player_index = 0
		split_root = Node3D.new()
		stage.add_child(split_root)
		split_root.position = point(state[0]) + Vector3.UP * 0.25
		split_companion = Section.box(split_root, Vector3.ZERO, Vector3.ONE, color)
		set_cube_glow(split_companion, color)
		attach_face(split_companion)
		faces[0].react(CubeFace.Mood.AFFECTIONATE, 1.0)
		faces[1].react(CubeFace.Mood.AFFECTIONATE, 1.0, true)
		var companion_lamp := OmniLight3D.new()
		companion_lamp.light_color = color
		companion_lamp.light_energy = 0.7
		companion_lamp.omni_range = 4.0
		split_root.add_child(companion_lamp)
		companion_lamp.position.y = 0.15
		player_lamps.append(companion_lamp)
		split_transition = stage.create_tween()
		split_transition.set_parallel(true)
		split_transition.tween_property(player_root, "position", point(state[0]) + Vector3.UP * 0.25 + Vector3(-0.25, 0, 0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		split_transition.tween_property(slime, "scale", Vector3.ONE * 0.5, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		split_transition.tween_property(split_companion, "scale", Vector3.ONE * 0.5, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		split_transition.tween_property(split_root, "position", point(state[0]) + Vector3.UP * 0.25 + Vector3(0.25, 0, 0), 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		if split_companion == null:
			return
		var companion := split_companion
		var old_root := split_root
		split_transition = stage.create_tween()
		split_transition.set_parallel(true)
		split_transition.tween_property(player_root, "position", point(state[0]) + Vector3.UP * 0.5, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		split_transition.tween_property(slime, "scale", Vector3.ONE, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		split_transition.tween_property(companion, "scale", Vector3.ZERO, 0.24).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		split_transition.finished.connect(func() -> void:
			if is_instance_valid(old_root):
				old_root.queue_free()
			if split_root == old_root:
				split_root = null
			split_companion = null
			player_positions = [player_positions[0]]
			faces.resize(1)
			player_lamps.resize(1)
			active_player_index = 0
			state = make_player_state(0)
			update_active_indicator()
			update_objects()
		)
	update_active_indicator()
	state = make_player_state(active_player_index)
	update_objects()

func make_player_state(player_index: int) -> Array:
	var others: Array[Vector2i] = []
	for index in player_positions.size():
		if index != player_index:
			others.append(player_positions[index])
	return [player_positions[player_index], state[1], board.tiles.get(player_positions[player_index]) == "K", others]

func active_player_root() -> Node3D:
	return split_root if active_player_index == 1 and split_root != null else player_root

func update_active_indicator() -> void:
	for index in player_lamps.size():
		player_lamps[index].light_energy = 1.47 if index == active_player_index else 0.0
	set_cube_lit(slime, active_player_index == 0)
	set_cube_lit(split_companion, split_active and active_player_index == 1)

func set_cube_lit(cube: MeshInstance3D, lit: bool) -> void:
	if cube == null:
		return
	var material := cube.mesh.surface_get_material(0) as StandardMaterial3D
	if material != null:
		material.emission_energy_multiplier = 1.0 if lit else 0.0

func update_split_formation() -> void:
	if not split_active or split_root == null:
		return
	for index in 2:
		var actor_root := player_root if index == 0 else split_root
		var offset := Vector3.ZERO
		if player_positions[0] == player_positions[1]:
			offset.x = -0.25 if index == 0 else 0.25
		actor_root.transform = Transform3D(Basis.IDENTITY, point(player_positions[index]) + Vector3.UP * 0.25 + offset)

func play_mechanism_sound(source: Node3D, sound: AudioStream, volume: float) -> void:
	var player := AudioStreamPlayer3D.new()
	player.stream = sound
	player.set_meta("base_volume_db", volume)
	player.add_to_group("mechanism_sounds")
	player.volume_db = volume + sound_effect_gain_db if sfx_enabled else -80.0
	player.unit_size = 16.0
	source.add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

func update_objects() -> void:
	for gate_cell: Vector2i in gates:
		var gate: Node3D = gates[gate_cell]
		var should_be_open := board.gate_open(state,board.tiles[gate_cell])
		if should_be_open != gate.get_meta("open",false):
			gate.set_meta("open",should_be_open)
			play_mechanism_sound(gate, preload("res://audio/gate_open.wav") if should_be_open else preload("res://audio/gate_close.wav"), -12.0)
			var gate_animation := stage.create_tween()
			var open_angle := PI / 2 if should_be_open else 0.0
			gate_animation.tween_property(gate, "rotation:y", open_angle, 0.22).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for cell: Vector2i in switches:
		var pressed: bool = cell in player_positions or (board.has_box and state[1] == cell)
		if pressed == pressed_switches.get(cell, false):
			continue
		pressed_switches[cell] = pressed
		var switch_button := switches[cell]
		play_mechanism_sound(switch_button, preload("res://audio/switch_press.wav") if pressed else preload("res://audio/switch_release.wav"), -14.0)
		var target_y := point(cell).y - (0.055 if pressed else 0.0)
		stage.create_tween().tween_property(switch_button, "position:y", target_y, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.keycode == KEY_R:
		if event.pressed and not event.echo:
			restart_hold_timer.start()
		elif not event.pressed:
			restart_hold_timer.stop()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var direction := Vector2i.ZERO
		match event.keycode:
			KEY_LEFT, KEY_A: direction = Vector2i.LEFT
			KEY_RIGHT, KEY_D: direction = Vector2i.RIGHT
			KEY_UP, KEY_W: direction = Vector2i.UP
			KEY_DOWN, KEY_S: direction = Vector2i.DOWN
		if direction != Vector2i.ZERO:
			if not finished and not (movement != null and movement.is_running()):
				move(direction, event.shift_pressed)
			return
	if event is InputEventScreenTouch:
		if event.pressed:
			if touch_index >= 0:
				return
			touch_index = event.index
			touch_start = event.position
			touch_swiped = false
			if player_at(touch_start) >= 0:
				var press := InputEventMouseButton.new()
				press.button_index = MOUSE_BUTTON_LEFT
				press.position = touch_start
				press.pressed = true
				_unhandled_input(press)
		elif event.index == touch_index:
			if not touch_swiped:
				var press := InputEventMouseButton.new()
				press.button_index = MOUSE_BUTTON_LEFT
				press.position = touch_start
				press.pressed = true
				if player_at(touch_start) < 0:
					_unhandled_input(press)
				press.pressed = false
				press.position = event.position
				_unhandled_input(press)
			touch_index = -1
			touch_swiped = false
		return
	if event is InputEventScreenDrag and event.index == touch_index and not touch_swiped:
		if event.position.distance_to(touch_start) < 34.0:
			return
		touch_swiped = true
		hold_timer.stop()
		hold_player_index = -1
		var delta: Vector2 = event.position - touch_start
		var direction := Vector2i.RIGHT if absf(delta.x) > absf(delta.y) and delta.x > 0 else Vector2i.LEFT if absf(delta.x) > absf(delta.y) else Vector2i.DOWN if delta.y > 0 else Vector2i.UP
		if finished:
			return
		if (movement != null and movement.is_running()) or (split_transition != null and split_transition.is_running()):
			return
		var touched_player := player_at(touch_start)
		if touched_player >= 0 and split_active:
			active_player_index = touched_player
			update_active_indicator()
			update_objects()
		if touched_player >= 0 or cell_at(touch_start) != NO_CELL:
			hide_player_option()
			var pulling: bool = board.has_bridge_gap and board.has_box and cell_at(touch_start) == state[1] and direction == player_positions[active_player_index] - state[1]
			move(direction, pulling)
		return
	if event is InputEventMouseMotion:
		if orbit_dragging:
			camera_yaw -= event.relative.x * 0.008
			camera_pitch = clampf(camera_pitch + event.relative.y * 0.006, 0.18, 1.12)
			position_camera()
		if hold_player_index >= 0 and event.position.distance_to(hold_start_position) > 16.0:
			hold_timer.stop()
			hold_player_index = -1
		return
	if not event is InputEventMouseButton:
		return
	if event.button_index == MOUSE_BUTTON_RIGHT:
		plank_press = false
		orbit_dragging = event.pressed
		return
	if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		if event.pressed:
			zoom_factor = clampf(zoom_factor * (0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.14), 0.55, 1.8)
			frame_board()
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
	if not event.pressed:
		if plank_press:
			plank_press = false
			var toward_plank: Vector2i = state[1] - player_positions[active_player_index]
			if event.position.distance_to(plank_press_pos) <= 8.0:
				move(toward_plank)
			elif player_at(event.position) == active_player_index or cell_at(event.position) == player_positions[active_player_index]:
				move(-toward_plank, true)
			return
		if hold_player_index >= 0:
			hold_timer.stop()
			hold_player_index = -1
		return
	if finished:
		advance()
		return
	if (movement != null and movement.is_running()) or (split_transition != null and split_transition.is_running()):
		return
	hide_player_option()
	var clicked_player := player_at(event.position)
	if clicked_player >= 0:
		if split_active:
			active_player_index = clicked_player
			state = make_player_state(active_player_index)
			update_active_indicator()
			update_objects()
		hold_player_index = clicked_player
		hold_start_position = event.position
		hold_timer.start()
		return
	var selected := cell_at(event.position)
	if board.has_box and board.has_bridge_gap and selected == state[1] and board.tiles[selected] != "H" and selected - player_positions[active_player_index] in Board.DIRECTIONS:
		plank_press = true
		plank_press_pos = event.position
		return
	if selected != NO_CELL:
		move(selected - player_positions[active_player_index])

func cell_at(screen_position: Vector2) -> Vector2i:
	var origin := camera.project_ray_origin(screen_position)
	var ray := camera.project_ray_normal(screen_position)
	var nearest := INF
	var selected := NO_CELL
	# A raised neighbour or a prop's bounding box can cover the centre
	# of a walkable tile in projection. Prefer a deliberate centre hit.
	var active: Vector2i = player_positions[active_player_index]
	var best_offset := 0.32 * 0.32
	for direction: Vector2i in Board.DIRECTIONS:
		var neighbour := active + direction
		if not board.can_walk(active, neighbour, state):
			continue
		var centre := point(neighbour)
		if absf(ray.y) < 0.0001:
			continue
		var projected := origin + ray * ((centre.y - origin.y) / ray.y)
		var offset := projected.distance_squared_to(centre)
		if offset < best_offset:
			best_offset = offset
			selected = neighbour
	if selected != NO_CELL:
		return selected
	for cell: Vector2i in board.tiles:
		var surface := point(cell)
		var bottom := surface.y - 0.2 if surface.y > 0.0 else -0.63
		var base := AABB(Vector3(cell.x - 0.49, bottom, cell.y - 0.49), Vector3(0.98, surface.y - bottom, 0.98))
		var hit: Variant = base.intersects_ray(origin, ray)
		var prop := pickable_props.get(cell) as MeshInstance3D
		if board.has_box and cell == state[1]:
			prop = crate as MeshInstance3D
		if prop != null:
			var local_ray := prop.global_transform.basis.inverse() * ray
			var local_hit: Variant = prop.get_aabb().intersects_ray(prop.to_local(origin), local_ray)
			if local_hit != null:
				var prop_hit := prop.to_global(local_hit)
				if hit == null or origin.distance_squared_to(prop_hit) < origin.distance_squared_to(hit):
					hit = prop_hit
		if hit != null:
			var distance := origin.distance_squared_to(hit)
			if distance < nearest:
				nearest = distance
				selected = cell
	return selected

func player_at(screen_position: Vector2) -> int:
	if slime == null:
		return -1
	var origin := camera.project_ray_origin(screen_position)
	var ray := camera.project_ray_normal(screen_position)
	var nearest := INF
	var selected := -1
	var count := 2 if split_active else 1
	for index in count:
		var cube := slime if index == 0 else split_companion
		if cube == null:
			continue
		var half_size := 0.25 if split_active else 0.5
		var center := cube.global_position
		var hit: Variant = AABB(center - Vector3.ONE * half_size, Vector3.ONE * half_size * 2.0).intersects_ray(origin, ray)
		if hit != null:
			var distance := origin.distance_squared_to(hit)
			if distance < nearest:
				nearest = distance
				selected = index
	return selected

func show_player_option() -> void:
	if hold_player_index < 0 or stage == null or finished:
		return
	var index := hold_player_index
	var cube := slime if index == 0 else split_companion
	if cube == null:
		return
	hide_player_option()
	if split_active and player_positions[0] != player_positions[1]:
		return
	context_option = PanelContainer.new()
	var frame := StyleBoxFlat.new()
	frame.bg_color = Color("#304940")
	frame.border_color = Color("#bcc5a0")
	frame.set_border_width_all(1)
	frame.set_corner_radius_all(14)
	frame.content_margin_left = 8
	frame.content_margin_right = 8
	frame.content_margin_top = 3
	frame.content_margin_bottom = 3
	frame.shadow_color = Color(0.1, 0.15, 0.12, 0.28)
	frame.shadow_size = 3
	context_option.add_theme_stylebox_override("panel", frame)
	stage.add_child(context_option)
	var actions := HBoxContainer.new()
	context_option.add_child(actions)
	var action := Button.new()
	action.flat = true
	action.focus_mode = Control.FOCUS_NONE
	action.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	action.custom_minimum_size = Vector2(44, 36)
	action.icon = preload("res://puzzles/cube_join.svg") if split_active else preload("res://puzzles/cube_action.svg")
	action.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	actions.add_child(action)
	action.pressed.connect(func():
		hide_player_option()
		set_player_split(not split_active)
	)
	position_player_option()

func _process(_delta: float) -> void:
	if context_option != null:
		position_player_option()

	var mouse := get_viewport().get_mouse_position()
	var previous_hover := last_hover
	last_hover = NO_CELL
	hover_ring.hide()
	if finished or orbit_dragging or not get_viewport().get_visible_rect().has_point(mouse):
		return
	if get_viewport().gui_get_hovered_control() != null or player_at(mouse) >= 0:
		return
	var cell := cell_at(mouse)
	if cell != NO_CELL:
		hover_ring.position = point(cell) + Vector3.UP * 0.045
		hover_ring.show()
		last_hover = cell
		if cell != previous_hover and cell - player_positions[active_player_index] in Board.DIRECTIONS:
			faces[active_player_index].react(CubeFace.Mood.CURIOUS, 0.65)

func position_player_option() -> void:
	var cube := slime if active_player_index == 0 else split_companion
	var anchor := camera.unproject_position(cube.global_position + Vector3.UP * (0.44 if split_active else 0.88))
	context_option.position = (anchor - Vector2(context_option.size.x * 0.5, context_option.size.y + 6)).round()

func hide_player_option() -> void:
	if context_option != null and is_instance_valid(context_option):
		context_option.queue_free()
	context_option = null

func on_player_hold_timeout() -> void:
	if hold_player_index < 0 or finished or (movement != null and movement.is_running()):
		return
	show_player_option()

func move(direction: Vector2i, pulling := false) -> void:
	if finished or (movement != null and movement.is_running()):
		return
	state = make_player_state(active_player_index)
	var previous := state
	var old_ball := board.ball
	state = board.pull_plank(previous, direction) if pulling else board.step(previous, direction)
	var face := faces[active_player_index]
	if state == previous:
		if board.has_box and direction in Board.DIRECTIONS and (pulling or previous[0] + direction == previous[1]):
			face.react(CubeFace.Mood.UNSURE, 0.82)
		return
	var origin: Vector2i = previous[0]
	var entered := origin + direction
	if state[1] != previous[1]:
		face.react(CubeFace.Mood.FOCUSED, 0.55)
	elif board.links.has(entered):
		var kind: String = "F" if board.tiles[entered] == "F" else "P"
		if not seen_transports.has(kind):
			face.react(CubeFace.Mood.SURPRISED, 0.95)
			seen_transports[kind] = true
	var step_height := point(entered).y - point(origin).y
	var destination: Vector2i = state[0]
	var actor := active_player_root()
	var start := actor.position
	var roll_direction := Vector3(direction.x, 0.0, direction.y)
	var pivot := start + (roll_direction + Vector3.DOWN) * 0.5
	var axis := Vector3.UP.cross(roll_direction).normalized()
	movement = create_tween()
	if board.tunnels.get(origin,NO_CELL) == destination:
		step_height = 0.0
	if board.tiles[entered] == "U":
		step_height = 0.0
		if not is_equal_approx(machinery.U.position.y,point(origin).y):
			movement.tween_property(machinery.U,"position:y",point(origin).y,0.45)
	movement.tween_method(func(phase: float) -> void:
		var basis := Basis(axis, PI * 0.5 * phase)
		actor.transform = Transform3D(basis, pivot + basis * (start - pivot) + Vector3.UP * step_height * phase)
	, 0.0, 1.0, CUBE_ROLL_TIME)
	if board.tunnels.get(origin,NO_CELL) == destination:
		var clearance := 0.25 if split_active else 0.5
		movement.tween_property(actor,"position",point(destination)+Vector3.UP*clearance,CUBE_ROLL_TIME)
	if board.broken.has(origin) and fragile_decks.has(origin):
		var deck: Node3D = fragile_decks[origin]
		fragile_decks.erase(origin)
		movement.parallel().tween_property(deck,"position:y",deck.position.y-0.8,0.2)
		movement.tween_callback(deck.queue_free)
		movement.tween_callback(face.react.bind(CubeFace.Mood.RELIEVED, 0.8))
	if board.links.has(entered):
		var clearance := 0.25 if split_active else 0.5
		var launch := point(entered) + Vector3.UP * clearance
		var landing := point(destination) + Vector3.UP * clearance
		if board.tiles[entered] == "F":
			movement.tween_method(func(t: float) -> void:
				actor.position = launch.lerp(landing, t) + Vector3.UP * (4.0 * t * (1.0-t) * 1.25)
			, 0.0, 1.0, 0.58)
		else:
			movement.tween_property(actor, "scale", Vector3.ONE * 0.06, 0.15)
			movement.tween_callback(func(): actor.position = landing)
			movement.tween_property(actor, "scale", Vector3.ONE, 0.18)
	player_positions[active_player_index] = destination
	if crate != null and state[1] != previous[1]:
		var rest := point(state[1])
		if board.has_bridge_gap and world_index > 0:
			rest.y += 0.24
		elif board.has_bridge_gap and board.tiles[state[1]] != "H":
			rest.y += 0.2
		movement.parallel().tween_property(crate, "position", rest, CUBE_ROLL_TIME)
		if world_index > 0 and board.tiles[state[1]] == "H":
			movement.tween_property(crate,"position:y",rest.y-0.48,0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	animate_mechanism(entered, old_ball, actor)
	if old_ball != board.ball:
		movement.tween_callback(update_objects)
	else:
		update_objects()
	movement.finished.connect(on_landed)

func on_landed() -> void:
	var cell: Vector2i = state[0]
	if split_active:
		update_split_formation()
	else:
		player_root.transform = Transform3D(Basis.IDENTITY, point(cell) + Vector3.UP * 0.5)
	var both_at_exit := not split_active or player_positions[0] == board.exit and player_positions[1] == board.exit
	if cell == board.exit and both_at_exit:
		finished = true
		for face in faces:
			face.react(CubeFace.Mood.HAPPY, 1.0)
		var next_level := stage.create_tween()
		next_level.tween_interval(0.85)
		next_level.finished.connect(func() -> void:
			if finished and is_instance_valid(stage):
				advance()
		)
	else:
		state = make_player_state(active_player_index)
		update_objects()

var machinery := {}
var shutters := {}
const BRASS := Color("#d69b52")
const JADE := Color("#54c9bc")
const SLATE := Color("#475369")

func mechanism_root(key: String, at: Vector3) -> Node3D:
	var root := Node3D.new()
	stage.add_child(root)
	root.position = at
	machinery[key] = root
	return root

func orb(parent: Node3D, at: Vector3, radius: float, tint: Color) -> MeshInstance3D:
	var item := voxel(parent, at, Vector3.ONE, tint)
	var shape := SphereMesh.new()
	shape.radius = radius
	shape.height = 2 * radius
	shape.material = item.mesh.surface_get_material(0)
	item.mesh = shape
	return item

func build_mechanism(cell: Vector2i) -> void:
	var key: String = board.tiles[cell]
	var at := point(cell)
	match key:
		"A","V","3","4","5","6":
			var warm := key in ["A","3","4"]
			var enamel := Color("#e5643f") if warm else Color("#537cda")
			var base := Node3D.new()
			stage.add_child(base)
			base.position = at
			if key in ["A","V"]:
				var rim := orb(base,Vector3.UP*0.026,0.39,SLATE)
				rim.scale.y = 0.13
				var seal := orb(base,Vector3.UP*0.068,0.32,enamel)
				seal.scale.y = 0.15
				pickable_props[cell] = seal
			else:
				shutters[cell] = base
				base.position.y += 0.58 if board.shutter_closed(key) else 0.0
				pickable_props[cell] = voxel(base,Vector3.DOWN*0.29,Vector3(0.83,0.62,0.83),SLATE)
				voxel(base,Vector3.UP*0.024,Vector3(0.76,0.018,0.76),enamel)
				voxel(base,Vector3.DOWN*0.12,Vector3(0.85,0.055,0.85),enamel,true)
			var y := 0.118 if key in ["A","V"] else 0.046
			for x: float in ([0.0] if warm else [-0.105,0.105]):
				var mark := voxel(base,Vector3(x,y,0),Vector3(0.115,0.015,0.115),Color("#fff1c6"),true)
				mark.rotation.y = PI/4
		"L", "C":
			var color := BRASS if key == "L" else JADE
			voxel(stage, at + Vector3.UP * 0.05, Vector3(0.55,0.10,0.36), SLATE)
			var handle := mechanism_root(key, at + Vector3.UP * 0.10)
			voxel(handle, Vector3.UP * 0.21, Vector3(0.07,0.42,0.07), color)
			pickable_props[cell] = orb(handle, Vector3.UP * 0.43, 0.135, color)
			handle.rotation.z = -0.59
		"T":
			var pivot := mechanism_root(key, at)
			for z in range(-1,2):
				var offset := Vector3(0,0,z)
				voxel(pivot, offset + Vector3.DOWN * 0.29, Vector3(0.94,0.56,0.98), SLATE)
				Kit.place(pivot, Kit.Piece.STONE_WALKWAY, offset)
				for side in [-1,1]:
					voxel(pivot, offset + Vector3(0.43*side,0.008,0), Vector3(0.045,0.02,0.97), BRASS, true)
		"O":
			var ball_root := mechanism_root(key, at + Vector3.UP * 0.34)
			pickable_props[cell] = orb(ball_root, Vector3.ZERO,0.34,BRASS)
			orb(ball_root,Vector3.UP*0.32,0.05,SLATE)
		"Q":
			for radius: float in [0.39,0.33]:
				var disk := orb(stage, at + Vector3.UP * (0.012 if radius > 0.35 else 0.024), radius, BRASS if radius > 0.35 else SLATE)
				disk.scale.y = 0.035
		"U":
			var lift := mechanism_root(key,at)
			voxel(lift,Vector3.DOWN*0.11,Vector3(0.98,0.22,0.98),SLATE)
			voxel(lift,Vector3.ZERO,Vector3(0.7,0.012,0.7),JADE,true)
			for x in [-0.46,0.46]:
				for z in [-0.46,0.46]:
					voxel(stage,at+Vector3(x,0.73,z),Vector3(0.04,2.12,0.04),BRASS)
		"H", "D":
			voxel(stage,at+Vector3.DOWN*0.50,Vector3(0.98,0.06,0.98),SLATE.darkened(0.5))
			if key == "D":
				var raft := mechanism_root(key,at+Vector3.DOWN*0.41)
				voxel(raft,Vector3.DOWN*0.09,Vector3(0.99,0.12,0.99),JADE)
				Kit.place(raft,Kit.Piece.TIMBER_BRIDGE,Vector3.ZERO)
		"R":
			var rain := mechanism_root(key,at)
			var warning := voxel(stage,at+Vector3.UP*0.008,Vector3(0.88,0.015,0.88),Color("#ad5361"))
			machinery["warning"] = warning
			var drops := preload("res://puzzles/rain_drop.gd").mesh(Color("#c64052"))
			for j in 18:
				var drop := MeshInstance3D.new()
				drop.mesh = drops
				rain.add_child(drop)
				drop.scale = Vector3(0.16,0.55,0.16)
				drop.position = Vector3(sin(j*7.3)*0.4,2.6,cos(j*4.1)*0.4)
				var fall := drop.create_tween().set_loops()
				fall.tween_property(drop,"position:y",0.08,0.58+j*0.013).from(2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				fall.custom_step(j*0.031)

func animate_mechanism(entered: Vector2i, old_ball: Vector2i, actor: Node3D) -> void:
	if old_ball != board.ball:
		var end := point(board.ball)+Vector3.UP*0.34
		var delta_cell := board.ball-old_ball
		var duration := 0.14*delta_cell.length()
		pickable_props[board.ball] = pickable_props[old_ball]
		pickable_props.erase(old_ball)
		movement.parallel().tween_property(machinery.O,"position",end,duration)
		movement.parallel().tween_property(machinery.O,"rotation",Vector3(delta_cell.y,0,-delta_cell.x)/0.34,duration).as_relative()
		if board.tiles[board.ball] == "Q":
			movement.tween_property(machinery.O,"position:y",end.y-0.65,0.19)
			pickable_props.erase(board.ball)
	match board.tiles[entered]:
		"A","V":
			play_mechanism_sound(actor,preload("res://audio/switch_press.wav"),-16.0)
			movement.tween_interval(0.32)
			for cell: Vector2i in shutters:
				var y := point(cell).y + (0.58 if board.shutter_closed(board.tiles[cell]) else 0.0)
				movement.parallel().tween_property(shutters[cell],"position:y",y,0.32).set_trans(Tween.TRANS_SINE)
		"L":
			movement.tween_property(machinery.L,"rotation:z",0.59 if board.aligned else -0.59,0.24)
			movement.parallel().tween_property(machinery.T,"rotation:y",PI/2 if board.aligned else 0.0,0.64).set_trans(Tween.TRANS_SINE)
		"C":
			if machinery.warning.visible:
				machinery.warning.hide()
				var basin := point(board.tiles.find_key("D"))
				var blue := preload("res://puzzles/rain_drop.gd").mesh(JADE)
				for drop in machinery.R.get_children():
					drop.mesh = blue
				movement.tween_property(machinery.C,"rotation:z",0.59,0.22)
				movement.parallel().tween_property(machinery.R,"position",basin,0.48)
				movement.tween_property(machinery.D,"position",basin,0.72)
				movement.tween_callback(machinery.R.hide)
		"U":
			movement.tween_property(machinery.U,"position:y",point(entered).y,0.64).set_trans(Tween.TRANS_SINE)
			movement.parallel().tween_property(actor,"position:y",point(entered).y+(0.25 if split_active else 0.5),0.64).set_trans(Tween.TRANS_SINE)

func advance() -> void:
	if level_index + 1 < Campaign.WORLDS[world_index].levels.size():
		load_level(world_index, level_index + 1)
	elif world_index + 1 < Campaign.WORLDS.size():
		load_level(world_index + 1, 0)
	else:
		load_level(0, 0)
