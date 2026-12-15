extends CanvasLayer
## Dialógové okno, otázky (text / výber / číselná os), HUD, zápisník a záverečná obrazovka.
## Celé UI sa skladá v kóde.

const INK := Color("2b1d2e")
const PAPER := Color("f8f8f0")
const ACCENT := Color("3d6fc4")
const GREY := Color("7a6a7e")
const ZAD := preload("res://scripts/zadanie.gd")   # spôsob zadania otázky (výber, zoraďovanie, os, zámok, kroky)
const FLAG_NAMES := {
	"pistalka": "Dedkova píšťalka", "kolac": "koláč pre Gabriela", "bicykel": "bicykel",
	"napoveda": "nápoveda navyše", "kniha_stop": "Kniha stôp", "ciapka": "čiapka so psíkom", "rybar": "rybárske tipy",
}

var root: Control
var panel: PanelContainer
var label: Label
var choices: VBoxContainer
var axis: NumberLine
var input: LineEdit
var hint: Label
var hud: Label
var goal: Label
var prompt: Label
var toast: Label
var fade: ColorRect
var notebook: PanelContainer
var nb_grid: GridContainer
var nb_rows: VBoxContainer
var nb_tabs: HBoxContainer
var nb_chips: HBoxContainer
var nb_footer: Label
var nb_title: Label
var nb_page := 0
var end_panel: PanelContainer
var end_label: Label

var mode := ""            # "", "msg", "question", "notebook", "end"
var queue: Array = []
var on_done: Callable

var quest: Dictionary = {}
var quest_key := ""
var speaker := ""
var step := 0
var on_success: Callable
var choice_sel := 0
var steps: Array = []          # náhodne vybrané otázky aktuálnej úlohy
var owl_icon: TextureRect      # portrét Sovičky v dialógu
var owl_talking := false
var hint_shown := false
var cur_q: Dictionary = {}     # práve zobrazená otázka (úloha aj minihra)
var coords: Label              # poloha počas súradnicovej honby
var hud_tex: Texture2D         # ikonky HUD (labka, hviezdička, vlajka)
var hud_icons: Array = []      # labky indícií v hornom paneli
var stars_lbl: Label
var coords_panel: PanelContainer
var prompt_panel: PanelContainer
var q_head: HBoxContainer      # hlavička otázky: meno postavy + bodky postupu
var q_name: Label
var q_dots: HBoxContainer
var q_card: PanelContainer     # karta so samotnou otázkou
var q_label: Label
var hud_top: Control           # horný panel (počas súboja sa skryje)

# súboj s Hlavolamom (ako v Pokémonoch): dobrá odpoveď = zásah, zlá = Hlavolam zaútočí
const AR_ENEMY := Vector2(208, 10)
const AR_PLAYER := Vector2(58, 30)
const HP_W := 64.0
var arena: Control
var ar_enemy: TextureRect
var ar_enemy_at: AtlasTexture
var ar_player: TextureRect
var ar_hp_fill: ColorRect
var ar_name: Label
var ar_hearts: HBoxContainer
var ar_bob: Tween
var enemy_tint := Color.WHITE
var hearts := 3
var battle_fresh := false
var enemy_pos := AR_ENEMY      # poloha súpera (postava je užšia ako Hlavolam)
var enemy_frames: Array = []   # súper = postava, s ktorou sa rozprávaš (2 snímky); prázdne = Hlavolam
var quest_hearts: Dictionary = {}   # srdiečka pre každú úlohu (aby sa nedali obnoviť odchodom)
var fresh_msg := ""
var ar_syms: Array = []        # +, −, ·, : krúžia okolo Kalkuláka
var sym_t := 0.0
var subs: Array = []           # čiastkové zadania aktuálnej otázky (ZAD.priprav)
var sub_i := 0
var sub_src: Dictionary = {}
var por_pool: Array = []       # zoraďovanie: kartičky, ktoré ešte nie sú položené
var por_done: Array = []       # zoraďovanie: položené kartičky
var lock_neg := false          # zámok: znamienko
var lock_d: Array = []         # zámok: cifry
var lock_sel := 0              # zámok: vybrané koliesko (0 = znamienko)

# minihry: "pocty" = Rýchlopočty (60 s), "ryby" = ryby s Ondrejom (5 pokusov)
var ch_kind := ""
var ch_time := 0.0
var ch_score := 0
var ch_round := 0
var ch_note := ""
var ch_pool: Array = []


func _ready() -> void:
	Game.dialog = self
	layer = 10
	var theme := Theme.new()
	theme.default_font_size = 7
	theme.set_color("font_color", "Label", INK)

	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = theme
	add_child(root)

	_build_hud()
	_build_arena()
	toast = _outlined_label(Vector2(0, 50))
	toast.anchor_right = 1.0
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_size_override("font_size", 8)
	toast.modulate.a = 0.0

	# --- dialógový panel ---
	panel = PanelContainer.new()
	panel.anchor_left = 0.0
	panel.anchor_right = 1.0
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 4
	panel.offset_right = -4
	panel.offset_top = -40
	panel.offset_bottom = -4
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", _box(PAPER, INK, 2))
	root.add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	panel.add_child(hb)
	owl_icon = TextureRect.new()
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/sprites/sovicka.png")
	at.region = Rect2(0, 0, 16, 16)
	owl_icon.texture = at
	owl_icon.custom_minimum_size = Vector2(28, 28)
	owl_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	owl_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	owl_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	owl_icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	owl_icon.hide()
	hb.add_child(owl_icon)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(box)

	# hlavička otázky: meno postavy vľavo, bodky postupu vpravo
	q_head = HBoxContainer.new()
	q_head.add_theme_constant_override("separation", 4)
	box.add_child(q_head)
	var np := PanelContainer.new()
	var nsb := _box(ACCENT, INK, 1)
	nsb.content_margin_left = 4
	nsb.content_margin_right = 4
	nsb.content_margin_top = 0
	nsb.content_margin_bottom = 0
	np.add_theme_stylebox_override("panel", nsb)
	q_name = Label.new()
	q_name.add_theme_color_override("font_color", Color.WHITE)
	q_name.add_theme_font_size_override("font_size", 6)
	np.add_child(q_name)
	q_head.add_child(np)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_head.add_child(sp)
	q_dots = HBoxContainer.new()
	q_dots.add_theme_constant_override("separation", 2)
	q_head.add_child(q_dots)
	q_head.hide()

	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)

	# karta s otázkou
	q_card = PanelContainer.new()
	var qsb := _box(Color.WHITE, ACCENT, 1)
	qsb.content_margin_left = 5
	qsb.content_margin_right = 5
	qsb.content_margin_top = 3
	qsb.content_margin_bottom = 3
	q_card.add_theme_stylebox_override("panel", qsb)
	q_label = Label.new()
	q_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	q_label.add_theme_font_size_override("font_size", 8)
	q_label.add_theme_color_override("font_color", INK)
	q_card.add_child(q_label)
	box.add_child(q_card)
	q_card.hide()

	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 0)
	box.add_child(choices)

	axis = NumberLine.new()
	box.add_child(axis)

	var row := HBoxContainer.new()
	box.add_child(row)
	input = LineEdit.new()
	input.placeholder_text = "výsledok"
	input.custom_minimum_size = Vector2(120, 16)
	input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	input.add_theme_font_size_override("font_size", 8)
	input.add_theme_color_override("font_color", INK)
	input.add_theme_color_override("caret_color", INK)
	input.add_theme_color_override("font_placeholder_color", GREY)
	var ib := _box(Color.WHITE, ACCENT, 1)
	ib.content_margin_top = 1
	ib.content_margin_bottom = 1
	input.add_theme_stylebox_override("normal", ib)
	input.add_theme_stylebox_override("focus", ib)
	input.text_submitted.connect(_on_submit)
	row.add_child(input)
	hint = Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hint.add_theme_color_override("font_color", GREY)
	hint.add_theme_font_size_override("font_size", 6)
	row.add_child(hint)
	panel.hide()

	_build_notebook()
	_build_end()

	fade = ColorRect.new()
	fade.color = Color(0.06, 0.04, 0.08, 1.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fade)
	create_tween().tween_property(fade, "color:a", 0.0, 0.25)

	Game.clues_changed.connect(func(_c): _update_hud())
	Game.state_changed.connect(_update_hud)
	_update_hud()


