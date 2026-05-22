extends StaticBody2D
class_name NPC
## 허브의 NPC(2D) — 정적 캐릭터. 플레이어가 가까이 오면 머리 위에 대사가 자동으로 뜨고, 멀어지면 사라진다.
## v1: 단일 라인 대사. 추후 다이얼로그 트리로 분리.

@export var npc_name: String = "이름 없음"
@export_multiline var dialogue: String = "..."
@export var body_color: Color = Color(0.85, 0.75, 0.55)
@export_range(20.0, 200.0, 1.0) var proximity_radius: float = 60.0
@export_range(6.0, 24.0, 0.5) var body_radius: float = 11.0

const FLOOR_SQUASH := 0.55

var _name_label: Label
var _dialogue_label: Label
var _proximity: Area2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_build_visual()
	_build_proximity()
	_set_dialogue_visible(false)


func _build_visual() -> void:
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = body_radius
	col.shape = shape
	add_child(col)

	## 발밑 그림자 (바닥 평면 — 타원)
	var shadow := Polygon2D.new()
	shadow.polygon = _ellipse_points(body_radius * 1.3, body_radius * 1.3 * FLOOR_SQUASH, 26)
	shadow.color = Color(0, 0, 0, 0.30)
	shadow.z_index = -6
	shadow.z_as_relative = false
	add_child(shadow)

	## 몸통 — icon.svg 스프라이트 플레이스홀더 (발밑 origin 기준으로 세움). 추후 캐릭터 스프라이트 교체
	var spr := Sprite2D.new()
	spr.texture = preload("res://icon.svg")
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	spr.scale = Vector2(0.26, 0.26)
	spr.offset = Vector2(0, -64)
	spr.modulate = body_color
	add_child(spr)

	_name_label = _make_label(npc_name, 14, Color(1, 1, 1), -52.0)
	add_child(_name_label)

	_dialogue_label = _make_label(dialogue, 12, Color(0.9, 0.95, 1.0), -76.0)
	add_child(_dialogue_label)


func _ellipse_points(rx: float, ry: float, seg: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(seg):
		var a := TAU * float(i) / float(seg)
		pts.append(Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _make_label(txt: String, font_size: int, col: Color, y_offset: float) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.size = Vector2(220, 36)
	lbl.position = Vector2(-110.0, y_offset)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	lbl.add_theme_constant_override("outline_size", 6)
	lbl.z_index = 50
	return lbl


func _build_proximity() -> void:
	_proximity = Area2D.new()
	_proximity.collision_layer = 0
	_proximity.collision_mask = 2  ## player
	_proximity.monitoring = true
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = proximity_radius
	col.shape = shape
	_proximity.add_child(col)
	add_child(_proximity)
	_proximity.body_entered.connect(_on_proximity_entered)
	_proximity.body_exited.connect(_on_proximity_exited)


func _on_proximity_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_set_dialogue_visible(true)


func _on_proximity_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_set_dialogue_visible(false)


func _set_dialogue_visible(v: bool) -> void:
	if _dialogue_label:
		_dialogue_label.visible = v
