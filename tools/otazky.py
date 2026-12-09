# Generátor zásobníkov otázok pre hru „Hľadá sa Gabriel“.
# Doplní do data/ulohy.json ku každej úlohe pole "otazky" (20+ otázok) a "pocet" (koľko sa vyberie).
# Každá otázka: typ, otazka, odpoved, napoveda (bez výsledku), vysvetlenie (postup + výsledok).
import json, sys, random
from fractions import Fraction

P = sys.argv[1]
data = json.load(open(f'{P}/data/ulohy.json', encoding='utf-8'))

M = '−'  # typografické mínus na zobrazenie


def f(n):
    """Číslo na zobrazenie: −5, 2,5"""
    if isinstance(n, float) and n.is_integer():
        n = int(n)
    s = str(abs(n)).replace('.', ',')
    return (M + s) if n < 0 else s


def fz(n):
    """Číslo so zátvorkou, ak je záporné: (−5)"""
    return f'({f(n)})' if n < 0 else f(n)


def fs(n):
    """So znamienkom: +4, −18"""
    return ('+' + f(n)) if n > 0 else f(n)


def a(n):
    """Odpoveď do JSON (ASCII)"""
    if isinstance(n, float) and n.is_integer():
        n = int(n)
    return str(n)


def T(otazka, odp, nap, vys, **kw):
    d = {"typ": "text", "otazka": otazka, "odpoved": odp, "napoveda": nap, "vysvetlenie": vys}
    d.update(kw)
    return d


def V(otazka, moznosti, spravna, nap, vys, shuffle=None):
    opts = list(moznosti)
    if shuffle is not None:
        shuffle.shuffle(opts)
    return {"typ": "volba", "otazka": otazka, "moznosti": opts, "odpoved": opts.index(spravna),
            "napoveda": nap, "vysvetlenie": vys}


def uniq(lst, n_min=20):
    out, seen = [], set()
    for q in lst:
        k = q["otazka"]
        if k not in seen:
            seen.add(k)
            out.append(q)
    assert len(out) >= n_min, (len(out), lst[0]["otazka"] if lst else "")
    return out


# ---------------------------------------------------------------- 1. kontext reálneho života
def q1():
    r = random.Random(1)
    out = []
    TEP = ["−18 °C", "+4 °C", "+12 °C"]
    out.append(V("Štítky: −18 °C, +4 °C, +12 °C. Ktorý patrí do MRAZNIČKY?", TEP, "−18 °C",
                 "V mrazničke musí voda zamrznúť.", "Voda mrzne pod nulou, preto do mrazničky patrí jediná záporná teplota: −18 °C."))
    out.append(V("Štítky: −18 °C, +4 °C, +12 °C. Ktorý patrí do CHLADNIČKY?", TEP, "+4 °C",
                 "Chladnička chladí, ale nemrazí.", "V chladničke je trochu nad nulou, aby jedlo nezamrzlo: +4 °C."))
    out.append(V("Štítky: −18 °C, +4 °C, +12 °C. Ktorý patrí do VÝKLADU?", TEP, "+12 °C",
                 "Vo výklade je najteplejšie.", "Výklad sa nechladí, je tam najvyššia z troch teplôt: +12 °C."))
    out.append(V("Čo znamená −18 °C?", ["18 stupňov pod nulou", "18 stupňov nad nulou", "teplomer je pokazený"], "18 stupňov pod nulou",
                 "Čo znamená znamienko mínus pri teplote?", "Mínus pri teplote znamená pod nulou, teda −18 °C je 18 stupňov pod nulou."))
    for k in r.sample(range(2, 26), 6):
        out.append(V(f"Vonku je {k} stupňov pod nulou. Ako to zapíšeš?", [f"{M}{k} °C", f"+{k} °C", f"{k}{M} °C"], f"{M}{k} °C",
                     "Pod nulou = záporné číslo.", f"Pod nulou zapisujeme so znamienkom mínus pred číslom: {M}{k} °C."))
    for k in r.sample(range(3, 60), 4):
        out.append(T(f"Potápač je {k} m pod hladinou jazera. Akým číslom zapíšeš jeho polohu (v m)?", a(-k),
                     "Hladina je nula. Pod ňou sú záporné čísla.", f"Hladina je 0 m, pod ňou sú záporné čísla, preto {M}{k} m."))
    for k in r.sample(range(5, 90, 5), 4):
        out.append(T(f"Máš na účte dlh {k} €. Aký je tvoj zostatok (v €)?", a(-k),
                     "Dlh znamená, že máš menej ako nič.", f"Dlh je menej ako nula, preto zostatok je {M}{k} €."))
    for k in r.sample(range(1, 6), 3):
        out.append(T(f"Výťah stojí na {k}. podzemnom podlaží. Akým číslom je to tlačidlo označené?", a(-k),
                     "Prízemie je 0, podzemné podlažia sú pod ním.", f"Prízemie je 0. Podlažia pod ním majú záporné čísla, takže {M}{k}."))
    for k in r.sample(range(200, 2600, 100), 3):
        out.append(T(f"Vrch má výšku {k} m nad morom. Akým číslom zapíšeš nadmorskú výšku (v m)?", a(k),
                     "Nad morom = kladné číslo.", f"Nad hladinou mora sú kladné čísla: +{k} m, teda {k}."))
    for _ in range(3):
        nums = r.sample([-9, -7, -4, -2, 3, 5, 6, 8], 3)
        neg = [n for n in nums if n < 0]
        if len(neg) != 1:
            nums = [r.choice([-9, -6, -3]), r.choice([2, 4]), r.choice([7, 9])]
            neg = [n for n in nums if n < 0]
        out.append(V(f"Ktoré z čísel {', '.join(f(n) for n in nums)} je záporné?", [f(n) for n in nums], f(neg[0]),
                     "Záporné číslo má pred sebou mínus.", f"Záporné je číslo so znamienkom mínus: {f(neg[0])}.", r))
    return uniq(out)


