-- Prüft die Planer-Mathe aus AutopilotClient.lua (herm, pfad, nachTempo).
-- Start: sh tests/planer_test.sh (braucht das luau-Programm, https://github.com/luau-lang/luau/releases)
local fehler = 0
local function nah(a, b, eps, was)
	if math.abs(a - b) > eps then
		print(("FEHLER %s: %.4f statt %.4f"):format(was, a, b))
		fehler += 1
	end
end

-- Ausweichkurve: startet bei d0 mit Schräglage m0, endet nach Lt gerade auf d
nah(herm(1, 0.2, 5, 20, 0), 1, 1e-9, "herm Start")
nah(herm(1, 0.2, 5, 20, 20), 5, 1e-9, "herm Ende")
local _, steigung0 = herm(1, 0.2, 5, 20, 0)
nah(steigung0, 0.2, 1e-9, "herm Schräglage am Start")
local _, steigungEnde = herm(1, 0.2, 5, 20, 20)
nah(steigungEnde, 0, 1e-9, "herm gerade am Ende")

-- Halte-Strecke: erst auf d0 bleiben, dann versetzen
nah(pfad(2, 0, 8, 15, 30, 10), 2, 1e-9, "pfad hält d0")
nah(pfad(2, 0, 8, 15, 30, 45), 8, 1e-9, "pfad am Ende auf d")

-- Rollend vorlassen: mit dem Ergebnis kommt das Auto genau zur Zeit tZ an, nicht früher
local function ankunft(v, b, an, vc) -- erst auf vc bremsen, dann rollen
	if vc >= v then return an / v end
	local db = (v * v - vc * vc) / (2 * b)
	if db >= an then return (v - math.sqrt(math.max(0, v * v - 2 * b * an))) / b end
	return (v - vc) / b + (an - db) / vc
end
for _, f in ipairs({ { 60, 40, 80, 3 }, { 30, 25, 50, 4 }, { 100, 80, 200, 2.5 } }) do
	local v, b, an, tZ = f[1], f[2], f[3], f[4]
	local vc = nachTempo(v, b, an, tZ)
	if vc > v then
		print("FEHLER nachTempo: schneller als jetzt") fehler += 1
	elseif vc > 0.1 then
		nah(ankunft(v, b, an, vc), tZ, 0.01, ("nachTempo Ankunft v=%d"):format(v))
	end
	if ankunft(v, b, an, vc + 0.5) >= tZ then print("FEHLER nachTempo: unnötig langsam") fehler += 1 end
end
-- Ist man ohnehin erst nach tZ da: Tempo halten
nah(nachTempo(20, 30, 100, 2), 50, 1e-9, "nachTempo ohne Bremsen")

print(fehler == 0 and "Alle Planer-Tests ok" or (fehler .. " Fehler"))
if fehler > 0 then error("Tests fehlgeschlagen") end
