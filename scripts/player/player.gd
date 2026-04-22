extends CharacterBody3D
## 사선 직교 카메라 + XZ 평면 이동, 스탯·퀵슬롯은 기존 컨셉 유지.
## 좌표: 이동·충돌은 XZ, 위쪽은 +Y. 바닥 타일과 맞출 때는 RoomController3D.floor_cell_size(기본 32)를 기준으로 맞춘다.

@export_range(8.0, 45.0, 0.5) var camera_pitch_deg: float = 20.0
@export_range(8.0, 160.0, 0.5) var camera_arm_length: float = 64.0
## 카메라 쪽으로 비주얼만 당겨 남쪽 벽 등에 몸이 가리는 현상 완화(충돌은 그대로).
@export_range(0.0, 20.0, 0.25) var visual_pull_toward_camera: float = 8.0
## 캡슐 높이의 절반(발 y=0 기준). player.tscn CollisionShape3D의 로컬 y와 맞출 것.
@export_range(4.0, 12.0, 0.5) var body_half_height: float = 7.5

@export var max_hp: int = 100
@export var max_mp: int = 100
@export var magic_power: int = 10
@export var move_speed: float = 140.0

@export var mp_regen_per_second: float = 5.0

var hp: int = 100
var mp: int = 100

signal quick_slot_activated(slot_index: int)

@onready var _visual_pivot: Node3D = $VisualPivot
@onready var _cam: Camera3D = $CameraPivot/Camera3D


func _ready() -> void:
	add_to_group("player")
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	up_direction = Vector3.UP
	hp = max_hp
	mp = max_mp
	_setup_oblique_camera()


func _setup_oblique_camera() -> void:
	var pivot := $CameraPivot as Node3D
	var cam := pivot.get_node("Camera3D") as Camera3D
	pivot.transform = Transform3D.IDENTITY
	var pitch := deg_to_rad(camera_pitch_deg)
	var arm := camera_arm_length
	var eye := Vector3(0.0, arm * cos(pitch), arm * sin(pitch))
	cam.transform = Transform3D(Basis.IDENTITY, eye).looking_at(Vector3.ZERO, Vector3.UP)


func _physics_process(delta: float) -> void:
	var v2 := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity.x = v2.x * move_speed
	velocity.z = v2.y * move_speed
	velocity.y = 0.0
	move_and_slide()

	mp = clampi(int(mp + mp_regen_per_second * delta), 0, max_mp)


func _process(_delta: float) -> void:
	_update_visual_pull_vs_camera()
	if Input.is_action_just_pressed("quick_slot_1"):
		_try_activate_quick_slot(0)
	if Input.is_action_just_pressed("quick_slot_2"):
		_try_activate_quick_slot(1)
	if Input.is_action_just_pressed("quick_slot_3"):
		_try_activate_quick_slot(2)


func _try_activate_quick_slot(slot_index: int) -> void:
	quick_slot_activated.emit(slot_index)


func _update_visual_pull_vs_camera() -> void:
	if visual_pull_toward_camera <= 0.0:
		_visual_pivot.position = Vector3.ZERO
		return
	var chest_g := global_position + Vector3(0.0, body_half_height, 0.0)
	var to_cam := _cam.global_position - chest_g
	if to_cam.length_squared() < 0.0001:
		return
	var pull_ws := to_cam.normalized() * visual_pull_toward_camera
	_visual_pivot.position = global_transform.basis.inverse() * pull_ws