# ---------------------------------------------------------------- 2. číselná os
def q2():
    out = []
    vals = [x / 2 for x in range(-10, 11)]
    r = random.Random(2)
    r.shuffle(vals)
    for v in vals:
        if v == 0:
            vys = "Nula je presne v strede osi."
        elif not float(v).is_integer():
            lo, hi = int(v) - (1 if v < 0 else 0), int(v) + (0 if v < 0 else 1)
            vys = f"{f(v)} leží presne v strede medzi {f(lo)} a {f(hi)}."
        else:
            vys = f"Bod {f(v)} je od nuly vzdialený {f(abs(v))}, a to {'vpravo' if v > 0 else 'vľavo'}, lebo je {'kladný' if v > 0 else 'záporný'}."
        out.append({"typ": "os", "otazka": "Na osi teplomera nastav bod {P} = " + f(v) + ".", "odpoved": v,
                    "min": -5, "max": 5, "krok": 0.5,
                    "napoveda": "Kladné čísla sú napravo od nuly, záporné naľavo.", "vysvetlenie": vys})
    for v in [-9, -7, 8, 6, -3]:
        out.append({"typ": "os", "otazka": "Na väčšom teplomere nastav bod {P} = " + f(v) + ".", "odpoved": v,
                    "min": -10, "max": 10, "krok": 1,
                    "napoveda": "Každý dielik je 1 stupeň.",
                    "vysvetlenie": f"Bod {f(v)} je {abs(v)} dielikov {'vpravo' if v > 0 else 'vľavo'} od nuly."})
    return uniq(out)


# ---------------------------------------------------------------- 3. opačné čísla
def q3():
    r = random.Random(3)
    out = []
    nap = "Opačné číslo je rovnako ďaleko od nuly, ale na druhej strane."
    for n in r.sample([i for i in range(-30, 31) if i != 0], 12):
        out.append(T(f"Aké je opačné číslo k {f(n)}?", a(-n), nap, f"Opačné číslo k {f(n)} zmení znamienko: {f(-n)}."))
    out.append(T("Aké je opačné číslo k 0?", "0", "Kde leží nula na osi?", "Nula je zrkadlo sama sebe, jej opačné číslo je 0."))
    for n in [2.5, -1.5, 3.2, -0.8]:
        out.append(T(f"Aké je opačné číslo k {f(n)}?", a(-n), nap, f"Zmeníme znamienko: opačné k {f(n)} je {f(-n)}."))
    for n in r.sample(range(2, 20), 5):
        out.append(T(f"Koľko je {M}({M}{n})?", a(n), "Mínus pred zátvorkou urobí opačné číslo.",
                     f"{M}({M}{n}) je opačné číslo k {M}{n}, a to je {n}."))
    for n in r.sample(range(2, 20), 3):
        out.append(T(f"Koľko je {M}(+{n})?", a(-n), "Mínus pred zátvorkou urobí opačné číslo.",
                     f"{M}(+{n}) je opačné číslo k {n}, a to je {M}{n}."))
    return uniq(out)


