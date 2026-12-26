extends CanvasLayer
class_name GameHUD

signal tab_close_clicked()
signal shop_order_clicked(order_id: String)
signal shop_close_clicked()
signal pc_close_clicked()
signal home_clicked()

const PANEL_BG := Color(0.06, 0.08, 0.11, 0.86)
const PANEL_BORDER := Color(0.46, 0.54, 0.66, 0.65)
const MC_TOOLTIP_BG := Color(0.06, 0.03, 0.11, 0.97)
const MC_TOOLTIP_BORDER := Color(0.48, 0.24, 0.86, 0.95)

var player: StudentPlayer = null
var world: CampusVoxelWorld = null

var _root: Control = null
var _float_layer: Control = null

# ===========================================================================
# L1: Minimalist Minecraft Always-On HUD (All 4 Screen Corners 100% Empty!)
# ===========================================================================
# Top-Center: Minimalist Time Pill + Conditional Raid-style Dorm Defense Bar
var _clock_title_lbl: Label = null
var _dorm_raid_box: VBoxContainer = null
var _dorm_raid_lbl: Label = null
var _dorm_raid_bar: ProgressBar = null
var _is_night_cached: bool = false
var _day_cached: int = 1
var _clock_sec_cached: int = -1
var _clock_monsters_cached: int = -1
var _clock_night_text_cached: int = -1
var _clock_day_text_cached: int = -1
var _cached_half_hearts: int = -1
var _cached_coins: int = -1
var _cached_reserve_ammo: int = -999
var _tab_inv_dirty: bool = true

const FLOAT_DMG_POOL_SIZE: int = 24
var _dmg_lbl_pool: Array[Label] = []
var _dmg_lbl_timers := PackedFloat32Array()
var _dmg_lbl_cursor: int = 0
var _dmg_lbl_active: int = 0

# Center: Crosshair, Hitmarker & Borderless Outlined Hover Prompt
var _hitmarker_lbl: Label = null
var _hit_timer: float = 0.0
var _hover_lbl: Label = null
var _toast_lbl: Label = null
var _toast_timer: float = 0.0

# Bottom-Center: Fading Item Name + 10 Pixel Hearts + Buffs/Coins + 9-Slot Pixel Hotbar
var _fading_item_lbl: Label = null
var _fading_item_timer: float = 0.0
var _heart_rects: Array[TextureRect] = []
var _buff_speed_icon: TextureRect = null
var _buff_tough_icon: TextureRect = null
var _buff_haste_icon: TextureRect = null
var _reload_lbl: Label
var _coin_lbl: Label = null

var _hotbar_panels: Array[PanelContainer] = []
var _hotbar_icons: Array[TextureRect] = []
var _hotbar_cnts: Array[Label] = []
var _style_mc_slot_idle: StyleBoxFlat = null
var _style_mc_slot_active: StyleBoxFlat = null
var _style_mc_slot_picked: StyleBoxFlat = null

# ===========================================================================
# L2: Pure Centered MC Backpack [Tab/B] & Market NPC Shop Modal [E]
# ===========================================================================
var _tab_backdrop: ColorRect = null
var _inv_coin_lbl: Label = null
var _bp_slot_panels: Array[PanelContainer] = []
var _bp_slot_icons: Array[TextureRect] = []
var _bp_slot_cnts: Array[Label] = []
var _tab_hb_panels: Array[PanelContainer] = []
var _tab_hb_icons: Array[TextureRect] = []
var _tab_hb_cnts: Array[Label] = []

var _selected_has_slot: bool = false
var _selected_is_bp: bool = false
var _selected_idx: int = -1

var _tooltip_title_lbl: Label = null
var _tooltip_stat_lbl: Label = null
var _tooltip_desc_lbl: Label = null

var _shop_backdrop: ColorRect = null
var _shop_balance_lbl: Label = null
var _shop_status_lbl: Label = null
var _pc_backdrop: ColorRect = null

var _end_backdrop: ColorRect = null
var _end_title_lbl: Label = null
var _end_desc_lbl: Label = null

# ===========================================================================
# L3: Hidden On-Demand Help [H/F1] & MC Debug Overlay [F3]
# ===========================================================================
var _help_panel: PanelContainer = null
var _f3_lbl: Label = null


func setup(p_player: StudentPlayer, p_world: CampusVoxelWorld) -> void:
	player = p_player
	world = p_world

	_build_ui()

	player.stats_changed.connect(_refresh_player_hud)
	player.inventory_changed.connect(_refresh_all_inventories)
	player.active_slot_switched.connect(_on_active_slot_switched)
	player.hover_prompt_changed.connect(_on_hover_prompt_changed)
	player.toast_requested.connect(show_toast)
	player.hit_confirmed.connect(_on_hit_confirmed)
	world.dorm_damaged.connect(_on_dorm_damaged)

	_on_dorm_damaged(world.dorm_hp, world.dorm_max_hp)
	_init_dmg_label_pool()
	_refresh_all_inventories()
	_refresh_player_hud()


func _init_dmg_label_pool() -> void:
	_dmg_lbl_timers.resize(FLOAT_DMG_POOL_SIZE)
	for i in FLOAT_DMG_POOL_SIZE:
		var l := Label.new()
		_style_outlined_label(l, 14, Color(1.0, 0.56, 0.48), 3)
		l.visible = false
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_float_layer.add_child(l)
		_dmg_lbl_pool.append(l)
		_dmg_lbl_timers[i] = 0.0


func _make_style(bg: Color, border: Color, rad: int = 6, margin: int = 10, bw: int = 2, shadow: int = 3) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.set_content_margin_all(margin)
	sb.shadow_color = Color(0, 0, 0, 0.30)
	sb.shadow_size = shadow
	return sb


