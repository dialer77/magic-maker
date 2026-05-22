extends Area2D
class_name PressurePlate
## 발판(2D) — 플레이어가 위에 올라가면 활성화(1회성). room.gd가 시그널을 모아 클리어 판정.

signal activated(plate: PressurePlate)

@export var color_inactive: Color = Color(0.5, 0.5, 0.56)
@export var color_active: Color = Color(0.35, 0.85, 0.45)
@export var plate_radius: float = 18.0

const FLOOR_SQUASH := 0.55

var is_active: bool = false

var _disk: Polygon2D
var _ring: Line2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  ## player
	monitoring = true
	body_entered.connect(_on_body_entered)
	_build_visual()


func _build_visual() -> void:
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = plate_radius
	col.shape = shape
	add_child(col)

	## 바닥에 깔린 발판 — 세로로 눌린 타원, 항상 바닥 레이어(절대 z)
	var pts := _ellipse_points(plate_radius, plate_radius * FLOOR_SQUASH, 32)

	_disk = Polygon2D.new()
	_disk.polygon = pts
	_disk.color = color_inactive
	_disk.z_index = -4
	_disk.z_as_relative = false
	add_child(_disk)

	_ring = Line2D.new()
	_ring.width = 2.0
	_ring.closed = true
	_ring.default_color = color_inactive.lightened(0.25)
	_ring.z_index = -4
	_ring.z_as_relative = false
	for p in pts:
		_ring.add_point(p)
	add_child(_ring)


func _ellipse_points(rx: float, ry: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _on_body_entered(body: Node2D) -> void:
	if is_active:
		return
	if not body.is_in_group("player"):
		return
	_activate()


func _activate() -> void:
	is_active = true
	if _disk:
		_disk.color = color_active
	if _ring:
		_ring.default_color = color_active.lightened(0.3)
	activated.emit(self)


func reset() -> void:
	is_active = false
	if _disk:
		_disk.color = color_inactive
	if _ring:
		_ring.default_color = color_inactive.lightened(0.25)