# ---------------------------------------------------------------- 4. absolútna hodnota
def q4():
    r = random.Random(4)
    out = []
    nap = "Absolútna hodnota je vzdialenosť od nuly. Nikdy nie je záporná."
    for n in r.sample([i for i in range(-25, 26)], 12):
        out.append(T(f"|{f(n)}| = ?", a(abs(n)), nap, f"{f(n)} je od nuly vzdialené {abs(n)}, preto |{f(n)}| = {abs(n)}."))
    for n in [-3.2, 4.5, -0.7, -12.5]:
        out.append(T(f"|{f(n)}| = ?", a(abs(n)), nap, f"Mínus zahodíme: |{f(n)}| = {f(abs(n))}."))
    for n in r.sample(range(2, 15), 5):
        out.append(T(f"Ktoré čísla vyhovujú |x| = {n}? Napíš obe, oddeľ bodkočiarkou.", f"{n};{-n}",
                     f"Ktoré dve čísla sú od nuly vzdialené {n}?", f"Od nuly sú vzdialené {n} dve čísla: {n} a {M}{n}.",
                     poradie=False))
    for _ in range(4):
        x, y = r.choice([-9, -6, -4, -3]), r.choice([2, 5, -7, -8])
        out.append(T(f"|{f(x)}| + |{f(y)}| = ?", a(abs(x) + abs(y)), "Najprv vypočítaj každú absolútnu hodnotu zvlášť.",
                     f"|{f(x)}| = {abs(x)}, |{f(y)}| = {abs(y)}, spolu {abs(x)} + {abs(y)} = {abs(x) + abs(y)}."))
    return uniq(out)


# ---------------------------------------------------------------- 5. porovnávanie
def q5():
    r = random.Random(5)
    out = []
    Z = ["<", ">", "="]

    def cmp(x, y):
        return "<" if x < y else ">" if x > y else "="

    def vys(x, y, sx, sy):
        z = cmp(x, y)
        if z == "=":
            return f"{sx} a {sy} majú rovnakú hodnotu, preto {sx} = {sy}."
        lo, hi = (sx, sy) if x < y else (sy, sx)
        return f"Na osi leží {lo} viac vľavo ako {hi}, preto {sx} {z} {sy}."
    pairs = set()
    while len(pairs) < 14:
        x, y = r.randint(-20, 10), r.randint(-20, 10)
        if x != y and (x < 0 or y < 0):
            pairs.add((x, y))
    for x, y in pairs:
        sx, sy = f(x), f(y)
        out.append(V(f"{sx}  ___  {sy}", Z, cmp(x, y), "Čím viac vľavo na osi, tým menšie číslo.", vys(x, y, sx, sy)))
    for n in r.sample(range(2, 12), 4):
        out.append(V(f"|{M}{n}|  ___  {M}{n}", Z, ">", f"Koľko je |{M}{n}|?", f"|{M}{n}| = {n} a {n} > {M}{n}."))
    for n in r.sample(range(2, 12), 3):
        out.append(V(f"|{M}{n}|  ___  {n}", Z, "=", f"Koľko je |{M}{n}|?", f"|{M}{n}| = {n}, teda {n} = {n}."))
    for x, y in [(-2.5, -2), (-0.5, -1.5), (1.5, -3)]:
        out.append(V(f"{f(x)}  ___  {f(y)}", Z, cmp(x, y), "Čím viac vľavo na osi, tým menšie číslo.", vys(x, y, f(x), f(y))))
    return uniq(out)


