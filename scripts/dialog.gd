extends CanvasLayer
## Dialógové okno, otázky (text / výber / číselná os), HUD, zápisník a záverečná obrazovka.
## Celé UI sa skladá v kóde.

const INK := Color("2b1d2e")
const PAPER := Color("f8f8f0")
const ACCENT := Color("3d6fc4")
const GREY := Color("7a6a7e")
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

	hud = _outlined_label(Vector2(4, 2))
	goal = _outlined_label(Vector2(4, 11))
	coords = _outlined_label(Vector2(4, 20))
	coords.add_theme_font_size_override("font_size", 7)
	coords.add_theme_color_override("font_color", Color("ffd84a"))
	goal.add_theme_font_size_override("font_size", 6)
	prompt = _outlined_label(Vector2(0, 0))
	prompt.add_theme_font_size_override("font_size", 6)
	prompt.anchor_left = 1.0
	prompt.anchor_right = 1.0
	prompt.offset_left = -150
	prompt.offset_right = -4
	prompt.offset_top = 2
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	toast = _outlined_label(Vector2(0, 26))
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

	label = Label.new()
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)

	choices = VBoxContainer.new()
	choices.add_theme_constant_override("separation", 0)
	box.add_child(choices)

	axis = NumberLine.new()
	box.add_child(axis)

	var row := HBoxContainer.new()
	box.add_child(row)
	input = LineEdit.new()
	input.placeholder_text = "výsledok"
	input.custom_minimum_size = Vector2(110, 14)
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


func _box(bg: Color, border: Color, w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(w)
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(5)
	return sb


func _update_hud() -> void:
	hud.text = "Indície: %d / %d   ·   Hviezdičky: %d" % [Game.solved_main.size(), Game.MAIN_COUNT, Game.total_stars()]
	update_coords()
	goal.text = "Cieľ: " + Game.goal_text() + "   ·   [H] Sovička   ·   [T] tréning"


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


static func _num(n) -> String:
	var v := float(n)
	var t := str(int(v)) if is_equal_approx(v, roundf(v)) else str(v).replace(".", ",")
	return t.replace("-", "−")


func fade_out() -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.2)
	await tw.finished


func set_prompt(text: String) -> void:
	prompt.text = ("[E] " + text) if text != "" else ""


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
	input.visible = kind == "text"
	choices.visible = kind == "volba"
	axis.visible = kind == "os"
	input.get_parent().visible = true


func close() -> void:
	mode = ""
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
	_show_step("" if step == 0 else "(Pokračujeme tam, kde sme skončili.)")


## Body na osi sa volajú A, B, C… podľa poradia otázky ({P} v texte otázky).
func _point_name(i: int) -> String:
	return "ABCDEFGH"[i % 8]


func _q_text(st: Dictionary, i: int) -> String:
	return str(st.otazka).replace("{P}", _point_name(i))


func _show_step(extra: String, show_hint := false) -> void:
	var st: Dictionary = steps[step]
	cur_q = st
	mode = "question"
	Game.ui_busy = true
	owl_icon.visible = show_hint or speaker == str(Game.data.texty.get("pomocnik_meno", ""))
	hint_shown = show_hint
	var txt := "%s: %s\n" % [speaker, quest.uvod]
	if extra != "":
		txt += extra + "\n"
	txt += ("(%d/%d) " % [step + 1, steps.size()] if steps.size() > 1 else "") + _q_text(st, step)
	if (show_hint or Game.has_flag("napoveda")) and str(st.get("napoveda", "")) != "":
		txt += "\n%s: %s" % [Game.data.texty.get("pomocnik_meno", "Sovička"), st.napoveda]
	label.text = txt
	_setup_widgets(st, _point_name(step), " · H = nápoveda")
	panel.show()


