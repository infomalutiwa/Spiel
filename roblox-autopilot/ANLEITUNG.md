# Autopilot für Roblox (eigene Spiele)

## Einbauen
| Datei | Wohin in Studio | Typ |
|---|---|---|
| AutopilotServer.lua | ServerScriptService | Script |
| AutopilotClient.lua | StarterPlayer > StarterPlayerScripts | LocalScript |
| AmpelBeispiel.lua (optional) | ServerScriptService | Script |

Fertig. Das läuft mit jedem Auto, das einen **VehicleSeat** hat. **A-Chassis** braucht zusätzlich den kleinen Hook unten.

## Bedienung
- **M** / Knopf „Karte“ / Gamepad **Y**: Karte von oben
- Tippen: Ziel setzen. **Shift** oder „Mehrere: An“: Zwischenstopps (bis 8)
- Ziehen = verschieben, Mausrad / zwei Finger / L1 R1 = Zoom
- **1 / 2 / 3 / 4**: Chill / Normal / Rennen / Highway, auch während der Fahrt
- **Highway:** kein Ziel nötig. Karte auf, **4**, Losfahren = Vollgas der Straße nach
- Selbst lenken oder Gas geben, oder „Stop“: Autopilot aus

## Was er kann
**Rennmodus**
- Berechnet eine **Ideallinie** (minimale Krümmung): außen anfahren, innen Scheitelpunkt, außen raus; nutzt die ganze Breite, schneidet Kurven, auch übers Gras, nie über Abgründe/Wasser/Wände
- **Planer** prüft jeden Physikschritt viele mögliche Linien (seitlich alle 2 Studs, je weich und scharf, dazu „erst geradeaus, dann versetzen“ für Slaloms): Hindernis? kreuzt gleich jemand? wie viel Zeit kostet es? → fährt drumherum und überholt statt zu bremsen; bremst nur, wenn keine Linie frei ist
- Weicht nur aus, wenn etwas **wirklich** auf seiner Linie liegt: 360°-Scan, aber ist die Ideallinie frei, bleibt er drauf
- Fährt an der **gemessenen Haftgrenze** und tastet sich weiter ran (lernt sie live)
- Ignoriert Fußgänger (nur Autos zählen, wie in Jailbreak-artigen Spielen; wieder an mit `personen = true`), achtet auf rote Ampeln (abschaltbar: `ampeln = false`)
- Nutzt den Gehweg zum Kurvenschneiden, wenn er befahrbar ist (Bordstein unter 2,5 Studs)
- Hält eine gewählte Seite beim Überholen (kein Hin-und-her), kehrt mit langen, sanften Bögen ohne Tempoverlust auf die Linie zurück
- Sieht er von weitem, dass jede Linie auf etwas Festes stößt (Straßensperre), biegt er sofort anders ab statt hinzufahren und zu wenden
- Lernt Bremse und Grip auch aus Teilbremsungen und Kurven mit Gas/Bremse (Reibungskreis): bremst später, fährt Kurven schneller

**Highway**
- Folgt der Straße endlos: mit Straßennetz an jeder Kreuzung geradeaus, ohne Netz tastet er die Fahrbahn vor sich ab
- **Bleibt auf seiner Richtungsfahrbahn:** jede Kante quer zur Fahrt über 0,5 Studs (auch eine flache Mittelinsel, Bordstein) ist Grenze, anderer Belag auch. Steigungen in Fahrtrichtung sind erlaubt. Wird die Fahrbahn breiter (Ausfahrt), nimmt er den Teil, der geradeaus weitergeht
- **Schlängelt sich durch:** rechnet jedes Auto als Rechteck mit Tempo und Spurwechsel voraus. Passt er durch eine Lücke (neben einem Auto oder zwischen zweien), fährt er mit Vollgas durch; ist sie zu eng, folgt er mit Abstand
- In ein Auto **daneben oder dahinter** zieht er nie rüber. Vorne folgt er, bis eine Linie frei ist
- Gegenverkehr und Autos hinter der Fahrbahnkante (andere Richtungsfahrbahn) ignoriert er

**Chill/Normal:** bleibt in der Spur, rundet Kurven nur leicht ab, folgt lieber als zu überholen.