func _make_bar(col: Color, rad: int = 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = col
	sb.set_corner_radius_all(rad)
	return sb


func _style_outlined_label(lbl: Label, fsize: int, col: Color = Color.WHITE, outline: int = 3) -> void:
	lbl.add_theme_font_size_override("font_size", fsize)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	lbl.add_theme_constant_override("outline_size", outline)


func _make_pixel_tex_rect(tex: Texture2D, sz: Vector2) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.custom_minimum_size = sz
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _build_ui() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_float_layer = Control.new()
	_float_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_float_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_float_layer)

	_style_mc_slot_idle = _make_style(Color(0.14, 0.15, 0.18, 0.92), Color(0.06, 0.07, 0.09, 0.96), 2, 0, 2, 0)
	_style_mc_slot_active = _make_style(Color(0.26, 0.30, 0.37, 0.96), Color(0.96, 0.97, 0.99, 1.0), 3, 0, 3, 2)
	_style_mc_slot_picked = _make_style(Color(0.32, 0.28, 0.14, 0.98), Color(1.0, 0.86, 0.24, 1.0), 3, 0, 3, 2)

	_build_l1_top_center()
	_build_l1_crosshair_and_hover()
	_build_l1_bottom_mc_cluster()
	_build_l3_help_and_f3()
	_build_l2_pure_mc_backpack_modal()
	_build_market_npc_shop_modal()
	_build_dorm_pc_fallback_modal()
	_build_end_modal()


# ---------------------------------------------------------------------------
# L1 Builders: Pure Minecraft Centralized Layout (All 4 Corners Clean!)
# ---------------------------------------------------------------------------
func _build_l1_top_center() -> void:
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 5)
	vb.set_anchors_preset(Control.PRESET_CENTER_TOP)
	vb.offset_left = -180
	vb.offset_right = 180
	vb.offset_top = 10
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(vb)

	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var psb := _make_style(Color(0.06, 0.08, 0.11, 0.64), Color(1.0, 1.0, 1.0, 0.15), 12, 5, 1, 2)
	psb.content_margin_left = 14
	psb.content_margin_right = 14
	pill.add_theme_stylebox_override("panel", psb)
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(pill)

	_clock_title_lbl = Label.new()
	_clock_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_clock_title_lbl, 14, Color(1.0, 0.90, 0.50), 3)
	pill.add_child(_clock_title_lbl)

	# MC Raid-style Dorm Bar: Hidden in daytime when undamaged, appears at night or when damaged!
	_dorm_raid_box = VBoxContainer.new()
	_dorm_raid_box.add_theme_constant_override("separation", 2)
	_dorm_raid_box.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_dorm_raid_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dorm_raid_box.visible = false
	vb.add_child(_dorm_raid_box)

	_dorm_raid_lbl = Label.new()
	_dorm_raid_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_dorm_raid_lbl, 11, Color(0.90, 0.96, 1.0), 3)
	_dorm_raid_box.add_child(_dorm_raid_lbl)

	_dorm_raid_bar = ProgressBar.new()
	_dorm_raid_bar.custom_minimum_size = Vector2(236, 7)
	_dorm_raid_bar.show_percentage = false
	_dorm_raid_bar.add_theme_stylebox_override("background", _make_bar(Color(0.10, 0.12, 0.16, 0.88), 3))
	_dorm_raid_bar.add_theme_stylebox_override("fill", _make_bar(Color(0.26, 0.84, 0.58), 3))
	_dorm_raid_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dorm_raid_box.add_child(_dorm_raid_bar)


func _build_l1_crosshair_and_hover() -> void:
	var ch := Control.new()
	ch.set_anchors_preset(Control.PRESET_CENTER)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(ch)

	for r in [Rect2(-7, -1, 5, 2), Rect2(2, -1, 5, 2), Rect2(-1, -7, 2, 5), Rect2(-1, 2, 2, 5)]:
		var cr := ColorRect.new()
		cr.position = r.position
		cr.size = r.size
		cr.color = Color(1, 1, 1, 0.86)
		cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch.add_child(cr)

	_hitmarker_lbl = Label.new()
	_hitmarker_lbl.text = "×"
	_hitmarker_lbl.add_theme_font_size_override("font_size", 22)
	_hitmarker_lbl.position = Vector2(-7, -16)
	_hitmarker_lbl.visible = false
	ch.add_child(_hitmarker_lbl)

	# Borderless Outlined Single-Line Context Prompt right under crosshair!
	_hover_lbl = Label.new()
	_hover_lbl.set_anchors_preset(Control.PRESET_CENTER)
	_hover_lbl.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hover_lbl.offset_top = 22
	var glass := StyleBoxFlat.new()
	glass.bg_color = Color("102237b0")
	glass.set_border_width_all(1)
	glass.border_color = Color("e0efff55")
	glass.content_margin_left = 12
	glass.content_margin_right = 12
	glass.content_margin_top = 5
	glass.content_margin_bottom = 5
	_hover_lbl.add_theme_stylebox_override("normal", glass)
	_style_outlined_label(_hover_lbl, 15, Color.WHITE, 2)
	_hover_lbl.visible = false
	_hover_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hover_lbl)

	# Action-bar Toast above Bottom Cluster
	_toast_lbl = Label.new()
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_lbl.offset_left = -420
	_toast_lbl.offset_right = 420
	_toast_lbl.offset_top = -140
	_toast_lbl.offset_bottom = -114
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_toast_lbl, 14, Color.WHITE, 4)
	_toast_lbl.visible = false
	_toast_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toast_lbl)