func _setup_widgets(st: Dictionary, point: String, extra_keys := "") -> void:
	match str(st.typ):
		"volba":
			_show_widgets("volba")
			input.hide()
			choice_sel = 0
			_render_choices()
			hint.text = "↑↓ alebo 1–%d · E/Enter = vybrať%s · Esc = zavrieť" % [(st.moznosti as Array).size(), extra_keys]
		"os":
			_show_widgets("os")
			input.hide()
			axis.setup(float(st.get("min", -5)), float(st.get("max", 5)), float(st.get("krok", 0.5)), point)
			hint.text = "←→ posúvaj bod · E/Enter = potvrdiť%s · Esc = zavrieť" % extra_keys
		_:
			_show_widgets("text")
			input.text = ""
			input.placeholder_text = "výsledok (viac čísel oddeľ ;)" if ";" in str(st.odpoved) else "výsledok"
			hint.text = "Enter = odpovedať%s · Esc = zavrieť" % extra_keys
			input.grab_focus.call_deferred()


func _render_choices() -> void:
	for c in choices.get_children():
		c.queue_free()
	var st: Dictionary = cur_q
	var opts: Array = st.moznosti
	for i in opts.size():
		var l := Label.new()
		var sel := i == choice_sel
		l.text = ("> " if sel else "   ") + "%d) %s" % [i + 1, opts[i]]
		l.add_theme_color_override("font_color", ACCENT if sel else INK)
		choices.add_child(l)


func _on_submit(text: String) -> void:
	if (mode != "question" and mode != "challenge") or str(cur_q.get("typ", "")) != "text":
		return
	_answer(text)


func _answer(ans) -> void:
	if mode == "challenge":
		_challenge_answer(ans)
		return
	var st: Dictionary = steps[step]
	if _check(st, ans):
		if str(st.typ) == "os":
			axis.placed.append([_point_name(step), float(st.odpoved)])
		step += 1
		if step < steps.size():
			Zvuky.play("spravne")
		if step >= steps.size():
			Game.step_progress.erase(quest_key)
			input.release_focus()
			var cb := on_success
			close()
			cb.call()
		else:
			Game.step_progress[quest_key] = step
			_show_step(Game.data.texty.spravne)
	else:
		# Sovička vysvetlí postup aj výsledok a potom dá inú otázku z toho istého zásobníka
		var t: Dictionary = Game.data.texty
		Zvuky.play("nespravne")
		Game.note_mistake(quest_key, str(quest.get("tema", "")))
		var expl := str(st.get("vysvetlenie", st.get("napoveda", "")))
		var lines: Array = ["%s\n%s" % [t.get("pomocnik_zle", "Ukážem ti, ako na to:"), expl]]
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
			steps[step] = Game.replace_question(q, key, step)
			Game.save_game()
			_show_step(t.get("pomocnik_nova", "Skús podobnú otázku.")))


func _check(st: Dictionary, ans) -> bool:
	match str(st.typ):
		"volba":
			return int(ans) == int(st.odpoved)
		"os":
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
	notebook.offset_top = 6
	notebook.offset_bottom = -6
	notebook.add_theme_stylebox_override("panel", _box(Color("fbf3dc"), INK, 2))
	root.add_child(notebook)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	notebook.add_child(v)
	nb_title = Label.new()
	nb_title.add_theme_font_size_override("font_size", 8)
	v.add_child(nb_title)
	nb_grid = GridContainer.new()
	nb_grid.columns = 3
	nb_grid.add_theme_constant_override("h_separation", 6)
	nb_grid.add_theme_constant_override("v_separation", 0)
	v.add_child(nb_grid)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	nb_footer = Label.new()
	nb_footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	nb_footer.add_theme_font_size_override("font_size", 6)
	nb_footer.add_theme_color_override("font_color", GREY)
	v.add_child(nb_footer)
	notebook.hide()


func _nb_cell(text: String, w: int, color := INK) -> void:
	var l := Label.new()
	l.text = text
	l.custom_minimum_size.x = w
	l.add_theme_font_size_override("font_size", 6)
	l.add_theme_color_override("font_color", color)
	l.clip_text = true
	l.custom_minimum_size.y = 8
	nb_grid.add_child(l)


## Bunka so 3 hviezdičkami (n = počet plných, -1 = prázdna bunka).
func _nb_stars(n: int) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 1)
	hb.custom_minimum_size = Vector2(26, 8)
	if n >= 0:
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
	nb_grid.add_child(hb)


