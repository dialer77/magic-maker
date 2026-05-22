extends Node2D
class_name WorldController2D
## 2D 탑뷰 월드 — 허브(상시) + 던전(진입 시 동적 생성, 클리어 시 해체).
## 카메라는 플레이어 자식 Camera2D를 쓰고, 방 경계로 limit을 잡아 벽 밖이 안 보이게 한다.

@export var fade_in_seconds: float = 0.12
@export var fade_out_seconds: float = 0.12
@export var door_cooldown_seconds: float = 0.2
@export var clamp_margin: float = 12.0

@export var dungeon_room_count: int = 2
@export var dungeon_templates_dir: String = "res://scenes/world/templates"

const DOOR_GAP_CENTER_Y: float = 180.0
const DOOR_LEFT_X: float = 24.0
const DOOR_RIGHT_OFFSET: float = 24.0
## 던전을 허브에서 멀리 떨어진 좌표에 생성해 공간적 겹침을 방지(카메라는 플레이어를 따라가므로 무관).
const DUNGEON_ORIGIN: Vector2 = Vector2(4000, 0)

@onready var player: CharacterBody2D = $Player
@onready var hub: RoomController2D = $Hub
@onready var dungeon_root: Node2D = $DungeonRoot

var _fade: ColorRect
var _transitioning: bool = false
var _current_room: RoomController2D

var _is_in_dungeon: bool = false
var _dungeon_rooms: Array[RoomController2D] = []
var _dungeon_doors: Array[Area2D] = []
var _template_paths: Array[String] = []

var _door_scene: PackedScene = preload("res://scenes/world/door.tscn")


func _ready() -> void:
	_fade = get_parent().get_node_or_null("TransitionLayer/Fade") as ColorRect
	if _fade == null:
		push_error("World: Main/TransitionLayer/Fade를 찾을 수 없습니다.")
	_scan_templates()
	await get_tree().process_frame
	_current_room = hub
	var spawn := hub.get_node("Markers/SpawnDefault") as Node2D
	player.global_position = spawn.global_position
	_apply_room_camera(hub)
	_reset_camera_smoothing()


func _physics_process(_delta: float) -> void:
	if _transitioning or _current_room == null:
		return
	_clamp_player_to_room(_current_room)


# ─────────────────────────────────────────────────────────────
# 방 전환
# ─────────────────────────────────────────────────────────────

func transition_to_room(room: RoomController2D, spawn_world_pos: Vector2) -> void:
	if _transitioning or _fade == null:
		return
	_transitioning = true
	var tw := create_tween()
	tw.tween_property(_fade, "modulate:a", 1.0, fade_in_seconds)
	await tw.finished
	player.global_position = spawn_world_pos
	_current_room = room
	_apply_room_camera(room)
	_reset_camera_smoothing()
	var tw2 := create_tween()
	tw2.tween_property(_fade, "modulate:a", 0.0, fade_out_seconds)
	await tw2.finished
	await get_tree().create_timer(door_cooldown_seconds).timeout
	_transitioning = false


func _get_camera() -> Camera2D:
	return player.get_node_or_null("Camera2D") as Camera2D


func _apply_room_camera(room: RoomController2D) -> void:
	var cam := _get_camera()
	if cam == null:
		return
	var b := room.get_room_bounds()
	cam.limit_left = int(b.position.x)
	cam.limit_top = int(b.position.y)
	cam.limit_right = int(b.position.x + b.size.x)
	cam.limit_bottom = int(b.position.y + b.size.y)


func _reset_camera_smoothing() -> void:
	var cam := _get_camera()
	if cam:
		cam.reset_smoothing()


func _clamp_player_to_room(room: RoomController2D) -> void:
	var r := room.get_room_bounds()
	var m := clamp_margin
	var p := player.global_position
	p.x = clampf(p.x, r.position.x + m, r.position.x + r.size.x - m)
	p.y = clampf(p.y, r.position.y + m, r.position.y + r.size.y - m)
	player.global_position = p


# ─────────────────────────────────────────────────────────────
# 허브 ↔ 던전
# ─────────────────────────────────────────────────────────────

func enter_dungeon() -> void:
	if _is_in_dungeon or _transitioning:
		return
	if _template_paths.is_empty():
		push_error("World: 던전 템플릿이 없습니다. (%s)" % dungeon_templates_dir)
		return
	await _build_dungeon()
	if _dungeon_rooms.is_empty():
		return
	_is_in_dungeon = true
	hub.visible = false
	hub.process_mode = Node.PROCESS_MODE_DISABLED
	var first_room: RoomController2D = _dungeon_rooms[0]
	var entry_spawn := first_room.get_node("Markers/SpawnFromWest") as Node2D
	transition_to_room(first_room, entry_spawn.global_position)