func _build_l1_bottom_mc_cluster() -> void:
	# Total cluster width matches 9-slot MC hotbar: 6 + 9*48 + 8*3 = 462px
	var cluster := VBoxContainer.new()
	cluster.add_theme_constant_override("separation", 4)
	cluster.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	cluster.offset_left = -231
	cluster.offset_right = 231
	cluster.offset_top = -112
	cluster.offset_bottom = -10
	cluster.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(cluster)

	# 1. Auto-fading active item title (fixed 20px height so hearts/hotbar never shift!)
	_fading_item_lbl = Label.new()
	_fading_item_lbl.custom_minimum_size = Vector2(462, 20)
	_fading_item_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(_fading_item_lbl, 14, Color(1.0, 0.98, 0.90), 4)
	_fading_item_lbl.modulate.a = 0.0
	_fading_item_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(_fading_item_lbl)

	# 2. MC Status Row: 10 Pixel Hearts (Left) + Buff Icons + Coins (Right)
	var status_hb := HBoxContainer.new()
	status_hb.custom_minimum_size = Vector2(462, 20)
	status_hb.add_theme_constant_override("separation", 10)
	status_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(status_hb)

	var hearts_hb := HBoxContainer.new()
	hearts_hb.add_theme_constant_override("separation", 2)
	hearts_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_hb.add_child(hearts_hb)

	for _i in range(10):
		var htr := _make_pixel_tex_rect(McIcons.get_icon("heart_full"), Vector2(18, 18))
		hearts_hb.add_child(htr)
		_heart_rects.append(htr)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_hb.add_child(spacer)

	# Active Canteen Meal Buff Micro-Icons (hidden when inactive)
	_buff_speed_icon = _make_pixel_tex_rect(McIcons.get_icon("buff_speed"), Vector2(17, 17))
	_buff_speed_icon.visible = false
	status_hb.add_child(_buff_speed_icon)

	_buff_tough_icon = _make_pixel_tex_rect(McIcons.get_icon("buff_tough"), Vector2(17, 17))
	_buff_tough_icon.visible = false
	status_hb.add_child(_buff_tough_icon)

	_buff_haste_icon = _make_pixel_tex_rect(McIcons.get_icon("buff_haste"), Vector2(17, 17))
	_buff_haste_icon.visible = false
	status_hb.add_child(_buff_haste_icon)

	# Campus Card Coin micro-counter
	var coin_hb := HBoxContainer.new()
	coin_hb.add_theme_constant_override("separation", 4)
	coin_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_hb.add_child(coin_hb)
	coin_hb.add_child(_make_pixel_tex_rect(McIcons.get_icon("hud_coin"), Vector2(16, 16)))
	_coin_lbl = Label.new()
	_style_outlined_label(_coin_lbl, 13, Color(1.0, 0.88, 0.36), 3)
	coin_hb.add_child(_coin_lbl)

	# 3. Authentic 9-Slot Minecraft Pixel-Icon Hotbar
	var bar_frame := PanelContainer.new()
	bar_frame.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.09, 0.11, 0.88), Color(0.26, 0.29, 0.34, 0.90), 4, 3, 2, 3))
	bar_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cluster.add_child(bar_frame)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 3)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar_frame.add_child(hb)

	for i in range(9):
		var slot_dict := _create_mc_item_slot(48, i + 1, false, false, i)
		var sp: PanelContainer = slot_dict["panel"]
		hb.add_child(sp)
		_hotbar_panels.append(sp)
		_hotbar_icons.append(slot_dict["icon"])
		_hotbar_cnts.append(slot_dict["count"])
	_reload_lbl = Label.new()
	_reload_lbl.position = Vector2(2, 7)
	_reload_lbl.size = Vector2(44, 34)
	_reload_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_reload_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_outlined_label(_reload_lbl, 12, Color("ffda68"), 4)
	_reload_lbl.hide()
	_hotbar_icons[0].get_parent().add_child(_reload_lbl)



func _create_mc_item_slot(box_sz: int, key_num: int, interactive: bool, is_bp: bool, slot_idx: int) -> Dictionary:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(box_sz, box_sz)
	p.add_theme_stylebox_override("panel", _style_mc_slot_idle)
	p.mouse_filter = Control.MOUSE_FILTER_STOP if interactive else Control.MOUSE_FILTER_IGNORE

	var inner := Control.new()
	inner.custom_minimum_size = Vector2(box_sz, box_sz)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(inner)

	var icon_sz := box_sz - 12
	var pad := int((box_sz - icon_sz) / 2)
	var tr := _make_pixel_tex_rect(null, Vector2(icon_sz, icon_sz))
	tr.position = Vector2(pad, pad)
	tr.size = Vector2(icon_sz, icon_sz)
	inner.add_child(tr)

	if key_num > 0:
		var kl := Label.new()
		kl.text = str(key_num)
		kl.position = Vector2(4, 1)
		kl.add_theme_font_size_override("font_size", 10)
		kl.add_theme_color_override("font_color", Color(0.86, 0.90, 0.96, 0.38))
		kl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(kl)

	var cl := Label.new()
	cl.position = Vector2(2, box_sz - 19)
	cl.size = Vector2(box_sz - 5, 17)
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_outlined_label(cl, 12, Color.WHITE, 3)
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(cl)

	if interactive:
		p.mouse_entered.connect(func(): _on_inv_slot_hovered(is_bp, slot_idx))
		p.gui_input.connect(func(ev: InputEvent): _on_inv_slot_gui_input(ev, is_bp, slot_idx))

	return {"panel": p, "icon": tr, "count": cl}