func _outlined_label(pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 3)
	root.add_child(l)
	return l


# ------------------------------------------------------------------ súboj s Hlavolamom

func _build_arena() -> void:
	arena = Control.new()
	arena.set_anchors_preset(Control.PRESET_FULL_RECT)
	arena.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(arena)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.04, 0.08, 0.62)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena.add_child(bg)
	arena.add_child(_platform(AR_ENEMY + Vector2(24, 46), 30.0, 7.0))
	arena.add_child(_platform(AR_PLAYER + Vector2(12, 46), 26.0, 6.0))

	ar_enemy = TextureRect.new()
	ar_enemy_at = AtlasTexture.new()
	if ResourceLoader.exists("res://assets/ui/hlavolam.png"):
		ar_enemy_at.atlas = load("res://assets/ui/hlavolam.png") as Texture2D
	ar_enemy_at.region = Rect2(0, 0, 32, 32)
	_sprite_setup(ar_enemy, ar_enemy_at, Vector2(48, 48))
	ar_enemy.position = AR_ENEMY
	arena.add_child(ar_enemy)

	ar_player = TextureRect.new()
	var pat := AtlasTexture.new()
	if ResourceLoader.exists("res://assets/sprites/player.png"):
		pat.atlas = load("res://assets/sprites/player.png") as Texture2D
	pat.region = Rect2(0, 32, 16, 32)    # Marek zozadu (idle_up)
	_sprite_setup(ar_player, pat, Vector2(24, 48))
	ar_player.position = AR_PLAYER
	arena.add_child(ar_player)

	var sym_cols := [Color("ffd84a"), Color("ff7a6a"), Color("7ad0ff"), Color("8ce08c")]
	var sym_txt := ["+", "−", "·", ":"]
	for i in 4:
		var sl := Label.new()
		sl.text = sym_txt[i]
		sl.add_theme_font_size_override("font_size", 9)
		sl.add_theme_color_override("font_color", sym_cols[i])
		sl.add_theme_color_override("font_outline_color", INK)
		sl.add_theme_constant_override("outline_size", 3)
		sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sl.hide()
		arena.add_child(sl)
		ar_syms.append(sl)

	# rámček súpera: meno a HP
	var eb := _hud_panel(Color(0.97, 0.97, 0.94, 0.96))
	eb.position = Vector2(112, 8)
	arena.add_child(eb)
	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 1)
	eb.add_child(ev)
	ar_name = _hud_label("Hlavolam", 6, INK)
	ev.add_child(ar_name)
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 2)
	ev.add_child(hr)
	hr.add_child(_hud_label("HP", 6, Color("c8402e")))
	var hp_bg := ColorRect.new()
	hp_bg.color = Color("3a2f3c")
	hp_bg.custom_minimum_size = Vector2(HP_W, 4)
	hp_bg.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hr.add_child(hp_bg)
	ar_hp_fill = ColorRect.new()
	ar_hp_fill.size = Vector2(HP_W, 4)
	ar_hp_fill.color = Color("5aa85a")
	ar_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_bg.add_child(ar_hp_fill)

	# rámček hráča: meno a srdiečka
	var pb := _hud_panel(Color(0.97, 0.97, 0.94, 0.96))
	pb.position = Vector2(96, 50)
	arena.add_child(pb)
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 3)
	pb.add_child(ph)
	ph.add_child(_hud_label("Marek", 6, INK))
	ar_hearts = HBoxContainer.new()
	ar_hearts.add_theme_constant_override("separation", 1)
	ph.add_child(ar_hearts)
	arena.hide()


func _sprite_setup(t: TextureRect, tex: Texture2D, sz: Vector2) -> void:
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.custom_minimum_size = sz
	t.size = sz
	t.pivot_offset = sz / 2.0
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Trávnatá plošinka pod postavou (elipsa).
func _platform(c: Vector2, rx: float, ry: float) -> Control:
	var p := Control.new()
	p.position = c
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.draw.connect(func():
		p.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, ry / rx))
		p.draw_circle(Vector2.ZERO, rx, Color(0.30, 0.48, 0.26, 0.95))
		p.draw_circle(Vector2.ZERO, rx - 3.0, Color(0.46, 0.66, 0.38, 0.95)))
	return p


func _battle_show() -> void:
	if arena == null or mode != "question":
		return
	var was_visible := arena.visible
	arena.visible = true
	if hud_top:
		hud_top.visible = false
	if battle_fresh:
		_setup_enemy()
	ar_name.text = speaker if not enemy_frames.is_empty() else "Kalkulák"
	_render_hearts()
	if not was_visible:
		_set_hp(_hp_ratio(), false)
		_start_bob()
	if battle_fresh:
		battle_fresh = false
		ar_enemy.modulate = enemy_tint
		ar_enemy.scale = Vector2.ONE
		ar_enemy.position.x = enemy_pos.x + 140
		ar_player.position = AR_PLAYER - Vector2(100, 0)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(ar_enemy, "position:x", enemy_pos.x, 0.45)
		tw.tween_property(ar_player, "position", AR_PLAYER, 0.45)
		if fresh_msg != "":
			show_toast(fresh_msg)
			fresh_msg = ""
		elif enemy_frames.is_empty():
			show_toast("Objavil sa divoký Kalkulák!" if step == 0 else "Kalkulák je späť!")
		else:
			show_toast(("%s ťa vyzýva na súboj!" if step == 0 else "%s pokračuje v súboji!") % speaker)


## Súper = postava, s ktorou sa rozprávaš. Ak nemá sprite (napr. Sovička v tréningu), príde Hlavolam.
func _setup_enemy() -> void:
	enemy_frames = _enemy_frames(speaker)
	if enemy_frames.is_empty():
		ar_enemy_at.region = Rect2(0, 0, 32, 32)
		ar_enemy.texture = ar_enemy_at
		_resize_enemy(Vector2(48, 48))
		enemy_pos = AR_ENEMY
		enemy_tint = Color.WHITE
	else:
		ar_enemy.texture = enemy_frames[0]
		_resize_enemy(Vector2(24, 48))
		enemy_pos = AR_ENEMY + Vector2(12, 0)
		enemy_tint = Color.WHITE
	ar_enemy.position = enemy_pos


func _resize_enemy(sz: Vector2) -> void:
	ar_enemy.custom_minimum_size = sz
	ar_enemy.size = sz
	ar_enemy.pivot_offset = sz / 2.0


func _enemy_frame(i: int) -> void:
	if enemy_frames.is_empty():
		ar_enemy_at.region = Rect2(32 * i, 0, 32, 32)
	else:
		ar_enemy.texture = enemy_frames[mini(i, enemy_frames.size() - 1)]