# ---------------------------------------------------------------- 6. usporiadanie
def q6():
    r = random.Random(6)
    out = []
    pool = [-12, -10, -8, -7, -5, -4, -3, -2.5, -1.5, -1, 0, 0.5, 1.5, 2, 3, 4, 6, 9]
    for i in range(16):
        nums = r.sample(pool, 6 if i % 2 else 5)
        asc = i % 3 != 2
        srt = sorted(nums) if asc else sorted(nums, reverse=True)
        smer = "vzostupne (od najmenšieho)" if asc else "zostupne (od najväčšieho)"
        out.append(T(f"Zoraď {smer}: {'; '.join(f(n) for n in nums)}\nOddeľ bodkočiarkou.", ";".join(a(n) for n in srt),
                     "Čím väčšie číslo za mínusom, tým je menšie. Kladné čísla sú najväčšie.",
                     f"Správne poradie je: {'; '.join(f(n) for n in srt)}."))
    for i in range(6):
        nums = r.sample(pool, 5)
        mn = min(nums)
        out.append(T(f"Ktoré z čísel je najmenšie? {'; '.join(f(n) for n in nums)}", a(mn),
                     "Hľadaj číslo, ktoré je na osi najviac vľavo.", f"Najviac vľavo na osi leží {f(mn)}, preto je najmenšie."))
    return uniq(out)


# ---------------------------------------------------------------- 7. sčítanie a odčítanie
def q7():
    r = random.Random(7)
    out = []
    while len(out) < 26:
        x, y = r.randint(-30, 30), r.randint(-30, 30)
        if x == 0 or y == 0:
            continue
        op = r.choice(["+", "−"])
        res = x + y if op == "+" else x - y
        if op == "+":
            if y < 0:
                vys = f"Pripočítať záporné číslo je to isté ako odčítať: {f(x)} − {abs(y)} = {f(res)}."
            else:
                vys = f"{f(x)} + {y}: od {f(x)} sa posunieš o {y} doprava a dostaneš {f(res)}."
            nap = "Pripočítať záporné číslo = odčítať. Pripočítať kladné = posun doprava."
        else:
            if y < 0:
                vys = f"Odčítať záporné číslo je to isté ako pripočítať: {f(x)} + {abs(y)} = {f(res)}."
            else:
                vys = f"{f(x)} − {y}: od {f(x)} sa posunieš o {y} doľava a dostaneš {f(res)}."
            nap = "Odčítať záporné číslo = pripočítať kladné. Odčítať kladné = posun doľava."
        out.append(T(f"{f(x)} {op} {fz(y)} = ?", a(res), nap, vys))
    return uniq(out)


# ---------------------------------------------------------------- 8. násobenie a delenie
def q8():
    r = random.Random(8)
    out = []
    nap_n = "Rovnaké znamienka dajú plus, rôzne znamienka dajú mínus."
    while len(out) < 12:
        x, y = r.choice([-1, 1]) * r.randint(2, 12), r.choice([-1, 1]) * r.randint(2, 12)
        if x > 0 and y > 0:
            continue
        p = x * y
        zn = "plus" if p > 0 else "mínus"
        out.append(T(f"{fz(x)} · {fz(y)} = ?", a(p), nap_n,
                     f"{abs(x)} · {abs(y)} = {abs(p)}. Znamienka sú {'rovnaké' if (x > 0) == (y > 0) else 'rôzne'}, výsledok má {zn}: {f(p)}."))
    while len(out) < 22:
        q, y = r.choice([-1, 1]) * r.randint(2, 12), r.choice([-1, 1]) * r.randint(2, 9)
        x = q * y
        if x > 0 and y > 0:
            continue
        out.append(T(f"{fz(x)} : {fz(y)} = ?", a(q), nap_n,
                     f"{abs(x)} : {abs(y)} = {abs(q)}. Znamienka sú {'rovnaké' if (x > 0) == (y > 0) else 'rôzne'}, výsledok je {f(q)}."))
    for d, k in [(6, 7), (5, 4), (8, 3), (4, 9), (7, 5)]:
        out.append(T(f"Hladina jazera klesá {d} dní po {k} cm. Aká je celková zmena hladiny (v cm)?", a(-d * k),
                     "Klesanie zapíš ako záporné číslo a vynásob počtom dní.",
                     f"Každý deň je zmena {M}{k} cm, za {d} dní {d} · ({M}{k}) = {M}{d * k} cm."))
    return uniq(out)