# ---------------------------------------------------------------------------
# L2 Builder #1: Pure Centered MC Backpack Modal [Tab / B] (Phone Removed!)
# ---------------------------------------------------------------------------
func _build_l2_pure_mc_backpack_modal() -> void:
	_tab_backdrop = ColorRect.new()
	_tab_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tab_backdrop.color = Color(0.02, 0.03, 0.06, 0.72)
	_tab_backdrop.visible = false
	_root.add_child(_tab_backdrop)

	var inv_card := PanelContainer.new()
	inv_card.set_anchors_preset(Control.PRESET_CENTER)
	inv_card.offset_left = -246
	inv_card.offset_right = 246
	inv_card.offset_top = -248
	inv_card.offset_bottom = 248
	inv_card.add_theme_stylebox_override("panel", _make_style(Color(0.11, 0.12, 0.15, 0.97), Color(0.46, 0.50, 0.58, 0.88), 8, 18, 2, 5))
	_tab_backdrop.add_child(inv_card)

	var ivb := VBoxContainer.new()
	ivb.add_theme_constant_override("separation", 9)
	inv_card.add_child(ivb)

	var inv_hdr := HBoxContainer.new()
	ivb.add_child(inv_hdr)
	var inv_t := Label.new()
	inv_t.text = "随身背包"
	inv_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_outlined_label(inv_t, 19, Color(0.96, 0.97, 1.0), 3)
	inv_hdr.add_child(inv_t)

	_inv_coin_lbl = Label.new()
	_style_outlined_label(_inv_coin_lbl, 15, Color(1.0, 0.88, 0.36), 2)
	inv_hdr.add_child(_inv_coin_lbl)

	var inv_hint := Label.new()
	inv_hint.text = "左键点击两格交换 · 右键或 Shift+左键快捷移入/移出快捷栏"
	_style_outlined_label(inv_hint, 12, Color(0.72, 0.80, 0.90), 2)
	ivb.add_child(inv_hint)

	# 3x6 Backpack Grid (18 slots)
	var bp_center := CenterContainer.new()
	ivb.add_child(bp_center)
	var bp_grid := GridContainer.new()
	bp_grid.columns = 6
	bp_grid.add_theme_constant_override("h_separation", 6)
	bp_grid.add_theme_constant_override("v_separation", 6)
	bp_center.add_child(bp_grid)

	for bi in range(StudentPlayer.BACKPACK_SIZE):
		var sd := _create_mc_item_slot(54, 0, true, true, bi)
		bp_grid.add_child(sd["panel"])
		_bp_slot_panels.append(sd["panel"])
		_bp_slot_icons.append(sd["icon"])
		_bp_slot_cnts.append(sd["count"])

	var sep_lbl := Label.new()
	sep_lbl.text = "底部快捷栏 (1 ~ 9)"
	_style_outlined_label(sep_lbl, 12, Color(0.76, 0.82, 0.90), 2)
	ivb.add_child(sep_lbl)

	# 1x9 Hotbar Mirror Row
	var hb_row := HBoxContainer.new()
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_row.add_theme_constant_override("separation", 4)
	ivb.add_child(hb_row)

	for hi in range(9):
		var hsd := _create_mc_item_slot(46, hi + 1, true, false, hi)
		hb_row.add_child(hsd["panel"])
		_tab_hb_panels.append(hsd["panel"])
		_tab_hb_icons.append(hsd["icon"])
		_tab_hb_cnts.append(hsd["count"])

	# Classic Minecraft Violet-Bordered Hover Tooltip Box
	var tt_box := PanelContainer.new()
	tt_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tt_box.add_theme_stylebox_override("panel", _make_style(MC_TOOLTIP_BG, MC_TOOLTIP_BORDER, 5, 10, 2, 3))
	ivb.add_child(tt_box)

	var ttvb := VBoxContainer.new()
	ttvb.add_theme_constant_override("separation", 3)
	tt_box.add_child(ttvb)

	_tooltip_title_lbl = Label.new()
	_style_outlined_label(_tooltip_title_lbl, 15, Color(0.62, 0.92, 1.0), 2)
	ttvb.add_child(_tooltip_title_lbl)

	_tooltip_stat_lbl = Label.new()
	_style_outlined_label(_tooltip_stat_lbl, 12, Color(1.0, 0.86, 0.42), 2)
	ttvb.add_child(_tooltip_stat_lbl)

	_tooltip_desc_lbl = Label.new()
	_tooltip_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_outlined_label(_tooltip_desc_lbl, 12, Color(0.84, 0.86, 0.92), 2)
	ttvb.add_child(_tooltip_desc_lbl)

	var close_btn := Button.new()
	close_btn.text = "关闭背包 [Tab / Esc]"
	close_btn.custom_minimum_size = Vector2(0, 34)
	close_btn.add_theme_font_size_override("font_size", 13)
	close_btn.pressed.connect(func(): tab_close_clicked.emit())
	ivb.add_child(close_btn)


