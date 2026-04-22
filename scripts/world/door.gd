extends Area3D
## 문 — 플레이어(3D) 진입 시 다른 방으로 이동.

@export var target_room: NodePath
@export var target_spawn: NodePath


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	collision_mask = 2
	monitoring = true


func _on_body_entered(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var room := get_node_or_null(target_room) as RoomController3D
	var spawn := get_node_or_null(target_spawn) as Node3D
	if room == null or spawn == null:
		push_warning("Door: target_room 또는 target_spawn 경로가 잘못되었습니다.")
		return
	var world := get_parent().get_parent() as WorldController3D
	if world == null:
		return
	world.transition_to_room(room, spawn.global_position)
