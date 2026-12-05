extends MeshInstance3D

enum Mood { REST, CURIOUS, FOCUSED, SURPRISED, UNSURE, AFFECTIONATE, RELIEVED, HAPPY }

const INK := preload("res://puzzles/cube_eyes.gdshader")
var ink := ShaderMaterial.new()
var mood := Mood.REST
var elapsed := 0.0
var remaining := 0.0
var next_blink := 3.8
var replying := false
var openness := Vector2.ONE
var eye_width := 1.0

func _ready() -> void:
	var plane := QuadMesh.new()
	plane.size = Vector2.ONE
	mesh = plane
	ink.shader = INK
	material_override = ink
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func orient(yaw: float) -> void:
	# Leave the eyes attached to one cube side throughout a roll.
	if position.length_squared() > 0.0 and absf(angle_difference(rotation.y, yaw)) < PI * 0.27:
		return
	var angle := snappedf(yaw, PI / 2.0)
	rotation.y = angle
	position = Vector3(sin(angle), 0.0, cos(angle)) * 0.503

func react(expression: Mood, seconds: float, answer := false) -> void:
	if expression == Mood.CURIOUS and remaining > 0.0:
		return
	mood = expression
	remaining = seconds
	elapsed = 0.0
	replying = answer
	next_blink = randf_range(3.2, 6.5)
	ink.set_shader_parameter("happy", mood == Mood.HAPPY)

func _process(delta: float) -> void:
	elapsed += delta
	if remaining > 0.0:
		remaining -= delta
		if remaining <= 0.0:
			react(Mood.REST, 0.0)
	var open := Vector2.ONE
	var width := 1.0
	match mood:
		Mood.REST:
			next_blink -= delta
			if next_blink <= 0.0:
				open *= blink(-next_blink, 0.24)
				if next_blink < -0.24:
					next_blink = randf_range(3.2, 6.5)
		Mood.CURIOUS:
			open = Vector2(0.9, 1.23)
		Mood.FOCUSED:
			open *= 0.52
		Mood.SURPRISED:
			open *= 1.23
			width = 1.65
		Mood.UNSURE:
			open = Vector2(0.5, 1.0) if elapsed < 0.22 else Vector2.ONE * blink(elapsed - 0.22, 0.15) * blink(elapsed - 0.46, 0.15)
		Mood.AFFECTIONATE:
			open = Vector2.ONE * blink(elapsed - 0.3, 0.46) if replying else Vector2(1.05, 1.18)
		Mood.RELIEVED:
			open *= blink(elapsed, 0.68)
	var weight := 1.0 - exp(-24.0 * delta)
	openness = openness.lerp(open, weight)
	eye_width = lerpf(eye_width, width, weight)
	ink.set_shader_parameter("openness", openness)
	ink.set_shader_parameter("eye_width", eye_width)

func blink(time: float, duration: float) -> float:
	return 1.0 - 0.95 * sin(PI * clampf(time / duration, 0.0, 1.0))