# ---------------------------------------------------------------------------
# L2 Builder #2: Market Shopkeeper NPC Direct-Buy Shop Modal [E]
# ---------------------------------------------------------------------------
func _build_market_npc_shop_modal() -> void:
	_shop_backdrop = ColorRect.new()
	_shop_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop_backdrop.color = Color(0.02, 0.04, 0.08, 0.74)
	_shop_backdrop.visible = false
	_root.add_child(_shop_backdrop)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(Color("0d302efe"), Color("42ba94"), 8, 18, 2, 5))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -396
	panel.offset_right = 396
	panel.offset_top = -252
	panel.offset_bottom = 252
	_shop_backdrop.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var header := HBoxContainer.new()
	vb.add_child(header)
	var t := Label.new()
	t.text = "启真超市 · 校园卡结算"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_outlined_label(t, 20, Color("adffcf"), 3)
	header.add_child(t)

	_shop_balance_lbl = Label.new()
	_style_outlined_label(_shop_balance_lbl, 16, Color(1.0, 0.88, 0.38), 2)
	header.add_child(_shop_balance_lbl)

	_shop_status_lbl = Label.new()
	_shop_status_lbl.text = "欢迎光临启真超市！选购的建材、陷阱与弹药将直接放入你的快捷栏或随身背包"
	_style_outlined_label(_shop_status_lbl, 13, Color(0.80, 0.90, 0.98), 2)
	vb.add_child(_shop_status_lbl)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(grid)

	for item in GameConfig.MARKET_SHOP_ITEMS:
		var oid: String = String(item["id"])
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.custom_minimum_size = Vector2(244, 112)
		card.add_theme_stylebox_override("panel", _make_style(Color(0.13, 0.15, 0.20, 0.96), Color(0.32, 0.38, 0.48, 0.85), 6, 10, 1, 2))
		grid.add_child(card)

		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 8)
		cvb.add_child(top_row)

		var icon_frame := PanelContainer.new()
		icon_frame.custom_minimum_size = Vector2(40, 40)
		icon_frame.add_theme_stylebox_override("panel", _style_mc_slot_idle)
		top_row.add_child(icon_frame)
		var ic_center := CenterContainer.new()
		icon_frame.add_child(ic_center)
		ic_center.add_child(_make_pixel_tex_rect(McIcons.get_icon(String(item["icon"])), Vector2(30, 30)))

		var title_vb := VBoxContainer.new()
		title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_vb.add_theme_constant_override("separation", 2)
		top_row.add_child(title_vb)

		var it_lbl := Label.new()
		it_lbl.text = String(item["title"])
		_style_outlined_label(it_lbl, 14, Color(0.96, 0.98, 1.0), 2)
		title_vb.add_child(it_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(item["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_outlined_label(desc_lbl, 11, Color(0.74, 0.80, 0.88), 1)
		title_vb.add_child(desc_lbl)

		var buy_btn := Button.new()
		buy_btn.text = "刷卡购买   ¥%d" % int(item["cost"])
		buy_btn.custom_minimum_size = Vector2(0, 30)
		buy_btn.add_theme_font_size_override("font_size", 13)
		buy_btn.pressed.connect(func(): shop_order_clicked.emit(oid))
		cvb.add_child(buy_btn)

	var close_b := Button.new()
	close_b.text = "离开收银台 [Esc]"
	close_b.custom_minimum_size = Vector2(0, 36)
	close_b.add_theme_font_size_override("font_size", 14)
	close_b.pressed.connect(func(): shop_close_clicked.emit())
	vb.add_child(close_b)


# ---------------------------------------------------------------------------
# L3 Builders: Hidden On-Demand Keybind Help [H] & MC Debug Info [F3]
# ---------------------------------------------------------------------------
func _build_l3_help_and_f3() -> void:
	_f3_lbl = Label.new()
	_f3_lbl.position = Vector2(12, 10)
	_style_outlined_label(_f3_lbl, 13, Color(0.92, 0.96, 1.0), 3)
	_f3_lbl.visible = false
	_f3_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_f3_lbl)

	_help_panel = PanelContainer.new()
	_help_panel.add_theme_stylebox_override("panel", _make_style(Color(0.06, 0.08, 0.12, 0.88), PANEL_BORDER, 6, 10, 1, 3))
	_help_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_help_panel.offset_left = -310
	_help_panel.offset_right = -14
	_help_panel.offset_top = 14
	_help_panel.visible = false
	_help_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_help_panel)

	var hl := Label.new()
	hl.text = "【操作按键速查 · 按 H 隐藏】\n• WASD / Shift / Space：移动、冲刺、跳跃\n• 1~9 / 滚轮：切换底部快捷栏\n• 左键：射击 / 摆放 1×1 方块 / 享用食堂餐品\n• Q / 中键 / 右键：持枪开镜切换 / 无损拆方块\n• E：超市购物 / 大食堂打饭 / 宿舍睡觉 / 宿舍电脑看热点\n• Tab (或 B)：打开随身背包整理物品\n• V：切换第三/第一人称  |  R：换弹  |  M：背景音乐开关\n• T：跳过白天入夜  |  Esc / P：暂停并保存\n• F3：坐标与帧率调试"
	_style_outlined_label(hl, 12, Color(0.90, 0.94, 0.98), 2)
	_help_panel.add_child(hl)


func _build_dorm_pc_fallback_modal() -> void:
	_pc_backdrop = ColorRect.new()
	_pc_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pc_backdrop.color = Color(0.02, 0.04, 0.08, 0.76)
	_pc_backdrop.visible = false
	_root.add_child(_pc_backdrop)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(Color("0a1a2cfa"), Color("3b78b0"), 8, 20, 2, 5))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -280
	panel.offset_right = 280
	panel.offset_top = -130
	panel.offset_bottom = 130
	_pc_backdrop.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	var t := Label.new()
	t.text = "紫金港宿舍校园网终端 · 今日热点"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_outlined_label(t, 19, Color("ffca55"), 2)
	vb.add_child(t)

	var d := Label.new()
	d.text = "网页版支持实时浏览【今日要闻 / B站热门 / 知乎热榜 / 微博热搜 / 科技资讯】。\n请在浏览器网页版打开宿舍电脑体验实时热榜！"
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_outlined_label(d, 13, Color(0.84, 0.91, 0.98), 1)
	vb.add_child(d)

	var cb := Button.new()
	cb.text = "关闭电脑 [Esc / E]"
	cb.custom_minimum_size = Vector2(190, 36)
	cb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cb.pressed.connect(func(): pc_close_clicked.emit())
	vb.add_child(cb)


func _build_end_modal() -> void:
	_end_backdrop = ColorRect.new()
	_end_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_end_backdrop.color = Color(0.02, 0.03, 0.06, 0.84)
	_end_backdrop.visible = false
	_root.add_child(_end_backdrop)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_style(Color(0.08, 0.10, 0.15, 0.97), PANEL_BORDER, 10, 24, 2))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -270
	panel.offset_right = 270
	panel.offset_top = -150
	panel.offset_bottom = 150
	_end_backdrop.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 16)
	panel.add_child(vb)

	_end_title_lbl = Label.new()
	_end_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_title_lbl.add_theme_font_size_override("font_size", 26)
	vb.add_child(_end_title_lbl)

	_end_desc_lbl = Label.new()
	_end_desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end_desc_lbl.add_theme_font_size_override("font_size", 15)
	vb.add_child(_end_desc_lbl)

	var btn := Button.new()
	btn.text = "返回首页"
	btn.custom_minimum_size = Vector2(210, 44)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(func(): home_clicked.emit())
	vb.add_child(btn)