**Alle Modi**
- Route: eigenes Straßennetz (A*) → sonst Roblox-Pathfinding → sonst direkt
- **Regelt im Physiktakt** (vor jedem Physikschritt, ~16 ms) und rechnet die Reaktionszeit des Autos voraus
- **Lernt jedes Auto live:** wie stark es auf Lenkung reagiert (je Tempo), echte Beschleunigung, Bremskraft und Grip
- **Lenkung mit Rückführung:** Soll-Kurve → gelernte Lenkkennlinie → misst die echte Kurve und korrigiert (kein Unter-/Übersteuern)
- **Gas/Bremse mit Vorsteuerung** aus den gelernten Werten + Feinregelung (kein Zu-früh/Zu-spät-Bremsen)
- Tempoplanung: bremst **vor** Kurven, Tempolimits und dem Ziel, Kurventempo nach echter Haftung; Bremsen in die Kurve hinein (Reibungskreis)
- **3D-Gelände:** misst Steigung, Kuppen, Senken und Querneigung unter der Linie. Bergab früher bremsen, bergauf mehr Gas, Steilkurven schneller, auf Kuppen so langsam, dass er nicht abhebt (`kuppenLast`), Rampen zählen nicht als Wand. In der Luft: kein Gas, kein Lenken, nichts lernen
- **Umleitung:** steht eine Straße dicht (z. B. Unfall, Absperrung), sperrt er sie 30 s und rechnet einen anderen Weg
- **Vorhersage:** rechnet aus, wo Personen und Autos in den nächsten 3 s sind, und bremst schon bevor jemand vor dem Auto steht
- Abstandstempomat hinter anderen Autos
- Weicht stehenden Hindernissen aus; Personen lässt er rollend vorbei (rechnet aus, wie langsam er sein muss, damit sie schon drüben sind, Bremsweg eingerechnet), entgegenkommende Personen behandelt er wie Hindernisse
- Rote Ampeln, Tempozonen, Abgrund/Wasser voraus
- Befreit sich aus dem Feststecken (rückwärts oder rangieren), rechnet neu, gibt nach 5 Versuchen auf; Wenden mit Dreipunktwende, wenn der Bogen zu ist
- Erkennt Umkippen, Aussteigen, manuelles Eingreifen
- Anzeige: Modus, km/h, Grund (z. B. „Rote Ampel“), Reststrecke, Ankunftszeit

## Jedes Auto
Er braucht nur einen **VehicleSeat** und stellt sich selbst auf das Auto ein:
- **Größe** misst er aus dem Modell (Länge, Breite, Front, Heck)
- **Lenkung, Beschleunigung, Bremse, Grip** lernt er in den ersten Sekunden der Fahrt und immer weiter. Am Anfang fährt er vorsichtiger
- **Höchsttempo:** nimmt `MaxSpeed` vom Sitz. Ist es 0 (A-Chassis), startet er mit `START_MAX_TEMPO` (160 Studs/s); kann das Auto mehr, hebt er die Grenze selbst an. Fest vorgeben: Attribut `AutopilotMaxTempo` am Auto oder Sitz
- **Andere Schwerkraft** im Spiel (`workspace.Gravity`) rechnet er mit ein
- **Schwaches Gerät:** braucht die Planung zu lange, plant er automatisch seltener statt zu ruckeln
- **Schnell gefahren:** je schneller, desto mehr Abstand beim Vorbeifahren

Damit es klappt:
- Das Auto muss dem Fahrer gehören (Netzwerk-Besitzer = Fahrer). Das ist in Roblox Standard. Setzt dein Server-Skript `SetNetworkOwner(nil)`, reagiert das Auto nicht auf den Autopiloten
- Eigenes Fahrskript statt Sitz-Steuerung: Gas und Lenkung aus den Sitz-Attributen `AutopilotGas` und `AutopilotLenkung` lesen (siehe unten)
- Lenkt das Auto sehr anders als normal (z. B. Panzerlenkung), hilft `AutopilotLenkwinkel` (Grad) und `AutopilotRadstand` am Auto