## Snímky postavy spredu (idle_down) zo SpriteFrames podľa mena.
func _enemy_frames(who: String) -> Array:
	var postavy: Dictionary = Game.data.get("postavy", {})
	for k in postavy:
		var p: Dictionary = postavy[k]
		if str(p.get("meno", "")) != who or not p.has("sprite"):
			continue
		var path := "res://resources/%s_frames.tres" % str(p.sprite)
		if not ResourceLoader.exists(path):
			return []
		var sf := load(path) as SpriteFrames
		if sf == null or not sf.has_animation("idle_down") or sf.get_frame_count("idle_down") == 0:
			return []
		var n := sf.get_frame_count("idle_down")
		return [sf.get_frame_texture("idle_down", 0), sf.get_frame_texture("idle_down", mini(1, n - 1))]
	return []


func _battle_hide() -> void:
	if arena:
		arena.hide()
	if ar_bob:
		ar_bob.kill()
		ar_bob = null
	if hud_top:
		hud_top.visible = true


## Hlavolam sa jemne pohupuje a strieda 2 snímky.
func _start_bob() -> void:
	if ar_bob:
		ar_bob.kill()
	ar_enemy.position.y = enemy_pos.y
	ar_bob = create_tween().set_loops()
	ar_bob.tween_callback(func(): _enemy_frame(1))
	ar_bob.tween_property(ar_enemy, "position:y", enemy_pos.y + 1, 0.45)
	ar_bob.tween_callback(func(): _enemy_frame(0))
	ar_bob.tween_property(ar_enemy, "position:y", enemy_pos.y - 1, 0.45)


func _hp_ratio() -> float:
	if steps.is_empty():
		return 1.0
	var done := float(step) + float(sub_i) / float(maxi(1, subs.size()))
	return clampf(1.0 - done / float(steps.size()), 0.0, 1.0)


func _set_hp(r: float, anim := true) -> void:
	var col := Color("5aa85a") if r > 0.5 else (Color("e0b030") if r > 0.2 else Color("d04a3a"))
	if anim:
		var tw := create_tween().set_parallel(true)
		tw.tween_property(ar_hp_fill, "size:x", HP_W * r, 0.4).set_delay(0.15)
		tw.tween_property(ar_hp_fill, "color", col, 0.4).set_delay(0.15)
	else:
		ar_hp_fill.size = Vector2(HP_W * r, 4)
		ar_hp_fill.color = col


func _render_hearts() -> void:
	for c in ar_hearts.get_children():
		ar_hearts.remove_child(c)
		c.queue_free()
	for i in 3:
		ar_hearts.add_child(_icon(4 if i < hearts else 5, 9))


## Nápis, ktorý vyletí nahor a zmizne (ZÁSAH!, AU!).
func _float_text(text: String, pos: Vector2, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 3)
	arena.add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", pos.y - 14, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)


## Dobrá odpoveď: Marek „zaútočí“, Hlavolam zabliká a stratí HP.
func _anim_hit(super_hit: bool) -> void:
	if arena == null or not arena.visible:
		return
	var tw := create_tween()
	tw.tween_property(ar_player, "position", AR_PLAYER + Vector2(20, -8), 0.08)
	tw.tween_property(ar_player, "position", AR_PLAYER, 0.14)
	var tw2 := create_tween()
	tw2.tween_interval(0.08)
	tw2.tween_property(ar_enemy, "modulate", Color(2.5, 2.5, 2.5, 1.0), 0.05)
	tw2.tween_property(ar_enemy, "modulate", enemy_tint, 0.2)
	var tw3 := create_tween()
	tw3.tween_interval(0.08)
	for dx in [4.0, -4.0, 3.0, -2.0, 0.0]:
		tw3.tween_property(ar_enemy, "position:x", enemy_pos.x + dx, 0.04)
	_float_text("SUPER ZÁSAH!" if super_hit else "ZÁSAH!", enemy_pos + Vector2(-10, -4), Color("ffd84a"))
	_set_hp(_hp_ratio(), true)


## Zlá odpoveď: Hlavolam zaútočí, Marek stratí srdiečko (pri nule ich Sovička doplní).
func _anim_miss() -> void:
	if arena == null or not arena.visible:
		return
	var tw := create_tween()
	tw.tween_property(ar_enemy, "position:x", enemy_pos.x - 22, 0.09)
	tw.tween_property(ar_enemy, "position:x", enemy_pos.x, 0.15)
	var tw2 := create_tween()
	tw2.tween_interval(0.09)
	tw2.tween_property(ar_player, "modulate", Color(1.8, 0.5, 0.5, 1.0), 0.05)
	for dx in [-3.0, 3.0, -2.0, 0.0]:
		tw2.tween_property(ar_player, "position:x", AR_PLAYER.x + dx, 0.04)
	tw2.tween_property(ar_player, "modulate", Color.WHITE, 0.15)
	_float_text("AU!", AR_PLAYER + Vector2(0, -10), Color("ff7a6a"))
	hearts = maxi(0, hearts - 1)
	quest_hearts[quest_key] = hearts
	_render_hearts()


## Výhra: Hlavolam sa rozplynie a na jeho mieste sa objaví labka – indícia.
func _anim_win(cb: Callable) -> void:
	mode = "anim"
	panel.hide()
	if ar_bob:
		ar_bob.kill()
		ar_bob = null
	quest_hearts.erase(quest_key)
	if enemy_frames.is_empty():
		var tw := create_tween().set_parallel(true)
		tw.tween_property(ar_enemy, "scale", Vector2(0.1, 0.1), 0.5).set_delay(0.35)
		tw.tween_property(ar_enemy, "modulate:a", 0.0, 0.5).set_delay(0.35)
	else:
		# postava sa poteší a dvakrát poskočí
		var tj := create_tween()
		tj.tween_interval(0.3)
		for _k in 2:
			tj.tween_property(ar_enemy, "position:y", enemy_pos.y - 8, 0.12).set_ease(Tween.EASE_OUT)
			tj.tween_property(ar_enemy, "position:y", enemy_pos.y, 0.12).set_ease(Tween.EASE_IN)
	var paw := _icon(0, 16)
	paw.size = Vector2(16, 16)
	paw.position = enemy_pos + ar_enemy.size / 2.0 - Vector2(8, 8)
	paw.pivot_offset = Vector2(8, 8)
	paw.scale = Vector2(0.2, 0.2)
	paw.modulate.a = 0.0
	arena.add_child(paw)
	var tp := create_tween()
	tp.tween_interval(0.7)
	tp.tween_property(paw, "modulate:a", 1.0, 0.1)
	tp.parallel().tween_property(paw, "scale", Vector2(1.6, 1.6), 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tp.tween_interval(0.35)
	tp.tween_property(paw, "position", Vector2(10, 4), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tp.parallel().tween_property(paw, "scale", Vector2(0.6, 0.6), 0.45)
	show_toast("Kalkulák porazený! Tréning splnený." if enemy_frames.is_empty() else "Vyhral si súboj! Získavaš indíciu.")
	Zvuky.play("uloha")
	await get_tree().create_timer(1.9).timeout
	paw.queue_free()
	ar_enemy.scale = Vector2.ONE
	ar_enemy.modulate = enemy_tint
	close()
	if cb.is_valid():
		cb.call()


# ------------------------------------------------------------------ horný panel (HUD)

func _build_hud() -> void:
	if ResourceLoader.exists("res://assets/ui/hud.png"):
		hud_tex = load("res://assets/ui/hud.png") as Texture2D
	var top := VBoxContainer.new()
	top.position = Vector2(4, 3)
	top.add_theme_constant_override("separation", 2)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)
	hud_top = top

	# 1. riadok: labky za indície + hviezdičky
	var p1 := _hud_panel(Color(0.97, 0.97, 0.94, 0.94))
	top.add_child(p1)
	var r1 := HBoxContainer.new()
	r1.add_theme_constant_override("separation", 1)
	p1.add_child(r1)
	r1.add_child(_hud_label("Indície ", 6, INK))
	for i in Game.MAIN_COUNT:
		var ic := _icon(1, 8)
		hud_icons.append(ic)
		r1.add_child(ic)
	hud = _hud_label("", 6, INK)
	r1.add_child(hud)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(5, 0)
	r1.add_child(gap)
	r1.add_child(_icon(2, 9))
	stars_lbl = _hud_label("0", 6, INK)
	r1.add_child(stars_lbl)

	# 2. riadok: aktuálny cieľ
	var p2 := _hud_panel(Color(0.17, 0.11, 0.18, 0.82))
	top.add_child(p2)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 3)
	p2.add_child(r2)
	r2.add_child(_icon(3, 8))
	goal = _hud_label("", 6, Color.WHITE)
	r2.add_child(goal)

	# 3. riadok: klávesy
	var r3 := HBoxContainer.new()
	r3.add_theme_constant_override("separation", 6)
	r3.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r3.add_child(_keycap("H", "Sovička"))
	r3.add_child(_keycap("T", "Tréning"))
	r3.add_child(_keycap("N", "Zápisník"))
	top.add_child(r3)

	# poloha počas súradnicovej honby
	coords_panel = _hud_panel(Color(0.17, 0.11, 0.18, 0.82))
	coords = _hud_label("", 7, Color("ffd84a"))
	coords_panel.add_child(coords)
	coords_panel.hide()
	top.add_child(coords_panel)

	# vpravo hore: čo sa dá práve urobiť ([E] Rozprávať …)
	var pr := HBoxContainer.new()
	pr.anchor_right = 1.0
	pr.offset_right = -4
	pr.offset_top = 3
	pr.alignment = BoxContainer.ALIGNMENT_END
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(pr)
	prompt_panel = _hud_panel(Color(0.97, 0.97, 0.94, 0.94))
	pr.add_child(prompt_panel)
	var pb := HBoxContainer.new()
	pb.add_theme_constant_override("separation", 3)
	prompt_panel.add_child(pb)
	pb.add_child(_cap("E"))
	prompt = _hud_label("", 6, INK)
	pb.add_child(prompt)
	prompt_panel.hide()