# ---------------------------------------------------------------------------
# Live Frame Updates & State Sync
# ---------------------------------------------------------------------------
func _process(delta: float) -> void:
	if _hit_timer > 0.0:
		_hit_timer -= delta
		if _hit_timer <= 0.0:
			_hitmarker_lbl.visible = false

	if _toast_timer > 0.0:
		_toast_timer -= delta
		_toast_lbl.modulate.a = clampf(_toast_timer / 0.4, 0.0, 1.0)
		if _toast_timer <= 0.0:
			_toast_lbl.visible = false

	if player != null and player._reload_timer > 0.0:
		var slot := _hotbar_icons[player.active_slot].get_parent()
		if _reload_lbl.get_parent() != slot:
			_reload_lbl.reparent(slot, false)
		_reload_lbl.text = "换弹中\n%.1fs" % (ceilf(player._reload_timer * 10.0) / 10.0)
		_reload_lbl.show()
	else:
		_reload_lbl.hide()

	if _fading_item_timer > 0.0:
		_fading_item_timer -= delta
		_fading_item_lbl.modulate.a = clampf(_fading_item_timer / 0.45, 0.0, 1.0)

	if _dmg_lbl_active > 0:
		for i in FLOAT_DMG_POOL_SIZE:
			var rem := _dmg_lbl_timers[i]
			if rem <= 0.0:
				continue
			rem -= delta
			var lbl := _dmg_lbl_pool[i]
			if rem <= 0.0:
				_dmg_lbl_timers[i] = 0.0
				lbl.visible = false
				_dmg_lbl_active = maxi(0, _dmg_lbl_active - 1)
			else:
				_dmg_lbl_timers[i] = rem
				lbl.position.y -= (32.0 / 0.42) * delta
				lbl.modulate.a = clampf(rem / 0.42, 0.0, 1.0)

	if player != null:
		_buff_speed_icon.visible = (player.buff_speed_timer > 0.0)
		_buff_tough_icon.visible = (player.buff_tough_timer > 0.0)
		_buff_haste_icon.visible = (player.buff_haste_timer > 0.0)

		if _f3_lbl.visible and world != null:
			var gp := player.global_position
			var pmode := "First-Person" if player.first_person_mode else "Third-Person"
			var ph_name := "Night Horde" if _is_night_cached else "Daytime Prep"
			_f3_lbl.text = "ZJU Campus Night Defense\nFPS: %d  |  Camera: %s [V]\nXYZ: %.2f / %.2f / %.2f\nDay %d (%s)  |  Player Blocks: %d  |  Kills: %d" % [
				Engine.get_frames_per_second(), pmode, gp.x, gp.y, gp.z,
				_day_cached, ph_name, world.player_blocks.size(), player.kills
			]


func update_clock(day_num: int, is_night: bool, time_left: float, _total_dur: float, active_monsters: int) -> void:
	_day_cached = day_num
	_is_night_cached = is_night
	var total_sec := int(time_left)
	var night_i := 1 if is_night else 0
	var mon_key := active_monsters if is_night else 0

	if total_sec != _clock_sec_cached or mon_key != _clock_monsters_cached or night_i != _clock_night_text_cached or day_num != _clock_day_text_cached:
		_clock_sec_cached = total_sec
		_clock_monsters_cached = mon_key
		_clock_day_text_cached = day_num
		var mins := total_sec / 60
		var secs := total_sec % 60
		if not is_night:
			_clock_title_lbl.text = "☀ 第 %d 天   %02d:%02d  ·  [T] 入夜" % [day_num, mins, secs]
		else:
			_clock_title_lbl.text = "🌙 第 %d 夜   %02d:%02d  ·  来袭 %d" % [day_num, mins, secs, active_monsters]
		if night_i != _clock_night_text_cached:
			_clock_night_text_cached = night_i
			_clock_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42) if is_night else Color(1.0, 0.90, 0.50))

	_update_dorm_raid_bar_visibility()


func _update_dorm_raid_bar_visibility() -> void:
	if world == null:
		return
	var damaged := (world.dorm_hp < world.dorm_max_hp - 0.5)
	_dorm_raid_box.visible = _is_night_cached or damaged


func _on_dorm_damaged(cur: float, max_v: float) -> void:
	_dorm_raid_bar.max_value = max_v
	_dorm_raid_bar.value = cur
	_dorm_raid_lbl.text = "基地生命  %d / %d" % [int(ceil(cur)), int(max_v)]
	_update_dorm_raid_bar_visibility()


func _on_active_slot_switched(item_name: String) -> void:
	if item_name == "":
		_fading_item_lbl.text = ""
		_fading_item_lbl.modulate.a = 0.0
		_fading_item_timer = 0.0
		return
	_fading_item_lbl.text = item_name
	_fading_item_lbl.modulate.a = 1.0
	_fading_item_timer = 1.6
	_refresh_ammo_indicator()


func _on_hover_prompt_changed(txt: String) -> void:
	_hover_lbl.visible = (txt != "")
	_hover_lbl.text = txt
	_hover_lbl.size = _hover_lbl.get_combined_minimum_size()
	_hover_lbl.offset_left = -_hover_lbl.size.x * 0.5
	_hover_lbl.offset_right = -_hover_lbl.offset_left