func open_notebook(page := 0) -> void:
	nb_page = page if Game.has_flag("kniha_stop") else 0
	# mriežku zakaždým postavíme nanovo, aby sa prepočítali šírky stĺpcov
	var parent := nb_grid.get_parent()
	var idx := nb_grid.get_index()
	nb_grid.queue_free()
	nb_grid = GridContainer.new()
	nb_grid.columns = 4
	nb_grid.add_theme_constant_override("h_separation", 5)
	nb_grid.add_theme_constant_override("v_separation", 0)
	parent.add_child(nb_grid)
	parent.move_child(nb_grid, idx)
	var learned := nb_page == 1
	nb_title.text = "Kniha stôp – čo som sa naučil" if learned else "Zápisník – kde · kto · čo videl"
	for q in Game.data.hlavne:
		var qid := int(q.id)
		var solved := qid in Game.solved_main
		var nxt := qid == Game.next_main_id()
		var col := INK if solved else (ACCENT if nxt else GREY)
		if learned:
			_nb_cell("%d. %s" % [qid, q.zapisnik.kde if solved else "?"], 56, col)
			_nb_cell("", 36, col)
			_nb_cell(str(q.ciastkovy_ciel) if solved else "–", 158, col)
		elif solved:
			var z: Dictionary = q.zapisnik
			_nb_cell("%d. %s" % [qid, z.kde], 56)
			_nb_cell(str(z.kto), 36)
			_nb_cell(str(z.co), 158)
		else:
			_nb_cell("%d. ?" % qid, 56, col)
			_nb_cell("–", 36, col)
			_nb_cell(("(ďalej: %s)" % q.ciel) if nxt else "–", 158, col)
		_nb_stars(int(Game.stars.get("h%d" % qid, 0)) if solved else -1)
	var items: Array = []
	for f in FLAG_NAMES:
		if Game.has_flag(f):
			items.append(FLAG_NAMES[f])
	var keys := "[N] alebo [Esc] zavrieť"
	if Game.has_flag("kniha_stop"):
		keys = "[←→] Zápisník / Kniha stôp · " + keys
	if Game.has_flag("medaila"):
		items.append("zlatá medaila")
	var weak_t := Game.weakest_topic()
	nb_footer.text = ("Hviezdičky: %d / %d · Vedľajšie úlohy: %d / %d · Kosti: %d / %d · Honba: %d / %d\n"
		+ "Rekordy: Rýchlopočty %d, ryby %d / 5 · Výbava: %s\n%s%s") % [
		Game.total_stars(), Game.max_stars(), Game.solved_side.size(), Game.SIDE_COUNT,
		Game.bones.size(), Game.BONES_COUNT, mini(maxi(Game.honba - 1, 0), Game.HONBA_COUNT), Game.HONBA_COUNT,
		Game.rekord_pocty, Game.rekord_ryby, ", ".join(items) if not items.is_empty() else "nič",
		("Na tréning (T): %s · " % Game.topic_name(weak_t)) if weak_t != "" else "", keys]
	mode = "notebook"
	Game.ui_busy = true
	notebook.show()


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
		_show_step("", true)
		input.text = typed
		input.caret_column = typed.length()
		if str(cur_q.typ) == "volba":
			choice_sel = sel
			_render_choices()
		elif str(cur_q.typ) == "os":
			axis.value = val
			axis.queue_redraw()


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
			if event.is_action_pressed("ui_up") or event.is_action_pressed("move_up"):
				choice_sel = (choice_sel - 1 + n) % n
				_render_choices()
			elif event.is_action_pressed("ui_down") or event.is_action_pressed("move_down"):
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
	cur_q = ch_pool.pick_random() if ch_kind == "pocty" else _fish_question()
	mode = "challenge"
	Game.ui_busy = true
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
	label.text = head + (("\n" + ch_note) if ch_note != "" else "") + "\n" + _q_text(cur_q, 0)


func _process(delta: float) -> void:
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