func _hud_panel(bg: Color) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(bg, INK, 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 4
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _hud_label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


func _icon(i: int, s: int) -> TextureRect:
	var t := TextureRect.new()
	if hud_tex:
		var at := AtlasTexture.new()
		at.atlas = hud_tex
		at.region = Rect2(i * 10, 0, 10, 10)
		t.texture = at
	t.custom_minimum_size = Vector2(s, s)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Klávesa ako tlačidlo klávesnice.
func _cap(key: String) -> PanelContainer:
	var cap := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.border_color = INK
	sb.set_border_width_all(1)
	sb.border_width_bottom = 2
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 2
	sb.content_margin_right = 2
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	cap.add_theme_stylebox_override("panel", sb)
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cap.add_child(_hud_label(key, 6, INK))
	return cap


func _keycap(key: String, text: String) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(_cap(key))
	var l := _hud_label(text, 6, Color.WHITE)
	l.add_theme_color_override("font_outline_color", INK)
	l.add_theme_constant_override("outline_size", 3)
	hb.add_child(l)
	return hb


func _box(bg: Color, border: Color, w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(5)
	return sb


func _update_hud() -> void:
	var n := Game.solved_main.size()
	for i in hud_icons.size():
		var at := (hud_icons[i] as TextureRect).texture as AtlasTexture
		if at:
			at.region = Rect2((0 if i < n else 1) * 10, 0, 10, 10)
	hud.text = "%d/%d" % [n, Game.MAIN_COUNT]
	stars_lbl.text = str(Game.total_stars())
	update_coords()
	goal.text = "Cieľ: " + Game.goal_text()


## Počas súradnicovej honby ukazuje polohu hráča (fontána = (0, 0)).
func update_coords() -> void:
	if coords == null:
		return
	if Game.honba >= 1 and Game.honba <= Game.HONBA_COUNT and Game.building_id == "" \
			and Game.player and is_instance_valid(Game.player):
		var c: Vector2i = Game.coords_of(Game.player.tile())
		coords.text = "Poloha: (%s, %s)   ·   stopa %d / %d" % [_num(c.x), _num(c.y), Game.honba, Game.HONBA_COUNT]
	else:
		coords.text = ""
	if coords_panel:
		coords_panel.visible = coords.text != ""


static func _num(n) -> String:
	var v := float(n)
	var t := str(int(v)) if is_equal_approx(v, roundf(v)) else str(v).replace(".", ",")
	return t.replace("-", "−")


func fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.2)
	await tw.finished


func set_prompt(text: String) -> void:
	prompt.text = text
	if prompt_panel:
		prompt_panel.visible = text != ""


func show_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	tw.tween_property(toast, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


# ------------------------------------------------------------------ správy

func show_message(text: String) -> void:
	show_messages([text])


func show_messages(lines: Array, done: Callable = Callable(), owl := false) -> void:
	queue = lines.duplicate()
	on_done = done
	owl_talking = owl
	_next_message()


## Hovorí pomocník Sovička (s portrétom).
func helper_say(lines: Array, done: Callable = Callable()) -> void:
	var meno: String = Game.data.texty.get("pomocnik_meno", "Sovička")
	show_messages(lines.map(func(l): return meno + ": " + str(l)), done, true)


func _next_message() -> void:
	if queue.is_empty():
		var cb := on_done
		on_done = Callable()
		close()
		if cb.is_valid():
			cb.call()
		return
	mode = "msg"
	Game.ui_busy = true
	label.text = str(queue.pop_front())
	Zvuky.play("blip")
	owl_icon.visible = owl_talking
	_show_widgets("")
	hint.text = "[E] ďalej"
	panel.show()


func _show_widgets(kind: String) -> void:
	var q := kind != ""
	q_head.visible = q
	q_card.visible = q
	if not q:
		label.visible = true
	label.add_theme_color_override("font_color", GREY if q else INK)
	label.add_theme_font_size_override("font_size", 6 if q else 7)
	input.visible = kind == "text"
	choices.visible = kind in ["volba", "poradie", "zamok"]
	axis.visible = kind == "os"
	input.get_parent().visible = true


func close() -> void:
	mode = ""
	_battle_hide()
	owl_talking = false
	owl_icon.hide()
	input.release_focus()
	panel.hide()
	notebook.hide()
	end_panel.hide()
	Game.ui_busy = false


# ------------------------------------------------------------------ úlohy

## Spustí (alebo obnoví) viackrokovú úlohu. Pri chybe hráč dostane nápovedu a skúša znova.
func ask_quest(who: String, q: Dictionary, key: String, _intro: String, success: Callable) -> void:
	quest = q
	quest_key = key
	speaker = who
	on_success = success
	steps = Game.pick_questions(q, key)
	step = mini(int(Game.step_progress.get(key, 0)), steps.size() - 1)
	axis.placed = []
	for i in step:
		var st: Dictionary = steps[i]
		if st.typ == "os":
			axis.placed.append([_point_name(i), float(st.odpoved)])
	sub_src = {}
	battle_fresh = true
	hearts = int(quest_hearts.get(key, 3))
	if hearts <= 0:
		hearts = 3
	_show_step("" if step == 0 else "(Pokračujeme tam, kde sme skončili.)")


## Body na osi sa volajú A, B, C… podľa poradia otázky ({P} v texte otázky).
func _point_name(i: int) -> String:
	return "ABCDEFGH"[i % 8]


func _q_text(st: Dictionary, i: int) -> String:
	return str(st.otazka).replace("{P}", _point_name(i))


func _show_step(extra: String, show_hint := false) -> void:
	var src: Dictionary = steps[step]
	if subs.is_empty() or src != sub_src:
		sub_src = src
		subs = ZAD.priprav(src)
		sub_i = 0
	var st: Dictionary = subs[sub_i]
	cur_q = st
	mode = "question"
	Game.ui_busy = true
	owl_icon.visible = show_hint or speaker == str(Game.data.texty.get("pomocnik_meno", ""))
	hint_shown = show_hint
	q_name.text = speaker
	_render_dots()
	if extra != "":
		show_toast(extra)
	# úvod postavy len pri prvej otázke, potom už len otázka (a nápoveda)
	var txt := str(quest.uvod) if step == 0 and sub_i == 0 else ""
	if (show_hint or Game.has_flag("napoveda")) and str(st.get("napoveda", "")) != "":
		txt += ("\n" if txt != "" else "") + "%s: %s" % [Game.data.texty.get("pomocnik_meno", "Sovička"), st.napoveda]
	label.text = txt
	var qt := ""
	if subs.size() > 1:
		qt = "Krok %d z %d:   " % [sub_i + 1, subs.size()]
	q_label.text = qt + _q_text(st, step)
	_setup_widgets(st, _point_name(step), " · H = nápoveda")
	label.visible = txt != ""
	panel.show()
	_battle_show()


func _setup_widgets(st: Dictionary, point: String, extra_keys := "") -> void:
	match str(st.typ):
		"volba":
			_show_widgets("volba")
			input.hide()
			choice_sel = 0
			_render_choices()
			hint.text = "šípky = vyber · E/Enter alebo 1–%d = potvrď%s · Esc = zavrieť" % [(st.moznosti as Array).size(), extra_keys]
		"os":
			_show_widgets("os")
			input.hide()
			axis.setup(float(st.get("min", -5)), float(st.get("max", 5)), float(st.get("krok", 0.5)), point)
			hint.text = "←→ posúvaj bod · E/Enter = potvrdiť%s · Esc = zavrieť" % extra_keys
		"poradie":
			_show_widgets("poradie")
			por_pool = (st.karty as Array).duplicate()
			por_done = []
			choice_sel = 0
			_render_poradie()
			hint.text = "←→ vyber kartičku · E/Enter = polož · Backspace = späť%s · Esc = zavrieť" % extra_keys
		"zamok":
			_show_widgets("zamok")
			lock_neg = false
			lock_d = []
			for i in int(st.get("cifry", 2)):
				lock_d.append(0)
			lock_sel = 0
			_render_zamok()
			hint.text = "←→ koliesko · ↑↓ otáčaj · E/Enter = otvoriť%s · Esc = zavrieť" % extra_keys
		_:
			_show_widgets("text")
			input.text = ""
			if st.get("doplnenie", false):
				input.placeholder_text = "chýbajúce číslo"
			else:
				input.placeholder_text = "výsledok (viac čísel oddeľ ;)" if ";" in str(st.odpoved) else "napíš výsledok"
			hint.text = "Enter = odpovedať%s · Esc = zavrieť" % extra_keys
			input.grab_focus.call_deferred()


## Bodky postupu v hlavičke: hotové zelené, aktuálna modrá, zvyšné sivé.
func _render_dots() -> void:
	for c in q_dots.get_children():
		q_dots.remove_child(c)
		c.queue_free()
	if mode != "question":
		return
	for i in steps.size():
		var d := Panel.new()
		d.custom_minimum_size = Vector2(6, 6)
		d.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var sb := StyleBoxFlat.new()
		sb.set_corner_radius_all(3)
		sb.border_color = INK
		sb.set_border_width_all(1)
		sb.bg_color = Color("5aa85a") if i < step else (ACCENT if i == step else Color("e2dce4"))
		d.add_theme_stylebox_override("panel", sb)
		q_dots.add_child(d)


func _choice_cols() -> int:
	var n := (cur_q.moznosti as Array).size()
	if cur_q.get("riadok", false):
		return n
	return 2 if n >= 3 else n


## Možnosti ako tlačidlá (2 stĺpce, pri Platí/Neplatí a znamienku vedľa seba).
func _render_choices() -> void:
	_clear_choices()
	var opts: Array = cur_q.moznosti
	var g := GridContainer.new()
	g.columns = maxi(1, _choice_cols())
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 2)
	for i in opts.size():
		g.add_child(_tile(str(opts[i]), i + 1, i == choice_sel))
	choices.add_child(g)


func _tile(text: String, n: int, sel: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(Color("e3ecff") if sel else Color.WHITE, ACCENT if sel else Color("b8aebb"), 2 if sel else 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	p.add_child(hb)
	hb.add_child(_cap(str(n)))
	var l := Label.new()
	l.text = text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.add_theme_color_override("font_color", ACCENT if sel else INK)
	hb.add_child(l)
	return p


func _clear_choices() -> void:
	for c in choices.get_children():
		choices.remove_child(c)
		c.queue_free()


## Kartička s číslom (pri zoraďovaní a na kolieskach zámku).
func _card(text: String, sel: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _box(Color("fff3c4") if sel else Color.WHITE, ACCENT if sel else INK, 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 3
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", ACCENT if sel else INK)
	p.add_child(l)
	return p


func _render_poradie() -> void:
	_clear_choices()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	for i in por_pool.size():
		row.add_child(_card(ZAD.cislo(por_pool[i]), i == choice_sel))
	choices.add_child(row)
	var parts := PackedStringArray()
	for v in por_done:
		parts.append(ZAD.cislo(v))
	for i in por_pool.size():
		parts.append("_")
	var l := Label.new()
	l.text = "Tvoje poradie:  " + "  ;  ".join(parts)
	choices.add_child(l)


func _render_zamok() -> void:
	_clear_choices()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 2)
	var l := Label.new()
	l.text = "Zámok:"
	row.add_child(l)
	row.add_child(_card("−" if lock_neg else "+", lock_sel == 0))
	for i in lock_d.size():
		row.add_child(_card(str(lock_d[i]), lock_sel == i + 1))
	choices.add_child(row)


func _lock_value() -> float:
	var s := ""
	for d in lock_d:
		s += str(d)
	return (-1.0 if lock_neg else 1.0) * s.to_float()


func _on_submit(text: String) -> void:
	if (mode != "question" and mode != "challenge") or str(cur_q.get("typ", "")) != "text":
		return
	_answer(text)


func _answer(ans) -> void:
	if mode == "challenge":
		_challenge_answer(ans)
		return
	var st: Dictionary = cur_q
	if _check(st, ans):
		var super_hit := not hint_shown
		# dlhá otázka rozdelená na kroky – ďalší krok
		if sub_i < subs.size() - 1:
			sub_i += 1
			Zvuky.play("spravne")
			_anim_hit(super_hit)
			_show_step(Game.data.texty.spravne)
			return
		if str(steps[step].typ) == "os":
			axis.placed.append([_point_name(step), float(st.odpoved)])
		step += 1
		if step < steps.size():
			Zvuky.play("spravne")
		if step >= steps.size():
			Game.step_progress.erase(quest_key)
			input.release_focus()
			_anim_hit(super_hit)
			_anim_win(on_success)
		else:
			Game.step_progress[quest_key] = step
			_anim_hit(super_hit)
			_show_step(Game.data.texty.spravne)
	else:
		# Sovička vysvetlí postup aj výsledok a potom dá inú otázku z toho istého zásobníka
		var t: Dictionary = Game.data.texty
		Zvuky.play("nespravne")
		_anim_miss()
		Game.note_mistake(quest_key, str(quest.get("tema", "")))
		var expl := str(st.get("vysvetlenie", st.get("napoveda", "")))
		var lines: Array = ["%s\n%s" % [t.get("pomocnik_zle", "Ukážem ti, ako na to:"), expl]]
		var restart: bool = mode == "question" and hearts <= 0
		if restart:
			lines.append("Došli ti srdiečka! Súboj začína odznova – od prvej otázky.")
		input.release_focus()
		var q := quest
		var key := quest_key
		var who := speaker
		var cb := on_success
		helper_say(lines, func():
			quest = q
			quest_key = key
			speaker = who
			on_success = cb
			if restart:
				hearts = 3
				quest_hearts[key] = 3
				Game.quest_pick.erase(key)
				steps = Game.pick_questions(q, key)
				step = 0
				Game.step_progress[key] = 0
				axis.placed = []
				sub_src = {}
				battle_fresh = true
				fresh_msg = "Začíname odznova – otázka 1/%d!" % steps.size()
				Game.save_game()
				_show_step("")
				return
			steps[step] = Game.replace_question(q, key, step)
			sub_src = {}
			Game.save_game()
			_show_step(t.get("pomocnik_nova", "Skús podobnú otázku.")))


func _check(st: Dictionary, ans) -> bool:
	match str(st.typ):
		"volba":
			return int(ans) == int(st.odpoved)
		"os", "zamok":
			return absf(float(ans) - float(st.odpoved)) < 0.001
	var got := parse_numbers(str(ans))
	var want := parse_numbers(str(st.odpoved))
	if want.is_empty():
		return str(ans).strip_edges().to_lower() == str(st.odpoved).strip_edges().to_lower()
	if got.size() != want.size():
		return false
	if not st.get("poradie", true):
		got.sort()
		want.sort()
	for i in got.size():
		if absf(got[i] - want[i]) > float(st.get("tolerancia", 0.001)):
			return false
	return true


## Vytiahne z textu všetky čísla. Rozumie desatinnej čiarke, znaku − aj medzerám (napr. "- 5").
static func parse_numbers(text: String) -> Array:
	var t := text.replace("−", "-").replace("–", "-")
	var r := RegEx.new()
	r.compile("[-+]?\\s*\\d+(?:[.,]\\d+)?")
	var out: Array = []
	for m in r.search_all(t):
		out.append(m.get_string().replace(" ", "").replace(",", ".").to_float())
	return out


# ------------------------------------------------------------------ zápisník

func _build_notebook() -> void:
	notebook = PanelContainer.new()
	notebook.set_anchors_preset(Control.PRESET_FULL_RECT)
	notebook.offset_left = 6
	notebook.offset_right = -6
	notebook.offset_top = 5
	notebook.offset_bottom = -5
	var sb := _box(Color("fbf3dc"), Color("8a6a4a"), 2)
	sb.content_margin_left = 18
	sb.content_margin_right = 6
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.shadow_color = Color(0, 0, 0, 0.35)
	sb.shadow_size = 3
	notebook.add_theme_stylebox_override("panel", sb)
	notebook.draw.connect(_draw_notebook_paper)
	root.add_child(notebook)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	notebook.add_child(v)

	# hlavička: nadpis + záložky
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 4)
	v.add_child(head)
	nb_title = Label.new()
	nb_title.add_theme_font_size_override("font_size", 9)
	nb_title.add_theme_color_override("font_color", Color("6a3e22"))
	head.add_child(nb_title)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(sp)
	nb_tabs = HBoxContainer.new()
	nb_tabs.add_theme_constant_override("separation", 2)
	head.add_child(nb_tabs)

	nb_rows = VBoxContainer.new()
	nb_rows.add_theme_constant_override("separation", 0)
	v.add_child(nb_rows)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)

	nb_chips = HBoxContainer.new()
	nb_chips.add_theme_constant_override("separation", 3)
	v.add_child(nb_chips)
	nb_footer = Label.new()
	nb_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nb_footer.add_theme_font_size_override("font_size", 6)
	nb_footer.add_theme_color_override("font_color", GREY)
	v.add_child(nb_footer)
	notebook.hide()


## Linajkový papier, červený okraj a krúžky väzby.
func _draw_notebook_paper() -> void:
	var w := notebook.size.x
	var h := notebook.size.y
	var y := 25.0
	while y < h - 6:
		notebook.draw_line(Vector2(16, y), Vector2(w - 4, y), Color(0.62, 0.74, 0.88, 0.55), 1.0)
		y += 10.0
	notebook.draw_line(Vector2(15, 3), Vector2(15, h - 3), Color(0.85, 0.35, 0.35, 0.7), 1.0)
	var ry := 10.0
	while ry < h - 6:
		notebook.draw_circle(Vector2(7, ry), 3.0, Color("5a4a5e"))
		notebook.draw_circle(Vector2(7, ry), 1.5, Color("1e1620"))
		notebook.draw_line(Vector2(2, ry - 1), Vector2(7, ry - 1), Color("b8b0bc"), 1.0)
		ry += 12.0


func _nb_label(text: String, w: int, color: Color, size := 6) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.clip_text = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if w > 0:
		l.custom_minimum_size.x = w
	elif w == 0:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.clip_text = false
	return l


func _nb_star_row(n: int) -> HBoxContainer:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 0)
	hb.custom_minimum_size = Vector2(24, 8)
	if n >= 0 and ResourceLoader.exists("res://assets/sprites/hviezdy.png"):
		var tex: Texture2D = load("res://assets/sprites/hviezdy.png")
		for i in 3:
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2(0 if i < n else 8, 0, 8, 8)
			var tr := TextureRect.new()
			tr.texture = at
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			hb.add_child(tr)
	return hb


## Jeden riadok zápisníka: labka, číslo, miesto, kto, čo + hviezdičky.
func _nb_row(solved: bool, nxt: bool, num: int, kde: String, kto: String, co: String, stars: int) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("e3ecff") if nxt else Color(0, 0, 0, 0)
	sb.border_color = ACCENT
	sb.set_border_width_all(1 if nxt else 0)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 1
	sb.content_margin_right = 1
	p.add_theme_stylebox_override("panel", sb)
	p.custom_minimum_size.y = 10
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 3)
	p.add_child(hb)
	hb.add_child(_icon(0 if solved else 1, 8))
	var col := INK if solved else (ACCENT if nxt else GREY)
	hb.add_child(_nb_label("%d." % num, 10, col))
	hb.add_child(_nb_label(kde, 60, Color("6a3e22") if solved else col))
	hb.add_child(_nb_label(kto, 52, col))
	hb.add_child(_nb_label(co, 0, col))
	hb.add_child(_nb_star_row(stars))
	nb_rows.add_child(p)


