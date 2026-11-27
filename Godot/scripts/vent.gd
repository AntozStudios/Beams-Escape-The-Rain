extends Node3D

enum Direction { UP, DOWN, LEFT, RIGHT }

const Kit := preload("res://scripts/level_kit.gd")

var direction: Direction = Direction.UP
var launch_target := Vector2i.ZERO
@export var mount_normal := Vector3.UP
@export var face_roll_degrees := 0.0
var rotor_pivot: Node3D
var rotor: MeshInstance3D
var spin_sign := 1.0

func configure(force_direction: Direction, destination: Vector2i, surface_normal: Vector3 = Vector3.UP, face_roll: float = 0.0) -> void:
	direction = force_direction
	launch_target = destination
	mount_normal = surface_normal.normalized()
	face_roll_degrees = face_roll
	assert(not mount_normal.is_zero_approx(), "A vent mount normal cannot be zero")
	var reference_axis := Vector3.RIGHT if absf(mount_normal.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var tangent_x := (reference_axis-mount_normal*reference_axis.dot(mount_normal)).normalized()
	var tangent_z := tangent_x.cross(mount_normal).normalized()
	basis = Basis(tangent_x,mount_normal,tangent_z) * Basis(Vector3.UP,deg_to_rad(face_roll_degrees))
	Kit.place(self,Kit.Piece.VENT,Vector3.ZERO)
	rotor_pivot = Node3D.new()
	add_child(rotor_pivot)
	rotor_pivot.position.y = 0.045
	if direction == Direction.DOWN:
		spin_sign = -1.0
	rotor = Kit.place(rotor_pivot,Kit.Piece.VENT_ROTOR,Vector3.ZERO)

func _process(delta: float) -> void:
	if rotor != null:
		rotor.rotation.y = fposmod(rotor.rotation.y+delta*1.8*spin_sign,TAU)

func impulse() -> Vector3:
	match direction:
		Direction.UP:
			return Vector3.UP
		Direction.DOWN:
			return Vector3.DOWN
		Direction.LEFT:
			return Vector3.LEFT
		Direction.RIGHT:
			return Vector3.RIGHT
	return Vector3.ZERO
