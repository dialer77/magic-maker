extends CharacterBody2D
## 2D 탑뷰 플레이어. XY 이동, 퀵슬롯 1~5 입력, 발 밑 마법진 글로우(placeholder).
## 스탯은 컨셉 v6 §10 기준(HP/MP/마력/이동속도). 마나는 정수 누적으로 회복.

@export var max_hp: int = 100
@export var max_mp: int = 100
@export var magic_power: int = 10
@export var move_speed: float = 140.0
@export var mp_regen_per_second: float = 5.0

## 컨셉 아트 HUD 표시용 (프로토타입 기본값)
@export var level: int = 1
@export var exp_current: int = 0
@export var exp_to_next: int = 100

var hp: int = 100
var mp: int = 100
var _mp_accum: float = 0.0

const QUICK_SLOT_COUNT := 5
## 바닥 평면을 비스듬히 보는 느낌을 위해 바닥 원형 요소를 세로로 누른다.
const FLOOR_SQUASH := 0.55

signal quick_slot_activated(slot_index: int)
signal stats_changed


func _ready() -> void:
	add_to_group("player")
	hp = max_hp
	mp = max_mp
	_build_magic_circle()
	stats_changed.emit()


func _physics_process(delta: float) -> void:
	var dir := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = dir * move_speed
	move_and_slide()

	if mp < max_mp:
		_mp_accum += mp_regen_per_second * delta
		var gain := int(_mp_accum)
		if gain > 0:
			mp = clampi(mp + gain, 0, max_mp)
			_mp_accum -= float(gain)
			stats_changed.emit()
	else:
		_mp_accum = 0.0


func _unhandled_input(event: InputEvent) -> void:
	for i in range(QUICK_SLOT_COUNT):
		if event.is_action_pressed("quick_slot_%d" % (i + 1)):
			_try_activate_quick_slot(i)
			return


func _try_activate_quick_slot(slot_index: int) -> void:
	## 실제 마법진 발동은 Phase D 이후. 지금은 시그널만.
	quick_slot_activated.emit(slot_index)


func take_damage(amount: int) -> void:
	if amount <= 0:
		return
	hp = clampi(hp - amount, 0, max_hp)
	stats_changed.emit()
	if hp <= 0:
		_on_death()


func _on_death() -> void:
	## 후속: 던전 해체 + 허브 복귀 연결. 지금은 즉시 HP 복구만.
	hp = max_hp
	stats_changed.emit()


# ─────────────────────────────────────────────────────────────
# 발 밑 마법진 글로우 (placeholder — 추후 스프라이트/셰이더로 교체)
# ─────────────────────────────────────────────────────────────

func _build_magic_circle() -> void:
	## 발밑 그림자 (바닥 평면 — 타원)
	var shadow := Polygon2D.new()
	shadow.polygon = _ellipse_points(15.0, 15.0 * FLOOR_SQUASH, 28)
	shadow.color = Color(0, 0, 0, 0.32)
	shadow.z_index = -6
	shadow.z_as_relative = false
	add_child(shadow)

	## 바닥에 깔린 마법진 (세로로 눌린 타원 링)
	var holder := Node2D.new()
	holder.name = "MagicCircle"
	holder.z_index = -5  ## 항상 바닥 레이어에 깔림(절대 z)
	holder.z_as_relative = false
	holder.modulate = Color(0.55, 0.8, 1.0, 0.85)
	add_child(holder)
	holder.add_child(_make_ellipse_ring(20.0, 2.0, Color(0.6, 0.85, 1.0)))
	holder.add_child(_make_ellipse_ring(13.0, 1.5, Color(0.75, 0.9, 1.0)))


func _make_ellipse_ring(radius: float, width: float, col: Color) -> Line2D:
	var line := Line2D.new()
	line.width = width
	line.default_color = col
	line.closed = true
	var seg := 40
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		line.add_point(Vector2(cos(a) * radius, sin(a) * radius * FLOOR_SQUASH))
	return line


func _ellipse_points(rx: float, ry: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts
