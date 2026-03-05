extends Node
## 전역 게임 상태 (Autoload)
## 덱 편성 가능 여부는 전투 중이 아닐 때만 true.
## @see docs/game_concept_v6.md §9 덱 편성 타이밍

signal combat_state_changed(is_in_combat: bool)

var is_in_combat: bool = false:
	set(value):
		if is_in_combat == value:
			return
		is_in_combat = value
		combat_state_changed.emit(is_in_combat)


func set_combat(value: bool) -> void:
	is_in_combat = value


func can_edit_deck() -> bool:
	return not is_in_combat
