# Hľadá sa Gabriel (Godot 4.7)

**Príbeh:** V mestečku sa konajú Dni mesta. Pes Gabriel sa zľakol ohňostroja a utiekol. Marek (14) ho ide hľadať sám. Obyvatelia mu povedia, čo videli, ale až keď im pomôže s počtami. Matematika pokrýva výkonový štandard **Kladné a záporné čísla (8. ročník ZŠ)**: každá z 11 hlavných úloh preberá jeden čiastkový cieľ.

## Spustenie
Godot 4.7 → Import → vyber `project.godot` → F5.

| Kláves | Akcia |
|---|---|
| šípky / WASD | chôdza po políčkach |
| E / medzerník | rozprávať, ďalej, vybrať odpoveď |
| Enter | odoslať odpoveď |
| 1 – 4 | rýchly výber možnosti |
| H / F1 | **Sovička Mudrlinka**: pri otázke nápoveda, na mape ukáže, kam ísť ďalej |
| T | tréning so Sovičkou: 3 otázky z témy, v ktorej robíš najviac chýb |
| N / Tab | zápisník s hviezdičkami a rekordmi (←→ prepína na Knihu stôp) |
| M | hudba zapnúť / vypnúť (nastavenie sa pamätá) |
| Esc | zavrieť (rozpracovaná úloha sa zapamätá) |

Do budovy sa vchádza chôdzou do dverí (alebo E pred dverami), von sa ide dverami dole v strede miestnosti.
Hra sa ukladá automaticky (`user://ulozenie.json`) po každej úlohe a pri vstupe do budovy/z budovy. Na titulke: Enter = pokračovať, N = nová hra.

## Mestečko
Mapa 64 × 56 dlaždíc (1024 × 896 px), mriežka 4 × 4 oblastí, okolo les. 19 budov: **11 so vstupom** (žltý prah pred dverami) a 8 ozdobných.
Námestie s fontánou, zastávka s parkom, jazero s prístavom a mólom, člnáreň a záhradná chatka. Jediná cesta von vedie na západ k zastávke, ostatné sú zatarasené.

Trasa hlavných úloh (poradie je záväzné):
`Dom → 1 Potraviny → 2 Pekáreň → 3 Škola → 4 Knižnica → 5 Pošta → 6 Záhradníctvo → 7 Kaviareň → 8 Radnica → 9 Dielňa → 10 Zastávka → 11 Prístav → Člnáreň → Chatka (Gabriel)`

Vedľajšie úlohy (10): Dedko Jozef na námestí, Babka Anna, Fero, Tomáš, Zuzana, Kováčová, Pavol, Ondrej, 8 skrytých kostí, mačka Micka. Odomknú sa po hlavnej úlohe danej postavy. Odmeny: píšťalka a koláč (zmenia finále), bicykel (rýchlejšia chôdza), nápoveda navyše, Kniha stôp, čiapka, rybárske tipy.

## Pomocník Sovička Mudrlinka
Sovička lieta za Marekom (`scripts/pomocnik.gd`).
- **Zlá odpoveď:** Sovička vysvetlí postup aj výsledok (`vysvetlenie`) a hráč dostane inú otázku z toho istého zásobníka, takže výsledok nemôže len opísať.
- **H pri otázke:** nápoveda (`napoveda`) bez prezradenia výsledku. Rozpísaná odpoveď ostane v políčku.
- **H na mape:** povie, kam ísť ďalej (podľa ďalšej hlavnej úlohy), a 12 sekúnd ukazuje šípku smerom k cieľu a značku nad ním. V cudzej budove ukáže na východ, v správnej budove na postavu.

## Zvuky a hudba
Autoload `Zvuky` (`scripts/zvuky.gd`), súbory v `assets/zvuky/`. Hlasitosti sú v tabuľke `SFX` na začiatku skriptu.

| Zvuk | Kedy zaznie |
|---|---|
| `pesnicka.mp3` | hudba v pozadí, stále dookola (kláves M ju vypne) |
| `blip.mp3` | každá nová veta v rozhovore |
| `krok_cesta / krok_trava / krok_interier` | krok podľa povrchu (cesta, námestie a mólo / tráva a piesok / budovy) |
| `spravna_odpoved`, `nespravna_odpoved` | odpoveď na otázku, aj v minihrách |
| `uloha_vyriesena.mp3` | splnená úloha, tréning, koniec minihry |
| `predmet.wav` | kosť, mačka, loptička, stopa v honbe |
| `dvere.wav` | vstup do budovy a odchod z nej |
| `stekot.wav` | prvé políčko komiksu, nájdenie Gabriela, Gabriel doma |
| `ohnostroj.wav` | záverečná oslava, zlatá medaila z honby, nový rekord |