func exit_dungeon() -> void:
	if not _is_in_dungeon or _transitioning:
		return
	_is_in_dungeon = false
	hub.process_mode = Node.PROCESS_MODE_INHERIT
	hub.visible = true
	var spawn := hub.get_node("Markers/SpawnDefault") as Node2D
	await transition_to_room(hub, spawn.global_position)
	_clear_dungeon()


# ─────────────────────────────────────────────────────────────
# 던전 생성기
# ─────────────────────────────────────────────────────────────

func _scan_templates() -> void:
	_template_paths.clear()
	var dir := DirAccess.open(dungeon_templates_dir)
	if dir == null:
		push_warning("World: 템플릿 디렉터리를 열 수 없음 — %s" % dungeon_templates_dir)
		return
	dir.list_dir_begin()
	var name_str := dir.get_next()
	while name_str != "":
		if not dir.current_is_dir() and name_str.ends_with(".tscn"):
			_template_paths.append(dungeon_templates_dir + "/" + name_str)
		name_str = dir.get_next()
	dir.list_dir_end()


func _build_dungeon() -> void:
	var pool := _template_paths.duplicate()
	pool.shuffle()
	var count: int = min(dungeon_room_count, pool.size())
	if count == 0:
		return

	var cursor_x: float = DUNGEON_ORIGIN.x
	for i in range(count):
		var ps := load(pool[i]) as PackedScene
		var room := ps.instantiate() as RoomController2D
		if room == null:
			push_warning("World: 템플릿 로드 실패 — %s" % pool[i])
			continue
		room.position = Vector2(cursor_x, DUNGEON_ORIGIN.y)
		dungeon_root.add_child(room)
		_dungeon_rooms.append(room)
		await get_tree().process_frame
		cursor_x += room.room_size.x
		room.room_cleared.connect(_on_room_cleared.bind(i))

	_build_dungeon_doors()


func _build_dungeon_doors() -> void:
	var count: int = _dungeon_rooms.size()
	for i in range(count):
		var room: RoomController2D = _dungeon_rooms[i]
		var room_x: float = room.position.x
		var room_y: float = room.position.y
		var w: float = room.room_size.x

		## 왼쪽 도어
		var left := _door_scene.instantiate() as Area2D
		dungeon_root.add_child(left)
		left.global_position = Vector2(room_x + DOOR_LEFT_X, room_y + DOOR_GAP_CENTER_Y)
		_dungeon_doors.append(left)
		if i == 0:
			left.triggers_dungeon_exit = true  ## 입구 = 허브 복귀
		else:
			var prev_room: RoomController2D = _dungeon_rooms[i - 1]
			var prev_spawn := prev_room.get_node("Markers/SpawnFromEast") as Node2D
			left.set_direct_target(prev_room, prev_spawn.global_position)

		## 오른쪽 도어
		var right := _door_scene.instantiate() as Area2D
		dungeon_root.add_child(right)
		right.global_position = Vector2(room_x + w - DOOR_RIGHT_OFFSET, room_y + DOOR_GAP_CENTER_Y)
		_dungeon_doors.append(right)
		if i == count - 1:
			right.triggers_dungeon_exit = true  ## 마지막 방 출구 = 허브 복귀(클리어 후)
			right.set_locked(true)
		else:
			var next_room: RoomController2D = _dungeon_rooms[i + 1]
			var next_spawn := next_room.get_node("Markers/SpawnFromWest") as Node2D
			right.set_direct_target(next_room, next_spawn.global_position)
			right.set_locked(true)


func _on_room_cleared(_room: RoomController2D, room_index: int) -> void:
	## _dungeon_doors는 [left0, right0, left1, right1, ...] 순서. 해당 방의 오른쪽 도어 unlock.
	var right_index: int = room_index * 2 + 1
	if right_index < _dungeon_doors.size():
		var door: Area2D = _dungeon_doors[right_index]
		if door.has_method("set_locked"):
			door.set_locked(false)


func _clear_dungeon() -> void:
	for r in _dungeon_rooms:
		if is_instance_valid(r):
			r.queue_free()
	for d in _dungeon_doors:
		if is_instance_valid(d):
			d.queue_free()
	_dungeon_rooms.clear()
	_dungeon_doors.clear()
