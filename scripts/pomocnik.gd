extends Node2D
## Pomocník Sovička Mudrlinka – lieta za Marekom.
## Na stlačenie H (mimo rozhovoru) povie, kam ísť ďalej, a na chvíľu ukáže smer:
##  - šípka pri hráčovi (8 smerov ako kompas, pripevnená k hráčovi, aby sa netriasla),
##  - značka nad cieľom.
## Všetko stojí pokojne na celých pixeloch; Sovička len raz za čas zamáva krídlami.

const SHOW_TIME := 12.0
const OFFSET := Vector2(-18, -22)   # Sovička je vždy vľavo nad Marekom
const FOLLOW := 18.0                # ako rýchlo dobieha hráča
const ARROW := Color("ffd84a")
const INK := Color("2b1d2e")

var spr: Sprite2D
var t := 0.0
var fpos := Vector2.ZERO            # presná poloha; na obrazovku ide zaokrúhlená na pixely
var snapped := false
var target := Vector2.ZERO          # svetová pozícia cieľa (px)
var show_left := 0.0
var arrow: Sipka
var marker: Znacka


func _ready() -> void:
	add_to_group("pomocnik")
	z_index = 20
	spr = Sprite2D.new()
	spr.texture = load("res://assets/sprites/sovicka.png")
	spr.hframes = 2
	add_child(spr)
	marker = Znacka.new()
	marker.z_index = 20
	marker.visible = false
	get_parent().add_child.call_deferred(marker)


func _process(delta: float) -> void:
	var p = Game.player
	if p == null or not is_instance_valid(p):
		return
	t += delta
	if arrow == null:
		arrow = Sipka.new()
		arrow.z_index = 20
		arrow.visible = false
		p.add_child(arrow)       # šípka sa hýbe presne s hráčom
	# Sovička plynule dobieha hráča, ale kreslí sa na celé pixely (žiadne chvenie)
	var want: Vector2 = p.global_position + OFFSET
	if not snapped:
		fpos = want
		snapped = true
	fpos = fpos.lerp(want, minf(1.0, delta * FOLLOW))
	global_position = fpos.round()
	# krídla: väčšinu času pokoj, každé 4 s krátke zamávanie (0,3 s)
	spr.frame = 1 if fmod(t, 4.0) > 3.7 else 0
	# ukazovanie cieľa
	if show_left > 0.0:
		show_left -= delta
		var on := show_left > 0.0
		arrow.visible = on
		marker.visible = on
		arrow.update_dir(target - p.global_position)
		marker.global_position = target.round()


## Volá dialog.gd po stlačení H.
func ukaz_ciel() -> void:
	var tgt := Game.next_target()
	var tx: Dictionary = Game.data.texty
	var text := ""
	if Game.building_id == "":
		target = Vector2(tgt.bod * 16) + Vector2(8, 8)
		text = str(tx.pomocnik_ciel) % tgt.nazov
	elif tgt.budova == Game.building_id:
		var who := Game.person(tgt.postava)
		text = str(tx.pomocnik_tu) % who.get("meno", "")
		target = global_position
		for n in get_tree().get_nodes_in_group("interactable"):
			if n.get("postava_id") == tgt.postava:
				target = n.global_position
	else:
		text = str(tx.pomocnik_von) % tgt.nazov
		var room = get_tree().get_first_node_in_group("interier")
		if room:
			target = room.exit_world_pos()
	var lines: Array = [text]
	var weak := Game.weakest_topic()
	if weak != "":
		lines.append(str(tx.trening_ponuka) % Game.topic_name(weak))
	Game.dialog.helper_say(lines, func(): show_left = SHOW_TIME)


## Šípka pri hráčovi: ukazuje jeden z 8 smerov a stojí pokojne.
class Sipka extends Node2D:
	var dir := Vector2.ZERO
	var near := false

	func update_dir(d: Vector2) -> void:
		var nn := d.length() < 28.0
		var nd := Vector2.from_angle(snappedf(d.angle(), PI / 4.0))
		if not nd.is_equal_approx(dir) or nn != near:
			dir = nd
			near = nn
			queue_redraw()

	func _draw() -> void:
		if near or dir == Vector2.ZERO:
			return
		var perp := Vector2(-dir.y, dir.x)
		var c := (dir * 20.0 + Vector2(0, -6)).round()
		var pts := PackedVector2Array([
			c + dir * 7.0, c + perp * 5.0, c + perp * 2.0, c - dir * 5.0 + perp * 2.0,
			c - dir * 5.0 - perp * 2.0, c - perp * 2.0, c - perp * 5.0])
		for i in pts.size():
			pts[i] = pts[i].round()
		draw_colored_polygon(pts, Color("ffd84a"))
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, Color("2b1d2e"), 1.0)


## Značka nad cieľom.
class Znacka extends Node2D:
	func _draw() -> void:
		var y := -20.0
		var tri := PackedVector2Array([Vector2(-5, y - 7), Vector2(5, y - 7), Vector2(0, y)])
		draw_colored_polygon(tri, Color("ffd84a"))
		draw_polyline(PackedVector2Array([tri[0], tri[1], tri[2], tri[0]]), Color("2b1d2e"), 1.0)