## Ďalšie mechaniky
| Mechanika | Ako funguje | Kde v kóde / dátach |
|---|---|---|
| **Hviezdičky** | Za úlohu: 3 = bez chyby a bez nápovedy H, 2 = bez chyby s nápovedou, 1 = s chybou. Spolu max. 57 (11 hlavných + 8 vedľajších úloh). V zápisníku, v hornom paneli a na konci hry. | `game.gd` → `note_mistake`, `note_hint`, `_rate`; texty `hviezdy_*` |
| **Rýchlopočty** | Stánok na námestí. 60 s, náhodné otázky z tém, ktoré už hráč prebral. Rekord sa ukladá (aj po novej hre). | `dialog.gd` → `start_quiz`; poloha `stanok` v `ulohy.json` |
| **Súradnicová honba** | Nástenka na námestí. Fontána je bod (0, 0), x doprava, y hore. 5 stôp s výpočtom súradníc, počas honby vidí hráč svoju polohu. Odmena: zlatá medaila (vedľajšia úloha). | `game.gd` → `honba_*`; texty a body v `ulohy.json → honba` |
| **Ryby s Ondrejom** | Po Ondrejovej vedľajšej úlohe. 5 pokusov: hĺbku ryby treba vypočítať a nastaviť na osi −15 až 0. Rekord sa ukladá. | `dialog.gd` → `start_fishing`, `_fish_question` |
| **Tréning (T)** | Každá chyba sa zapíše k téme. Sovička ponúkne 3 otázky z najslabšej témy; po úspešnom tréningu sa slabé miesto zmenší. Sovička tréning pripomenie aj pri H. | `game.gd` → `weak`, `start_training` |

## Kde čo upravovať

| Čo | Kde |
|---|---|
| **Texty a čísla úloh**, postavy, budovy, interiéry | `data/ulohy.json` (bez zásahu do kódu) |
| Mapa mesta | `scripts/level.gd` → textová mapa `MAPA` s legendou znakov |
| Logika úloh, uloženie, prechody scén | `scripts/game.gd` (autoload `Game`) |
| Dialógy, otázky, zápisník, HUD | `scripts/dialog.gd`, číselná os `scripts/number_line.gd` |
| Pomocník Sovička | `scripts/pomocnik.gd`, obrázok `assets/sprites/sovicka.png`, texty `pomocnik_*` v `ulohy.json` |
| Vygenerovanie zásobníkov otázok | `tools/otazky.py` (Python 3; **prepíše** polia `otazky` v `ulohy.json`) |

### Formát úlohy v `ulohy.json`
Každá úloha má `uvod`, zásobník otázok `otazky` (20 – 27 otázok na tému), `pocet` (koľko otázok sa náhodne vyberie, 2 – 4) a `stopa` (indícia).
Výber sa pri každej novej hre zmení; rozpracovaná úloha si svoj výber pamätá aj v uloženej hre.

Každá otázka má `typ`, `otazka`, `odpoved`, `napoveda` (pre kláves H, bez výsledku) a `vysvetlenie` (čo povie Sovička po chybe). Typy otázok:
- `"text"` – hráč napíše číslo. Viac čísel oddelí `;` (`"odpoved": "6;-6"`, pri `"poradie": false` na poradí nezáleží). Rozumie desatinnej čiarke aj znaku −.
- `"volba"` – výber z `moznosti`, `odpoved` je index (od 0).
- `"os"` – hráč posúva bod na číselnej osi (`min`, `max`, `krok`). `{P}` v texte sa nahradí menom bodu (A, B, C…).

Novú otázku pridáte tak, že ju dopíšete do poľa `otazky` danej úlohy.

### Interiéry
V `ulohy.json → interiery` je pre každý typ miestnosti mapa 20 × 12 znakov. Legenda je na začiatku `scripts/interior.gd`. Špeciálne znaky: `1` obyvateľ, `3` skrytá kosť, `4` mačka, `@` kde hráč vojde, `E` východ.

## Štruktúra
| Priečinok | Čo tam je |
|---|---|
| `art/` | pôvodné zdrojové **.aseprite** súbory (Godot ich ignoruje) |
| `assets/budovy/` | 19 budov (každá ako jeden obrázok, výška 4 dlaždice) |
| `assets/sprites/` | postavy 16×32 px (riadok = animácia), `predmety.png` = kosť, loptička, mačka |
| `assets/tiles/tileset.png` | dlaždice 16×16, atlas 16 × 8 (pôvodných 8 × 6 + mesto + interiéry) |
| `resources/` | `*_frames.tres` (SpriteFrames), `tileset.tres` (kolízie, animovaná voda) |
| `scenes/` | `intro.tscn`, `main.tscn` (mesto), `interior.tscn`, `player.tscn`, `npc.tscn`, `pes.tscn` |

**Pozor:** `art/tileset.aseprite` zodpovedá len pôvodnej časti atlasu (ľavý horný roh 8 × 6). Nové dlaždice a budovy sú zatiaľ len v PNG. Ak budete tileset kresliť v Aseprite, rozšírte plátno na 256 × 128 px a nové dlaždice nechajte na rovnakých miestach (súradnice sú v `scripts/tile_ids.gd`).

## Export
Úlohy sa načítajú cez `load("res://data/ulohy.json")`, takže by sa mali exportovať automaticky. Ak by exportovaná hra nenašla úlohy, pridajte v Export → Resources → *Filters to export non-resource files* hodnotu `*.json`.