func _refresh_player_hud() -> void:
	if player == null:
		return

	# 1. Update 10 Classic Minecraft Pixel Hearts (20 half-heart steps)
	var ratio := clampf(player.hp / maxf(1.0, player.max_hp), 0.0, 1.0)
	var half_units := clampi(int(round(ratio * 20.0)), 0, 20)
	if player.hp > 0.0 and half_units == 0:
		half_units = 1
	if half_units != _cached_half_hearts:
		_cached_half_hearts = half_units
		for i in range(10):
			if half_units >= (i + 1) * 2:
				_heart_rects[i].texture = McIcons.get_icon("heart_full")
			elif half_units == i * 2 + 1:
				_heart_rects[i].texture = McIcons.get_icon("heart_half")
			else:
				_heart_rects[i].texture = McIcons.get_icon("heart_empty")

	# 2. Update coins and in-slot ammo (dirty-checked to avoid redundant CJK reshaping during full-auto fire)
	if player.coins != _cached_coins or player.reserve_ammo != _cached_reserve_ammo:
		_cached_coins = player.coins
		_cached_reserve_ammo = player.reserve_ammo
		_coin_lbl.text = "¥%d" % player.coins
		_inv_coin_lbl.text = "一卡通 ¥%d" % player.coins
		_shop_balance_lbl.text = "校园卡余额: ¥%d  |  备弹: %d" % [player.coins, player.reserve_ammo]
	_refresh_ammo_indicator()


func _refresh_ammo_indicator() -> void:
	if player == null:
		return
	for i in _hotbar_cnts.size():
		var iid := String(player.hotbar[i].get("id", ""))
		var cfg: Dictionary = GameConfig.ITEMS.get(iid, {})
		if cfg.get("wtype", "") != "gun":
			continue
		var reserve := "∞" if int(cfg["ammo_use"]) == 0 else str(player.reserve_ammo)
		var label := _hotbar_cnts[i]
		label.text = "%d/%s" % [int(player.gun_clips.get(iid, 0)), reserve]
		label.visible = i != player.active_slot or player._reload_timer <= 0.0


func _refresh_all_inventories() -> void:
	if player == null:
		return

	for i in range(9):
		var entry: Dictionary = player.hotbar[i]
		_populate_slot_visual(_hotbar_panels[i], _hotbar_icons[i], _hotbar_cnts[i], entry, i == player.active_slot, false)

	if not _tab_backdrop.visible:
		_tab_inv_dirty = true
	else:
		_refresh_tab_modal_slots()

	_refresh_ammo_indicator()


func _refresh_tab_modal_slots() -> void:
	_tab_inv_dirty = false
	for i in range(9):
		var entry: Dictionary = player.hotbar[i]
		var is_picked_hb := (_selected_has_slot and not _selected_is_bp and _selected_idx == i)
		_populate_slot_visual(_tab_hb_panels[i], _tab_hb_icons[i], _tab_hb_cnts[i], entry, i == player.active_slot, is_picked_hb)
	for j in range(StudentPlayer.BACKPACK_SIZE):
		var bentry: Dictionary = player.backpack[j]
		var is_picked_bp := (_selected_has_slot and _selected_is_bp and _selected_idx == j)
		_populate_slot_visual(_bp_slot_panels[j], _bp_slot_icons[j], _bp_slot_cnts[j], bentry, false, is_picked_bp)


func _populate_slot_visual(panel: PanelContainer, icon_tr: TextureRect, cnt_lbl: Label, entry: Dictionary, is_active: bool, is_picked: bool) -> void:
	if is_picked:
		panel.add_theme_stylebox_override("panel", _style_mc_slot_picked)
	elif is_active:
		panel.add_theme_stylebox_override("panel", _style_mc_slot_active)
	else:
		panel.add_theme_stylebox_override("panel", _style_mc_slot_idle)

	cnt_lbl.show()
	var iid := String(entry.get("id", ""))
	var cnt := int(entry.get("count", 0))
	if iid == "" or not GameConfig.ITEMS.has(iid):
		icon_tr.texture = null
		cnt_lbl.text = ""
	else:
		icon_tr.texture = McIcons.get_icon(iid)
		cnt_lbl.text = str(cnt) if cnt > 1 else ""


# ---------------------------------------------------------------------------
# [Tab] Inventory Interaction: Click-to-Swap, Right/Shift Quick-Move & MC Tooltip
# ---------------------------------------------------------------------------
func _on_inv_slot_gui_input(event: InputEvent, is_bp: bool, idx: int) -> void:
	if player == null or not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed:
		return

	if mb.button_index == MOUSE_BUTTON_RIGHT or (mb.button_index == MOUSE_BUTTON_LEFT and mb.shift_pressed):
		_selected_has_slot = false
		player.quick_transfer_slot(is_bp, idx)
		_on_inv_slot_hovered(is_bp, idx)
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if not _selected_has_slot:
			var cur := player.get_slot_entry(is_bp, idx)
			if String(cur.get("id", "")) == "":
				return
			_selected_has_slot = true
			_selected_is_bp = is_bp
			_selected_idx = idx
			_refresh_all_inventories()
		else:
			var prev_bp := _selected_is_bp
			var prev_idx := _selected_idx
			_selected_has_slot = false
			player.swap_slots(prev_bp, prev_idx, is_bp, idx)
			_on_inv_slot_hovered(is_bp, idx)


func _on_inv_slot_hovered(is_bp: bool, idx: int) -> void:
	if player == null:
		return
	var entry := player.get_slot_entry(is_bp, idx)
	var iid := String(entry.get("id", ""))
	var cnt := int(entry.get("count", 0))
	_set_mc_tooltip_for_item(iid, cnt)


