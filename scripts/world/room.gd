extends Node2D
class_name RoomController2D
## 2D 탑뷰 방: XY 평면. 벽·기둥·바닥을 절차적으로 생성. 단위 = 픽셀.
## 바닥 체크무늬는 floor_cell_size(기본 32)로 나뉜다.
##
## 클리어 조건 (v1): 자식 PressurePlate가 모두 활성화되면 room_cleared 시그널 emit.
## 발판이 0개인 방(허브 등)은 _ready 직후 자동으로 클리어 처리.

signal room_cleared(room: RoomController2D)

@export var room_size: Vector2 = Vector2(640, 360)
@export var door_left_open: bool = false
@export var door_right_open: bool = false
@export var door_gap_center_y: float = 180.0
@export var door_gap_height: float = 80.0
@export var floor_color: Color = Color(0.38, 0.42, 0.48)
@export var floor_color_alt: Color = Color(0.28, 0.32, 0.38)
@export var floor_cell_size: float = 32.0
@export var wall_color: Color = Color(0.32, 0.28, 0.24)
@export var corner_pillars_enabled: bool = true
@export_range(4.0, 32.0, 0.5) var pillar_radius: float = 12.0
@export_range(24.0, 120.0, 1.0) var pillar_inset: float = 56.0
@export var pillar_color: Color = Color(0.42, 0.38, 0.34)

const WALL_THICKNESS: float = 16.0
## 바닥 평면 요소(타원)를 누르는 비율 + 기둥/벽이 위로 솟는 시각 높이.
const FLOOR_SQUASH: float = 0.55
const PILLAR_VISUAL_HEIGHT: float = 28.0
const WALL_VISUAL_HEIGHT: float = 18.0

@onready var _walls: Node2D = $Walls
@onready var _pillars: Node2D = $Pillars

var _plates: Array[PressurePlate] = []
var _activated_count: int = 0
var _is_cleared: bool = false


func _ready() -> void:
	## 사선 탑뷰 깊이감을 위해 Y정렬 활성화 (아래쪽=앞).
	y_sort_enabled = true
	_build_floor()
	_build_walls()
	_build_pillars()
	_walls.y_sort_enabled = true
	_pillars.y_sort_enabled = true
	_collect_and_wire_plates()
	if _plates.is_empty():
		call_deferred("_emit_cleared_once")


func get_room_bounds() -> Rect2:
	return Rect2(global_position, room_size)


# ─────────────────────────────────────────────────────────────
# 바닥
# ─────────────────────────────────────────────────────────────

func _build_floor() -> void:
	var rect := ColorRect.new()
	rect.position = Vector2.ZERO
	rect.size = room_size
	rect.z_index = -10
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/floor_checker.gdshader")
	mat.set_shader_parameter("color_a", floor_color)
	mat.set_shader_parameter("color_b", floor_color_alt)
	mat.set_shader_parameter("cell_size", floor_cell_size)
	rect.material = mat
	add_child(rect)


# ─────────────────────────────────────────────────────────────
# 벽
# ─────────────────────────────────────────────────────────────

func _build_walls() -> void:
	for c in _walls.get_children():
		c.queue_free()

	var inner_y0: float = WALL_THICKNESS
	var inner_y1: float = room_size.y - WALL_THICKNESS
	var inner_h: float = inner_y1 - inner_y0

	var half_gap: float = door_gap_height * 0.5
	var gap_top: float = door_gap_center_y - half_gap
	var gap_bottom: float = door_gap_center_y + half_gap

	## 위/아래 벽 (수평 전체)
	_add_wall_box(Vector2(room_size.x * 0.5, WALL_THICKNESS * 0.5), Vector2(room_size.x, WALL_THICKNESS))
	_add_wall_box(Vector2(room_size.x * 0.5, room_size.y - WALL_THICKNESS * 0.5), Vector2(room_size.x, WALL_THICKNESS))

	## 좌측 벽 (문이면 위·아래 분할)
	if door_left_open:
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, inner_y0 + (gap_top - inner_y0) * 0.5), Vector2(WALL_THICKNESS, gap_top - inner_y0))
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, gap_bottom + (inner_y1 - gap_bottom) * 0.5), Vector2(WALL_THICKNESS, inner_y1 - gap_bottom))
	else:
		_add_wall_box(Vector2(WALL_THICKNESS * 0.5, inner_y0 + inner_h * 0.5), Vector2(WALL_THICKNESS, inner_h))

	## 우측 벽
	if door_right_open:
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, inner_y0 + (gap_top - inner_y0) * 0.5), Vector2(WALL_THICKNESS, gap_top - inner_y0))
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, gap_bottom + (inner_y1 - gap_bottom) * 0.5), Vector2(WALL_THICKNESS, inner_y1 - gap_bottom))
	else:
		_add_wall_box(Vector2(room_size.x - WALL_THICKNESS * 0.5, inner_y0 + inner_h * 0.5), Vector2(WALL_THICKNESS, inner_h))