func _nb_chip(icon_i: int, text: String) -> void:
	var p := PanelContainer.new()
	var sb := _box(Color.WHITE, Color("c8b8a0"), 1)
	sb.content_margin_left = 2
	sb.content_margin_right = 3
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 2)
	p.add_child(hb)
	if icon_i >= 0:
		hb.add_child(_icon(icon_i, 8))
	hb.add_child(_nb_label(text, -1, INK))
	nb_chips.add_child(p)


func _nb_tab(text: String, sel: bool) -> void:
	var p := PanelContainer.new()
	var sb := _box(ACCENT if sel else Color("efe4c8"), Color("8a6a4a"), 1)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(_nb_label(text, -1, Color.WHITE if sel else Color("6a3e22")))
	nb_tabs.add_child(p)


func open_notebook(page := 0) -> void:
	nb_page = page if Game.has_flag("kniha_stop") else 0
	for box in [nb_rows, nb_tabs, nb_chips]:
		for c in (box as Control).get_children():
			box.remove_child(c)
			c.queue_free()
	var learned := nb_page == 1
	nb_title.text = "Kniha stôp" if learned else "Zápisník"
	_nb_tab("Zápisník", not learned)
	if Game.has_flag("kniha_stop"):
		_nb_tab("Kniha stôp", learned)
	for q in Game.data.hlavne:
		var qid := int(q.id)
		var solved := qid in Game.solved_main
		var nxt := qid == Game.next_main_id()
		var st_n := int(Game.stars.get("h%d" % qid, 0)) if solved else -1
		if learned:
			_nb_row(solved, nxt, qid, str(q.zapisnik.kde) if solved else "?", "", str(q.ciastkovy_ciel) if solved else "–", st_n)
		elif solved:
			var z: Dictionary = q.zapisnik
			_nb_row(true, false, qid, str(z.kde), str(z.kto), str(z.co), st_n)
		else:
			_nb_row(false, nxt, qid, "?", "–", ("ďalej: %s" % q.ciel) if nxt else "–", -1)
	_nb_chip(2, "%d / %d" % [Game.total_stars(), Game.max_stars()])
	_nb_chip(0, "indície %d / %d" % [Game.solved_main.size(), Game.MAIN_COUNT])
	_nb_chip(-1, "vedľajšie %d / %d" % [Game.solved_side.size(), Game.SIDE_COUNT])
	_nb_chip(-1, "kosti %d / %d" % [Game.bones.size(), Game.BONES_COUNT])
	_nb_chip(-1, "honba %d / %d" % [mini(maxi(Game.honba - 1, 0), Game.HONBA_COUNT), Game.HONBA_COUNT])
	var items: Array = []
	for f in FLAG_NAMES:
		if Game.has_flag(f):
			items.append(FLAG_NAMES[f])
	if Game.has_flag("medaila"):
		items.append("zlatá medaila")
	var keys := "N / Esc = zavrieť"
	if Game.has_flag("kniha_stop"):
		keys = "←→ = prepni stranu · " + keys
	var weak_t := Game.weakest_topic()
	nb_footer.text = ("Výbava: %s · Rekordy: Rýchlopočty %d, ryby %d / 5\n%s%s") % [
		", ".join(items) if not items.is_empty() else "nič", Game.rekord_pocty, Game.rekord_ryby,
		("Na tréning (T): %s · " % Game.topic_name(weak_t)) if weak_t != "" else "", keys]
	mode = "notebook"
	Game.ui_busy = true
	notebook.show()
	notebook.queue_redraw()


