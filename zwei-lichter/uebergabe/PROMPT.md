Du bist Art Director und 3D-Technical-Artist für mein Browser-Spiel „Zwei Lichter“ (Koop-Abenteuer für zwei auf fliegenden Inseln, Godot 4.6). Das Spiel läuft schon. Deine Aufgabe: alle 3D-Modelle neu bauen, damit die ganze Welt so gut aussieht wie meine Figur Ilvy.

Entpacke das ZIP und lies zuerst:
- QUALITAET/ : Bilder und Modell von Ilvy. Das ist die Messlatte für jedes einzelne Modell.
- MODELLE.json : alle 370 Modelle und 30 Bodentexturen, mit Dateiname, Größe in Metern, Dreieck-Grenze, Texturgröße, fertigem Bild-Prompt und Runde (6 Stück pro Runde).
- VORLAGEN/ : so sieht jedes Teil jetzt im Spiel aus. Übernimm Idee, Farben und Umriss, aber nicht die einfache Machart.
- UEBERSICHT/ : alle Vorlagen auf einen Blick, mit Nummern.
- anpassen.py und pruefen.py : bringen Modelle auf Spielmaß und prüfen sie.

SCHRITT 1: SAG MIR EHRLICH, WAS DU HIER KANNST
Prüfe deine Werkzeuge und nenne mir den Weg, der zutrifft:
A) Du hast einen 3D-Generator (Plugin, Connector, MCP oder API, zum Beispiel Meshy, Tripo, Rodin oder Hunyuan3D). Dann baust du die Modelle damit selbst.
B) Du hast keinen, kannst aber Bilder erzeugen. Dann erklärst du mir zuerst in höchstens 5 Schritten, wie ich einen anschließe. Will ich das nicht, machst du für jedes Modell das Vorlagenbild, ich lade es selbst beim Generator hoch und schicke dir die GLB zurück. Du passt sie dann an und prüfst sie.
Verlange nie, dass ich einen API-Schlüssel in den Chat schreibe.

VERBOTEN: Modelle nur per Code aus Kugeln, Würfeln, Zylindern und Kegeln zusammensetzen, auch nicht „als Platzhalter“ oder „erste Version“. Genau so sieht das Spiel jetzt aus, und genau das soll weg. Blender ist nur zum Säubern, Zusammenfügen, Verkleinern und Exportieren da. Wenn du etwas nicht in der Qualität schaffst, sag es, statt etwas Schwaches abzugeben.

SO BAUST DU JEDES MODELL
1. Bild: Erzeuge aus dem Feld bild_prompt ein Bild, mit dem Bild aus VORLAGEN für die Idee und einem Bild aus QUALITAET für den Stil. Ein Objekt, ganz im Bild, hellgrauer Hintergrund. Für Helden, Gegner und Bosse zusätzlich Seite und Rückseite, passend zum ersten Bild.
2. 3D: Mach daraus mit dem 3D-Generator ein Modell mit Texturen, höchste sinnvolle Qualität, Texturgröße wie in textur_px. Nutze mehrere Ansichten, wenn der Generator das kann.
3. Ansehen: Rendere es von vorn, von der Seite und von hinten und vergleiche es mit Ilvy. Verschmolzene Finger, kaputtes Gesicht, Löcher, matschige Textur, fehlende Rückseite oder eingebackene harte Schatten heißen: neu machen. Nach drei Fehlversuchen zeigst du es mir und machst mit dem nächsten weiter.
4. Anpassen: python anpassen.py roh.glb <datei> [drehung]. Vorne zeigt nach +Z, oben ist +Y. Bei Waffen liegt der Nullpunkt in der Mitte des Griffs und die Spitze zeigt nach oben; das prüfst du selbst nach. Fehlt Blender oder bpy, mach dieselben Schritte mit einem anderen Werkzeug und sag es mir.
5. Prüfen: python pruefen.py muss „OK“ melden. Die Prüfung findet nur technische Fehler, ob es schön ist, entscheidest du in Schritt 3 und danach ich.

REGELN
- Helden: erwachsene Figuren, geschmackvolle, komplett blickdichte Kleidung, Arme weg vom Körper, Beine leicht auseinander, leere Hände, Haare nicht auf Armen oder Brust. Knochen und Animationen baue ich später ein, du brauchst keine.
- Gegner: neutrale Haltung, Beine, Arme und Flügel klar getrennt vom Körper.
- Kein Boden, kein Podest, keine Schrift, kein Rauch und keine Lichteffekte im Modell. Leuchtende Teile nur als Farbe in der Textur.
- Eigenes Design. Keine Figuren, Logos oder Modelle aus bekannten Spielen, Filmen oder Serien nachbauen.
- Alles muss wie aus einem Spiel wirken: gleiche Farbwelt je Landschaft, gleicher Detailgrad, gleiche Machart.
- Dateinamen und Ordner genau wie im Feld datei.
- Bodentexturen (Paket 8): nahtlos kachelbar, nur Bilder, kein 3D.

ABLAUF
- Arbeite immer nur eine Runde (höchstens 6 Modelle), dann stopp.
- Bevor du etwas startest, das Geld oder Credits kostet, sag mir, wie viel die Runde ungefähr kostet, und warte auf mein Ja.
- Nach jeder Runde bekomme ich: ein Übersichtsbild aller neuen Modelle, die Ausgabe von pruefen.py, eine ehrliche Liste mit Schwächen und ein ZIP Runde_X.Y.zip mit dem Ordner ERGEBNIS, höchstens 200 MB.
- Führe FORTSCHRITT.md im ZIP mit: fertige Runden, Stil-Entscheidungen, was gut funktioniert hat. In einem neuen Chat lade ich sie wieder hoch.
- Schreib kurz, auf Deutsch, ohne Fachwörter.

Fang jetzt an: Sag mir Weg A oder B. Danach kommt nur Runde 0.1, das sind die 6 Probe-Modelle (Lenn, Kirschbaum, Fels, Haus, Wolf, Schwert). Erst wenn ich sage, dass sie gut aussehen, geht es mit Runde 1.1 weiter.
