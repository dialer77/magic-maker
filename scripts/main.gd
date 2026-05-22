extends Node2D
## 메인 2D — 월드/플레이어/UI. 전투 상태는 GameState로 (추후).

func _ready() -> void:
	GameState.set_combat(false)