# ------------------------------------------------------------------ koniec

func _build_end() -> void:
	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.custom_minimum_size = Vector2(220, 0)
	end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	end_panel.add_theme_stylebox_override("panel", _box(Color("fbf3dc"), INK, 2))
	root.add_child(end_panel)
	end_label = Label.new()
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	end_panel.add_child(end_label)
	end_panel.hide()


func show_end(text: String) -> void:
	mode = "end"
	Game.ui_busy = true
	end_label.text = text
	end_panel.show()


# ------------------------------------------------------------------ vstup

func _input(event: InputEvent) -> void:
	# Esc funguje aj vtedy, keď je kurzor v textovom poli
	if mode == "question" and event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		Game.step_progress[quest_key] = step
		close()
	# H = nápoveda od Sovičky (zachytí sa skôr, než by sa „h“ napísalo do políčka)
	elif mode == "challenge" and event.is_action_pressed("cancel"):
		get_viewport().set_input_as_handled()
		_end_challenge()
	elif mode == "challenge" and event.is_action_pressed("helper"):
		get_viewport().set_input_as_handled()   # v minihrách nápoveda nie je
	elif mode == "question" and event.is_action_pressed("helper"):
		get_viewport().set_input_as_handled()
		if not hint_shown:
			Game.note_hint(quest_key)
		var typed := input.text
		var sel := choice_sel
		var val := axis.value
		var pp := por_pool.duplicate()
		var pd := por_done.duplicate()
		var ln := lock_neg
		var ld := lock_d.duplicate()
		var ls := lock_sel
		_show_step("", true)
		input.text = typed
		input.caret_column = typed.length()
		if str(cur_q.typ) == "volba":
			choice_sel = sel
			_render_choices()
		elif str(cur_q.typ) == "os":
			axis.value = val
			axis.queue_redraw()
		elif str(cur_q.typ) == "poradie":
			por_pool = pp
			por_done = pd
			choice_sel = mini(sel, maxi(0, pp.size() - 1))
			_render_poradie()
		elif str(cur_q.typ) == "zamok":
			lock_neg = ln
			lock_d = ld
			lock_sel = ls
			_render_zamok()


