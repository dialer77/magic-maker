extends CanvasLayer
## HUD — HP/MP 표시, 퀵슬롯(Q/E/R) 표시.
## Player 노드를 참조하거나 signal로 스탯 갱신.

@onready var hp_label: Label = $Margin/VBox/StatsRow/HP
@onready var mp_label: Label = $Margin/VBox/StatsRow/MP

var _player: CharacterBody2D


func _ready() -> void:
	# Main 씬에서 Player 참조는 런타임에 연결하거나, 그룹 "player" 사용
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]
		_update_stats()


func _process(_delta: float) -> void:
	if _player and is_instance_valid(_player):
		_update_stats()


func _update_stats() -> void:
	if not _player:
		return
	if _player.get("hp") != null and _player.get("max_hp") != null:
		hp_label.text = "HP: %d/%d" % [_player.hp, _player.max_hp]
	if _player.get("mp") != null and _player.get("max_mp") != null:
		mp_label.text = "MP: %d/%d" % [_player.mp, _player.max_mp]