## Anlernen beim Losfahren
Mit einem Automodell, das er noch nicht kennt (`AUTO_KALIBRIEREN = true`), lernt er in den ersten Sekunden aktiv. Das passiert nur auf freier, gerader, ebener Strecke, sonst fährt er normal und macht später weiter:
1. **Slalom:** kleine Schlangenlinien, nur etwa 1 Stud um seine Linie. Vorher prüft er per Strahl, dass links und rechts vor ihm dieselbe Fahrbahn weitergeht (gleiche Höhe, kein Gras/Sand/Wasser), sonst fährt er normal weiter. Er misst, wie träge die Lenkung umschwenkt, und lenkt rechtzeitig um. Gelernt wird pro Bogen aus dem eingeschwungenen Teil, die Straßenkurve rechnet er heraus. Lenkt das Auto falsch herum, bricht er ab. In jedem Tempobereich (25 Studs/s) bleibt er, bis genug Proben da sind, sonst Vollgas, dabei misst er die Beschleunigung.
2. **Bremstest:** einmal voll bremsen, bis 40 % Tempo weg sind (nur wenn hinter ihm frei ist).

Die Statusleiste zeigt „Anlernen: Slalom · Bereich 2/5“, danach „Auto angelernt“. Nach spätestens `KALIB_MAX_ZEIT` (25 s) ist Schluss.
Die Werte bleiben pro Automodell (Name) für die Sitzung und stehen als JSON im Attribut **`AutopilotKalibrierung`** am Auto. Tipp: im Studio-Test das Attribut am Auto kopieren und beim Modell in `ServerStorage` (oder wo es gespawnt wird) einfügen, dann ist jedes Auto dieses Typs sofort angelernt. Neu anlernen: Attribut löschen.
**Grip** lernt er beim Slalom nicht bis zur Grenze (dafür müsste er rutschen). Er startet mit 80 Studs/s² und tastet sich in Kurven nach oben.

## A-Chassis
A-Chassis liest `VehicleSeat.ThrottleFloat/SteerFloat` nicht, es liest nur die Tasten. Damit der Autopilot stufenlos fährt (kein Zappeln), im Auto-Modell das LocalScript **Drive** (unter `A-Chassis Tune` > `Plugins`/`A-Chassis Interface`) öffnen und in der Schleife, die jeden Frame läuft (`RunService.Stepped`/`Heartbeat`), **vor** `Steering()` einfügen:

```lua
local ap = car.DriveSeat
if ap:GetAttribute("AutopilotAktiv") then
	ap:SetAttribute("AutopilotHook", true)
	local gas = ap:GetAttribute("AutopilotGas") or 0
	_GThrot = math.max(gas, 0)
	_GBrake = math.max(-gas, 0)
	_GSteerT = ap:GetAttribute("AutopilotLenkung") or 0
end
```
Die Namen `_GThrot`, `_GBrake`, `_GSteerT` sind die von A-Chassis 6.x/1.7. Heißen sie in deiner Version anders, nimm die Variablen, die `DealWithInput` für Gas, Bremse und Lenkung setzt.
Fehlt der Hook, zeigt die Statusleiste „A-Chassis: Hook im Drive-Skript fehlt“.

## NPC-Verkehr
Autos ohne VehicleSeat (NPC-Verkehr) findet er so:
- Tag `AutopilotVerkehr` am Auto-Modell (oder an einem Part), oder
- Ordner-Namen in `CONFIG.VERKEHR_ORDNER` (eingetragen: `TrafficFolder`, `more tarffic`, `VanishingTrafficFolder`): jedes Model darin ist ein Auto, Unterordner werden mit durchsucht

Position: `PrimaryPart` des Modells (sonst das erste Part). Größe: vom PrimaryPart, wenn es die Karosserie ist, sonst aus dem Modell. Tempo: aus `AssemblyLinearVelocity`, oder gemessen aus der Bewegung, wenn der Verkehr per CFrame geschoben wird. Autos mehr als 15 Studs höher oder tiefer (Brücke, Tunnel) zählen nicht. Die Autos dürfen CanCollide aus haben; er sieht sie über die Liste, nicht per Strahl. Alle Strahlen nutzen `RespectCanCollide`: unsichtbare Trigger ohne Kollision sind weder Wand noch Boden.

