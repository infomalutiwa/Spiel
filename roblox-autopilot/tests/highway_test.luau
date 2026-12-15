
-- ============== Tests ==============
-- Gerade Fahrbahn, 40 Studs breit (Versatz -20..20), Spuren bei -14, 0, 14. Ich fahre bei x=100 mittig mit 120 Studs/s.
local route = { punkte = {}, N = {}, S = {}, minOff = {}, maxOff = {} }
for i = 1, 500 do
	route.punkte[i] = Vector3.new((i - 1) * 4, 0, 0)
	route.N[i], route.S[i], route.minOff[i], route.maxOff[i] = NRM, (i - 1) * 4, -20, 20
end
local HW = { zeitLuecke = 0.3, minLuecke = 3, zeitGewicht = 5, abweichGewicht = 0.3, personen = false, endlos = true, ausweichMax = 16 }
local fehler = 0
local function lauf(npc, d0)
	table.clear(NPC)
	for _, n in ipairs(npc) do table.insert(NPC, n) end
	planer.d, planer.sH, planer.sAb = d0 or 0, 0, 0
	plane(route, 26, 100, d0 or 0, 0, Vector3.new(107, 1, 0), 1, 3, 120, 120, HW, 60, 90)
	return planer
end
local function pruefe(ok, was, p)
	if not ok then
		print(("FEHLER %s (d=%.1f v=%.0f %s)"):format(was, p.d, p.vErlaubt, tostring(p.grund)))
		fehler += 1
	end
end
local function auto(x, o, vx, vz) return { p = Vector3.new(x, 0, o), v = Vector3.new(vx, 0, vz or 0), r = 3.5, L = 14, B = 7 } end

local p = lauf({})
pruefe(math.abs(p.d) < 1 and p.vErlaubt >= 119, "freie Bahn: geradeaus mit Vollgas", p)

p = lauf({ auto(180, 0, 30) }) -- langsames Auto vorne in meiner Spur
pruefe(math.abs(p.d) >= 9 and p.vErlaubt >= 110, "langsames Auto vorne: überholen statt bremsen", p)

p = lauf({ auto(180, 0, 30), auto(100, 14, 120), auto(100, -14, 120) }) -- vorne langsam, links und rechts je eins neben mir
pruefe(not p.tabu and p.vErlaubt < 110, "beide Seiten belegt: bremsen, kein Auto daneben berühren", p)

p = lauf({ auto(180, 0, 30), auto(100, 14, 120) }) -- rechts neben mir belegt: nach links
pruefe(p.d <= -9 and p.vErlaubt >= 100, "rechts belegt: links vorbei", p)

p = lauf({ auto(170, 0, -100) }) -- Gegenverkehr in meiner Spur? (eigene Fahrbahn) zählt nicht, falsche Richtung = andere Fahrbahn
pruefe(p.vErlaubt >= 119, "Gegenverkehr wird ignoriert", p)

p = lauf({ auto(200, 30, 20) }) -- Auto außerhalb der Fahrbahn (andere Richtungsfahrbahn)
pruefe(math.abs(p.d) < 1 and p.vErlaubt >= 119, "Auto hinter der Fahrbahnkante wird ignoriert", p)

p = lauf({ auto(400, 0, 110) }) -- weit vorn, fast gleich schnell: kein Grund zu reagieren
pruefe(p.vErlaubt >= 115, "weit weg und fast gleich schnell: nicht bremsen", p)

-- Lücke zwischen zwei langsamen Autos: links und rechts außen zu, die Lücke dazwischen ist 11 Studs breit (Auto 7)
p = lauf({ auto(170, -8, 40), auto(170, 10, 40), auto(170, -19, 40), auto(170, 19, 40) })
pruefe(not p.tabu and math.abs(p.d - 1) < 2.5 and p.vErlaubt >= 110, "Lücke reicht: mittig durch, ohne zu bremsen", p)

-- Lücke zu eng: 7 Studs Platz für ein 7 Studs breites Auto
p = lauf({ auto(170, -7, 40), auto(170, 7, 40), auto(170, -19, 40), auto(170, 19, 40) })
pruefe(p.vErlaubt < 100, "Lücke zu eng: nicht durchquetschen, bremsen", p)

-- Verkehr, der per CFrame geschoben wird (AssemblyLinearVelocity = 0): Tempo aus der Bewegung messen
local npcTeil = { Position = Vector3.new(0, 0, 0), AssemblyLinearVelocity = Vector3.zero }
local ersterBlick = gemessenesTempo(npcTeil)
pruefe(ersterBlick == nil, "erster Blick: Tempo unbekannt, nicht als stehend werten", p)
for k = 1, 10 do
	UHR = k / 60
	npcTeil.Position = Vector3.new(100 * UHR, 0, 0) -- 100 Studs/s
	gemessenesTempo(npcTeil)
end
local gemessen = gemessenesTempo(npcTeil)
pruefe(gemessen and math.abs(gemessen.X - 100) < 5, ("CFrame-Verkehr: Tempo gemessen (%.0f statt 100)"):format(gemessen and gemessen.X or -1), p)

if fehler == 0 then print("Alle Highway-Tests ok") else print(fehler .. " Fehler") error("Highway-Tests fehlgeschlagen") end