func _unhandled_input(event: InputEvent) -> void:
	match mode:
		"msg":
			if event.is_action_pressed("interact") or event.is_action_pressed("cancel") or event.is_action_pressed("ui_accept"):
				get_viewport().set_input_as_handled()
				_next_message()
		"notebook", "end":
			if mode == "notebook" and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") \
					or event.is_action_pressed("move_left") or event.is_action_pressed("move_right")):
				get_viewport().set_input_as_handled()
				open_notebook(1 - nb_page)
			elif event.is_action_pressed("notebook") or event.is_action_pressed("cancel") or event.is_action_pressed("interact"):
				get_viewport().set_input_as_handled()
				close()
		"question", "challenge":
			_question_input(event)
		"":
			if event.is_action_pressed("notebook") and not Game.ui_busy:
				get_viewport().set_input_as_handled()
				open_notebook()
			elif event.is_action_pressed("helper") and not Game.ui_busy:
				get_viewport().set_input_as_handled()
				get_tree().call_group("pomocnik", "ukaz_ciel")
			elif event.is_action_pressed("training") and not Game.ui_busy:
				get_viewport().set_input_as_handled()
				Game.start_training()


func _question_input(event: InputEvent) -> void:
	var st: Dictionary = cur_q
	var confirm := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")
	match str(st.typ):
		"volba":
			var n := (st.moznosti as Array).size()
			var cols := _choice_cols()
			if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
				if cols < n:
					choice_sel = (choice_sel - cols + n) % n
				_render_choices()
			elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
				if cols < n:
					choice_sel = (choice_sel + cols) % n
				_render_choices()
			elif event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
				choice_sel = (choice_sel - 1 + n) % n
				_render_choices()
			elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
				choice_sel = (choice_sel + 1) % n
				_render_choices()
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode >= KEY_1 and event.keycode < KEY_1 + n:
				choice_sel = event.keycode - KEY_1
				_render_choices()
				get_viewport().set_input_as_handled()
				_answer(choice_sel)
				return
			elif confirm:
				get_viewport().set_input_as_handled()
				_answer(choice_sel)
				return
			else:
				return
			get_viewport().set_input_as_handled()
		"poradie":
			var n := por_pool.size()
			if n == 0:
				return
			if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
				choice_sel = (choice_sel - 1 + n) % n
			elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
				choice_sel = (choice_sel + 1) % n
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_BACKSPACE:
				if not por_done.is_empty():
					por_pool.insert(mini(choice_sel, por_pool.size()), por_done.pop_back())
			elif confirm:
				get_viewport().set_input_as_handled()
				por_done.append(por_pool[choice_sel])
				por_pool.remove_at(choice_sel)
				choice_sel = mini(choice_sel, maxi(0, por_pool.size() - 1))
				if por_pool.is_empty():
					var parts := PackedStringArray()
					for v in por_done:
						parts.append(str(v))
					_answer(";".join(parts))
					return
			else:
				return
			_render_poradie()
			get_viewport().set_input_as_handled()
		"zamok":
			var n := lock_d.size() + 1
			var up: bool = event.is_action_pressed("ui_up", true) or event.is_action_pressed("move_up", true)
			var down: bool = event.is_action_pressed("ui_down", true) or event.is_action_pressed("move_down", true)
			if event.is_action_pressed("ui_left") or event.is_action_pressed("move_left"):
				lock_sel = (lock_sel - 1 + n) % n
			elif event.is_action_pressed("ui_right") or event.is_action_pressed("move_right"):
				lock_sel = (lock_sel + 1) % n
			elif up or down:
				if lock_sel == 0:
					lock_neg = not lock_neg
				else:
					lock_d[lock_sel - 1] = (int(lock_d[lock_sel - 1]) + (1 if up else -1) + 10) % 10
			elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_MINUS:
				lock_neg = not lock_neg
			elif event is InputEventKey and event.pressed and not event.echo \
					and event.keycode >= KEY_0 and event.keycode <= KEY_9 and lock_sel > 0:
				lock_d[lock_sel - 1] = event.keycode - KEY_0
				lock_sel = mini(lock_sel + 1, n - 1)
			elif confirm:
				get_viewport().set_input_as_handled()
				_answer(_lock_value())
				return
			else:
				return
			_render_zamok()
			get_viewport().set_input_as_handled()
		"os":
			if event.is_action_pressed("ui_left", true) or event.is_action_pressed("move_left", true):
				axis.move(-1)
			elif event.is_action_pressed("ui_right", true) or event.is_action_pressed("move_right", true):
				axis.move(1)
			elif confirm:
				get_viewport().set_input_as_handled()
				_answer(axis.value)
				return
			else:
				return
			get_viewport().set_input_as_handled()


