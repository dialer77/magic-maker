extends Node3D
class_name WorldController3D
## 3D 직교 카메라(플레이어 사선 시야) + 방 전환(페이드) + 플레이어를 방 XZ 경계 안으로 클램프.
## 직교 size(줌) + 여유 배율. 뷰포트 비로 가로·세로 모두 방이 들어가게 맞춘다.

@export_range(1.0, 1.45, 0.01) var ortho_frame_margin: float = 1.12

@export var fade_in_seconds: float = 0.12
@export var fade_out_seconds: float = 0.12
@export var door_cooldown_seconds: float = 0.2
@export var clamp_margin: float = 8.0

@onready var player: CharacterBody3D = $Player
@onready var room_a: RoomController3D = $RoomA

var _fade: ColorRect
var _transitioning: bool = false
var _current_room: RoomController3D


func _ready() -> void:
	_fade = get_parent().get_node_or_null("TransitionLayer/Fade") as ColorRect
	if _fade == null:
		push_error("World: Main/TransitionLayer/Fade를 찾을 수 없습니다.")
	await get_tree().process_frame
	_current_room = room_a
	var spawn := room_a.get_node("Markers/SpawnDefault") as Node3D
	player.global_position = spawn.global_position
	_apply_room_camera(room_a)


func _physics_process(_delta: float) -> void:
	if _transitioning or _current_room == null:
		return
	_clamp_player_to_room(_current_room)


func transition_to_room(room: RoomController3D, spawn_world_pos: Vector3) -> void:
	if _transitioning or _fade == null:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, fade_in_seconds)
	await tw.finished
	player.global_position = spawn_world_pos
	_current_room = room
	_apply_room_camera(room)
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, fade_out_seconds)
	await tw2.finished
	await get_tree().create_timer(door_cooldown_seconds).timeout
	_transitioning = false


func _apply_room_camera(room: RoomController3D) -> void:
	var cam := player.get_node("CameraPivot/Camera3D") as Camera3D
	var r := room.get_room_bounds_xz()
	var half_z := r.size.y * 0.5
	var half_x := r.size.x * 0.5
	var m := ortho_frame_margin
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	# KEEP_HEIGHT: 세로 기준 size로 잠그고 가로는 비율에 따라 넓어짐(랜드스케이프에서 위·아래 빈칸 완화).
	# 방 X·Z 모두 화면에 들어가도록 size는 둘 중 큰 쪽을 쓴다.
	var size_z := half_z * m
	var size_x := (half_x * m) / aspect
	cam.size = maxf(size_z, size_x)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT


func _clamp_player_to_room(room: RoomController3D) -> void:
	var r := room.get_room_bounds_xz()
	var m := clamp_margin
	var p := player.global_position
	var min_x := r.position.x + m
	var max_x := r.position.x + r.size.x - m
	var min_z := r.position.y + m
	var max_z := r.position.y + r.size.y - m
	p.x = clampf(p.x, min_x, max_x)
	p.z = clampf(p.z, min_z, max_z)
	# 발 기준 y=0 — 캡슐(로컬 중심 y=7.5, 높이 15)이 벽 y=0~wall_height와 겹쳐야 충돌이 난다.
	p.y = 0.0
	player.global_position = p
