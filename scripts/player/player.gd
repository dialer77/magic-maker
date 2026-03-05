extends CharacterBody2D
## 탑뷰 플레이어 — 이동, 스탯(HP/MP/마력/이동속도), 퀵슬롯(Q/E/R) 발동 준비.
## 컨셉: game_concept_v6.md (마법진 로그라이트)

# --- 스탯 (프로토타입 기준값) ---
@export var max_hp: int = 100
@export var max_mp: int = 100
@export var magic_power: int = 10
@export var move_speed_pixels: float = 200.0  # 컨셉 "이동속도 5"는 게임 단위; 픽셀/초는 여기서 조정

# 마나 회복 (컨셉: 5/초)
@export var mp_regen_per_second: float = 5.0

var hp: int = 100
var mp: int = 100

# 퀵슬롯 발동 요청 (실제 마법진 로직은 추후 연결)
signal quick_slot_activated(slot_index: int)

var _placeholder_size := Vector2(16, 16)


func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	mp = max_mp


func _physics_process(delta: float) -> void:
	# 이동
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed_pixels
	move_and_slide()

	# 마나 회복 (항상, 컨셉: 전투 중 회복 속도 감소는 추후 검토)
	mp = clampi(int(mp + mp_regen_per_second * delta), 0, max_mp)


func _process(_delta: float) -> void:
	# 퀵슬롯 1/2/3 (Q / E / R)
	if Input.is_action_just_pressed("quick_slot_1"):
		_try_activate_quick_slot(0)
	if Input.is_action_just_pressed("quick_slot_2"):
		_try_activate_quick_slot(1)
	if Input.is_action_just_pressed("quick_slot_3"):
		_try_activate_quick_slot(2)


func _try_activate_quick_slot(slot_index: int) -> void:
	# TODO: 소형(0)=마나0, 중형(1)=마나20, 대형(2)=마나40+ 및 시전시간 체크
	quick_slot_activated.emit(slot_index)


func _draw() -> void:
	var half := _placeholder_size / 2
	draw_rect(Rect2(-half, _placeholder_size), Color(0.2, 0.5, 0.9))
	draw_rect(Rect2(-half + Vector2(1, 1), _placeholder_size - Vector2(2, 2)), Color(0.3, 0.6, 1.0))