# ---------------------------------------------------------------- 9. kombinované výrazy
def q9():
    r = random.Random(9)
    out = []
    while len(out) < 22:
        x, y = r.choice([-1, 1]) * r.randint(2, 6), r.choice([-1, 1]) * r.randint(2, 6)
        c = r.randint(2, 4)
        d, e = r.randint(-9, 5), r.randint(2, 10)
        f_ = r.choice([-3, -2, 2, 3, -4])
        s = d + e
        if s == 0 or (c * s) % f_ != 0:
            continue
        p1 = x * y
        p2 = c * s // f_
        res = p1 - p2
        expr = f"{fz(x)} · {fz(y)} − {c} · ({f(d)} + {e}) : {fz(f_)}"
        vys = (f"Zátvorka: {f(d)} + {e} = {f(s)}. Násobenie: {fz(x)} · {fz(y)} = {f(p1)} a {c} · {fz(s)} = {f(c * s)}. "
               f"Delenie: {f(c * s)} : {fz(f_)} = {f(p2)}. Nakoniec {f(p1)} − {fz(p2)} = {f(res)}.")
        out.append(T(f"{expr} = ?", a(res), "Najprv zátvorka, potom násobenie a delenie zľava doprava, nakoniec odčítanie.", vys))
    return uniq(out)


# ---------------------------------------------------------------- 10. teplota – slovné úlohy
def q10():
    r = random.Random(10)
    out = []
    for _ in range(14):
        t0, up, down = r.randint(-9, 3), r.randint(3, 12), r.randint(5, 16)
        res = t0 + up - down
        out.append(T(f"Ráno bolo {f(t0)} °C, do obeda teplota stúpla o {up} °C a do polnoci klesla o {down} °C. Aká bola teplota o polnoci (v °C)?",
                     a(res), "Stúpla = pripočítaj, klesla = odčítaj.",
                     f"{f(t0)} + {up} = {f(t0 + up)}, potom {f(t0 + up)} − {down} = {f(res)} °C."))
    for _ in range(8):
        t1, t2 = r.randint(-15, -1), r.randint(-6, 12)
        out.append(T(f"V noci bolo {f(t1)} °C, cez deň {f(t2)} °C. O koľko stupňov bolo cez deň teplejšie?", a(t2 - t1),
                     "Od dennej teploty odčítaj nočnú.", f"{f(t2)} − {fz(t1)} = {f(t2)} + {abs(t1)} = {t2 - t1} °C."))
    return uniq(out)


# ---------------------------------------------------------------- 11. hĺbka a bilancia
def q11():
    r = random.Random(11)
    out = []
    for _ in range(12):
        d, up, down = r.randint(8, 30), r.randint(2, 9), r.randint(2, 9)
        res = -d + up - down
        out.append(T(f"Sonda je v hĺbke {M}{d} m. Vystúpi o {up} m a potom klesne o {down} m. V akej hĺbke je (v m)?", a(res),
                     "Vystúpiť = pripočítať, klesnúť = odčítať.", f"{M}{d} + {up} − {down} = {f(res)} m."))
    for _ in range(10):
        st, vk, vb = r.randint(-40, 20), r.randint(10, 60), r.randint(10, 70)
        res = st + vk - vb
        out.append(T(f"Rybár mal na účte {f(st)} €. Predal ryby za {vk} € a kúpil sieť za {vb} €. Koľko má teraz na účte (v €)?", a(res),
                     "Príjem pripočítaj, výdavok odčítaj.", f"{f(st)} + {vk} − {vb} = {f(res)} €."))
    return uniq(out)


# ---------------------------------------------------------------- vedľajšie
def s_jozef():
    r = random.Random(21)
    out = []
    for i in range(22):
        t = [r.randint(-9, 4) for _ in range(5)]
        lst = ", ".join(f(x) for x in t)
        k = i % 3
        if k == 0:
            out.append(T(f"Denník teplôt: {lst}. Aká bola najnižšia teplota?", a(min(t)),
                         "Najnižšia je tá, ktorá leží na osi najviac vľavo.", f"Najviac vľavo z čísel {lst} je {f(min(t))}."))
        elif k == 1:
            out.append(T(f"Denník teplôt: {lst}. Aká bola najvyššia teplota?", a(max(t)),
                         "Najvyššia je tá, ktorá leží na osi najviac vpravo.", f"Najviac vpravo z čísel {lst} je {f(max(t))}."))
        else:
            out.append(T(f"Denník teplôt: {lst}. O koľko bola najvyššia teplota vyššia ako najnižšia?", a(max(t) - min(t)),
                         "Najvyššiu teplotu zmenši o najnižšiu.",
                         f"Najvyššia je {f(max(t))}, najnižšia {f(min(t))}: {f(max(t))} − {fz(min(t))} = {max(t) - min(t)}."))
    return uniq(out)