# ------------------------------------------------------------------ minihry

## Rýchlopočty: 60 s, náhodné otázky z tém, ktoré hráč už prebral.
func start_quiz() -> void:
	ch_pool = []
	for q in Game.data.hlavne:
		var qid := int(q.id)
		if qid in Game.solved_main or (Game.solved_main.is_empty() and qid == 1):
			for o in q.otazky:
				var c: Dictionary = o.duplicate()
				c["tema"] = "h%d" % qid
				ch_pool.append(c)
	ch_kind = "pocty"
	ch_time = 60.0
	_start_challenge()


## Ryby s Ondrejom: 5 pokusov, hĺbku ryby treba vypočítať a nastaviť na osi.
func start_fishing() -> void:
	ch_kind = "ryby"
	ch_time = 0.0
	_start_challenge()


func _start_challenge() -> void:
	ch_score = 0
	ch_round = 0
	ch_note = ""
	_next_challenge()


func _next_challenge() -> void:
	ch_round += 1
	if ch_kind == "ryby" and ch_round > 5:
		_end_challenge()
		return
	if ch_kind == "pocty":
		var raw: Dictionary = ch_pool.pick_random()
		var p: Array = ZAD.priprav(raw)
		cur_q = p[0] if p.size() == 1 else raw
	else:
		cur_q = _fish_question()
	mode = "challenge"
	Game.ui_busy = true
	_render_dots()
	owl_icon.hide()
	axis.placed = []
	_render_challenge()
	_setup_widgets(cur_q, "R" if ch_kind == "ryby" else "A")
	panel.show()


func _render_challenge() -> void:
	var head := ""
	if ch_kind == "pocty":
		head = "RÝCHLOPOČTY   ·   čas: %d s   ·   body: %d" % [ceili(ch_time), ch_score]
	else:
		head = "RYBY S ONDREJOM   ·   pokus %d / 5   ·   ulovené: %d" % [mini(ch_round, 5), ch_score]
	q_name.text = "RÝCHLOPOČTY" if ch_kind == "pocty" else "RYBY S ONDREJOM"
	label.text = head + (("\n" + ch_note) if ch_note != "" else "")
	label.visible = true
	q_label.text = _q_text(cur_q, 0)


func _process(delta: float) -> void:
	if arena and arena.visible and enemy_frames.is_empty():
		sym_t += delta
		var c := enemy_pos + ar_enemy.size / 2.0 - Vector2(3, 6)
		for i in ar_syms.size():
			var a := sym_t * 1.6 + i * TAU / 4.0
			(ar_syms[i] as Label).position = c + Vector2(cos(a) * 30.0, sin(a) * 12.0 - 4.0)
			(ar_syms[i] as Label).visible = true
	elif not ar_syms.is_empty() and (ar_syms[0] as Label).visible:
		for sl in ar_syms:
			(sl as Label).hide()
	if mode == "challenge" and ch_kind == "pocty":
		ch_time -= delta
		if ch_time <= 0.0:
			_end_challenge()
		else:
			_render_challenge()


func _challenge_answer(ans) -> void:
	var t: Dictionary = Game.data.texty
	if _check(cur_q, ans):
		Zvuky.play("spravne")
		ch_score += 1
		ch_note = str(t.ryby_ulovena) if ch_kind == "ryby" else "Správne! +1"
	else:
		Zvuky.play("nespravne")
		if ch_kind == "ryby":
			ch_note = str(t.ryby_usla) % _answer_text(cur_q)
		else:
			ch_note = "Nie, správne je %s." % _answer_text(cur_q)
			Game.note_mistake("", str(cur_q.get("tema", "")))
	_next_challenge()


func _end_challenge() -> void:
	if mode != "challenge":
		return
	var t: Dictionary = Game.data.texty
	var lines: Array = []
	var record := false
	if ch_kind == "pocty":
		record = ch_score > Game.rekord_pocty
		Game.rekord_pocty = maxi(Game.rekord_pocty, ch_score)
		lines.append(str(t.pocty_koniec) % [ch_score, Game.rekord_pocty])
	else:
		record = ch_score > Game.rekord_ryby
		Game.rekord_ryby = maxi(Game.rekord_ryby, ch_score)
		if ch_note != "":
			lines.append(ch_note)
		lines.append(str(t.ryby_koniec) % [ch_score, Game.rekord_ryby])
	if record and ch_score > 0:
		lines.append(t.pocty_novy)
		Zvuky.ohnostroj(3)
	else:
		Zvuky.play("uloha")
	input.release_focus()
	mode = ""
	Game.save_game()
	show_messages(lines)


static func _answer_text(st: Dictionary) -> String:
	if str(st.typ) == "volba":
		return str(st.moznosti[int(st.odpoved)])
	if str(st.typ) == "os":
		return _num(st.odpoved)
	return str(st.odpoved).replace("-", "−").replace(".", ",").replace(";", "; ")


## Náhodná rybárska úloha s výsledkom medzi −15 a −1.
func _fish_question() -> Dictionary:
	var ryby := ["Kapor", "Šťuka", "Sumec", "Pstruh", "Lieň", "Zubáč"]
	var r: String = ryby.pick_random()
	var q := ""
	var v := 0
	match randi() % 4:
		0:
			var d := -randi_range(4, 15)
			var u := randi_range(1, -d - 1)
			q = "%s pláva v hĺbke %s m a vyplával o %d m vyššie." % [r, _num(d), u]
			v = d + u
		1:
			var d := -randi_range(2, 10)
			var k := randi_range(1, 15 + d)
			q = "%s je o %d m hlbšie ako kapor, ktorý je v hĺbke %s m." % [r, k, _num(d)]
			v = d - k
		2:
			var a := -randi_range(2, 8)
			var b := -randi_range(1, 6)
			q = "%s je v hĺbke (%s) + (%s) m." % [r, _num(a), _num(b)]
			v = a + b
		_:
			var a := -randi_range(1, 7)
			q = "%s je dvakrát hlbšie ako bójka v hĺbke %s m. (2 · (%s))" % [r, _num(a), _num(a)]
			v = 2 * a
	return {"typ": "os", "otazka": q + " Nastav navijak na hĺbku ryby.", "odpoved": v, "min": -15, "max": 0, "krok": 1}
