extends Node3D
class_name RoomController3D
## 사선 직교에 맞춘 3D 방: XZ 평면 + 벽·기둥 높이. 2D 좌표계와 동일하게 x·z에 매핑.
## 단위: 1 = 월드 유닛; 바닥 체크무늬는 floor_cell_size(기본 32)로 나뉜다.

@export var room_size: Vector2 = Vector2(640, 360)
@export var door_left_open: bool = false
@export var door_right_open: bool = false
@export var door_gap_center_z: float = 180.0
@export var door_gap_height: float = 80.0
@export var floor_color: Color = Color(0.38, 0.42, 0.48)
@export var floor_color_alt: Color = Color(0.28, 0.32, 0.38)
@export var floor_cell_size: float = 32.0
@export var wall_color: Color = Color(0.55, 0.48, 0.42)
@export_range(2.0, 24.0, 0.5) var wall_height: float = 15.0
@export var corner_pillars_enabled: bool = true
@export_range(2.0, 28.0, 0.5) var pillar_height: float = 15.0
@export_range(4.0, 32.0, 0.5) var pillar_radius: float = 10.0
@export_range(24.0, 120.0, 1.0) var pillar_inset: float = 56.0
@export var pillar_color: Color = Color(0.42, 0.38, 0.34)

const WALL_THICKNESS: float = 16.0

@onready var _walls: Node3D = $Walls
@onready var _pillars: Node3D = $Pillars


func _ready() -> void:
	_build_floor()
	_build_walls()
	_build_pillars()


func get_room_bounds_xz() -> Rect2:
	var ox := global_position.x
	var oz := global_position.z
	return Rect2(ox, oz, room_size.x, room_size.y)


func _build_floor() -> void:
	var mesh_inst := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(room_size.x, 0.12, room_size.y)
	mesh_inst.mesh = box
	# 바닥 윗면을 벽 바닥(y=0)보다 살짝 내려 Z-fighting·남쪽 하단 깜빡임 완화
	mesh_inst.position = Vector3(room_size.x * 0.5, -0.08, room_size.y * 0.5)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/floor_checker.gdshader")
	mat.set_shader_parameter("color_a", floor_color)
	mat.set_shader_parameter("color_b", floor_color_alt)
	mat.set_shader_parameter("cell_size", floor_cell_size)
	mesh_inst.material_override = mat
	add_child(mesh_inst)


func _build_walls() -> void:
	for c in _walls.get_children():
		c.queue_free()

	var inner_z0: float = WALL_THICKNESS
	var inner_z1: float = room_size.y - WALL_THICKNESS
	var inner_h: float = inner_z1 - inner_z0

	var half_gap: float = door_gap_height * 0.5
	var gap_top: float = door_gap_center_z - half_gap
	var gap_bottom: float = door_gap_center_z + half_gap

	_add_wall_box(Vector2(room_size.x * 0.5, WALL_THICKNESS * 0.5), Vector2(room_size.x, WALL_THICKNESS))
	_add_wall_box(Vector2(room_size.x * 0.5, room_size.y - WALL_THICKNESS * 0.5), Vector2(room_size.x, WALL_THICKNESS))

	if door_left_open:
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, inner_z0 + (gap_top - inner_z0) * 0.5), Vector2(WALL_THICKNESS, gap_top - inner_z0))
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, gap_bottom + (inner_z1 - gap_bottom) * 0.5), Vector2(WALL_THICKNESS, inner_z1 - gap_bottom))
	else:
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, inner_z0 + inner_h * 0.5), Vector2(WALL_THICKNESS, inner_h))

	if door_right_open:
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, inner_z0 + (gap_top - inner_z0) * 0.5), Vector2(WALL_THICKNESS, gap_top - inner_z0))
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, gap_bottom + (inner_z1 - gap_bottom) * 0.5), Vector2(WALL_THICKNESS, inner_z1 - gap_bottom))
	else:
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, inner_z0 + inner_h * 0.5), Vector2(WALL_THICKNESS, inner_h))


func _add_wall_box(center_xz: Vector2, size_xz: Vector2) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(size_xz.x, wall_height, size_xz.y)
	col.shape = box_shape
	body.position = Vector3(center_xz.x, wall_height * 0.5, center_xz.y)
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()
	box_mesh.size = box_shape.size
	mesh_inst.mesh = box_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = wall_color
	mat.roughness = 0.88
	mat.metallic = 0.0
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	_walls.add_child(body)


func _build_pillars() -> void:
	for c in _pillars.get_children():
		c.queue_free()
	if not corner_pillars_enabled:
		return
	var inset := pillar_inset
	inset = clampf(inset, pillar_radius + WALL_THICKNESS + 4.0, minf(room_size.x, room_size.y) * 0.5 - 8.0)
	var corners: Array[Vector2] = [
		Vector2(inset, inset),
		Vector2(room_size.x - inset, inset),
		Vector2(inset, room_size.y - inset),
		Vector2(room_size.x - inset, room_size.y - inset),
	]
	for p in corners:
		_add_pillar(p)


func _add_pillar(center_xz: Vector2) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var col := CollisionShape3D.new()
	var cyl_shape := CylinderShape3D.new()
	cyl_shape.radius = pillar_radius
	cyl_shape.height = pillar_height
	col.shape = cyl_shape
	body.position = Vector3(center_xz.x, pillar_height * 0.5, center_xz.y)
	body.add_child(col)

	var mesh_inst := MeshInstance3D.new()
	var cyl_mesh := CylinderMesh.new()
	cyl_mesh.top_radius = pillar_radius
	cyl_mesh.bottom_radius = pillar_radius
	cyl_mesh.height = pillar_height
	mesh_inst.mesh = cyl_mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = pillar_color
	mat.roughness = 0.82
	mat.metallic = 0.0
	mesh_inst.material_override = mat
	body.add_child(mesh_inst)

	_pillars.add_child(body)
