# Zwei Lichter

Ein Koop-Abenteuer für zwei im Browser, gebaut mit Godot 4.6. Alle 3D-Modelle, Animationen, Icons, Geräusche und Musikstücke entstehen aus dem Code in `blender/`.

## Was drin ist

- 50 Level-Inseln in 10 Landschaften, dazu 60 kleine Inseln und eure Heimatinsel, ohne Ladebildschirm mit dem Boot erreichbar
- 42 Gegnerarten mit eigenem Körper und eigenen Angriffen, jede in 10 Varianten, dazu Elite-Versionen mit Zusatzkräften und 10 Bosse
- 10 Waffenarten in je 10 Ausführungen mit Seltenheit, Stufen und Eigenschaften
- 4 Elemente, 12 Fähigkeiten, 8 Ultis, 24 Talente, 4 Kräfte für das Lichtband zwischen euch
- 8 Aufgabentypen auf den Inseln, danach die „Nebelflut“ mit steigender Schwierigkeit
- 20 benannte Heldinnen und Helden mit eigenem Element, eigener Lieblingswaffe und eigener Stärke; Bosse schalten neue frei
- Aufstiegssystem: 6 Aufstiege mit sichtbaren Lichtsplittern, Lichtreif und Schwingen, Fähigkeiten bis Stufe 10, ein Sternbild mit 6 Sternen je Element
- Figuren mit gemalten Augen, 8 Gesichtsausdrücken, 16 Frisuren, 20 bestickten Outfits, 3 Augenformen und 2 Staturen
- Bauen, Schmieden, Relikte, Begleiter

## Steuerung

| | Tastatur und Maus | Handy |
|---|---|---|
| Laufen, umsehen | WASD, Maus | links ziehen, rechts ziehen |
| Angriff, Ausweichen, Springen | Linksklick, Shift, Leertaste | Knöpfe |
| Fähigkeit, Ulti, Lichtband | Q, R, F | Knöpfe |
| Benutzen, Heiltrank | E, X | Knöpfe |
| Bauen, Karte, Tasche | B, M, Tab | Knöpfe oben rechts |

Gamepads gehen auch.

## Selbst starten

1. Godot 4.6.3 mit Web-Vorlagen installieren
2. `cd game && mkdir -p build && godot --headless --import && godot --headless --export-release Web build/index.html`
3. `cd ../server && npm install && npm start`, dann `http://localhost:8790` öffnen

Der Server liefert das Spiel aus und verbindet zwei Spieler über einen Code mit vier Buchstaben.

`python3 web/pack.py <ordner>` baut stattdessen eine Seite für claude.ai. Dort läuft der Koop über `web/room.js` und braucht keinen Server.

## Aufbau

- `blender/` erzeugt Modelle und Ton (`run.sh`, `audio.py`)
- `game/scripts/` ist das Spiel, `game/shaders/` der Look
- `game/scripts/sim.gd` spielt automatisch: `godot --headless --path game --fixed-fps 24 -- sim=levels from=1 to=6` (auch `sim=attacks`, `casts`, `weapons`, `rise`, `coop`)
- Figuren: `blender/figure.py` (Körper), `hairs.py`, `tailor.py` + `outfits.py` (Kleidung), `paint.mjs` (Gesicht und Muster); Helden und Aufstieg stehen in `game/scripts/rise.gd`
- `game/test/heroicons.gd` rendert die Heldenporträts neu
- Fertige 3D-Figuren ohne Knochen: `blender/scan/run.sh modell.glb arbeitsordner name` macht daraus eine Spielfigur (Beispiel: Ilvy); Gelenkpunkte und Farben müssen je Modell neu eingemessen werden