def s_anna():
    r = random.Random(22)
    out = []
    for i in range(16):
        x1, y1, x2, y2 = r.randint(-6, 0), r.randint(-4, 5), r.randint(1, 6), r.randint(-5, 4)
        if i % 2 == 0:
            out.append(T(f"Tulipán je na bode ({f(x1)}, {f(y1)}), ruža na bode ({f(x2)}, {f(y2)}). Koľko políčok VODOROVNE je medzi nimi?",
                         a(x2 - x1), "Porovnaj x-ové súradnice (prvé čísla).", f"{f(x2)} − {fz(x1)} = {x2 - x1} políčok."))
        else:
            out.append(T(f"Tulipán je na bode ({f(x1)}, {f(y1)}), ruža na bode ({f(x2)}, {f(y2)}). Koľko políčok ZVISLE je medzi nimi?",
                         a(abs(y1 - y2)), "Porovnaj y-ové súradnice (druhé čísla).",
                         f"Väčšia y je {f(max(y1, y2))}, menšia {f(min(y1, y2))}: {f(max(y1, y2))} − {fz(min(y1, y2))} = {abs(y1 - y2)}."))
    Qs = ["I. (vpravo hore)", "II. (vľavo hore)", "III. (vľavo dole)", "IV. (vpravo dole)"]
    for x, y, qi in [(-3, 2, 1), (4, -1, 3), (-5, -2, 2), (2, 6, 0), (-1, -4, 2), (6, -3, 3)]:
        out.append(V(f"V ktorom kvadrante leží bod ({f(x)}, {f(y)})?", Qs, Qs[qi], "Záporné x je vľavo, záporné y je dole.",
                     f"x = {f(x)} je {'vľavo' if x < 0 else 'vpravo'}, y = {f(y)} je {'dole' if y < 0 else 'hore'}, teda {Qs[qi]} kvadrant."))
    return uniq(out)


def s_fero():
    r = random.Random(23)
    out = []
    seen = set()
    while len(out) < 22:
        h, d = r.randint(1, 9), r.randint(-4, -1)
        if (h, d) in seen:
            continue
        seen.add((h, d))
        if len(out) % 2 == 0:
            out.append(T(f"Výťah ide z {h}. poschodia do podzemia na poschodie {f(d)}. O koľko poschodí prejde?", a(h - d),
                         "Od vyššieho poschodia odčítaj nižšie.", f"{h} − {fz(d)} = {h} + {abs(d)} = {h - d} poschodí."))
        else:
            out.append(T(f"Výťah je na poschodí {f(d)} a ide hore o {h - d + 0} poschodí. Na ktorom poschodí zastane?", a(h),
                         "Hore = pripočítaj.", f"{f(d)} + {h - d} = {h}."))
    return uniq(out)


def s_tomas():
    r = random.Random(24)
    out = []
    seen = set()
    while len(out) < 22:
        s, d = -r.randint(5, 80), r.randint(10, 100)
        if (s, d) in seen:
            continue
        seen.add((s, d))
        out.append(T(f"Zákazník má na karte {f(s)} €. Dobije si {d} €. Aký je jeho nový zostatok (v €)?", a(s + d),
                     "Dobitie = pripočítaj.", f"{f(s)} + {d} = {f(s + d)} €."))
    return uniq(out)