## Optional: besser fahren auf deiner Map
**Straßen** (empfohlen; Ordner-Attribut `StrassenBreite` = wie breit die Straße ist, dann schneidet der Rennmodus nur innerhalb der Straße, dann fährt er auf der Spur statt quer übers Gras):
1. Ordner `AutopilotStrassen` in Workspace
2. Unsichtbare, verankerte Parts (CanCollide aus) als Punkte auf die Straßenmitte, alle 20–40 Studs und an jede Kreuzung
3. Am Ordner Attribut `AutoVerbinden` = 45 (verbindet Punkte, die näher als 45 sind) und `SpurVersatz` = 5 (fährt rechts)
4. Optional pro Punkt Attribut `Tempo` (Studs/s)

**Ampeln:** Part an der Haltelinie, Vorderseite zum Verkehr, Tag `AutopilotAmpel`, Attribut `Gruppe` 1 oder 2 → `AmpelBeispiel.lua` schaltet sie.

**Tempozonen:** Part (unsichtbar, CanCollide aus), Tag `AutopilotTempo`, Attribut `Tempo`.

**Sperrzonen fürs Pathfinding:** PathfindingModifier mit Label `AutopilotVermeiden`.

**Gelände:** Straßen dürfen steigen, fallen und schräg sein. Die Punkte im Ordner `AutopilotStrassen` einfach auf die Fahrbahn legen; die Höhe misst er selbst per Strahl nach unten.

**Pro Auto (Attribute am Modell oder Sitz):** `AutopilotMaxTempo`, `AutopilotRadstand`, `AutopilotLenkwinkel` (Grad), `AutopilotLaenge`, `AutopilotBreite` (Studs; sonst misst er die Teile mit Kollision, abstehende Deko zählt nicht).

**Eigenes Fahrskript:** Liest es nicht `VehicleSeat.ThrottleFloat/SteerFloat`, dann lies die Sitz-Attribute `AutopilotGas`, `AutopilotLenkung`, `AutopilotAktiv`.

## Feintuning
**K** zeigt die Messwerte live (Lenkkennlinie, Grip, Abweichung von der Route, Rechenzeit) und markiert Lenkziel (gelb) und vorhergesagte Position (pink).
Die ersten 20–30 Sekunden fährt er vorsichtiger, bis er das Auto kennt.

Oben in `AutopilotClient.lua` unter `CONFIG`. Typische Fälle:
- Bremst zu spät → `bremsBeschl` kleiner
- Fliegt aus Kurven → `querBeschl` kleiner
- Rennlinie zu wild / schneidet zu viel → `KORRIDOR_MAX` kleiner
- Überholt zu riskant → im Modus Rennen `sicherheit` größer, `abweichGewicht` größer
- Ruckelt auf schwachen Geräten → `PLAN_TAKT = 0.05`
- Pendelt um die Linie → `VORAUSSCHAU_MIN` größer oder `LENK_KP` kleiner
- Zittert auf der Geraden → `LENK_TOTZONE` größer (z. B. 0.02) oder `LENK_GLAETTUNG_TEMPO` größer
- Highway: schlängelt zu knapp → im Modus Highway `minLuecke`/`zeitLuecke` größer; fährt über eine Mittelinsel → `stufeMax` kleiner
- Reagiert zu spät → `LATENZ` größer (z. B. 0.1)
- Hebt auf Kuppen ab → im Modus `kuppenLast` größer
- Rennmodus quetscht sich zu knapp durch → `sicherheit` größer
- Umleitung zu früh/zu spät → `SPERR_ZEIT`, `SPERR_RADIUS`
- Findet keine Route auf engen Straßen → am Server-Script Attribut `AgentRadius` = 4

## Tests
Ohne Roblox, mit dem `luau`-Programm (https://github.com/luau-lang/luau/releases):
- `sh tests/planer_test.sh`: Ausweichkurven und Tempo-Mathe
- `sh tests/highway_test.sh`: Highway-Planer auf einer nachgebauten Autobahn (überholen, Lücken, Gegenverkehr, Auto daneben)
