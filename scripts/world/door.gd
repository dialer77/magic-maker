extends Area2D
## 문(2D) — 플레이어 진입 시 다른 방으로 이동.
## 잠금 상태일 땐 트리거 무시(+빨강 표시). 던전 생성기가 방 클리어 후 unlock 호출.

@export var target_room: NodePath
@export var target_spawn: NodePath
@export var is_locked: bool = false
## true면 target_* 무시하고 던전 진입(또는 던전→허브 복귀)을 World에 위임.
@export var triggers_dungeon_enter: bool = false
@export var triggers_dungeon_exit: bool = false

## 동적 생성된 도어용 — NodePath 대신 직접 참조와 좌표를 주입.
var _direct_target_room: RoomController2D
var _direct_target_pos: Vector2 = Vector2.ZERO
var _has_direct_target: bool = false

var _visual: Polygon2D

const COLOR_OPEN := Color(0.4, 0.85, 0.95, 0.5)
const COLOR_LOCKED := Color(0.85, 0.35, 0.3, 0.5)
const DOOR_SIZE := Vector2(32, 80)


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	_build_visual()
	_refresh_visual()


func _build_visual() -> void:
	_visual = Polygon2D.new()
	var hx := DOOR_SIZE.x * 0.5
	var hy := DOOR_SIZE.y * 0.5
	_visual.polygon = PackedVector2Array([
		Vector2(-hx, -hy), Vector2(hx, -hy), Vector2(hx, hy), Vector2(-hx, hy)
	])
	_visual.z_index = -2
	add_child(_visual)


func _refresh_visual() -> void:
	if _visual:
		_visual.color = COLOR_LOCKED if is_locked else COLOR_OPEN


func set_locked(value: bool) -> void:
	is_locked = value
	_refresh_visual()


func set_direct_target(room: RoomController2D, spawn_world_pos: Vector2) -> void:
	_direct_target_room = room
	_direct_target_pos = spawn_world_pos
	_has_direct_target = true


func _on_body_entered(body: Node2D) -> void:
	if is_locked:
		return
	if not body.is_in_group("player"):
		return

	var world := _resolve_world()
	if world == null:
		push_warning("Door: WorldController2D를 부모 체인에서 찾지 못함.")
		return

	if triggers_dungeon_enter:
		world.enter_dungeon()
		return
	if triggers_dungeon_exit:
		world.exit_dungeon()
		return

	if _has_direct_target:
		if _direct_target_room == null or not is_instance_valid(_direct_target_room):
			push_warning("Door: 직접 타겟 방이 무효함.")
			return
		world.transition_to_room(_direct_target_room, _direct_target_pos)
		return

	var room := get_node_or_null(target_room) as RoomController2D
	var spawn := get_node_or_null(target_spawn) as Node2D
	if room == null or spawn == null:
		push_warning("Door: target_room 또는 target_spawn 경로가 잘못되었습니다.")
		return
	world.transition_to_room(room, spawn.global_position)


func _resolve_world() -> WorldController2D:
	var n: Node = get_parent()
	while n != null:
		if n is WorldController2D:
			return n
		n = n.get_parent()
	return null
