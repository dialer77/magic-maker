extends Node2D
## 메인 씬 — 월드/플레이어/UI 배치.
## 전투 시작·방 클리어 시 GameState.is_in_combat 토글 (추후 연결).

func _ready() -> void:
	# 시작 시 덱 편성 가능 (전투 아님)
	GameState.set_combat(false)