def s_zuzana():
    base = [[-3, 2, 1], [4, 0, -4], [-1, -2, 3]]

    def rot(m):
        return [list(x) for x in zip(*m[::-1])]

    def flip(m):
        return [row[::-1] for row in m]
    sq, m = [], base
    for i in range(4):
        sq.append(m)
        sq.append(flip(m))
        m = rot(m)
    out = []
    r = random.Random(25)
    names = {(0, 0): "ľavý horný roh", (0, 2): "pravý horný roh", (2, 0): "ľavý dolný roh", (2, 2): "pravý dolný roh",
             (0, 1): "stred horného riadku", (2, 1): "stred dolného riadku", (1, 0): "stred ľavého stĺpca", (1, 2): "stred pravého stĺpca"}
    for m in sq:
        for (i, j) in r.sample(list(names), 3):
            grid = "\n".join(" | ".join("  ?" if (ri, ci) == (i, j) else f"{f(v):>3}" for ci, v in enumerate(row)) for ri, row in enumerate(m))
            others = [v for ci, v in enumerate(m[i]) if ci != j]
            out.append(T(f"Magický štvorec, každý riadok, stĺpec aj uhlopriečka má súčet 0:\n{grid}\nAké číslo patrí na „?“ ({names[(i, j)]})?",
                         a(m[i][j]), "Pozri sa na riadok s otáznikom. Súčet musí byť 0.",
                         f"V riadku sú {f(others[0])} a {f(others[1])}, ich súčet je {f(sum(others))}. Do nuly chýba {f(m[i][j])}."))
    return uniq(out)


def s_kovacova():
    pairs = [(Fraction(-1, 2), "−1/2", -0.75), (Fraction(-1, 4), "−1/4", -0.2), (Fraction(-3, 4), "−3/4", -0.8),
             (Fraction(-1, 5), "−1/5", -0.25), (Fraction(-2, 5), "−2/5", -0.3), (Fraction(-1, 10), "−1/10", -0.15),
             (Fraction(-3, 10), "−3/10", -0.35), (Fraction(-1, 2), "−1/2", -0.4), (Fraction(-3, 5), "−3/5", -0.65),
             (Fraction(-7, 10), "−7/10", -0.6), (Fraction(-1, 4), "−1/4", -0.3), (Fraction(-4, 5), "−4/5", -0.9),
             (Fraction(-1, 2), "−1/2", -0.45), (Fraction(-3, 4), "−3/4", -0.7), (Fraction(-2, 5), "−2/5", -0.5),
             (Fraction(-1, 5), "−1/5", -0.1), (Fraction(-9, 10), "−9/10", -0.95), (Fraction(-1, 4), "−1/4", -0.35),
             (Fraction(-3, 5), "−3/5", -0.55), (Fraction(-1, 10), "−1/10", -0.05), (Fraction(-7, 10), "−7/10", -0.75)]
    out = []
    r = random.Random(26)
    for fr, fs_, dec in pairs:
        fd = float(fr)
        sd = f(dec)
        smaller = fs_ if fd < dec else sd
        out.append(V(f"Ktoré číslo je menšie: {fs_} alebo {sd}?", [fs_, sd], smaller, "Prepíš zlomok na desatinné číslo a porovnaj.",
                     f"{fs_} = {f(fd)}. Na osi leží {smaller} viac vľavo, preto je menšie.", r))
    return uniq(out)


def s_pavol():
    r = random.Random(27)
    out = []
    while len(out) < 22:
        a1, b, c, d, e = r.randint(2, 5), r.randint(1, 9), r.randint(1, 9), r.randint(2, 10), r.randint(2, 6)
        br = b + c
        res = -a1 * br + d * (-e)
        out.append(T(f"Kód zámku: {M}{a1} · [{b} − ({M}{c})] + {d} · ({M}{e}) = ?", a(res),
                     "Najprv hranatá zátvorka (odčítať záporné = pripočítať), potom násobenie, nakoniec sčítanie.",
                     f"[{b} − ({M}{c})] = {br}. {M}{a1} · {br} = {f(-a1 * br)}, {d} · ({M}{e}) = {f(-d * e)}. Spolu {f(-a1 * br)} + {fz(-d * e)} = {f(res)}."))
    return uniq(out)


def s_ondrej():
    r = random.Random(28)
    out = []
    for i in range(22):
        h = r.sample(range(-20, -1), 4)
        lst = "; ".join(f(x) + " m" for x in h)
        if i % 2 == 0:
            srt = sorted(h, reverse=True)
            out.append(T(f"Hĺbky jazera: {lst}. Zoraď ich od najplytšej po najhlbšiu. Oddeľ bodkočiarkou.", ";".join(a(x) for x in srt),
                         "Najplytšia je najbližšie k nule.", f"Od nuly smerom dole: {'; '.join(f(x) for x in srt)}."))
        else:
            out.append(T(f"Hĺbky jazera: {lst}. Ktorá hĺbka je najväčšia (najhlbšie miesto)?", a(min(h)),
                         "Najhlbšie miesto má najmenšie číslo.", f"Najďalej pod nulou je {f(min(h))} m."))
    return uniq(out)


