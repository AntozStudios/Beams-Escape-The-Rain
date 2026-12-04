extends RefCounted

const GROUND_SHADER := preload("res://puzzles/meadow_ground.gdshader")

## Creates the turf material from the active grass blade material, so a level's
## ground always inherits the exact green used by its blades.
static func make_ground_material(texture: Texture2D, blade_material: ShaderMaterial, uv_repeat: Vector2) -> ShaderMaterial:
	var ground := ShaderMaterial.new()
	ground.shader = GROUND_SHADER
	ground.set_shader_parameter("meadow_texture", texture)
	ground.set_shader_parameter("uv_repeat", uv_repeat)
	var blade_green: Variant = blade_material.get_shader_parameter("green")
	if blade_green is Color:
		ground.set_shader_parameter("grass_color", blade_green)
	return ground
