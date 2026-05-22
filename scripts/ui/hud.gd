extends CanvasLayer
## HUD — 컨셉 아트 레이아웃을 코드로 구성.
##  · 좌상단: 초상화 + Lv + HP/MP/EXP 바
##  · 우상단: 미니맵 패널 (placeholder)
##  · 하단 중앙: 스킬 슬롯 5개 (1~5, 5속성 색상 힌트)
## 값은 Player.stats_changed 시그널로 갱신.

const ELEMENT_COLORS := [
	Color(0.90, 0.40, 0.22),  ## 1 화염
	Color(0.32, 0.60, 0.95),  ## 2 빙결
	Color(0.95, 0.85, 0.32),  ## 3 번개
	Color(0.62, 0.36, 0.82),  ## 4 독
	Color(0.42, 0.80, 0.50),  ## 5 바람
]
const ELEMENT_NAMES := ["화염", "빙결", "번개", "독", "바람"]

var _player: Node = null

var _hp_bar: ProgressBar
var _mp_bar: ProgressBar
var _exp_bar: ProgressBar
var _hp_label: Label
var _mp_label: Label
var _level_label: Label
var _slots: Array[Panel] = []


func _ready() -> void:
	_build_stat_panel()
	_build_minimap_panel()
	_build_skill_bar()
	_acquire_player()


func _acquire_player() -> void:
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		_player = players[0]
		if _player.has_signal("stats_changed") and not _player.stats_changed.is_connected(_update_stats):
			_player.stats_changed.connect(_update_stats)
		_update_stats()


func _process(_delta: float) -> void:
	## 플레이어가 늦게 들어오는 경우 대비
	if _player == null or not is_instance_valid(_player):
		_acquire_player()


# ─────────────────────────────────────────────────────────────
# 좌상단 스탯
# ─────────────────────────────────────────────────────────────

func _build_stat_panel() -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _panel_box())
	panel.anchor_left = 0.0
	panel.anchor_top = 0.0
	panel.offset_left = 12
	panel.offset_top = 12
	panel.offset_right = 12 + 248
	panel.offset_bottom = 12 + 92
	add_child(panel)

	## 초상화
	var portrait := Panel.new()
	portrait.add_theme_stylebox_override("panel", _solid_box(Color(0.18, 0.16, 0.24)))
	portrait.offset_left = 10
	portrait.offset_top = 10
	portrait.offset_right = 62
	portrait.offset_bottom = 62
	panel.add_child(portrait)

	var portrait_icon := TextureRect.new()
	portrait_icon.texture = preload("res://icon.svg")
	portrait_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	portrait_icon.modulate = Color(0.7, 0.65, 0.95)
	portrait.add_child(portrait_icon)

	_level_label = _make_label("Lv.1", 12, Color(1, 0.9, 0.5))
	_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_label.offset_left = 10
	_level_label.offset_top = 64
	_level_label.offset_right = 62
	_level_label.offset_bottom = 84
	panel.add_child(_level_label)

	## HP / MP / EXP 바
	_hp_bar = _make_bar(Color(0.85, 0.25, 0.22))
	_hp_bar.offset_left = 74
	_hp_bar.offset_top = 12
	_hp_bar.offset_right = 238
	_hp_bar.offset_bottom = 30
	panel.add_child(_hp_bar)
	_hp_label = _bar_overlay_label(_hp_bar)

	_mp_bar = _make_bar(Color(0.25, 0.5, 0.9))
	_mp_bar.offset_left = 74
	_mp_bar.offset_top = 36
	_mp_bar.offset_right = 238
	_mp_bar.offset_bottom = 54
	panel.add_child(_mp_bar)
	_mp_label = _bar_overlay_label(_mp_bar)

	_exp_bar = _make_bar(Color(0.9, 0.78, 0.3))
	_exp_bar.offset_left = 74
	_exp_bar.offset_top = 60
	_exp_bar.offset_right = 238
	_exp_bar.offset_bottom = 72
	panel.add_child(_exp_bar)

	var exp_tag := _make_label("EXP", 9, Color(0.9, 0.85, 0.6))
	exp_tag.offset_left = 74
	exp_tag.offset_top = 73
	exp_tag.offset_right = 120
	exp_tag.offset_bottom = 86
	panel.add_child(exp_tag)


func _build_minimap_panel() -> void:
	var panel := Panel.new()
	panel.add_theme_stylebox_override("panel", _panel_box())
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -212
	panel.offset_right = -12
	panel.offset_top = 12
	panel.offset_bottom = 174
	add_child(panel)

	var map_area := Panel.new()
	map_area.add_theme_stylebox_override("panel", _solid_box(Color(0.12, 0.16, 0.12)))
	map_area.offset_left = 10
	map_area.offset_top = 10
	map_area.offset_right = 190
	map_area.offset_bottom = 132
	panel.add_child(map_area)

	var map_label := _make_label("울창한 숲", 13, Color(0.85, 0.9, 0.8))
	map_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_label.offset_left = 10
	map_label.offset_top = 136
	map_label.offset_right = 190
	map_label.offset_bottom = 156
	panel.add_child(map_label)


func _build_skill_bar() -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 8)
	bar.anchor_left = 0.5
	bar.anchor_right = 0.5
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = -136
	bar.offset_right = 136
	bar.offset_top = -64
	bar.offset_bottom = -12
	add_child(bar)

	for i in range(5):
		var slot := Panel.new()
		slot.custom_minimum_size = Vector2(48, 48)
		slot.add_theme_stylebox_override("panel", _slot_box(ELEMENT_COLORS[i]))
		bar.add_child(slot)
		_slots.append(slot)

		var num := _make_label(str(i + 1), 14, Color(1, 1, 1))
		num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num.set_anchors_preset(Control.PRESET_FULL_RECT)
		slot.add_child(num)


# ─────────────────────────────────────────────────────────────
# 값 갱신
# ─────────────────────────────────────────────────────────────

func _update_stats() -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var hp: int = _player.hp
	var max_hp: int = _player.max_hp
	var mp: int = _player.mp
	var max_mp: int = _player.max_mp

	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_label.text = "HP  %d/%d" % [hp, max_hp]

	_mp_bar.max_value = max_mp
	_mp_bar.value = mp
	_mp_label.text = "MP  %d/%d" % [mp, max_mp]

	var lvl: int = _player.get("level") if _player.get("level") != null else 1
	var exp_cur: int = _player.get("exp_current") if _player.get("exp_current") != null else 0
	var exp_next: int = _player.get("exp_to_next") if _player.get("exp_to_next") != null else 100
	_level_label.text = "Lv.%d" % lvl
	_exp_bar.max_value = maxi(exp_next, 1)
	_exp_bar.value = exp_cur


# ─────────────────────────────────────────────────────────────
# 스타일 헬퍼
# ─────────────────────────────────────────────────────────────

func _panel_box() -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.07, 0.10, 0.82)
	sb.border_color = Color(0.45, 0.40, 0.55, 0.9)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


func _solid_box(c: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(4)
	return sb


func _slot_box(tint: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.10, 0.10, 0.14, 0.92)
	sb.border_color = tint
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(5)
	return sb


func _make_bar(fill: Color) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("background", bg)
	var fb := StyleBoxFlat.new()
	fb.bg_color = fill
	fb.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fb)
	return bar


func _bar_overlay_label(bar: ProgressBar) -> Label:
	var lbl := _make_label("", 11, Color(1, 1, 1))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(lbl)
	return lbl


func _make_label(txt: String, font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	lbl.add_theme_constant_override("outline_size", 4)
	return lbl
