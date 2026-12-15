extends RefCounted
## Spôsob zadania otázky. Otázky v ulohy.json sa nemenia – podľa toho, aká je otázka,
## sa hráčovi ukáže zábavnejšie zadanie:
##   "poradie" – zoraďovanie kartičiek s číslami
##   "volba"   – výber z viacerých možností (aj s typickými chybami, napr. opačné znamienko);
##               s "riadok": true ako dve veľké tlačidlá (Platí / Neplatí, znamienko + / −)
##   "text"    – dopísanie výsledku alebo chýbajúceho čísla v príklade (doplnenie)
##   "os"      – nastavenie bodu na číselnej osi (teploty, hĺbky, poschodia, …)
##   "zamok"   – kódový zámok s kolieskami (Kód zámku)
##   viac krokov – dlhý príklad sa rozdelí: najprv zátvorka, potom celý príklad
## Vráti pole čiastkových otázok (väčšinou jednu).

const OPS := ["+", "-", "*", "/"]


static func priprav(st: Dictionary) -> Array:
	if str(st.get("typ", "text")) != "text":
		return [st]
	var q := str(st.get("otazka", ""))
	var ans := str(st.get("odpoved", ""))
	var low := q.to_lower()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(q)
	var nums_q := cisla(q)
	var want := cisla(ans)
	if want.is_empty():
		return [st]

	# A) zoraďovanie kartičiek
	if want.size() > 1 and st.get("poradie", true) and "zoraď" in low:
		var cards: Array = want.duplicate()
		var tries := 0
		while cards == want and tries < 10:
			_zamiesaj(cards, rng)
			tries += 1
		var t := _bez(q, ["\nOddeľ bodkočiarkou.", " Oddeľ bodkočiarkou.", "Oddeľ bodkočiarkou."])
		return [_kopia(st, {"typ": "poradie", "otazka": t, "karty": cards, "odpoved": ans})]

	# B) dvojica čísel (napr. |x| = 10)
	if want.size() == 2 and not st.get("poradie", true):
		var x1: float = minf(want[0], want[1])
		var x2: float = maxf(want[0], want[1])
		var opts: Array = ["%s a %s" % [cislo(x1), cislo(x2)], cislo(x2), cislo(x1), "0 a %s" % cislo(x2)]
		var order: Array = [0, 1, 2, 3]
		_zamiesaj(order, rng)
		var mo_b: Array = []
		for i in order:
			mo_b.append(opts[i])
		var t_b := _bez(q, [" Napíš obe, oddeľ bodkočiarkou.", "Napíš obe, oddeľ bodkočiarkou."])
		return [_kopia(st, {"typ": "volba", "otazka": t_b, "moznosti": mo_b, "odpoved": order.find(0)})]

	if want.size() != 1:
		return [st]
	var a: float = want[0]
	var cele := absf(a - roundf(a)) < 0.000001

	# C) najmenšie / najväčšie zo zoznamu čísel
	var re_naj := RegEx.new()
	re_naj.compile("najmen|najväč|najniž|najvyš|najhlb|najplyt")
	if re_naj.search(low) != null and not ("o koľko" in low):
		var uniq: Array = []
		for n in nums_q:
			if not _obsahuje(uniq, n):
				uniq.append(n)
		if uniq.size() >= 3 and _obsahuje(uniq, a):
			var mo_c: Array = []
			var ok := 0
			for i in uniq.size():
				mo_c.append(cislo(uniq[i]))
				if absf(uniq[i] - a) < 0.000001:
					ok = i
			return [_kopia(st, {"typ": "volba", "moznosti": mo_c, "odpoved": ok})]

	# D/E) dlhý príklad -> kroky (pri kóde zámku na konci zámok)
	var re_ex := RegEx.new()
	re_ex.compile("([−\\-\\d(\\[][^=?]*?)\\s*=\\s*\\?")
	var m := re_ex.search(q)
	if m != null and not ("|" in q):
		var expr := m.get_string(1)
		var zamok: bool = "zámku" in low
		if zamok and ":" in expr:
			expr = expr.substr(expr.find(":") + 1)
		var res := rozdel(expr, a)
		if not res.is_empty():
			var out: Array = []
			var kroky: Array = res.kroky
			for k in kroky:
				var v := _volba(st, float(k[1]), rng, "Najprv vypočítaj zátvorku: %s = ?" % k[0])
				v["napoveda"] = "Najprv počítame to, čo je v zátvorke."
				v["vysvetlenie"] = "%s = %s. %s" % [k[0], cislo(float(k[1])), str(st.get("vysvetlenie", ""))]
				out.append(v)
			if zamok and cele:
				out.append(_kopia(st, {"typ": "zamok", "otazka": "Teraz nastav celý kód: %s = ?" % res.koniec,
					"cifry": maxi(2, str(absi(int(roundf(a)))).length()), "odpoved": a}))
			else:
				out.append(_kopia(st, {"typ": "text", "otazka": "Teraz celý príklad: %s = ?" % res.koniec}))
			return out

	# jednoduchý príklad „a op b = ?“ -> doplnenie, platí/neplatí alebo znamienko
	var re_ab := RegEx.new()
	re_ab.compile("^\\s*(\\(?[−-]?\\d+(?:[.,]\\d+)?\\)?)\\s*([+−\\-·:])\\s*(\\(?[−-]?\\d+(?:[.,]\\d+)?\\)?)\\s*=\\s*\\?\\s*$")
	var mab := re_ab.search(q)
	if mab != null:
		var s1 := mab.get_string(1)
		var op := mab.get_string(2)
		var s2 := mab.get_string(3)
		var v1: float = cisla(s1)[0]
		var v2: float = cisla(s2)[0]
		var vyraz := "%s %s %s" % [s1, op, s2]
		var nas: bool = op == "·" or op == ":"
		var r := rng.randf()
		if nas and a != 0.0 and r < 0.3:
			return [_kopia(st, {"typ": "volba", "riadok": true,
				"otazka": "Aké znamienko má výsledok?   %s = [?] %s" % [vyraz, cislo(absf(a))],
				"moznosti": ["+  kladné", "−  záporné"], "odpoved": 0 if a > 0 else 1,
				"napoveda": "Rovnaké znamienka dajú plus, rôzne znamienka dajú mínus."})]
		var dvojznacne: bool = nas and (v1 == 0.0 or v2 == 0.0)
		if r < 0.65 and not dvojznacne:
			var prve := rng.randf() < 0.4
			var t2 := ("[?] %s %s = %s" % [op, s2, cislo(a)]) if prve else ("%s %s [?] = %s" % [s1, op, cislo(a)])
			return [_kopia(st, {"typ": "text", "doplnenie": true,
				"otazka": "Doplň chýbajúce číslo:   " + t2, "odpoved": str(v1 if prve else v2),
				"vysvetlenie": "%s = %s, preto chýba číslo %s. %s" % [vyraz, cislo(a), cislo(v1 if prve else v2), str(st.get("vysvetlenie", ""))]})]
		if r < 0.85:
			return [_plati(st, a, rng, "%s = %s" % [vyraz, "%s"])]

	# F) číselná os – teploty, hĺbky, poschodia, účty (niekedy dopísanie)
	var re_ctx := RegEx.new()
	re_ctx.compile("°C|hĺbk|poschod|výťah|sond|teplot|hladin|nad morom|účte|kart")
	if cele and re_ctx.search(q) != null and rng.randf() < 0.6:
		var lo := minf(a, 0.0)
		var hi := maxf(a, 0.0)
		var male := true
		for n in nums_q:
			if absf(n) > 40:
				male = false
			lo = minf(lo, n)
			hi = maxf(hi, n)
		lo -= 2
		hi += 2
		if male and hi - lo <= 24:
			return [_kopia(st, {"typ": "os", "odpoved": a, "min": lo, "max": hi, "krok": 1})]
	if cele and "políčok" in low and rng.randf() < 0.6:
		return [_kopia(st, {"typ": "os", "odpoved": a, "min": 0, "max": maxf(12, a + 2), "krok": 1})]

	# G) ostatné – mix: výber, platí/neplatí, dopísanie
	var r2 := rng.randf()
	if r2 < 0.4:
		return [_volba(st, a, rng)]
	if r2 < 0.6 and not ("magický" in low):
		return [_plati(st, a, rng, q.strip_edges().replace("%", "%%") + "\nSpolužiak tvrdí, že výsledok je %s.")]
	return [st]