GEN = {1: q1, 2: q2, 3: q3, 4: q4, 5: q5, 6: q6, 7: q7, 8: q8, 9: q9, 10: q10, 11: q11}
POCET = {1: 4, 2: 4, 3: 4, 4: 4, 5: 3, 6: 2, 7: 3, 8: 4, 9: 2, 10: 2, 11: 2}
SIDE = {"jozef": s_jozef, "anna": s_anna, "fero": s_fero, "tomas": s_tomas, "zuzana": s_zuzana,
        "kovacova": s_kovacova, "pavol": s_pavol, "ondrej": s_ondrej}
UVOD = {  # úvody bez konkrétnych čísel (čísla sú teraz v každej otázke)
    9: "V skrinke Stratené veci mám známku s písmenom G. Skrinka sa otvára kódom a ja som ho zabudol. Kód získame z príkladov:",
    "jozef": "Mladý, píšem si denník teplôt. Pomôžeš starému človeku s počítaním?",
    "anna": "Ešte jedna vec, Marek. Sadím kvety do záhonu so súradnicami. Stred záhonu je bod (0, 0).",
    "fero": "Mám ešte zásielky do paneláku. Výťah tam ide aj do podzemia.",
    "tomas": "Zákazníci platia kartou a niektorí majú na nej mínus. Pomôžeš mi s pokladňou?",
    "zuzana": "Mám tu magické štvorce 3 × 3 s číslami od −4 po 4. Pomôžeš mi ich doplniť?",
    "pavol": "Mám tu starý bicykel, ale zámok má kód. Kód je hodnota výrazu:",
    "ondrej": "Ešte niečo pre rybára. Meral som hĺbky jazera.",
}
for q in data["hlavne"]:
    q["otazky"] = GEN[int(q["id"])]()
    q["pocet"] = POCET[int(q["id"])]
    q.pop("kroky", None)
    if int(q["id"]) in UVOD:
        q["uvod"] = UVOD[int(q["id"])]
for q in data["vedlajsie"]:
    q["otazky"] = SIDE[q["id"]]()
    q["pocet"] = 2 if q["id"] != "kovacova" else 2
    q.pop("kroky", None)
    if q["id"] in UVOD:
        q["uvod"] = UVOD[q["id"]]

t = data["texty"]
t["ovladanie"] = "Šípky/WASD = chôdza · E = rozprávať · H = Sovička · T = tréning · N alebo Tab = zápisník · M = hudba · Esc = zavrieť"
t["pomocnik_meno"] = "Sovička Mudrlinka"
t["pomocnik_uvod"] = ["Húú! Ja som Sovička Mudrlinka a budem ti pomáhať.", "Stlač H: pri otázke ti dám nápovedu a na mape ti ukážem, kam ísť ďalej. Stlač T a potrénujeme, čo ti ešte nejde.", "Za úlohy bez chyby a bez nápovedy dostaneš 3 hviezdičky. Na námestí nájdeš stánok s Rýchlopočtami a nástenku so súradnicovou honbou."] = ["Húú! Ja som Sovička Mudrlinka a budem ti pomáhať.",
                      "Keď nebudeš vedieť, stlač H: pri otázke ti dám nápovedu a na mape ti ukážem, kam ísť ďalej."]
t["pomocnik_zle"] = "Nevadí, ukážem ti, ako na to:"
t["pomocnik_nova"] = "Skús teraz podobnú otázku."
t["pomocnik_ciel"] = "Ďalej choď sem: %s. Ukážem ti smer šípkou."
t["pomocnik_von"] = "Najprv vyjdi z budovy dverami dole. Potom pokračuj sem: %s."
t["pomocnik_tu"] = "Si na správnom mieste! Prihovor sa: %s."
json.dump(data, open(f'{P}/data/ulohy.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for q in data["hlavne"] + data["vedlajsie"]:
    print(q["id"], len(q["otazky"]), "vyberie sa", q["pocet"])