func _add_wall_box(center: Vector2, size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center

	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	## 벽은 액터 아래 레이어(절대 z=-1). 윗면을 약간 위로 올려 입체 베벨 느낌.
	var hx := size.x * 0.5
	var hy := size.y * 0.5

	## 앞(아래)면 — 어둡게
	var face := Polygon2D.new()
	face.polygon = _rect_points(size)
	face.color = wall_color.darkened(0.18)
	face.z_index = -1
	face.z_as_relative = false
	body.add_child(face)

	## 윗면 — 살짝 위로 올린 밝은 천장
	var top := Polygon2D.new()
	top.polygon = PackedVector2Array([
		Vector2(-hx, -hy - WALL_VISUAL_HEIGHT),
		Vector2(hx, -hy - WALL_VISUAL_HEIGHT),
		Vector2(hx, hy - WALL_VISUAL_HEIGHT),
		Vector2(-hx, hy - WALL_VISUAL_HEIGHT),
	])
	top.color = wall_color
	top.z_index = -1
	top.z_as_relative = false
	body.add_child(top)

	_walls.add_child(body)


func _rect_points(size: Vector2) -> PackedVector2Array:
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	return PackedVector2Array([
		Vector2(-hx, -hy),
		Vector2(hx, -hy),
		Vector2(hx, hy),
		Vector2(-hx, hy),
	])


# ─────────────────────────────────────────────────────────────
# 모서리 기둥
# ─────────────────────────────────────────────────────────────

func _build_pillars() -> void:
	for c in _pillars.get_children():
		c.queue_free()
	if not corner_pillars_enabled:
		return
	var inset := clampf(pillar_inset, pillar_radius + WALL_THICKNESS + 4.0, minf(room_size.x, room_size.y) * 0.5 - 8.0)
	var corners: Array[Vector2] = [
		Vector2(inset, inset),
		Vector2(room_size.x - inset, inset),
		Vector2(inset, room_size.y - inset),
		Vector2(room_size.x - inset, room_size.y - inset),
	]
	for p in corners:
		_add_pillar(p)


func _add_pillar(center: Vector2) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = center  ## 기둥 발밑(바닥 접점) = Y정렬 기준

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = pillar_radius
	col.shape = shape
	body.add_child(col)

	var h := PILLAR_VISUAL_HEIGHT
	var ry := pillar_radius * FLOOR_SQUASH

	## 발밑 그림자
	var shadow := Polygon2D.new()
	shadow.polygon = _ellipse_points(pillar_radius * 1.1, ry * 1.1, 24)
	shadow.color = Color(0, 0, 0, 0.28)
	body.add_child(shadow)

	## 기둥 몸통 (바닥 접점에서 위로)
	var side := Polygon2D.new()
	side.polygon = PackedVector2Array([
		Vector2(-pillar_radius, 0),
		Vector2(pillar_radius, 0),
		Vector2(pillar_radius, -h),
		Vector2(-pillar_radius, -h),
	])
	side.color = pillar_color
	body.add_child(side)

	## 윗면 타원 (밝게)
	var top := Polygon2D.new()
	top.polygon = _ellipse_points(pillar_radius, ry, 24)
	top.position = Vector2(0, -h)
	top.color = pillar_color.lightened(0.2)
	body.add_child(top)

	_pillars.add_child(body)


func _circle_points(radius: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2(cos(a), sin(a)) * radius)
	return pts


func _ellipse_points(rx: float, ry: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


# ─────────────────────────────────────────────────────────────
# 발판 클리어 판정
# ─────────────────────────────────────────────────────────────

func _collect_and_wire_plates() -> void:
	_plates.clear()
	_find_plates_recursive(self)
	for p in _plates:
		if not p.activated.is_connected(_on_plate_activated):
			p.activated.connect(_on_plate_activated)


func _find_plates_recursive(node: Node) -> void:
	for child in node.get_children():
		if child is PressurePlate:
			_plates.append(child)
		if child.get_child_count() > 0:
			_find_plates_recursive(child)


func _on_plate_activated(_plate: PressurePlate) -> void:
	_activated_count += 1
	if _activated_count >= _plates.size():
		_emit_cleared_once()


func _emit_cleared_once() -> void:
	if _is_cleared:
		return
	_is_cleared = true
	room_cleared.emit(self)


func is_cleared() -> bool:
	return _is_cleared