# ------------------------------------------------------------------ pomocné

static func cisla(text: String) -> Array:
	var t := text.replace("−", "-").replace("–", "-")
	var r := RegEx.new()
	r.compile("[-+]?\\s*\\d+(?:[.,]\\d+)?")
	var out: Array = []
	for mm in r.search_all(t):
		out.append(mm.get_string().replace(" ", "").replace(",", ".").to_float())
	return out


static func cislo(n) -> String:
	var v := float(n)
	var t := str(int(roundf(v))) if absf(v - roundf(v)) < 0.000001 else str(v).replace(".", ",")
	return t.replace("-", "−")


static func _kopia(st: Dictionary, zmeny: Dictionary) -> Dictionary:
	var d := st.duplicate()
	for k in zmeny:
		d[k] = zmeny[k]
	return d


static func _bez(text: String, casti: Array) -> String:
	var t := text
	for c in casti:
		t = t.replace(str(c), "")
	return t.strip_edges()


static func _obsahuje(arr: Array, v: float) -> bool:
	for x in arr:
		if absf(float(x) - v) < 0.000001:
			return true
	return false


static func _zamiesaj(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


## Platí / neplatí: ukáže správny alebo nesprávny výsledok, hráč rozhodne.
## vzor obsahuje %s na mieste výsledku.
static func _plati(st: Dictionary, a: float, rng: RandomNumberGenerator, vzor: String) -> Dictionary:
	var spravne := rng.randf() < 0.5
	var ukaz := a
	if not spravne:
		var r: Array = _rusive(a, rng)
		ukaz = float(r[0])
	return _kopia(st, {"typ": "volba", "riadok": true, "otazka": "Platí to?   " + (vzor % cislo(ukaz)),
		"moznosti": ["Áno, platí", "Nie, neplatí"], "odpoved": 0 if spravne else 1})


## Rušivé (nesprávne) výsledky: opačné znamienko a čísla blízko výsledku.
static func _rusive(a: float, rng: RandomNumberGenerator) -> Array:
	var c: Array = []
	if a != 0.0:
		c.append(-a)
	var s := 1.0 if absf(a - roundf(a)) < 0.000001 else 0.5
	var rest: Array = [a + s, a - s, a + 2 * s, a - 2 * s, -a + s, -a - s, a + 10, a - 10]
	_zamiesaj(rest, rng)
	for x in rest:
		if c.size() >= 3:
			break
		if not _obsahuje(c, x) and absf(x - a) > 0.000001:
			c.append(x)
	return c


## Výber z 4 možností: správna, opačné znamienko a čísla blízko výsledku.
static func _volba(st: Dictionary, a: float, rng: RandomNumberGenerator, text := "") -> Dictionary:
	var c: Array = _rusive(a, rng)
	var opts: Array = [a]
	opts.append_array(c)
	_zamiesaj(opts, rng)
	var mo: Array = []
	var ok := 0
	for i in opts.size():
		mo.append(cislo(opts[i]))
		if absf(float(opts[i]) - a) < 0.000001:
			ok = i
	var z := {"typ": "volba", "moznosti": mo, "odpoved": ok}
	if text != "":
		z["otazka"] = text
	return _kopia(st, z)


# ------------------------------------------------------------------ výrazy

## Rozdelí výraz na kroky. Vráti {kroky: [[text zátvorky, hodnota], ...], koniec: text}
## alebo {}, ak sa výraz rozdeliť nedá (alebo nevyjde zadaný výsledok).
static func rozdel(expr: String, want: float) -> Dictionary:
	var ts := _tokeny(expr)
	if ts.is_empty():
		return {}
	ts = _rozbal(ts)
	var kroky: Array = []
	for _i in 4:
		var g := _zatvorka(ts)
		if g.is_empty():
			break
		var val = _vypocitaj(ts.slice(g[0] + 1, g[1]))
		if val == null:
			return {}
		kroky.append([_text(ts.slice(g[0], g[1] + 1)), float(val)])
		var nove: Array = ts.slice(0, g[0])
		nove.append(float(val))
		nove.append_array(ts.slice(g[1] + 1))
		ts = _rozbal(nove)
	var fin = _vypocitaj(ts)
	if fin == null or kroky.is_empty() or absf(float(fin) - want) > 0.000001:
		return {}
	return {"kroky": kroky, "koniec": _text(ts)}


static func _tokeny(e0: String) -> Array:
	var e := e0.replace("−", "-").replace("–", "-").replace("·", "*").replace(":", "/").replace(" ", "")
	var ts: Array = []
	var i := 0
	while i < e.length():
		var c := e[i]
		var unarny: bool = c == "-" and i + 1 < e.length() and e[i + 1].is_valid_int() \
			and (ts.is_empty() or (ts[-1] is String and ts[-1] in ["(", "[", "+", "-", "*", "/"]))
		if c.is_valid_int() or unarny:
			var j := i + 1
			while j < e.length() and (e[j].is_valid_int() or e[j] == "." or e[j] == ","):
				j += 1
			ts.append(e.substr(i, j - i).replace(",", ".").to_float())
			i = j
		elif c in ["(", ")", "[", "]", "+", "-", "*", "/"]:
			ts.append(c)
			i += 1
		else:
			return []
	return ts


## (−5) -> −5
static func _rozbal(ts0: Array) -> Array:
	var ts := ts0.duplicate()
	var zmena := true
	while zmena:
		zmena = false
		for i in range(ts.size() - 2):
			if ts[i] is String and ts[i] in ["(", "["] and ts[i + 1] is float \
					and ts[i + 2] is String and ts[i + 2] in [")", "]"]:
				var v: float = ts[i + 1]
				ts = ts.slice(0, i) + [v] + ts.slice(i + 3)
				zmena = true
				break
	return ts


## Najvnútornejšia zátvorka, v ktorej je ešte čo počítať. Vráti [otvor, zatvor] alebo [].
static func _zatvorka(ts: Array) -> Array:
	for i in ts.size():
		if ts[i] is String and ts[i] in ["(", "["]:
			for j in range(i + 1, ts.size()):
				if ts[j] is String and ts[j] in ["(", "["]:
					break
				if ts[j] is String and ts[j] in [")", "]"]:
					for x in ts.slice(i + 1, j):
						if x is String and x in OPS:
							return [i, j]
					break
	return []


static func _vypocitaj(ts0: Array):
	var ts := ts0.duplicate()
	for skupina in [["*", "/"], ["+", "-"]]:
		var i := 0
		while i < ts.size():
			if ts[i] is String and ts[i] in skupina:
				if i == 0 or i + 1 >= ts.size() or not (ts[i - 1] is float) or not (ts[i + 1] is float):
					return null
				var x: float = ts[i - 1]
				var y: float = ts[i + 1]
				var r := 0.0
				match ts[i]:
					"*": r = x * y
					"/":
						if y == 0.0:
							return null
						r = x / y
					"+": r = x + y
					_: r = x - y
				ts = ts.slice(0, i - 1) + [r] + ts.slice(i + 2)
				i -= 1
			else:
				i += 1
	if ts.size() == 1 and ts[0] is float:
		return ts[0]
	return null


static func _text(ts: Array) -> String:
	var s := ""
	for k in ts.size():
		var t = ts[k]
		if t is float:
			var prev = ts[k - 1] if k > 0 else null
			if t < 0 and prev is String and prev in OPS:
				s += "(" + cislo(t) + ")"
			else:
				s += cislo(t)
		elif t in OPS:
			s += {"+": " + ", "-": " − ", "*": " · ", "/": " : "}[t]
		else:
			s += str(t)
	return s
