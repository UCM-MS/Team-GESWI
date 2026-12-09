extends Node
## Zvuky a hudba (autoload "Zvuky"). Súbory sú v assets/zvuky.
## Použitie: Zvuky.play("predmet"), Zvuky.krok("trava"), Zvuky.toggle_music().
## Kláves M zapne / vypne hudbu (nastavenie sa ukladá).

const DIR := "res://assets/zvuky/"
const SFX := {
	"blip": ["blip.mp3", -14.0],
	"spravne": ["spravna_odpoved.wav", -6.0],
	"nespravne": ["nespravna_odpoved.wav", -6.0],
	"uloha": ["uloha_vyriesena.mp3", -4.0],
	"predmet": ["predmet.wav", -6.0],
	"dvere": ["dvere.wav", -8.0],
	"stekot": ["stekot.wav", -4.0],
	"ohnostroj": ["ohnostroj.wav", -10.0],
	"krok_cesta": ["krok_cesta.wav", -12.0],
	"krok_trava": ["krok_trava.wav", -12.0],
	"krok_interier": ["krok_interier.wav", -12.0],
}
const MUSIC := "pesnicka.mp3"
const MUSIC_DB := -16.0
const SETTINGS := "user://zvuk.cfg"
const VOICES := 8

var streams: Dictionary = {}
var players: Array[AudioStreamPlayer] = []
var music: AudioStreamPlayer
var music_on := true
var _next := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for k in SFX:
		var s = load(DIR + SFX[k][0])
		if s:
			streams[k] = s
	for i in VOICES:
		var p := AudioStreamPlayer.new()
		add_child(p)
		players.append(p)
	music = AudioStreamPlayer.new()
	var m = load(DIR + MUSIC)
	if m is AudioStreamMP3:
		m.loop = true
	music.stream = m
	music.volume_db = MUSIC_DB
	add_child(music)
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS) == OK:
		music_on = cfg.get_value("zvuk", "hudba", true)
	if not InputMap.has_action("music"):
		InputMap.add_action("music")
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_M
		InputMap.action_add_event("music", ev)
	if music_on:
		music.play()


## Zahrá krátky zvuk. pitch_var = náhodná odchýlka výšky (kroky znejú prirodzenejšie).
func play(name: String, pitch_var := 0.0) -> void:
	if not streams.has(name):
		return
	var p := players[_next]
	_next = (_next + 1) % VOICES
	p.stream = streams[name]
	p.volume_db = SFX[name][1]
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.play()


## Krok podľa povrchu: "cesta", "trava", "interier".
func krok(povrch: String) -> void:
	play("krok_" + povrch, 0.08)


## Niekoľko výbuchov ohňostroja za sebou.
func ohnostroj(pocet := 4) -> void:
	for i in pocet:
		play("ohnostroj", 0.25)
		await get_tree().create_timer(randf_range(0.25, 0.5)).timeout


func toggle_music() -> void:
	music_on = not music_on
	if music_on:
		music.play()
	else:
		music.stop()
	var cfg := ConfigFile.new()
	cfg.set_value("zvuk", "hudba", music_on)
	cfg.save(SETTINGS)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("music"):
		toggle_music()
		if Game.dialog and is_instance_valid(Game.dialog):
			Game.dialog.show_toast("Hudba: " + ("zapnutá" if music_on else "vypnutá"))