func _set_mc_tooltip_for_item(iid: String, cnt: int = 1) -> void:
	if iid == "" or not GameConfig.ITEMS.has(iid):
		_tooltip_title_lbl.text = "空槽位"
		_tooltip_title_lbl.add_theme_color_override("font_color", Color(0.65, 0.70, 0.78))
		_tooltip_stat_lbl.text = "可将启真超市购买的方块、枪械或食堂餐品整理至此"
		_tooltip_desc_lbl.text = "提示：左键点击两个槽位即可交换或合并同类物品；右键或 Shift+左键可一键在背包与快捷栏间转移。"
		return

	var cfg: Dictionary = GameConfig.ITEMS[iid]
	var kind := String(cfg["kind"])
	var title_txt := String(cfg["name"]) + (("  ×%d" % cnt) if cnt > 1 else "")
	_tooltip_title_lbl.text = title_txt

	if kind == "weapon":
		_tooltip_title_lbl.add_theme_color_override("font_color", Color(0.48, 0.90, 1.0))
		if String(cfg.get("wtype", "")) == "gun":
			var clip := int(player.gun_clips.get(iid, 0)) if player != null else int(cfg["clip"])
			var max_c := int(cfg["clip"])
			var res_txt := "无限备弹" if int(cfg["ammo_use"]) == 0 else ("备弹 %d" % (player.reserve_ammo if player != null else 0))
			var pellets := int(cfg["pellets"])
			var dmg_str := ("%d×%d" % [int(player.weapon_damage(iid)), pellets]) if pellets > 1 else str(int(player.weapon_damage(iid)))
			_tooltip_stat_lbl.text = "现代枪械  ·  单发伤害 %s  ·  弹匣 %d/%d (%s)" % [dmg_str, clip, max_c, res_txt]
		else:
			_tooltip_stat_lbl.text = "近战防身武器  ·  伤害 %d  ·  右键瞄准自家方块可无损拆除" % int(player.weapon_damage(iid))
	elif kind == "block":
		_tooltip_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.44))
		_tooltip_stat_lbl.text = "1×1×1 现代工事方块  ·  方块耐久 %d HP" % int(cfg["hp"])
	elif kind == "food":
		_tooltip_title_lbl.add_theme_color_override("font_color", Color(0.52, 0.98, 0.68))
		_tooltip_stat_lbl.text = "大食堂餐品  ·  食用恢复 +%d HP  ·  增益 %.0f 秒" % [int(cfg["heal"]), float(cfg["buff_sec"])]

	_tooltip_desc_lbl.text = String(cfg["desc"])


# ---------------------------------------------------------------------------
# Modal & Overlay Toggles
# ---------------------------------------------------------------------------
func is_tab_open() -> bool:
	return _tab_backdrop.visible


func is_shop_open() -> bool:
	return _shop_backdrop.visible


func is_pc_open() -> bool:
	return _pc_backdrop.visible


func set_pc_open(open: bool) -> void:
	if open:
		_tab_backdrop.visible = false
		_shop_backdrop.visible = false
		_selected_has_slot = false
	_pc_backdrop.visible = open


func set_tab_open(open: bool) -> void:
	_tab_backdrop.visible = open
	_selected_has_slot = false
	if open and player != null:
		_refresh_tab_modal_slots()
		_refresh_player_hud()
		var active_entry := player.get_slot_entry(false, player.active_slot)
		_set_mc_tooltip_for_item(String(active_entry.get("id", "")), int(active_entry.get("count", 0)))


func toggle_help_overlay() -> void:
	_help_panel.visible = not _help_panel.visible


func toggle_f3_debug() -> void:
	_f3_lbl.visible = not _f3_lbl.visible


func _on_hit_confirmed(world_pos: Vector3, dmg: float, is_headshot: bool) -> void:
	_hitmarker_lbl.visible = true
	_hitmarker_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.22) if is_headshot else Color.WHITE)
	_hit_timer = 0.12

	if player == null or player.camera == null or player.camera.is_position_behind(world_pos) or _dmg_lbl_pool.is_empty():
		return
	var sp := player.camera.unproject_position(world_pos)
	var idx := _dmg_lbl_cursor
	_dmg_lbl_cursor = (_dmg_lbl_cursor + 1) % FLOAT_DMG_POOL_SIZE
	if _dmg_lbl_timers[idx] <= 0.0:
		_dmg_lbl_active += 1
	var l := _dmg_lbl_pool[idx]
	l.text = ("爆头 -%d" % int(dmg)) if is_headshot else ("-%d" % int(dmg))
	l.add_theme_font_size_override("font_size", 18 if is_headshot else 14)
	l.add_theme_color_override("font_color", Color(1.0, 0.86, 0.24) if is_headshot else Color(1.0, 0.56, 0.48))
	l.position = sp + Vector2(randf_range(-14, 14), -14)
	l.modulate.a = 1.0
	l.visible = true
	_dmg_lbl_timers[idx] = 0.42


func show_toast(msg: String, col: Color = Color.WHITE) -> void:
	_toast_lbl.text = msg
	_toast_lbl.add_theme_color_override("font_color", col)
	_toast_lbl.modulate.a = 1.0
	_toast_lbl.visible = true
	_toast_timer = 2.4


func hide_transient_banners() -> void:
	_toast_lbl.visible = false
	_toast_timer = 0.0


func set_shop_open(open: bool, status_msg: String = "", status_col: Color = Color(0.80, 0.90, 0.98)) -> void:
	if open:
		_tab_backdrop.visible = false
		_selected_has_slot = false
	_shop_backdrop.visible = open
	if open and player != null:
		_shop_balance_lbl.text = "校园卡余额: ¥%d  |  备弹: %d" % [player.coins, player.reserve_ammo]
		if status_msg != "":
			_shop_status_lbl.text = status_msg
			_shop_status_lbl.add_theme_color_override("font_color", status_col)
		else:
			_shop_status_lbl.text = "欢迎光临启真超市！选购的建材、陷阱与弹药将直接放入你的快捷栏或随身背包"
			_shop_status_lbl.add_theme_color_override("font_color", Color(0.80, 0.90, 0.98))


func show_end_screen(victory: bool, day_num: int, kills_cnt: int, reason: String) -> void:
	_tab_backdrop.visible = false
	_shop_backdrop.visible = false
	_pc_backdrop.visible = false
	_end_backdrop.visible = true
	_end_title_lbl.text = "【校园防线大捷！】" if victory else "【防线失守】"
	_end_title_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.28) if victory else Color(1.0, 0.36, 0.34))
	_end_desc_lbl.text = "%s\n\n坚守至第 %d 天   |   累计击退感染体：%d" % [reason, day_num, kills_cnt]


func hide_end_screen() -> void:
	_end_backdrop.visible = false
