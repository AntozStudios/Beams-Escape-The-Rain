extends RefCounted

static func mesh(rain_color: Color) -> BoxMesh:
	var rain_mesh := BoxMesh.new()
	rain_mesh.size = Vector3(0.2,0.5,0.2)
	var material := StandardMaterial3D.new()
	material.albedo_color = rain_color
	material.emission_enabled = true
	material.emission = rain_color
	material.emission_energy_multiplier = 0.25
	rain_mesh.material = material
	return rain_mesh
