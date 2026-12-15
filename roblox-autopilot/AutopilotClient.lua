--[[ AUTOPILOT – Client
  Ort: StarterPlayer > StarterPlayerScripts > LocalScript "AutopilotClient"
  Braucht: Script "AutopilotServer" in ServerScriptService.

  BEDIENUNG (im Auto)
    M / Knopf "Karte" / Gamepad Y   Karte öffnen/schließen
    Klicken/Tippen                  Ziel setzen (Shift oder "Mehrere: An" = Zwischenstopps)
    Ziehen, Mausrad, zwei Finger    Karte verschieben / zoomen
    Gamepad auf der Karte           Stick = verschieben, L1/R1 = Zoom, X = Ziel,
                                    Steuerkreuz hoch = Losfahren, links/rechts = Modus, B = zu
    1 / 2 / 3 / 4                   Chill / Normal / Rennen / Highway (auch während der Fahrt)
    Selbst lenken oder Gas geben    Autopilot aus (Tastatur, Gamepad, Handy)

  OPTIONAL IM SPIEL (ohne läuft er auch, mit fährt er besser)
    workspace.AutopilotStrassen     Ordner mit Parts = Straßenknoten.
      Verbindung: ObjectValue im Knoten, Value = Nachbarknoten (Attribut Einbahn = true für Einbahn)
      oder Ordner-Attribut AutoVerbinden = Abstand in Studs (verbindet alle Knoten, die so nah sind).
      Ordner-Attribut SpurVersatz = Studs nach rechts (Rechtsverkehr, z. B. 5).
      Knoten-Attribut Tempo = Tempolimit (Studs/s) an diesem Knoten.
    Tag "AutopilotAmpel"            Part an der Haltelinie, Vorderseite zum Verkehr, Attribut Rot.
    Tag "AutopilotTempo"            Part als Zone, Attribut Tempo = Limit in Studs/s.
    Tag "AutopilotVerkehr"          NPC-Autos ohne VehicleSeat (Model oder Part), oder Ordner in CONFIG.VERKEHR_ORDNER.
    Attribute am Auto oder Sitz     AutopilotMaxTempo, AutopilotRadstand, AutopilotLenkwinkel (Grad).
    Eigenes Fahrskript              liest VehicleSeat.ThrottleFloat/SteerFloat
                                    oder die Sitz-Attribute AutopilotGas/AutopilotLenkung/AutopilotAktiv.
    A-Chassis                       liest die Floats nicht: kleinen Hook ins Drive-Skript (ANLEITUNG.md).
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")

local player = Players.LocalPlayer
local pfadRemote = ReplicatedStorage:WaitForChild("AutopilotPfad")

-- ============================== EINSTELLUNGEN ==============================
local CONFIG = {
	KARTEN_TASTE = Enum.KeyCode.M,
	MODI = {
		-- tempo: Anteil vom Höchsttempo | querBeschl/bremsBeschl: Obergrenzen (Studs/s²), sonst gelernte Werte
		-- zeitLuecke/minLuecke: Abstand | rennlinie: Kurven schneiden auf Ideallinie | spurToleranz: sonst so viel Spielraum
		-- zeitGewicht/abweichGewicht: Planer – wie teuer Tempoverlust bzw. Abweichen von der Linie ist
		-- sicherheit: Extra-Abstand beim Vorbeifahren | ampeln: rote Ampeln beachten
		-- reserve: Anteil der gemessenen Haftung/Bremskraft (>1 = tastet sich an die Grenze ran und lernt sie)
		-- personen = false: Fußgänger ignorieren (Rennen: nur andere Autos zählen)
		-- kuppenLast: so viel Bodendruck muss auf Kuppen bleiben (0.2 = fast abheben, 1 = kein Abheben-Risiko)
		-- endlos: kein Ziel nötig, folgt einfach der Straße | ausweichMax: so weit (Studs) schlängelt er seitlich
		-- stufeMax: höhere Kante quer zur Straße (Studs) gilt als Grenze (Highway 0.5 = auch eine flache Mittelinsel)
		{ name = "Chill",  tempo = 0.55, querBeschl = 30,  bremsBeschl = 22,  zeitLuecke = 1.8, minLuecke = 10,
			rennlinie = false, spurToleranz = 1.5, zeitGewicht = 1, abweichGewicht = 4,   sicherheit = 1.5, ampeln = true, reserve = 0.85, kuppenLast = 0.6,
			farbe = Color3.fromRGB(60, 170, 110) },
		{ name = "Normal", tempo = 0.8,  querBeschl = 50,  bremsBeschl = 38,  zeitLuecke = 1.2, minLuecke = 7,
			rennlinie = false, spurToleranz = 1.5, zeitGewicht = 1, abweichGewicht = 2.5, sicherheit = 1,   ampeln = true, reserve = 0.9, kuppenLast = 0.45,
			farbe = Color3.fromRGB(70, 130, 220) },
		{ name = "Rennen", tempo = 1.0,  querBeschl = 999, bremsBeschl = 999, zeitLuecke = 0.4, minLuecke = 4,
			rennlinie = true,  spurToleranz = 0,   zeitGewicht = 4, abweichGewicht = 0.5, sicherheit = 0.2, ampeln = true, reserve = 1.04, kuppenLast = 0.2, personen = false,
			farbe = Color3.fromRGB(210, 60, 60) },
		{ name = "Highway", tempo = 1.0, querBeschl = 999, bremsBeschl = 999, zeitLuecke = 0.3, minLuecke = 3,
			rennlinie = false, spurToleranz = 2.5,   zeitGewicht = 5, abweichGewicht = 0.3, sicherheit = 0.2, ampeln = false, reserve = 1.04, kuppenLast = 0.2, personen = false,
			endlos = true, ausweichMax = 16, stufeMax = 0.5,
			farbe = Color3.fromRGB(235, 140, 30) },
	},
	ZIEL_RADIUS = 12,             -- Studs: Ziel erreicht
	ZWISCHENSTOPP_RADIUS = 18,    -- Studs: Zwischenstopp abgehakt
	VORAUSSCHAU_MIN = 12,         -- Lenk-Vorausschau (Studs), wächst mit dem Tempo: schnell = weiter voraus = ruhiger
	VORAUSSCHAU_FAKTOR = 0.45,
	VORAUSSCHAU_MAX = 70,
	PLANUNG_DISTANZ = 300,        -- so weit voraus plant er Kurven und Bremsungen
	NEUBERECHNEN_ABWEICHUNG = 35, -- so weit neben der Route -> neue Route
	KNOTEN_SUCHRADIUS = 150,      -- max. Abstand zum nächsten Straßenknoten
	MAX_STOPPS = 8,
	-- Regelung (nur ändern, wenn du weißt, was du tust)
	LATENZ = 0.06,                -- s: Reaktionsweg des Autos, wird vorausberechnet
	LENK_KP = 0.4,                -- Rückführung gemessene Krümmung
	LENK_KI = 1.5,
	LENK_GLAETTUNG = 0.04,        -- s: filtert nur Messrauschen
	LENK_GLAETTUNG_TEMPO = 0.0004, -- s pro Studs/s: schnell = sanfter (bei 150 Studs/s +0,06 s, wird vorausberechnet)
	LENK_TOTZONE = 0.01,          -- kleinste Lenkbewegung: darunter geradeaus (kein Zittern auf der Geraden)
	GAS_KP = 0.04,
	GAS_KI = 0.05,
	TEMPO_ZEITKONSTANTE = 0.4,    -- s: wie direkt das Tempo nachgeregelt wird
	VORHERSAGE_SEKUNDEN = 3,      -- so weit sagt er Personen/Autos voraus
	DEBUG_TASTE = Enum.KeyCode.K, -- Messwerte anzeigen
	LINIEN_ABSTAND = 4,           -- Studs zwischen Linienpunkten
	KORRIDOR_MAX = 24,            -- so weit (Studs) darf die Linie seitlich von der Route weg
	AUSWEICH_MAX = 10,            -- Planer: seitliche Versätze von -10 bis +10 Studs
	AUSWEICH_SCHRITT = 2,
	SPERR_ZEIT = 30,              -- s: Straße mit festem Hindernis wird so lange umfahren
	SPERR_RADIUS = 25,
	HIGHWAY_LAENGE = 900,         -- Highway: so weit voraus folgt er der Straße, wird unterwegs verlängert
	PLAN_TAKT = 0,                -- s zwischen Planungen (0 = jeden Physikschritt; bei Ruckeln 0.05)
	STRASSEN_ORDNER = "AutopilotStrassen",
	AMPEL_TAG = "AutopilotAmpel",
	TEMPOZONE_TAG = "AutopilotTempo",
	VERKEHR_TAG = "AutopilotVerkehr",
	VERKEHR_ORDNER = { "TrafficFolder", "more tarffic", "VanishingTrafficFolder" }, -- Ordner im workspace mit NPC-Autos (Models, auch in Unterordnern)
	-- Anlernen beim Losfahren: auf freier, gerader Strecke Vollgas, kleine Schlangenlinien in der eigenen Spur, kurzer Bremstest.
	-- Ergebnis bleibt pro Automodell (Name) für die Sitzung und steht als Attribut "AutopilotKalibrierung" am Auto.
	AUTO_KALIBRIEREN = true,
	KALIB_LENK_MAX = 0.3,         -- größter Lenkausschlag beim Slalom (bei hohem Tempo automatisch kleiner)
	KALIB_LENK_MIN = 0.06,
	KALIB_QUER = 6,               -- Studs/s²: so stark ziehen die Schlangenlinien quer (weit unter der Haftgrenze)
	KALIB_BREITE = 0.6,           -- Studs: so weit pendelt er um seine Linie (gemessen bleibt er unter ~1)
	KALIB_PROBEN = 40,            -- ruhige Lenk-Proben pro Tempobereich (60 pro Sekunde)
	KALIB_TEMPO_ANTEIL = 0.7,     -- Tempobereiche bis zu diesem Anteil vom Höchsttempo anlernen
	KALIB_MAX_ZEIT = 25,          -- s Fahrzeit: dann Schluss, auch wenn noch Bereiche fehlen
	START_MAX_TEMPO = 160,        -- Studs/s, wenn MaxSpeed am Sitz fehlt oder 0 ist (A-Chassis); er lernt nach oben weiter
}
local BLAU = Color3.fromRGB(80, 160, 255)
local GRAU = Color3.fromRGB(30, 30, 36)
local OBEN = Vector3.new(0, 1, 0)
local KARTE_RECHTS, KARTE_HOCH = Vector3.new(1, 0, 0), Vector3.new(0, 0, -1) -- Karte: Norden = oben

-- ============================== ZUSTAND ==============================
local modusNr = 1
local stopps, naechsterStopp = {}, 1
local route, segIdx = nil, 1          -- route = { punkte = {Vector3}, limits = {number|false}, art = string }
local aktiv, karteOffen, mehrfach = false, false, false
local profil = nil
local routenVersion, letzteBerechnung = 0, -math.huge
local fertigVersion = 0 -- letzte Berechnung, die bis zur Ideallinie durchlief
local lenkenAlt, integral, tempoGlatt = 0, 0, 0
local stehtSeit, umgekipptSeit = 0, 0
local befreien = { bis = 0, gas = 0, lenken = 0, anzahl = 0, letzte = 0, danachNeu = false }
local karte = { mitte = Vector3.zero, zoom = 400, druck = nil, start = nil, letzte = nil, bewegt = false,
	pinchStart = 400, stick = Vector2.zero, zoomRein = false, zoomRaus = false }
local sperren = {} -- { pos = Vector3, bis = Zeit }: Stellen mit festem Hindernis -> Route außen herum
local steuerung -- ControlModule (für "selbst lenken = Autopilot aus")

task.spawn(function()
	local ok, modul = pcall(function()
		return require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10))
	end)
	if ok and modul and modul.GetControls then steuerung = modul:GetControls() end
end)

-- ============================== HILFEN ==============================
local function flach(v) return Vector3.new(v.X, 0, v.Z) end
local function einheit(v)
	local m = v.Magnitude
	return m > 1e-6 and v / m or Vector3.zero
end
local function kamera() return workspace.CurrentCamera end

local function aktuellerSitz()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local sitz = hum and hum.SeatPart
	if sitz and sitz:IsA("VehicleSeat") then return sitz end
	return nil
end

-- Größtes Modell um den Sitz, das noch "Auto-groß" ist (nicht der ganze Parkplatz)
local function autoModell(sitz)
	local auto = (sitz.Parent and sitz.Parent:IsA("Model")) and sitz.Parent or sitz
	local p = auto.Parent
	while p and p ~= workspace and p:IsA("Model") do
		local g = p:GetExtentsSize()
		if math.max(g.X, g.Z) > 80 then break end
		auto, p = p, p.Parent
	end
	return auto
end

local function attr(name, a, b)
	local v = a:GetAttribute(name)
	if v == nil and b then v = b:GetAttribute(name) end
	return v
end

-- Misst das Auto aus: Länge, Breite, Front/Heck, Tempo, Lenkung
local function erstelleProfil(sitz)
	local auto = autoModell(sitz)
	local cf = sitz.CFrame
	local mitte, groesse = cf, Vector3.new(6, 4, 10)
	if auto:IsA("Model") then mitte, groesse = auto:GetBoundingBox() end
	local function ausdehnung(r)
		return math.abs(mitte.RightVector:Dot(r)) * groesse.X
			+ math.abs(mitte.UpVector:Dot(r)) * groesse.Y
			+ math.abs(mitte.LookVector:Dot(r)) * groesse.Z
	end
	local laenge, breite = ausdehnung(cf.LookVector), ausdehnung(cf.RightVector)
	-- Abstehende Deko-Meshes (oft ohne Kollision) machen die Box viel zu groß: nur Teile mit Kollision messen
	local lMin, lMax, bMin, bMax = math.huge, -math.huge, math.huge, -math.huge
	for _, t in ipairs(auto:GetDescendants()) do
		if t:IsA("BasePart") and t.CanCollide then
			local function halb(r)
				return (math.abs(t.CFrame.RightVector:Dot(r)) * t.Size.X + math.abs(t.CFrame.UpVector:Dot(r)) * t.Size.Y
					+ math.abs(t.CFrame.LookVector:Dot(r)) * t.Size.Z) / 2
			end
			local rel = t.Position - cf.Position
			local l, b = rel:Dot(cf.LookVector), rel:Dot(cf.RightVector)
			local hl, hb = halb(cf.LookVector), halb(cf.RightVector)
			lMin, lMax = math.min(lMin, l - hl), math.max(lMax, l + hl)
			bMin, bMax = math.min(bMin, b - hb), math.max(bMax, b + hb)
		end
	end
	if lMax > lMin and lMax - lMin < laenge then
		laenge = lMax - lMin
		mitte = CFrame.new(cf.Position + cf.LookVector * ((lMin + lMax) / 2) + cf.RightVector * ((bMin + bMax) / 2))
	end
	if bMax > bMin and bMax - bMin < breite then breite = bMax - bMin end
	local festL, festB = attr("AutopilotLaenge", auto, sitz), attr("AutopilotBreite", auto, sitz)
	laenge = math.clamp(type(festL) == "number" and festL or laenge, 4, 60)
	breite = math.clamp(type(festB) == "number" and festB or breite, 3, 14)
	local maxFest = attr("AutopilotMaxTempo", auto, sitz)
	local maxTempo = type(maxFest) == "number" and maxFest or sitz.MaxSpeed
	if type(maxTempo) ~= "number" or maxTempo < 5 then maxTempo = CONFIG.START_MAX_TEMPO end -- unbekannt (A-Chassis: MaxSpeed 0), er lernt das echte Höchsttempo
	local lenkGrad = attr("AutopilotLenkwinkel", auto, sitz)
	local radstand = attr("AutopilotRadstand", auto, sitz)
	local vorneWelt = mitte.Position + cf.LookVector * (laenge / 2)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { auto, player.Character }
	rp.RespectCanCollide = true
	local bodenUnter = workspace:Raycast(vorneWelt + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), rp)
	return {
		sitz = sitz,
		auto = auto,
		vorneHoehe = bodenUnter and (vorneWelt.Y - bodenUnter.Position.Y) or 2,
		laenge = laenge,
		breite = breite,
		radstand = type(radstand) == "number" and radstand or laenge * 0.6,
		maxLenk = math.rad(type(lenkGrad) == "number" and lenkGrad or 35),
		maxTempo = maxTempo,
		maxFest = type(maxFest) == "number", -- per Attribut vorgegeben: nicht verändern
		aChassis = auto:FindFirstChild("A-Chassis Tune", true) ~= nil, -- braucht den Hook im Drive-Skript
		vorneLokal = cf:PointToObjectSpace(mitte.Position + cf.LookVector * (laenge / 2)),
		heckLokal = cf:PointToObjectSpace(mitte.Position - cf.LookVector * (laenge / 2)),
	}
end

-- ============================== SENSOREN ==============================
local hindernisParams = RaycastParams.new()
hindernisParams.FilterType = Enum.RaycastFilterType.Exclude
hindernisParams.IgnoreWater = true
hindernisParams.RespectCanCollide = true -- unsichtbare Trigger (CanCollide aus) sind weder Wand noch Boden
local bodenParams = RaycastParams.new()
bodenParams.FilterType = Enum.RaycastFilterType.Exclude
bodenParams.RespectCanCollide = true
local ausschluss = {}

local function setzeAusschluss(liste)
	ausschluss = liste
	hindernisParams.FilterDescendantsInstances = ausschluss
	bodenParams.FilterDescendantsInstances = ausschluss
end

local function istEigen(teil)
	if profil and (teil == profil.auto or teil:IsDescendantOf(profil.auto)) then return true end
	local char = player.Character
	if char and teil:IsDescendantOf(char) then return true end
	return profil ~= nil and teil:IsA("BasePart") and teil.AssemblyRootPart == profil.sitz.AssemblyRootPart
end

-- Raycast/Spherecast, der Teile vom eigenen Auto lernt und ignoriert
local function wirf(origin, richtung, radius, params)
	for _ = 1, 4 do
		local r
		if radius then
			r = workspace:Spherecast(origin, radius, richtung, params)
		else
			r = workspace:Raycast(origin, richtung, params)
		end
		if not r or not istEigen(r.Instance) then return r end
		table.insert(ausschluss, r.Instance)
		setzeAusschluss(ausschluss)
	end
	return nil
end

-- Abstand zum nächsten echten Hindernis (Boden und Rampen zählen nicht)
local function hindernisStrahl(origin, richtung, laenge, radius)
	local gefahren = 0
	for _ = 1, 3 do
		local r = wirf(origin, richtung * (laenge - gefahren), radius, hindernisParams)
		if not r then return nil end
		if r.Normal.Y > 0.7 then
			gefahren += r.Distance + 1
			if gefahren >= laenge then return nil end
			origin = origin + richtung * (r.Distance + 1) + Vector3.new(0, 1.5, 0)
		else
			return gefahren + r.Distance, r
		end
	end
	return nil
end

-- ============================== ROUTE ==============================
local function projiziere(a, b, p)
	local ab = flach(b - a)
	local l2 = ab:Dot(ab)
	if l2 < 1e-6 then return a end
	return a:Lerp(b, math.clamp(flach(p - a):Dot(ab) / l2, 0, 1))
end

local function baueStrassennetz()
	local ordner = workspace:FindFirstChild(CONFIG.STRASSEN_ORDNER)
	if not ordner then return nil end
	local knoten, nachbarn = {}, {}
	for _, t in ipairs(ordner:GetDescendants()) do
		if t:IsA("BasePart") then
			table.insert(knoten, t)
			nachbarn[t] = {}
		end
	end
	if #knoten < 2 then return nil end
	local function verbinde(a, b, einbahn)
		if a == b or not nachbarn[a] or not nachbarn[b] then return end
		nachbarn[a][b] = true
		if not einbahn then nachbarn[b][a] = true end
	end
	for _, k in ipairs(knoten) do
		for _, v in ipairs(k:GetChildren()) do
			if v:IsA("ObjectValue") and v.Value then verbinde(k, v.Value, v:GetAttribute("Einbahn") == true) end
		end
	end
	local autoAbstand = ordner:GetAttribute("AutoVerbinden")
	if type(autoAbstand) == "number" and autoAbstand > 0 then
		for i = 1, #knoten do
			for j = i + 1, #knoten do
				if (knoten[i].Position - knoten[j].Position).Magnitude <= autoAbstand then
					verbinde(knoten[i], knoten[j], false)
				end
			end
		end
	end
	local versatz = ordner:GetAttribute("SpurVersatz")
	local breite = ordner:GetAttribute("StrassenBreite")
	return { knoten = knoten, nachbarn = nachbarn, versatz = type(versatz) == "number" and versatz or 0,
		breite = type(breite) == "number" and breite or nil }
end

local function aStern(netz, start, ziel)
	local offen, inOffen = { start }, { [start] = true }
	local g, f, von = { [start] = 0 }, { [start] = (start.Position - ziel.Position).Magnitude }, {}
	while #offen > 0 do
		local bi = 1
		for i = 2, #offen do
			if f[offen[i]] < f[offen[bi]] then bi = i end
		end
		local akt = table.remove(offen, bi)
		inOffen[akt] = nil
		if akt == ziel then
			local weg = { akt }
			while von[akt] do
				akt = von[akt]
				table.insert(weg, 1, akt)
			end
			return weg
		end
		for n in pairs(netz.nachbarn[akt]) do
			local neu = g[akt] + (n.Position - akt.Position).Magnitude
			for _, sp in ipairs(sperren) do
				if sp.bis > os.clock() and (projiziere(akt.Position, n.Position, sp.pos) - sp.pos).Magnitude < CONFIG.SPERR_RADIUS then
					neu += 1e5
				end
			end
			if g[n] == nil or neu < g[n] then
				von[n], g[n] = akt, neu
				f[n] = neu + (n.Position - ziel.Position).Magnitude
				if not inOffen[n] then
					table.insert(offen, n)
					inOffen[n] = true
				end
			end
		end
	end
	return nil
end

local function strassenRoute(netz, von, nach, ohneVersatz)
	local function naechster(p)
		local best, bd = nil, CONFIG.KNOTEN_SUCHRADIUS
		for _, k in ipairs(netz.knoten) do
			local d = (k.Position - p).Magnitude
			if d < bd then best, bd = k, d end
		end
		return best
	end
	local a, b = naechster(von), naechster(nach)
	if not a or not b then return nil end
	local weg = aStern(netz, a, b)
	if not weg then return nil end
	local punkte, limits = {}, {}
	for i, k in ipairs(weg) do
		local vorher = weg[i - 1] and weg[i - 1].Position or von
		local nachher = weg[i + 1] and weg[i + 1].Position or nach
		local rechts = einheit(flach(nachher - vorher)):Cross(OBEN) -- Spurversatz nach rechts
		table.insert(punkte, k.Position + rechts * (ohneVersatz and 0 or netz.versatz))
		local t = k:GetAttribute("Tempo")
		table.insert(limits, type(t) == "number" and t or false)
	end
	return punkte, limits
end

-- Ein Abschnitt: erst Straßennetz, dann Pathfinding, sonst direkt
local function berechneAbschnitt(von, nach, netz, ohneVersatz)
	if netz then
		local p, l = strassenRoute(netz, von, nach, ohneVersatz)
		if p then return p, l, "Straßen" end
	end
	local ok, res = pcall(pfadRemote.InvokeServer, pfadRemote, von, nach)
	if ok and type(res) == "table" and #res >= 2 then
		return res, table.create(#res, false), "Navi"
	end
	return { von, nach }, { false, false }, "Direkt"
end

-- ============================== GUI ==============================
local gui = Instance.new("ScreenGui")
gui.Name = "AutopilotGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local skalen = {}
local function passeSkalaAn()
	local vp = kamera().ViewportSize
	local s = math.clamp(math.min(vp.X / 640, vp.Y / 420), 0.6, 1)
	for _, sk in ipairs(skalen) do sk.Scale = s end
end
local function skaliere(obj)
	local sk = Instance.new("UIScale")
	sk.Parent = obj
	table.insert(skalen, sk)
end

local function rahmen(pos, groesse, anker)
	local f = Instance.new("Frame")
	f.AnchorPoint, f.Position, f.Size = anker, pos, groesse
	f.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
	f.BackgroundTransparency = 0.12
	f.Visible = false
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 14)
	skaliere(f)
	f.Parent = gui
	return f
end

local function text(t, pos, groesse, eltern, fett, punkt)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position, l.Size = pos, groesse
	l.Font = fett and Enum.Font.GothamBold or Enum.Font.GothamMedium
	l.TextSize = punkt or 16
	l.TextColor3 = Color3.new(1, 1, 1)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextTruncate = Enum.TextTruncate.AtEnd
	l.Text = t
	l.Parent = eltern
	return l
end

local function knopf(t, pos, groesse, eltern)
	local b = Instance.new("TextButton")
	b.Text = t
	b.Position, b.Size = pos, groesse
	b.BackgroundColor3 = GRAU
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 17
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 10)
	b.Parent = eltern
	return b
end

local karteKnopf = knopf("Karte (M)", UDim2.new(1, -20, 1, -20), UDim2.fromOffset(120, 50), gui)
karteKnopf.AnchorPoint = Vector2.new(1, 1)
karteKnopf.Visible = false
skaliere(karteKnopf)

local panel = rahmen(UDim2.new(0.5, 0, 1, -20), UDim2.fromOffset(620, 150), Vector2.new(0.5, 1))
local hinweis = text("", UDim2.fromOffset(15, 8), UDim2.new(1, -30, 0, 28), panel)
local modusKnoepfe = {}
for i, m in ipairs(CONFIG.MODI) do
	modusKnoepfe[i] = knopf(i .. " " .. m.name, UDim2.fromOffset(15 + (i - 1) * 100, 44), UDim2.fromOffset(90, 44), panel)
end
local losKnopf      = knopf("Losfahren",     UDim2.fromOffset(415, 44), UDim2.fromOffset(190, 44), panel)
local mehrfachKnopf = knopf("Mehrere: Aus",  UDim2.fromOffset(15, 96),  UDim2.fromOffset(130, 44), panel)
local leerenKnopf   = knopf("Leeren",        UDim2.fromOffset(155, 96), UDim2.fromOffset(90, 44), panel)
local autoKnopf     = knopf("Zum Auto",      UDim2.fromOffset(255, 96), UDim2.fromOffset(110, 44), panel)
local zuKnopf       = knopf("Zurück",        UDim2.fromOffset(375, 96), UDim2.fromOffset(230, 44), panel)

local fadenkreuz = text("+", UDim2.new(0.5, -20, 0.5, -20), UDim2.fromOffset(40, 40), gui, true, 36)
fadenkreuz.TextXAlignment = Enum.TextXAlignment.Center
fadenkreuz.Visible = false

local status = rahmen(UDim2.new(0.5, 0, 0, 10), UDim2.fromOffset(560, 64), Vector2.new(0.5, 0))
local zeile1 = text("", UDim2.fromOffset(15, 6), UDim2.new(1, -115, 0, 24), status, true, 17)
local zeile2 = text("", UDim2.fromOffset(15, 32), UDim2.new(1, -115, 0, 22), status, false, 14)
local stopKnopf = knopf("Stop", UDim2.new(1, -95, 0, 10), UDim2.fromOffset(80, 44), status)

local debugRahmen = rahmen(UDim2.new(0, 10, 1, -10), UDim2.fromOffset(620, 90), Vector2.new(0, 1))
local debugText = text("", UDim2.fromOffset(10, 4), UDim2.new(1, -20, 1, -8), debugRahmen, false, 13)
debugText.TextYAlignment = Enum.TextYAlignment.Top
debugText.TextWrapped = true

passeSkalaAn()
kamera():GetPropertyChangedSignal("ViewportSize"):Connect(passeSkalaAn)

local function zeigeModus()
	for i, b in ipairs(modusKnoepfe) do
		b.BackgroundColor3 = i == modusNr and CONFIG.MODI[i].farbe or GRAU
	end
	losKnopf.BackgroundColor3 = CONFIG.MODI[modusNr].farbe
	if CONFIG.MODI[modusNr].endlos then
		hinweis.Text = "Highway: kein Ziel nötig. Losfahren = Vollgas der Straße nach."
	elseif #stopps >= naechsterStopp then
		hinweis.Text = "Ziel neu antippen oder losfahren."
	else
		hinweis.Text = "Tippe auf dein Ziel. Ziehen = verschieben, Mausrad/2 Finger = Zoom"
	end
end

-- ============================== MARKER ==============================
local markerOrdner = Instance.new("Folder")
markerOrdner.Name = "AutopilotMarker"
markerOrdner.Parent = workspace
local routenOrdner = Instance.new("Folder", markerOrdner)
local stoppOrdner = Instance.new("Folder", markerOrdner)
local highlight

local function kugel(eltern, pos, groesse, farbe)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Material = Enum.Material.Neon
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * groesse
	p.Color = farbe
	p.Position = pos
	p.Parent = eltern
	return p
end

local function zeichneStopps()
	stoppOrdner:ClearAllChildren()
	local farbe = CONFIG.MODI[modusNr].farbe
	for i = naechsterStopp, #stopps do
		local istZiel = i == #stopps
		local k = kugel(stoppOrdner, stopps[i] + Vector3.new(0, 4, 0), istZiel and 12 or 8, farbe)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(70, 30)
		bb.StudsOffset = Vector3.new(0, 9, 0)
		bb.AlwaysOnTop = true
		bb.Adornee = k
		local t = text(istZiel and "Ziel" or ("Stopp " .. i), UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), bb, true, 18)
		t.TextXAlignment = Enum.TextXAlignment.Center
		t.TextStrokeTransparency = 0.3
		bb.Parent = k
	end
end

local function zeichneRoute()
	routenOrdner:ClearAllChildren()
	if not route then return end
	local P, anzahl = route.punkte, 0
	for i = 1, #P - 1 do
		local schritte = math.max(1, math.floor((P[i + 1] - P[i]).Magnitude / 8))
		for s = 0, schritte - 1 do
			if anzahl >= 400 then return end
			local k = kugel(routenOrdner, P[i]:Lerp(P[i + 1], s / schritte) + Vector3.new(0, 1, 0), 2.2, BLAU)
			k:SetAttribute("Seg", i)
			anzahl += 1
		end
	end
end

local function entferneAlteRoutenpunkte()
	for _, k in ipairs(routenOrdner:GetChildren()) do
		if (k:GetAttribute("Seg") or 0) < segIdx then k:Destroy() end
	end
end

-- ============================== STEUERUNG ==============================
-- Autos, die nur Throttle/Steer (-1/0/1) lesen, bekommen den Wert getaktet: im Mittel genau gas/lenken.
-- Vorher war alles unter 0,2 Lenkung = geradeaus, auf dem Highway also nie ein Spurwechsel.
local taktRest = { gas = 0, lenken = 0 }
local function takt(name, wert)
	local r = taktRest[name] + wert
	local stufe = r > 0.5 and 1 or (r < -0.5 and -1 or 0)
	taktRest[name] = r - stufe
	return stufe
end

local function sitzSetzen(sitz, gas, lenken)
	-- erst ganzzahlig, dann Float (A-Chassis & Co. lesen die Floats)
	sitz.Throttle = takt("gas", gas)
	sitz.Steer = takt("lenken", lenken)
	sitz.ThrottleFloat = gas
	sitz.SteerFloat = lenken
	sitz:SetAttribute("AutopilotGas", gas)
	sitz:SetAttribute("AutopilotLenkung", lenken)
	sitz:SetAttribute("AutopilotAktiv", aktiv)
end

local function stop(grund, fertig)
	aktiv = false
	route = nil
	routenVersion += 1 -- laufende Berechnungen verwerfen
	if profil and profil.sitz.Parent then sitzSetzen(profil.sitz, 0, 0) end
	routenOrdner:ClearAllChildren()
	if fertig then
		stopps, naechsterStopp = {}, 1
	end
	zeichneStopps()
	zeile1.Text = grund
	zeile2.Text = (not fertig and (#stopps > 0 or CONFIG.MODI[modusNr].endlos)) and "Karte öffnen und Losfahren = weiterfahren" or ""
	task.delay(3, function()
		if not aktiv then status.Visible = false end
	end)
end

-- ============================== IDEALLINIE ==============================
-- 1) Route in gleichmäßige Punkte zerlegen  2) links/rechts messen, wie viel Platz ist (Wände, Boden, Wasser)
-- 3) Linie mit minimaler Krümmung im freien Korridor berechnen = Kurven schneiden, Scheitelpunkt treffen
local function resample(P, L, abstand)
	local Q, LQ = { P[1] }, { L[1] or false }
	local seit = 0
	for i = 1, #P - 1 do
		local a, b = P[i], P[i + 1]
		local len = flach(b - a).Magnitude
		local pos = abstand - seit
		while pos < len do
			table.insert(Q, a:Lerp(b, pos / len))
			table.insert(LQ, L[i] or false)
			pos += abstand
		end
		seit = len - (pos - abstand)
	end
	if flach(P[#P] - Q[#Q]).Magnitude < abstand * 0.3 and #Q > 1 then
		Q[#Q], LQ[#LQ] = P[#P], L[#P] or false
	else
		table.insert(Q, P[#P])
		table.insert(LQ, L[#P] or false)
	end
	return Q, LQ
end

local function normalenUndLaengen(Q)
	local N, S, n = {}, { 0 }, #Q
	for i = 1, n do
		local t = einheit(flach(Q[math.min(i + 1, n)] - Q[math.max(i - 1, 1)]))
		if t == Vector3.zero then t = Vector3.new(0, 0, -1) end
		N[i] = t:Cross(OBEN) -- zeigt nach rechts
		if i > 1 then S[i] = S[i - 1] + flach(Q[i] - Q[i - 1]).Magnitude end
	end
	return N, S
end

local function kruemmungen(P)
	local roh, n = { 0 }, #P
	for i = 2, n - 1 do
		local a, b, c = flach(P[i - 1]), flach(P[i]), flach(P[i + 1])
		local prod = (b - a).Magnitude * (c - b).Magnitude * (c - a).Magnitude
		roh[i] = prod > 1e-6 and 2 * (b - a):Cross(c - a).Magnitude / prod or 0
	end
	roh[n] = 0
	local K = {}
	for i = 1, n do -- Messrauschen glätten
		K[i] = (roh[math.max(i - 1, 1)] + roh[i] * 2 + roh[math.min(i + 1, n)]) / 4
	end
	return K
end

local function korridor(Q, N, kappe, version, stufe)
	local links, rechts = {}, {}
	local halbeAuto = profil.breite / 2 + 1
	for i = 1, #Q do
		local mitteBoden = wirf(Q[i] + Vector3.new(0, 8, 0), Vector3.new(0, -24, 0), nil, bodenParams)
		local mitteY = mitteBoden and mitteBoden.Position.Y or Q[i].Y
		local nrm = (mitteBoden and mitteBoden.Normal.Y > 0.5) and mitteBoden.Normal or OBEN
		for seite = -1, 1, 2 do
			local dir = N[i] * seite
			local frei = kappe
			local wand = wirf(Vector3.new(Q[i].X, mitteY + 2.5, Q[i].Z), dir * kappe, nil, hindernisParams)
			if wand and wand.Normal.Y < 0.7 then frei = wand.Distance end
			for _, f in ipairs({ 0.33, 0.66, 1 }) do
				local seitlich = dir * (frei * f)
				local p = Vector3.new(Q[i].X, mitteY, Q[i].Z) + seitlich
				local erwartetY = mitteY - (nrm.X * seitlich.X + nrm.Z * seitlich.Z) / nrm.Y -- Fahrbahnebene (Schräglage)
				local boden = wirf(Vector3.new(p.X, erwartetY + 8, p.Z), Vector3.new(0, -20, 0), nil, bodenParams)
				if not boden or boden.Material == Enum.Material.Water or math.abs(boden.Position.Y - erwartetY) > 2.5 then
					frei *= (f - 0.33)
					break
				end
			end
			if stufe then -- feine Prüfung: jede Kante quer zur Fahrt über stufe ist Grenze (Mittelinsel)
				local hLetzt = mitteY
				for x = 2, frei, 2 do
					local q = Vector3.new(Q[i].X, 0, Q[i].Z) + dir * x
					local boden = wirf(Vector3.new(q.X, hLetzt + 6, q.Z), Vector3.new(0, -12, 0), nil, bodenParams)
					if not boden or math.abs(boden.Position.Y - hLetzt) >= stufe then
						frei = math.min(frei, x - 2)
						break
					end
					hLetzt = boden.Position.Y
				end
			end
			local wert = math.max(0, frei - halbeAuto)
			if seite < 0 then links[i] = wert else rechts[i] = wert end
		end
		if i % 15 == 0 then
			task.wait()
			if version ~= routenVersion then return nil end
		end
	end
	return links, rechts
end

local function optimiere(Q, N, links, rechts, runden, grenze, version)
	-- Minimiert die Krümmung (zweite Ableitung) der Linie im erlaubten Korridor.
	-- Ein Punkt wird jeweils auf die "glatteste" Lage gesetzt: (4·(Nachbarn) − (übernächste)) / 6,
	-- mit Überrelaxation (schneller fertig) und am Korridorrand begrenzt.
	local n = #Q
	local o, lo, hi = table.create(n, 0), table.create(n, 0), table.create(n, 0)
	for i = 1, n do
		lo[i], hi[i] = -math.min(links[i], grenze), math.min(rechts[i], grenze)
	end
	lo[1], hi[1], lo[n], hi[n] = 0, 0, 0, 0
	if n < 5 then return o end
	local function p(i) return Q[i] + N[i] * o[i] end
	local arbeit = 0
	for _ = 1, runden do
		for i = 2, n - 1 do
			local ziel
			if i == 2 or i == n - 1 then
				ziel = (p(i - 1) + p(i + 1)) / 2
			else
				ziel = ((p(i - 1) + p(i + 1)) * 4 - p(i - 2) - p(i + 2)) / 6
			end
			local delta = flach(ziel - p(i)):Dot(N[i])
			o[i] = math.clamp(o[i] + delta * 1.6, lo[i], hi[i])
		end
		arbeit += n
		if arbeit > 6000 then -- Rechenarbeit auf mehrere Frames verteilen (kein Ruckeln)
			arbeit = 0
			task.wait()
			if version ~= routenVersion then return nil end
		end
	end
	return o
end

-- 3D: jeden Linienpunkt auf den echten Boden setzen und daraus Steigung, Kuppen/Senken und Querneigung ablesen
local function glaette3(t, runden)
	local n = #t
	for _ = 1, runden do
		local alt = table.clone(t)
		for i = 2, n - 1 do t[i] = (alt[i - 1] + alt[i] * 2 + alt[i + 1]) / 4 end
	end
end

local function hoehenProfil(P, N, S)
	local n = #P
	local Y, quer, richtung = {}, {}, {}
	for i = 1, n do
		local r = wirf(P[i] + Vector3.new(0, 12, 0), Vector3.new(0, -40, 0), nil, bodenParams)
		if r and r.Normal.Y > 0.5 then
			P[i] = Vector3.new(P[i].X, r.Position.Y, P[i].Z)
			quer[i] = r.Normal:Dot(N[i]) -- > 0: Fahrbahn neigt sich nach rechts hin ab (hilft in Rechtskurven)
		else
			quer[i] = i > 1 and quer[i - 1] or 0
		end
		Y[i] = P[i].Y
	end
	glaette3(Y, 2)
	local steig, kv = table.create(n, 0), table.create(n, 0)
	for i = 2, n - 1 do
		local d1, d2 = math.max(S[i] - S[i - 1], 0.1), math.max(S[i + 1] - S[i], 0.1)
		steig[i] = (Y[i + 1] - Y[i - 1]) / (d1 + d2)
		kv[i] = ((Y[i + 1] - Y[i]) / d2 - (Y[i] - Y[i - 1]) / d1) / ((d1 + d2) / 2) -- < 0 = Kuppe, > 0 = Senke
	end
	steig[1], steig[n] = steig[math.min(2, n)], steig[math.max(n - 1, 1)]
	glaette3(kv, 2)
	-- Kurvenrichtung (+1 = rechts), damit die Querneigung richtig zählt
	for i = 1, n do
		local a, b, c = P[math.max(i - 1, 1)], P[i], P[math.min(i + 1, n)]
		local y = flach(b - a):Cross(flach(c - b)).Y
		richtung[i] = y < -1e-6 and 1 or (y > 1e-6 and -1 or 0)
	end
	return steig, kv, quer, richtung
end

local function machRoute(Q, NQ, limits, links, rechts, o, art)
	local P = {}
	for i = 1, #Q do P[i] = Q[i] + NQ[i] * o[i] end
	local N, S = normalenUndLaengen(P)
	local minOff, maxOff = {}, {}
	for i = 1, #Q do
		minOff[i], maxOff[i] = -links[i] - o[i], rechts[i] - o[i]
	end
	local steig, kv, quer, richtung = hoehenProfil(P, N, S)
	return { punkte = P, N = N, S = S, kappa = kruemmungen(P), limits = limits,
		steig = steig, kv = kv, quer = quer, richtung = richtung,
		minOff = minOff, maxOff = maxOff, art = art, neu = true }
end

-- Punkt auf der Linie bei Bogenlänge s (+ Normale nach rechts)
local function linienPunkt(r, ab, s)
	local P, S, n = r.punkte, r.S, #r.punkte
	if s >= S[n] then return P[n], r.N[n], n end
	if s <= 0 then return P[1], r.N[1], 1 end
	local i = math.clamp(ab, 1, n - 1)
	while i > 1 and S[i] > s do i -= 1 end
	while i < n - 1 and S[i + 1] < s do i += 1 end
	local t = (s - S[i]) / math.max(S[i + 1] - S[i], 1e-6)
	return P[i]:Lerp(P[i + 1], t), einheit(r.N[i]:Lerp(r.N[i + 1], t)), i
end

-- ============================== HIGHWAY: der Straße folgen, ohne Ziel ==============================
-- Mit Straßennetz: an jeder Kreuzung die Abzweigung, die am geradesten weitergeht.
local function netzFolgen(netz, pos, dir, laenge)
	local start, bestW
	for _, k in ipairs(netz.knoten) do
		local rel = flach(k.Position - pos)
		local d = rel.Magnitude
		local vorn = d > 1 and rel:Dot(dir) / d or 0
		if d < CONFIG.KNOTEN_SUCHRADIUS and vorn > 0.3 then
			local w = d * (2 - vorn)
			if not bestW or w < bestW then start, bestW = k, w end
		end
	end
	if not start then return nil end
	local punkte, limits, besucht = {}, {}, {}
	local akt, richtung, summe = start, dir, flach(start.Position - pos).Magnitude
	while akt do
		besucht[akt] = true
		local t = akt:GetAttribute("Tempo")
		table.insert(punkte, akt.Position)
		table.insert(limits, type(t) == "number" and t or false)
		if summe > laenge then return punkte, limits, true end
		local naechster, bestDot
		for n in pairs(netz.nachbarn[akt]) do
			if not besucht[n] then
				local dd = einheit(flach(n.Position - akt.Position)):Dot(richtung)
				if dd > -0.2 and (not bestDot or dd > bestDot) then naechster, bestDot = n, dd end
			end
		end
		if not naechster then return punkte, limits, false end -- Sackgasse
		summe += flach(naechster.Position - akt.Position).Magnitude
		richtung = einheit(flach(naechster.Position - akt.Position))
		akt = naechster
	end
	return punkte, limits, false
end

-- Ohne Straßennetz: Querschnitte voraus abtasten. Er bleibt auf dem Fahrbahnstreifen, auf dem er fährt:
-- Der Streifen endet an jeder Kante quer zur Fahrt, die höher ist als stufe (Mittelinsel, Bordstein) und an anderem Belag.
-- In Fahrtrichtung sind bis 3 Studs Steigung pro Schritt erlaubt. Wird der Streifen breiter als am Start
-- (Ausfahrt, Auffahrt), nimmt er den Teil, der geradeaus weitergeht.
local STRASSEN_MATERIAL = {
	[Enum.Material.Asphalt] = true, [Enum.Material.Concrete] = true, [Enum.Material.Pavement] = true,
	[Enum.Material.Slate] = true, [Enum.Material.Basalt] = true, [Enum.Material.Cobblestone] = true,
}
local function glaetteXZ(P) -- das 3-Stud-Raster rauslösen, Höhe bleibt
	for _ = 1, 3 do
		local alt = table.clone(P)
		for i = 2, #P - 1 do
			local m = (alt[i - 1] + alt[i] * 2 + alt[i + 1]) / 4
			P[i] = Vector3.new(m.X, alt[i].Y, m.Z)
		end
	end
	return P
end

local function strassenSpur(pos, dir, laenge, version, stufe)
	stufe = stufe or 0.5
	local punkte = {}
	local p, r = pos, einheit(flach(dir))
	if r == Vector3.zero then r = Vector3.new(0, 0, -1) end
	local schritt, y = 12, pos.Y
	local start = wirf(pos + Vector3.new(0, 4, 0), Vector3.new(0, -20, 0), nil, bodenParams)
	if start then y = start.Position.Y end
	local N, ABST = 15, 3 -- Proben je Seite und ihr Abstand: ±45 Studs
	local breite0 -- Breite des eigenen Streifens beim Start
	for n = 1, math.floor(laenge / schritt) do
		local vorn = p + r * schritt
		local quer = r:Cross(OBEN)
		local hy, typ, auto = {}, {}, {}
		for k = -N, N do
			local q = vorn + quer * (k * ABST)
			local hit = wirf(Vector3.new(q.X, y + 10, q.Z), Vector3.new(0, -25, 0), nil, bodenParams)
			local mdl = hit and hit.Instance:FindFirstAncestorOfClass("Model")
			if mdl and mdl:FindFirstChildWhichIsA("VehicleSeat", true) then
				auto[k] = true -- anderes Auto: darunter ist Straße
			elseif hit and hit.Material ~= Enum.Material.Water and hit.Normal.Y > 0.8 then
				hy[k], typ[k] = hit.Position.Y, STRASSEN_MATERIAL[hit.Material] and 2 or 1
			end
		end
		local anker -- die Probe, auf der er fährt
		for _, k in ipairs({ 0, -1, 1, -2, 2 }) do
			if hy[k] and math.abs(hy[k] - y) < 3 then anker = k break end
		end
		if not anker then return glaetteXZ(punkte), false end
		local function rand(dk) -- vom Anker nach außen, bis zur ersten Kante
			local k, hLetzt = anker, hy[anker]
			while k + dk >= -N and k + dk <= N do
				local nk = k + dk
				if auto[nk] then
					k = nk
				elseif hy[nk] and typ[nk] == typ[anker] and math.abs(hy[nk] - hLetzt) < stufe then
					k, hLetzt = nk, hy[nk]
				else
					break
				end
			end
			return k
		end
		local a, b = rand(-1), rand(1)
		local w = (b - a) * ABST
		if w < 6 then return glaetteXZ(punkte), false end -- zu schmal: Straße zu Ende
		breite0 = breite0 or w
		local mitte = (a + b) / 2
		if w > breite0 + 6 then
			local halb = breite0 / 2 / ABST
			mitte = math.clamp(0, a + halb, b - halb)
		end
		local ziel = vorn + quer * (mitte * ABST)
		local neu = einheit(flach(ziel - p))
		if neu:Dot(r) < math.cos(math.rad(10)) then -- höchstens 10° pro 12 Studs drehen (Radius ab ~70 Studs)
			local seite = neu:Dot(quer) > 0 and 1 or -1
			neu = (r * math.cos(math.rad(10)) + quer * seite * math.sin(math.rad(10))).Unit
		end
		y = hy[math.floor(mitte + 0.5)] or hy[anker]
		p = Vector3.new(p.X, y, p.Z) + neu * schritt
		r = neu
		table.insert(punkte, p)
		if n % 10 == 0 then
			task.wait()
			if version ~= routenVersion then return nil end
		end
	end
	return glaetteXZ(punkte), true
end

local function highwayRoute(netz, pos, dir, version, stufe)
	if netz then
		local p, l, weiter = netzFolgen(netz, pos, dir, CONFIG.HIGHWAY_LAENGE)
		if p then return p, l, "Straßen", weiter end
	end
	local p, weiter = strassenSpur(pos, dir, CONFIG.HIGHWAY_LAENGE, version, stufe)
	if not p or #p == 0 then return nil end
	return p, table.create(#p, false), "Straße folgen", weiter
end

local function berechneRoute()
	local sitz = aktuellerSitz()
	local m = CONFIG.MODI[modusNr]
	if not sitz or (#stopps == 0 and not m.endlos) then return end
	local jetzt = os.clock()
	for i = #sperren, 1, -1 do -- abgelaufene Sperren weg, sonst wächst die Liste endlos
		if sperren[i].bis <= jetzt then table.remove(sperren, i) end
	end
	routenVersion += 1
	local version = routenVersion
	letzteBerechnung = jetzt
	task.spawn(function()
		local netz = baueStrassennetz()
		local punkte, limits, arten = { sitz.Position }, { false }, {}
		local offen = false -- true: Route geht weiter (Highway), am Ende nicht anhalten
		if m.endlos then
			local p, l, art, weiter = highwayRoute(netz, sitz.Position, flach(sitz.CFrame.LookVector), version, m.stufeMax)
			if version ~= routenVersion then return end
			if not p then
				if aktiv then stop("Keine Straße gefunden – Autopilot aus") end
				return
			end
			for j = 1, #p do
				table.insert(punkte, p[j])
				table.insert(limits, l[j])
			end
			arten[art] = true
			offen = weiter
		else
			local von = sitz.Position
			for i = naechsterStopp, #stopps do
				local p, l, art = berechneAbschnitt(von, stopps[i], netz, m.rennlinie)
				if version ~= routenVersion then return end
				for j = 1, #p do
					table.insert(punkte, p[j])
					table.insert(limits, l[j])
				end
				table.insert(punkte, stopps[i])
				table.insert(limits, false)
				arten[art] = true
				von = stopps[i]
			end
		end
		if version ~= routenVersion or not aktiv then return end
		local P, L = {}, {}
		for j = 1, #punkte do
			if #P == 0 or flach(punkte[j] - P[#P]).Magnitude > 1 then
				table.insert(P, punkte[j])
				table.insert(L, limits[j])
			end
		end
		if #P < 2 then
			table.insert(P, P[1] + flach(sitz.CFrame.LookVector) * 20)
			table.insert(L, false)
		end
		local artListe = {}
		for a in pairs(arten) do table.insert(artListe, a) end
		local artText = table.concat(artListe, "+")

		-- Phase 1: sofort losfahren (Mittellinie, wenig Spielraum).
		-- Highway-Verlängerung: die alte Linie reicht noch, also gleich auf die fertige Ideallinie warten
		local Q, LQ = resample(P, L, CONFIG.LINIEN_ABSTAND)
		local NQ = normalenUndLaengen(Q)
		local n = #Q
		if not (m.endlos and route and route.offen) then
			route = machRoute(Q, NQ, LQ, table.create(n, 2), table.create(n, 2), table.create(n, 0), artText)
			route.offen = offen
			zeichneRoute()
		end

		-- Phase 2: Platz messen und Ideallinie rechnen, dann nahtlos umschalten
		local kappe = CONFIG.KORRIDOR_MAX
		if arten["Straßen"] and netz and netz.breite then kappe = math.min(kappe, netz.breite / 2) end
		local links, rechts = korridor(Q, NQ, kappe, version, m.stufeMax)
		if not links or version ~= routenVersion or not aktiv then return end
		local grenze = m.rennlinie and math.huge or m.spurToleranz
		local o = optimiere(Q, NQ, links, rechts, m.rennlinie and 1500 or 200, grenze, version)
		if not o or version ~= routenVersion or not aktiv then return end
		route = machRoute(Q, NQ, LQ, links, rechts, o, artText .. (m.rennlinie and " · Ideallinie" or ""))
		route.offen = offen
		fertigVersion = version
		zeichneRoute()
	end)
end

-- ============================== KALIBRIERUNG (lernt das Auto während der Fahrt) ==============================
-- Statt geschätzter Werte misst er live, wie das Auto WIRKLICH reagiert:
--   lenkGain = Kurvenkrümmung pro Lenkeinheit (je Tempobereich), beschl/brems = echte Beschleunigung/Bremskraft,
--   grip = Querbeschleunigung, ab der das Auto rutscht. Bleibt pro Auto-Modell (Name) für die Sitzung gespeichert
--   und steht als JSON im Attribut "AutopilotKalibrierung" am Auto (in Studio ans Modell kopiert = sofort angelernt).
local KAL_BINS = 8
local kalibrierCache = {}
local kal
-- aktives Anlernen beim Losfahren (siehe kalibriere)
local kalib = { an = false, phase = "slalom", richtung = 1, haltSeit = 0, faktor = 1, fahrzeit = 0, binZeit = {},
	bremsBis = 0, bremsV0 = 0, meldungBis = 0, meldung = "", pauseBis = 0, kG = 0, sumG = 0, n = 0, binBogen = 0,
	tUm = 0.3, umOffen = false, falsch = 0 }
local mess = { vPrev = 0, aGlatt = 0, lenkenPrev = 0, lenkenPrev2 = 0, gasPrev = 0, kappaI = 0,
	schlupf = 0, takt = 0 }

local function bin(v) -- feste Bereiche von 25 Studs/s: bleiben gültig, auch wenn er das Höchsttempo neu lernt
	return math.clamp(math.floor(math.abs(v) / 25) + 1, 1, KAL_BINS)
end

local function zahlenListe(t)
	if type(t) ~= "table" or #t ~= KAL_BINS then return false end
	for i = 1, KAL_BINS do
		if type(t[i]) ~= "number" or t[i] ~= t[i] or t[i] <= 0 then return false end
	end
	return true
end

local function neueKalibrierung()
	local key = profil.auto.Name -- pro Automodell: ein neu gespawntes Auto gleichen Typs ist sofort angelernt
	if kalibrierCache[key] then return kalibrierCache[key] end
	local g0 = math.tan(profil.maxLenk) / profil.radstand -- Startwert aus der Fahrzeuggeometrie
	local gS = workspace.Gravity / 196.2 -- Spiele mit anderer Schwerkraft: Haftung und Bremse skalieren mit
	local k = { lenkGain = {}, beschl = {}, brems = {}, grip = 80 * gS, proben = 0, lenkProben = {}, fertig = false }
	for i = 1, KAL_BINS do
		k.lenkGain[i], k.beschl[i], k.brems[i], k.lenkProben[i] = g0, 25, 35 * gS, 0
	end
	-- schon gemessen? (Attribut am Auto oder Sitz)
	local roh = attr("AutopilotKalibrierung", profil.auto, profil.sitz)
	if type(roh) == "string" then
		local ok, d = pcall(HttpService.JSONDecode, HttpService, roh)
		if ok and type(d) == "table" and zahlenListe(d.lenkGain) and zahlenListe(d.beschl) and zahlenListe(d.brems)
			and type(d.grip) == "number" and d.grip > 0 then
			k.lenkGain, k.beschl, k.brems, k.grip = d.lenkGain, d.beschl, d.brems, math.clamp(d.grip, 10, 400)
			if type(d.maxTempo) == "number" and d.maxTempo > 5 then k.maxTempo = d.maxTempo end
			k.fertig = true
		end
	end
	kalibrierCache[key] = k
	return k
end

local function speichereKalibrierung()
	local daten = { lenkGain = kal.lenkGain, beschl = kal.beschl, brems = kal.brems, grip = kal.grip, maxTempo = kal.maxTempo }
	pcall(function() profil.auto:SetAttribute("AutopilotKalibrierung", HttpService:JSONEncode(daten)) end)
end

local function lerneWert(tabelle, b, wert, rate)
	-- Nachbar-Tempobereiche lernen schwächer mit, damit die Tabelle glatt bleibt
	for i = math.max(1, b - 1), math.min(KAL_BINS, b + 1) do
		local r = i == b and rate or rate * 0.3
		tabelle[i] += (wert - tabelle[i]) * r
	end
end

local function lerne(v, a, kappaM, beta, aLat, eben)
	local b = bin(v)
	-- beim Anlernen lernt kalibriere die Lenkung (pro Slalom-Bogen gemittelt), hier nur im normalen Betrieb
	local ruhig = not kalib.an and math.abs(mess.lenkenPrev - mess.lenkenPrev2) < 0.03
	if v > 4 and kappaM and math.abs(mess.lenkenPrev) > 0.08 and math.abs(beta) < math.rad(5) and ruhig then
		local g = kappaM / mess.lenkenPrev
		local alt = kal.lenkGain[b]
		if g > alt * 0.25 and g < alt * 4 then -- nur plausible Werte (Rauschen, Rutschen)
			lerneWert(kal.lenkGain, b, g, 0.04)
			kal.proben += 1
			kal.lenkProben[b] += 1
		end
	end
	if mess.gasPrev > 0.9 and v > 1 and a > 0 then lerneWert(kal.beschl, b, a, 0.05) end
	-- auch Teilbremsungen zählen: die Bremse wirkt anteilig zum Pedal
	-- erst ab halbem Pedal: sonst verfälscht der Rollwiderstand die Hochrechnung
	if mess.gasPrev < -0.6 and v > 2 and a < 0 then lerneWert(kal.brems, b, -a / math.min(1, -mess.gasPrev), 0.05 * -mess.gasPrev) end
	if eben and v > 8 then
		-- Reibungskreis: quer UND längs zusammen (im Rennen wird in der Kurve fast immer gebremst oder Gas gegeben)
		local aT = math.sqrt(aLat * aLat + (math.abs(a) < 40 and a * a or 0))
		if math.abs(beta) > math.rad(7) and math.abs(mess.gasPrev) < 0.5 then
			kal.grip += (aT - kal.grip) * 0.2  -- rutscht: Grenze runter
		elseif aT > kal.grip then
			kal.grip += (aT - kal.grip) * 0.05 -- hält mehr als gedacht: Grenze rauf
		end
		kal.grip = math.clamp(kal.grip, 10, 400)
	end
end

-- ============================== VERKEHR ==============================
-- Merkt sich alle Personen (Humanoid) und Fahrzeuge (VehicleSeat), um vorherzusagen, wo sie gleich sind.
local agenten = {} -- [BasePart] = Radius

local function pruefeAgent(obj)
	if obj:IsA("Humanoid") then
		local function eintragen()
			local mdl = obj.Parent
			local root = mdl and (mdl:FindFirstChild("HumanoidRootPart") or (mdl:IsA("Model") and mdl.PrimaryPart))
			if root and root:IsA("BasePart") then agenten[root] = 2 return true end
			return false
		end
		if not eintragen() then task.delay(1, eintragen) end
	elseif obj:IsA("VehicleSeat") then
		agenten[obj] = 3.5
	end
end
for _, d in ipairs(workspace:GetDescendants()) do pruefeAgent(d) end
workspace.DescendantAdded:Connect(pruefeAgent)

-- Länge/Breite eines Autos (einmal messen). NPC-Autos ohne VehicleSeat kommen über Tag oder Ordner dazu.
local masse = setmetatable({}, { __mode = "k" }) -- [BasePart] = { L, B }
local function autoMasse(teil)
	local m = masse[teil]
	if m then return m end
	local g
	if not teil:IsA("VehicleSeat") and math.max(teil.Size.X, teil.Size.Z) >= 6 then
		g = teil.Size -- Bezugsteil ist schon die Karosserie: genauer als die Box ums Modell (Schatten, Deko)
	else
		local mdl = teil:IsA("VehicleSeat") and autoModell(teil) or teil:FindFirstAncestorOfClass("Model")
		g = (mdl and mdl:IsA("Model")) and mdl:GetExtentsSize() or teil.Size
	end
	m = { L = math.clamp(math.max(g.X, g.Z), 4, 40), B = math.clamp(math.min(g.X, g.Z), 3, 12) }
	masse[teil] = m
	return m
end

local function npcTeil(obj) -- Bezugspunkt eines NPC-Autos (Model: PrimaryPart, sonst irgendein Part)
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true) end
	return nil
end

-- Tempo aus der Bewegung: Verkehr, der per CFrame geschoben wird, hat AssemblyLinearVelocity = 0
local spuren = setmetatable({}, { __mode = "k" }) -- [BasePart] = { p, t, v }
local function gemessenesTempo(teil)
	local vel = flach(teil.AssemblyLinearVelocity)
	local jetzt, p = os.clock(), teil.Position
	local sp = spuren[teil]
	if not sp then
		spuren[teil] = { p = p, t = jetzt, v = nil }
		return vel.Magnitude > 0.5 and vel or nil -- Tempo noch unbekannt: erst beim nächsten Blick
	end
	local dt = jetzt - sp.t
	if dt >= 0.03 then
		local neu = flach(p - sp.p) / dt
		if neu.Magnitude > 600 then neu = vel end -- teleportiert (neu gespawnt): nicht als Tempo werten
		sp.v = sp.v and sp.v:Lerp(neu, math.min(1, dt / 0.1)) or neu -- erster Messwert direkt, danach glätten
		sp.p, sp.t = p, jetzt
	end
	return vel.Magnitude > 0.5 and vel or sp.v
end

local function sammleAgenten(start, v, horizont)
	local nahe = {}
	local reichweite = 40 + (v + 30) * horizont
	local function rein(teil, r, auto, npc)
		if istEigen(teil) or math.abs(teil.Position.Y - start.Y) > 15 then return end -- andere Ebene (Brücke, Tunnel)
		local vel = gemessenesTempo(teil)
		if not vel then return end
		-- NPC-Autos auch im Stand: sie haben oft keine Kollision, kein Strahl sieht sie. Der Rest nur in Bewegung.
		if (npc or vel.Magnitude > 1) and flach(teil.Position - start).Magnitude < reichweite then
			local m = auto and autoMasse(teil)
			table.insert(nahe, { p = teil.Position, v = vel, r = r, L = m and m.L, B = m and m.B, teil = teil })
		end
	end
	for teil, r in pairs(agenten) do
		if not teil.Parent then agenten[teil] = nil else rein(teil, r, r >= 3, false) end
	end
	for _, obj in ipairs(CollectionService:GetTagged(CONFIG.VERKEHR_TAG)) do
		local teil = npcTeil(obj)
		if teil and not agenten[teil] then rein(teil, 3.5, true, true) end
	end
	local function ordnerDurch(ordner) -- Models sind Autos, Folder werden durchsucht
		for _, obj in ipairs(ordner:GetChildren()) do
			if obj:IsA("Folder") then
				ordnerDurch(obj)
			else
				local teil = npcTeil(obj)
				if teil and not agenten[teil] then rein(teil, 3.5, true, true) end
			end
		end
	end
	for _, name in ipairs(CONFIG.VERKEHR_ORDNER) do
		local ordner = workspace:FindFirstChild(name)
		if ordner then ordnerDurch(ordner) end
	end
	return nahe
end

-- ============================== DEBUG-ANZEIGE ==============================
local debugAn = false
local debugTeile = {}
local function debugKugel(i, pos, farbe)
	local k = debugTeile[i]
	if not k then
		k = kugel(markerOrdner, pos, 1.6, farbe)
		debugTeile[i] = k
	end
	k.Position = pos
	k.Transparency = debugAn and 0 or 1
end

-- ============================== PLANER ==============================
local function naechsterPunkt(punkte, ab, p, fenster)
	local besteDist, bester, idx = math.huge, punkte[ab], ab
	for i = fenster and 1 or ab, fenster and #punkte - 1 or math.min(ab + 12, #punkte - 1) do
		local q = projiziere(punkte[i], punkte[i + 1], p)
		local d = flach(q - p).Magnitude
		if d < besteDist then besteDist, bester, idx = d, q, i end
	end
	return idx, bester, besteDist
end
-- Rechnet jeden Physikschritt mehrere mögliche Fahrlinien (seitlich versetzt zur Ideallinie) durch:
-- Ist da ein Hindernis? Kreuzt gleich jemand? Wie viel Tempo kostet das? Wie weit weg von der Ideallinie?
-- Gewählt wird die Linie mit den geringsten Kosten. Im Rennmodus kostet Tempoverlust viel und Ausweichen
-- wenig: er fährt drumherum statt zu bremsen und überholt. Im Chill-Modus ist es umgekehrt.
local planer = { d = 0, naechste = 0, vErlaubt = math.huge, grund = nil, Lt = 15, sH = 0, sAb = 0, m0 = 0, praez = 0.5, ms = 0,
	alt = nil, altZeit = 0, dichtSeit = 0 }

-- Ausweichkurve (Hermite): startet mit dem jetzigen Versatz d0 UND der jetzigen Schräglage m0 (keine Delle beim
-- Einlenken), endet nach Lt Studs gerade auf Versatz d
local function herm(d0, m0, d, Lt, s)
	local x = math.clamp(s / Lt, 0, 1)
	if x >= 1 then return d, 0 end
	local x2, x3 = x * x, x * x * x
	return d0 + (d - d0) * (3 * x2 - 2 * x3) + Lt * m0 * (x3 - 2 * x2 + x),
		(d - d0) * (6 * x - 6 * x2) / Lt + m0 * (3 * x2 - 4 * x + 1)
end
-- mit Halte-Strecke sH: erst auf d0 bleiben (Slalom: am ersten Hindernis vorbei), danach versetzen
local function pfad(d0, m0, d, Lt, sH, s)
	if not sH or sH <= 0 then return herm(d0, m0, d, Lt, s) end
	if s < sH then return herm(d0, m0, d0, sH, s) end
	return herm(d0, 0, d, Lt, s - sH)
end
-- rollend vorlassen: höchstes Tempo vc, bei dem das Auto (erst bremsen, dann rollen) nicht vor tZ dort ist
local function nachTempo(v, b, an, tZ)
	local function T(vc)
		if vc >= v then return an / math.max(v, 0.1) end
		local db = (v * v - vc * vc) / (2 * b)
		if db >= an then return (v - math.sqrt(math.max(0, v * v - 2 * b * an))) / b end
		return (v - vc) / b + (an - db) / math.max(vc, 0.01)
	end
	local lo, hi = 0, math.max(v, an / tZ)
	if T(hi) >= tZ then return hi end
	for _ = 1, 20 do
		local mm = (lo + hi) / 2
		if T(mm) >= tZ then lo = mm else hi = mm end
	end
	return lo
end
-- größte Krümmung dieser Kurve -> wie schnell darf man sie fahren?
local function hermKmax(dd, m0, Lt)
	return math.max(math.abs(6 * dd - 4 * Lt * m0), math.abs(-6 * dd + 2 * Lt * m0)) / (Lt * Lt)
end

local function plane(r, idx, sAuto, d0, m0, sensorStart, h, radius, tempo, vWunsch, m, bremsEff, querEff)
	local v = math.max(tempo, 0)
	local H = math.max(110, v * 2.6)                    -- so weit voraus wird geprüft
	local LtN = math.max(14, v * 0.7)                  -- normaler Spurwechsel
	local qG = querEff * 0.92
	local nahe = sammleAgenten(sensorStart, v, CONFIG.VORHERSAGE_SEKUNDEN) -- 360°: alles rundherum, was sich bewegt
	local vPlan = math.max(3, (v + math.min(v, vWunsch)) / 2) -- Tempo, mit dem er dort wirklich ankommt
	local luecke = m.minLuecke + m.zeitLuecke * v * 0.5
	local marg = 1 + v * 0.004 -- seitlicher Wohlfühlabstand zu Autos (Highway)
	local rad = radius + math.min(planer.praez, 0.6) + v * 0.012 -- Sicherheitsabstand passt sich an, wie genau er gerade fährt
	local hRest = (planer.sH > 0 and sAuto >= planer.sAb) and math.floor(math.max(0, planer.sH - (sAuto - planer.sAb)) + 0.5) or 0
	local function punkt(d, Lt, s, sH)
		local p, nrm, i = linienPunkt(r, idx, sAuto + s)
		local o = pfad(d0, m0, d, Lt, sH, s)
		return p + nrm * o, o, i
	end

	local kandidaten, schonDa = {}, {}
	local function rein(d, Lt) -- doppelte Linien nur einmal prüfen
		local key = math.floor(d * 4 + 0.5) * 4096 + math.floor(Lt + 0.5)
		if not schonDa[key] then
			schonDa[key] = true
			table.insert(kandidaten, { d, Lt })
		end
	end
	local function dazu(d)
		rein(d, LtN)
		local dd = math.abs(d - d0)
		if dd > 0.5 then -- schnelle, scharfe Variante: so knapp wie die Haftung es erlaubt
			local LtK = math.max(6, math.sqrt(6 * dd * v * v / math.max(qG, 1)))
			if LtK < LtN * 0.8 then rein(d, LtK)
			elseif LtK > LtN * 1.2 then rein(d, math.min(LtK * 1.15, H * 0.8)) end -- lang und sanft: zurück ohne Tempoverlust
		end
	end
	dazu(d0); dazu(0); dazu(planer.d)
	local aMax = m.ausweichMax or CONFIG.AUSWEICH_MAX
	for d = -aMax, aMax, CONFIG.AUSWEICH_SCHRITT do dazu(d) end
	-- Autos ins Straßen-Koordinatensystem: s = Strecke entlang der Route, o = seitlicher Versatz
	local T = CONFIG.VORHERSAGE_SEKUNDEN
	local P = r.punkte
	local iVon, iBis = math.max(1, idx - 40), math.min(#P - 1, idx + math.ceil(H / CONFIG.LINIEN_ABSTAND) + 40)
	local lu, fz = {}, m.endlos and {} or nil
	for _, a in ipairs(nahe) do
		if a.r >= 3 and iBis >= iVon then
			local i, q, best = iVon, P[iVon], math.huge
			for j = iVon, iBis do
				local qj = projiziere(P[j], P[j + 1], a.p)
				local dj = flach(qj - a.p).Magnitude
				if dj < best then i, q, best = j, qj, dj end
			end
			local s = r.S[i] + flach(q - P[i]).Magnitude
			local o = flach(a.p - q):Dot(r.N[i])
			if s > sAuto and s < sAuto + H then table.insert(lu, { s = s, o = o, r = a.r }) end
			-- Highway: Gegenverkehr und Autos hinter der Fahrbahnkante (andere Richtungsfahrbahn) zählen nicht
			if fz and a.L then
				local tang = einheit(flach(P[i + 1] - P[i]))
				local vs = a.v:Dot(tang)
				local rel = s - sAuto
				local innen = o > r.minOff[i] - a.B and o < r.maxOff[i] + a.B
				if vs > -2 and innen and rel > -150 and rel < H + math.max(vs, 0) * T then
					table.insert(fz, { rel = rel, o = o, vs = vs, vd = a.v:Dot(r.N[i]), L = a.L, B = a.B })
				end
			end
		end
	end
	if fz then table.sort(fz, function(x, y) return x.rel > y.rel end) end -- erst die vorne: deren Bremsen zählt für die dahinter
	table.sort(lu, function(x, y) return x.s < y.s end)
	for j = 1, math.min(#lu, 6) do
		local w = profil.breite / 2 + lu[j].r + 0.7
		dazu(lu[j].o - w)
		dazu(lu[j].o + w)
		for k = 1, math.min(#lu, 6) do
			local abstand = lu[k].o - lu[j].o
			if abstand > 0 and abstand < 2 * profil.breite + 8 and math.abs(lu[k].s - lu[j].s) < 60 then
				dazu((lu[j].o + lu[k].o) / 2)
			end
		end
	end

	local beste, linie
	local alleFest = true -- stößt jede Linie auf etwas Festes? Dann ist die Straße zu
	local function bewerte(d, Lt, sH, erster)
		local imKorridor = true
		for k = 2, 4 do
			local s = math.max(Lt + sH, H * k / 4)
			if s <= H then
				local _, o, i = punkt(d, Lt, s, sH)
				if o < r.minOff[i] - 0.01 or o > r.maxOff[i] + 0.01 then imKorridor = false break end
			end
		end
		if imKorridor or erster then
			local vErlaubt, grund, statisch, trefferPos, personDa = vWunsch, nil, false, nil, false
			local km = sH > 0 and math.max(hermKmax(0, m0, sH), hermKmax(d - d0, 0, Lt)) or hermKmax(d - d0, m0, Lt)
			local vS = km > 1e-4 and math.sqrt(qG / km) or math.huge
			local tabu, knapp = false, false -- tabu: berührt ein Auto daneben/dahinter; knapp: vorne reicht Bremsen kaum
			-- feste Hindernisse und Autos auf dieser Linie (Strahlen folgen dem Boden: Rampen und Kuppen zählen nicht)
			local von, gefahren = sensorStart, 0
			for k = 1, 8 do
				local p = punkt(d, Lt, H * k / 8, sH) + Vector3.new(0, h, 0)
				local seg = p - von
				local len = seg.Magnitude
				if len > 0.1 then
					local dist, treffer = hindernisStrahl(von, seg / len, len, rad)
					if dist then
						local teil = treffer.Instance
						local hitV = teil:IsA("BasePart") and math.max(teil.AssemblyLinearVelocity:Dot(seg / len), 0) or 0
						local mdl = teil:FindFirstAncestorOfClass("Model")
						local hum = mdl and mdl:FindFirstChildOfClass("Humanoid")
						local frei = gefahren + dist
						if hum and m.personen == false then break end -- Rennen: Fußgänger zählen nicht
						local vH = frei < m.minLuecke * 0.5 and 0 or hitV + math.sqrt(2 * bremsEff * math.max(0, frei - luecke))
						if vH < vErlaubt then
							vErlaubt = vH
							grund = (hum and hum.Health > 0) and "Person voraus" or (hitV > 3 and "Folge Fahrzeug" or "Hindernis")
							statisch = hitV < 1 and not hum and not (mdl and mdl:FindFirstChildWhichIsA("VehicleSeat", true)) -- stehende Autos (Stau, Ampel) fahren gleich weiter
							trefferPos = treffer.Position
						end
						break
					end
					gefahren += len
				end
				von = p
			end
			-- Highway: Autos als Rechtecke im Straßen-Koordinatensystem (wie die Highway-Demo).
			-- Vorne: folgen mit Abstand, tabu nur, wenn Bremsen nicht mehr reicht. Daneben/dahinter: diese Linie ist tabu.
			if fz then
				local dMin, dMax = math.min(d0, d) - 1, math.max(d0, d) + 1
				for _, c in ipairs(fz) do
					local Lk, Bk = (profil.laenge + c.L) / 2, (profil.breite + c.B) / 2
					local cMin, cMax = c.o + math.min(0, c.vd * 1.5), c.o + math.max(0, c.vd * 1.5)
					if cMax > dMin - Bk - marg - profil.laenge / 2 and cMin < dMax + Bk + marg + profil.laenge / 2 then
						local rel = c.rel
						-- daneben/dahinter: mittleres Tempo während des Manövers (langsamer werden braucht Zeit)
						local vi = rel > 0 and v or math.max(5, (v + math.min(v, vS, vErlaubt)) / 2)
						local dv = c.vs - vi
						local Lm = rel > 0 and Lk + luecke or Lk + 2
						local t1, t2
						if math.abs(dv) < 1e-3 then
							if math.abs(rel) < Lm then t1, t2 = 0, T end
						else
							local a1, b1 = (-Lm - rel) / dv, (Lm - rel) / dv
							t1, t2 = math.max(0, math.min(a1, b1)), math.min(T, math.max(a1, b1))
							if t1 > t2 then t1 = nil end
						end
						if t1 then
							-- ein pfad-Aufruf pro Zeitschritt: Versatz und Schräglage. Schräg im Spurwechsel = breiter,
							-- "weg" = der seitliche Abstand wächst gerade (fährt von ihm weg)
							local treffer, hart = nil, false
							local tRuhig = math.max((Lt + sH) / math.max(vi, 1), 1.5) -- ab hier ändert sich der Abstand quer nicht mehr
							local t = math.max(0, t1 - 0.2)
							while t <= math.min(T, t2 + 0.2) do
								local o, steig = pfad(d0, m0, d, Lt, sH, vi * t)
								local dq = o - (c.o + c.vd * math.min(t, 1.5))
								local q = math.abs(dq)
								local ex = profil.laenge / 2 * math.min(1, math.abs(steig))
								local weg = dq * (steig * vi - (t < 1.5 and c.vd or 0)) > 1e-3
								if math.abs(rel + dv * t) < Lk + 1 and q < Bk + 0.4 + ex and (t > 0.1 or not weg or (rel > 0 and dv < 0)) then
									hart, treffer = true, treffer or t
									break
								end
								if not treffer and q < Bk + marg + ex and not weg then treffer = t end
								if t > tRuhig and not treffer and q >= Bk + marg then break end -- bleibt so: kein Konflikt mehr möglich
								t += 0.08
							end
							if treffer then
								local frei = rel - Lk
								if rel > 0 then
									local vH = frei >= luecke and c.vs + math.sqrt(2 * bremsEff * 0.8 * (frei - luecke))
										or math.max(0, c.vs - (luecke - frei) * 1.5) -- zu dicht: etwas langsamer als er, nicht aufrücken
									if vH < vErlaubt then vErlaubt, grund = vH, "Folge Fahrzeug" end
									if hart and math.max(0, v - c.vs) ^ 2 / (2 * math.max(frei - 1, 0.1)) > bremsEff * 0.9 then knapp = true end
								elseif hart or math.abs(rel + dv * treffer) < Lk + 1.5 then
									tabu = true
								end
							end
						end
					end
				end
			end
			-- Personen: Zeitfenster. Wann ist die Person auf meiner Linie, wann bin ich dort? Überschneidet sich das,
			-- fahre ich so langsam, dass ich erst danach ankomme (rollend vorlassen) – oder halte davor.
			for _, a in ipairs(nahe) do
				if a.r < 3 and m.personen ~= false then
					local weg = a.v * 6
					local l2 = math.max(weg:Dot(weg), 1e-6)
					local vp = math.max(a.v.Magnitude, 1)
					local rz = profil.breite / 2 + a.r + math.max(rad - radius, 0.4) + 0.6
					for k = 0, 40 do
						local sK = k * H / 40
						local q = punkt(d, Lt, sK, sH)
						local u = math.clamp(flach(q - a.p):Dot(weg) / l2, 0, 1)
						if flach(a.p + weg * u - q).Magnitude < rz + 2.6 then
							local tEin = math.max(0, (u * 6 * vp - rz - 2.6) / vp)
							local tAus = (u * 6 * vp + rz + 2.6) / vp
							local an, ab = math.max(0, sK - profil.laenge / 2), sK + profil.laenge / 2
							if an / math.max(v, vPlan) < tAus + 0.3 and ab / vPlan + 0.8 > tEin then
								local hs = math.max(0, an - 1)
								local vStopp = hs < m.minLuecke * 0.3 and 0 or math.sqrt(2 * bremsEff * math.max(0, hs - m.minLuecke * 0.5))
								local vNach = nachTempo(v, bremsEff, an, tAus + 0.4)
								local vP = math.max(vStopp, vNach)
								personDa = true
								if vP < vErlaubt then vErlaubt, grund = vP, "Lasse Person vorbei" end
							end
							break
						end
					end
				end
			end
			-- bewegte Autos (360°, auch von hinten/seitlich): kreuzen sie meine Linie? Zeitfenster ±0,35 s
			if #nahe > 0 then
				for j = 1, 20 do
					local t = j * CONFIG.VORHERSAGE_SEKUNDEN / 20
					local s = vPlan * t
					if s > H then break end
					local mein = punkt(d, Lt, s + profil.laenge / 2, sH)
					local treffer
					for _, a in ipairs(nahe) do
						if (a.r >= 3 or m.personen ~= false) and not (fz and a.L) then -- Autos UND Personen (Highway-Autos: siehe oben)
							for _, dt2 in ipairs({ 0, 0.35, -0.35 }) do
								if flach(a.p + a.v * math.max(0, t + dt2) - mein).Magnitude < profil.breite / 2 + a.r + (rad - radius) + 1 then
									treffer = a
									break
								end
							end
							if treffer then break end
						end
					end
					if treffer then
						local vA = math.sqrt(2 * bremsEff * math.max(0, s - m.minLuecke))
						if vA < vErlaubt then vErlaubt, grund = vA, treffer.r < 3 and "Person im Weg" or "Fahrzeug kreuzt gleich" end
						break
					end
				end
			end
			-- Ausweichkurve selbst: nur so schnell, wie die Haftung sie hergibt
			if vS < vErlaubt then vErlaubt, grund = vS, grund or "Ausweichen" end
			-- Warten lohnt nur, wenn sich das Hindernis bewegt: vor stehenden Dingen kostet Stehen extra
			local kosten = (vWunsch - vErlaubt) * (m.zeitGewicht + (statisch and 3 or 0))
				+ math.abs(d) * m.abweichGewicht
				+ math.abs(d - planer.d) * 0.1
				+ ((math.abs(planer.d) > 2 and math.abs(d) > 2 and (d > 0) ~= (planer.d > 0)) and 25 or 0) -- Seite halten, nicht hin und her
				+ (sH > 0 and 2 or 0) + math.abs(sH - hRest) * 0.02
			if not imKorridor then kosten += 60 end
			if tabu then kosten += 500 end
			if knapp then kosten += 200 end -- voll bremsen ist immer noch besser als in ein Auto daneben
			local k = { d = d, Lt = Lt, sH = sH, kosten = kosten, v = vErlaubt, grund = grund, statisch = statisch,
				pos = trefferPos, person = personDa, tabu = tabu }
			if d == 0 and Lt == LtN and sH == 0 then linie = k end
			if not (statisch and vErlaubt < vWunsch - 5) then alleFest = false end
			if not beste or kosten < beste.kosten then beste = k end
		end
	end
	for nr, kd in ipairs(kandidaten) do bewerte(kd[1], kd[2], 0, nr == 1) end
	-- Slalom: erst geradeaus halten, dann versetzen (eine Kurve allein kommt nicht an zwei Hindernissen vorbei)
	if beste.v < vWunsch - 2 then
		local halte = { 15, 30, 50 }
		if hRest > 0 and hRest ~= 15 and hRest ~= 30 and hRest ~= 50 then table.insert(halte, hRest) end
		for _, sH in ipairs(halte) do
			if sH <= H * 0.7 then
				for d = -aMax, aMax, CONFIG.AUSWEICH_SCHRITT do
					local dd = math.abs(d - d0)
					if dd >= 1.5 then
						bewerte(d, LtN, sH, false)
						local LtK = math.max(6, math.sqrt(6 * dd * v * v / math.max(qG, 1)))
						if LtK < LtN * 0.8 then bewerte(d, LtK, sH, false) end
					end
				end
			end
		end
	end
	-- Nur reagieren, wenn es wirklich stört: ist die Ideallinie frei, bleibt er drauf
	if linie and linie.v >= vWunsch - 0.5 and not linie.person and not linie.tabu and beste.v <= linie.v + 3 then beste = linie end
	planer.d, planer.vErlaubt, planer.grund, planer.Lt, planer.m0 = beste.d, beste.v, beste.grund, beste.Lt, m0
	planer.sH, planer.sAb, planer.tabu = beste.sH, sAuto, beste.tabu
	planer.blockiert = beste.statisch and beste.v < 4 and beste.pos or nil
	planer.allesZu = alleFest and beste.statisch and beste.pos or nil
end

-- ============================== REGELUNG ==============================

-- ANLERNEN beim Losfahren: nur auf freier, ebener, fast gerader Strecke, deren Belag links und rechts wirklich
-- weitergeht. Sonst fährt er normal und macht später weiter.
--   Slalom: kleine Lenkausschläge, jeder gehalten, bis die Kurve des Autos eingeschwungen ist. Er lenkt um, sobald er
--     sonst weiter als KALIB_BREITE neben seine Linie käme (rechnet dabei die gemessene Umlenkzeit der Lenkung ein).
--     Gelernt wird pro Bogen: Mittel aller eingeschwungenen Messungen, die Straßenkurve herausgerechnet.
--     Er bleibt in jedem Tempobereich, bis der genug Proben hat (Gas weg am oberen Rand), sonst Vollgas = Beschleunigung messen.
--   Bremstest: einmal voll bremsen (nur wenn hinten frei ist), bis 40 % Tempo weg sind.
local function kalibFertig(jetzt, text)
	kalib.an = false
	kalib.meldungBis, kalib.meldung = jetzt + 4, text
	if not text then
		kal.fertig = true
		kalib.meldung = "Auto angelernt · Werte am Auto gespeichert (Attribut AutopilotKalibrierung)"
		speichereKalibrierung()
	end
end

local function hintenFrei(pos, vor, rechts, tempo)
	for _, a in ipairs(sammleAgenten(pos, tempo, 1)) do
		local rel = flach(a.p - pos)
		local laengs, quer = rel:Dot(vor), rel:Dot(rechts)
		if laengs < 0 and laengs > -90 and math.abs(quer) < profil.breite + 6 then return false end
	end
	return true
end

-- Geht die Fahrbahn vor ihm links und rechts mit Abstand weiter? (gleiche Höhe, kein Gras/Sand/Wasser)
local NEBEN_STRASSE = { [Enum.Material.Grass] = true, [Enum.Material.LeafyGrass] = true, [Enum.Material.Ground] = true,
	[Enum.Material.Sand] = true, [Enum.Material.Mud] = true, [Enum.Material.Water] = true, [Enum.Material.Snow] = true }
local function fahrbahnDa(pos, vor, rechts, tempo, w)
	local vorn = pos + vor * (profil.laenge / 2 + math.clamp(tempo * 0.3, 6, 40))
	local unten = Vector3.new(0, -25, 0)
	local mitte = wirf(vorn + Vector3.new(0, 3, 0), unten, nil, bodenParams)
	if not mitte or NEBEN_STRASSE[mitte.Material] then return false end
	local seite = profil.breite / 2 + w + 1.5
	for _, sgn in ipairs({ -1, 1 }) do
		local r = wirf(vorn + rechts * (sgn * seite) + Vector3.new(0, 3, 0), unten, nil, bodenParams)
		if not r or NEBEN_STRASSE[r.Material] or math.abs(r.Position.Y - mitte.Position.Y) > 0.4 then return false end
	end
	return true
end

-- Krümmung der Straße am Auto, mit Vorzeichen wie kappaM (+ = Rechtskurve)
local function strassenKurve(r, idx, s, rechts, vor)
	local _, n1 = linienPunkt(r, idx, s - 10)
	local _, n2 = linienPunkt(r, idx, s + 20)
	local t1, t2 = OBEN:Cross(n1), OBEN:Cross(n2)
	if t1:Dot(vor) < 0 then t1, t2 = -t1, -t2 end
	return (t2 - t1):Dot(rechts) / 30
end

local function bogenAbschliessen(jetzt)
	if kalib.n >= 6 then
		local g = kalib.sumG / kalib.n
		local b = kalib.binBogen
		local alt = kal.lenkGain[b]
		if g <= 0 then
			kalib.falsch += 1
			if kalib.falsch >= 2 then kalibFertig(jetzt, "Anlernen aus: Auto lenkt anders herum als erwartet") end
		elseif g > alt / 30 and g < alt * 30 then -- weites Fenster: A-Chassis nimmt die Lenkung bei Tempo stark zurück
			kalib.falsch = 0
			-- erster Bogen im Bereich zählt halb, danach mittelt er; Nachbarbereiche ziehen schwächer mit
			lerneWert(kal.lenkGain, b, g, kal.lenkProben[b] == 0 and 0.6 or 0.35)
			kal.lenkProben[b] += kalib.n
			kal.proben += kalib.n
		end
	end
	kalib.sumG, kalib.n = 0, 0
end

-- z: Werte aus fahre. Gibt gas, lenken, grund zurück (unverändert, wenn er gerade nicht anlernt)
local function kalibriere(z)
	local gas, lenken, grund = z.gas, z.lenken, z.grund
	kalib.fahrzeit += z.dt
	if kalib.fahrzeit > 1 and profil.aChassis and not profil.sitz:GetAttribute("AutopilotHook") then
		kalib.an = false -- ohne Hook kommt keine Lenkung an: nichts zu lernen
		return gas, lenken, grund
	end
	if kalib.fahrzeit > CONFIG.KALIB_MAX_ZEIT then kalibFertig(z.jetzt) return gas, lenken, grund end

	local v = z.tempo
	local platz = math.min(planer.d - z.minOff, z.maxOff - planer.d) - 1
	local w = math.min(CONFIG.KALIB_BREITE, platz)
	local frei = z.grund == "Freie Fahrt" and z.amBoden and z.eben and w >= 0.3 and z.kurve < 0.004
		and math.abs(z.beta) < math.rad(3) and z.jetzt >= kalib.pauseBis
	if frei then
		frei = fahrbahnDa(z.pos, z.vor, z.rechts, v, w)
		if not frei then kalib.pauseBis = z.jetzt + 0.5 end
	end

	if kalib.phase == "bremsen" then
		if kalib.bremsBis > 0 then
			if not z.amBoden or z.jetzt > kalib.bremsBis or v < kalib.bremsV0 * 0.6 or v < 8 then
				kalibFertig(z.jetzt)
				return gas, lenken, grund
			end
			return -1, lenken, "Anlernen: Bremstest"
		end
		if frei and v > 20 and hintenFrei(z.pos, z.vor, z.rechts, v) then
			kalib.bremsBis, kalib.bremsV0 = z.jetzt + 1.5, v
			return -1, lenken, "Anlernen: Bremstest"
		end
		return gas, lenken, grund
	end

	-- Slalom
	local b = bin(v)
	local function binFertig(i) return kal.lenkProben[i] >= CONFIG.KALIB_PROBEN or (kalib.binZeit[i] or 0) > 8 end
	local zielBin = bin(z.vMax * CONFIG.KALIB_TEMPO_ANTEIL)
	if binFertig(b) and (b >= zielBin or v >= z.vZiel - 3) then
		bogenAbschliessen(z.jetzt)
		kalib.phase = "bremsen"
		return gas, lenken, grund
	end
	-- seitliche Lage und Richtung in "rechts" gemessen (+ = rechts von der Linie / fährt nach rechts weg)
	local sr = z.nAuto:Dot(z.rechts) >= 0 and 1 or -1
	local e = (z.d0P - planer.d) * sr
	local h = z.m0 * sr
	if not frei or v < 8 or math.abs(e) > w + 0.5 then
		-- Pause: normale Lenkung bringt ihn zurück auf die Linie; angefangener Bogen zählt nicht
		if frei and math.abs(e) > w + 0.5 then kalib.pauseBis = z.jetzt + 0.7 end
		kalib.sumG, kalib.n, kalib.haltSeit = 0, 0, 0
		return gas, lenken, grund
	end
	kalib.binZeit[b] = (kalib.binZeit[b] or 0) + z.dt

	-- Kurve, die er selbst fährt (ohne Straßenkurve)
	local kM = (z.kappaM or 0) - strassenKurve(z.route, z.idx, z.s, z.rechts, z.vor)
	-- Ausschlag: so groß, dass er etwa KALIB_QUER quer zieht (bei Tempo also kleiner), mal faktor (siehe unten)
	local A = math.clamp(CONFIG.KALIB_QUER / math.max(z.gain * v * v, 1e-3), CONFIG.KALIB_LENK_MIN, CONFIG.KALIB_LENK_MAX)
	A = math.max(CONFIG.KALIB_LENK_MIN, A * kalib.faktor)
	-- wie lange braucht die Lenkung, bis das Auto nach dem Umlenken wirklich anders herum fährt? (A-Chassis: träge)
	if kalib.umOffen and kM * kalib.richtung > 0 then
		kalib.tUm += (kalib.haltSeit - kalib.tUm) * 0.5
		kalib.umOffen = false
	end
	-- so weit käme er seitlich, wenn er jetzt umlenkt: Weg bis die Lenkung umgeschwenkt ist + Bogen zurück
	local k = math.max(math.abs(kM), 1e-5)
	local spitze = e + h * v * (0.1 + kalib.tUm) + h * math.abs(h) / (2 * k)
	if (kalib.richtung > 0 and spitze >= w) or (kalib.richtung < 0 and spitze <= -w) then
		bogenAbschliessen(z.jetzt)
		if not kalib.an then return gas, lenken, grund end
		-- Bögen zu kurz zum Einschwingen? kleiner lenken; sehr lang? wieder mehr
		if kalib.haltSeit < 0.7 then kalib.faktor = math.max(0.2, kalib.faktor * 0.8)
		elseif kalib.haltSeit > 1.5 then kalib.faktor = math.min(1, kalib.faktor * 1.1) end
		kalib.richtung, kalib.haltSeit, kalib.umOffen = -kalib.richtung, 0, true
	end
	kalib.haltSeit += z.dt
	-- eingeschwungen: Lenkung steht schon eine Weile, Kurve folgt ihr und ändert sich kaum noch
	kalib.kG += (kM - kalib.kG) * math.min(1, z.dt / 0.1)
	if b ~= kalib.binBogen then bogenAbschliessen(z.jetzt) kalib.binBogen = b end
	local lenkVorher = mess.lenkenPrev -- die Messung gehört zur Lenkung des letzten Schritts
	if kalib.haltSeit > 0.3 and math.abs(lenkVorher) > 0.03 and math.sign(lenkVorher) == kalib.richtung
		and math.abs(kM - kalib.kG) < 0.2 * math.abs(kalib.kG) + 1e-5 then
		kalib.sumG += kM / lenkVorher
		kalib.n += 1
	end
	lenken = kalib.richtung * A
	-- im Tempobereich bleiben, bis er voll ist; sonst Vollgas (misst die Beschleunigung)
	if v < z.vZiel - 3 then gas = (v > b * 25 - 3 and not binFertig(b)) and 0 or 1 end
	local fertigB = 0
	for i = 1, zielBin do if binFertig(i) then fertigB += 1 end end
	return gas, lenken, ("Anlernen: Slalom · Bereich %d/%d"):format(math.min(fertigB + 1, zielBin), zielBin)
end

local function fahre(dt)
	local t0 = os.clock()
	local sitz = aktuellerSitz()
	if not sitz or sitz ~= profil.sitz then stop("Ausgestiegen – Autopilot aus") return end
	if steuerung and not karteOffen then -- Gamepad-Stick verschiebt sonst die Karte und stoppt
		local ok, mv = pcall(function() return steuerung:GetMoveVector() end)
		if ok and typeof(mv) == "Vector3" and mv.Magnitude > 0.5 then stop("Manuell übernommen") return end
	end

	local m = CONFIG.MODI[modusNr]
	local cf = sitz.CFrame
	local pos = cf.Position
	local vor = einheit(flach(cf.LookVector))
	local rechts = Vector3.new(-vor.Z, 0, vor.X)
	local vel = sitz.AssemblyLinearVelocity
	local tempo = vel:Dot(vor)
	local omega = sitz.AssemblyAngularVelocity.Y -- + = Linkskurve
	local jetzt = t0

	-- 1) MESSEN und LERNEN
	local roh = (tempo - mess.vPrev) / math.max(dt, 1e-3)
	mess.aGlatt += (roh - mess.aGlatt) * math.min(dt * 12, 1)
	mess.vPrev = tempo
	local kappaM = math.abs(tempo) > 3 and (-omega / tempo) or nil -- + = Rechtskurve
	local beta = math.abs(tempo) > 3 and math.atan2(vel:Dot(rechts), math.abs(tempo)) or 0
	mess.schlupf = math.deg(beta)
	-- 3D: Steigung kommt aus der Neigung des Autos. Die Schwerkraft wird herausgerechnet, damit er bergauf/bergab
	-- nicht falsch lernt (bergauf wirkt der Motor sonst schwach, bergab die Bremse).
	local g = workspace.Gravity
	local neigung = cf.LookVector.Y -- > 0 = bergauf
	local vorne = cf * profil.vorneLokal
	local unten = wirf(vorne + Vector3.new(0, 2, 0), Vector3.new(0, -30, 0), nil, bodenParams)
	local bodenY = unten and unten.Position.Y or (vorne.Y - 30)
	local hoehe = vorne.Y - bodenY
	local amBoden = hoehe < profil.vorneHoehe + 2.5
	local eben = amBoden and math.abs(neigung) < 0.08 and math.abs(cf.RightVector.Y) < 0.08
	if amBoden then
		lerne(tempo, mess.aGlatt + g * neigung, kappaM, beta, math.abs(tempo * omega), eben)
		-- Höchsttempo lernen (Chassis ohne passendes MaxSpeed am Sitz): hält er das Limit auf ebener Strecke mit wenig Gas,
		-- oder beschleunigt er bei Vollgas noch, kann das Auto mehr -> Grenze langsam anheben
		local reserve = (eben and mess.gasPrev > 0 and mess.gasPrev < 0.85) or (mess.gasPrev > 0.95 and mess.aGlatt + g * neigung > 2)
		if not profil.maxFest and tempo > profil.maxTempo * 0.93 and reserve then
			profil.maxTempo = math.min(profil.maxTempo * (1 + 0.4 * dt), 2000)
			kal.maxTempo = profil.maxTempo -- bleibt fürs nächste Losfahren (auch Chill/Normal)
		end
	end
	local b = bin(tempo)
	local gain = kal.lenkGain[b]
	local bremsEff = math.min(m.bremsBeschl, kal.brems[b] * m.reserve)
	local querEff = math.min(m.querBeschl, kal.grip * m.reserve)

	if cf.UpVector.Y < 0.3 then umgekipptSeit += dt else umgekipptSeit = 0 end
	if umgekipptSeit > 1.5 then stop("Auto liegt auf der Seite – Autopilot aus") return end

	if not route then
		sitzSetzen(sitz, tempo > 1 and -0.5 or 0, 0)
		zeile1.Text = "Autopilot · " .. m.name
		zeile2.Text = "Route wird berechnet …"
		return
	end
	-- Diesen Schritt mit der Route zu Ende fahren, mit der er begonnen hat: berechneRoute/stop können
	-- sie unterwegs ersetzen oder löschen (z. B. "Keine Straße gefunden" ohne zu warten)
	local route = route
	local punkte, S = route.punkte, route.S
	if not amBoden and math.abs(tempo) > 5 then -- Sprung/Kuppe: nicht lenken, kein Gas (sonst dreht er durch beim Landen)
		sitzSetzen(sitz, 0, lenkenAlt * 0.5)
		zeile2.Text = "In der Luft …"
		return
	end

	-- 2) WO BIN ICH – und wo bin ich gleich? (Reaktionszeit des Autos vorausrechnen)
	if route.neu then
		route.neu = false
		segIdx = naechsterPunkt(punkte, 1, pos, true)
		zeichneRoute()
		entferneAlteRoutenpunkte()
	end
	local neuerIdx, besterPunkt, besteDist = naechsterPunkt(punkte, segIdx, pos)
	if neuerIdx ~= segIdx then
		segIdx = neuerIdx
		entferneAlteRoutenpunkte()
	end
	local sAuto = S[segIdx] + flach(besterPunkt - punkte[segIdx]).Magnitude
	local _, nAuto = linienPunkt(route, segIdx, sAuto)
	local d0 = flach(pos - besterPunkt):Dot(nAuto)
	local tangente = OBEN:Cross(nAuto)
	local m0 = math.clamp(vor:Dot(nAuto) / math.max(vor:Dot(tangente), 0.3), -1, 1) * (tempo >= 0 and 1 or -1) -- Schräglage zur Linie
	-- wie genau folgt er gerade seiner geplanten Linie? (daraus wird der Sicherheitsabstand)
	if planer.alt and tempo > 5 and math.abs(planer.alt.d - planer.d) < 0.1 and math.abs(planer.alt.Lt - planer.Lt) < 0.1 and planer.alt.sH == planer.sH then
		local soll = pfad(planer.alt.d0, planer.alt.m0, planer.alt.d, planer.alt.Lt, planer.alt.sH, math.max(0, sAuto - planer.alt.s))
		planer.praez += (math.min(2, math.abs(d0 - soll)) - planer.praez) * math.min(1, dt * 1.5)
	end
	if os.clock() - planer.altZeit > 0.25 then
		planer.alt, planer.altZeit = { d0 = d0, m0 = m0, d = planer.d, Lt = planer.Lt, sH = planer.sH, s = sAuto }, os.clock()
	end

	local tau = dt + CONFIG.LATENZ + math.abs(tempo) * CONFIG.LENK_GLAETTUNG_TEMPO -- auch die Glättung kostet Zeit
	local posP = pos + flach(vel) * tau
	local vorP = CFrame.Angles(0, omega * tau, 0):VectorToWorldSpace(vor)
	local rechtsP = Vector3.new(-vorP.Z, 0, vorP.X)
	local idxP, punktP = naechsterPunkt(punkte, segIdx, posP)
	local sP = S[idxP] + flach(punktP - punkte[idxP]).Magnitude
	local _, nP = linienPunkt(route, idxP, sP)
	local d0P = flach(posP - punktP):Dot(nP)

	local endlos = m.endlos and route.offen
	while not m.endlos and naechsterStopp < #stopps and flach(stopps[naechsterStopp] - pos).Magnitude < CONFIG.ZWISCHENSTOPP_RADIUS do
		naechsterStopp += 1
		zeichneStopps()
	end
	if not m.endlos and naechsterStopp == #stopps and flach(stopps[#stopps] - pos).Magnitude < CONFIG.ZIEL_RADIUS then
		stop("Ziel erreicht", true) return
	end
	if not endlos and segIdx == #punkte - 1 and flach(punkte[#punkte] - pos).Magnitude < CONFIG.ZIEL_RADIUS and math.abs(tempo) < 1 then
		stop(m.endlos and "Straße zu Ende – Autopilot aus" or "Ziel erreicht (so nah wie möglich)", not m.endlos) return
	end
	if besteDist > CONFIG.NEUBERECHNEN_ABWEICHUNG and jetzt - letzteBerechnung > 3 then
		berechneRoute()
		if not aktiv then return end
	end

	local vMax = profil.maxTempo * m.tempo
	local vZiel, grund = vMax, "Freie Fahrt"
	local function begrenze(v, warum)
		if v < vZiel then vZiel, grund = v, warum end
	end

	-- 3) TEMPOPROFIL der Linie: so schnell, wie Haftung und Bremsweg erlauben (Reaktionszeit abgezogen)
	--    3D: Kuppe = weniger Bodendruck (weniger Grip, Abheben), Senke = mehr; Querneigung hilft oder schadet in
	--    der Kurve; bergab bremst es schlechter, bergauf besser. Rückwärts gerechnet mit Reibungskreis:
	--    in der Kurve bleibt weniger Bremskraft übrig -> er bremst vorher gerade und rollt bremsend hinein.
	local vorlauf = math.max(tempo, 0) * tau
	local idx, vb, warumT = {}, {}, {}
	for i = segIdx + 1, #punkte do
		if S[i] - sAuto > CONFIG.PLANUNG_DISTANZ then break end
		local k, kv = route.kappa[i], route.kv[i]
		local q = route.quer[i] * route.richtung[i]   -- > 0: Kurve ist nach innen geneigt (Steilkurve)
		local vPunkt, warum = vMax, "Kurve voraus"
		if k > 1e-4 then
			local nenner = k - querEff * kv / g
			local zaehler = querEff * math.sqrt(math.max(0, 1 - q * q)) + g * q
			if nenner > 1e-6 then vPunkt = math.min(vPunkt, math.sqrt(math.max(zaehler, 1) / nenner)) end
		end
		if kv < -1e-4 then
			local vK = math.sqrt((1 - m.kuppenLast) * g / -kv)
			if vK < vPunkt then vPunkt, warum = vK, "Kuppe voraus" end
		end
		if route.limits[i] and route.limits[i] < vPunkt then vPunkt, warum = route.limits[i], "Tempolimit voraus" end
		if i == #punkte and not endlos then vPunkt, warum = 0, m.endlos and "Straße endet" or "Ziel voraus" end
		table.insert(idx, i)
		table.insert(vb, vPunkt)
		table.insert(warumT, warum)
	end
	local function bremsAn(i, v)
		local last = math.clamp(1 + v * v * route.kv[i] / g, 0.2, 1.5)
		local lat = v * v * route.kappa[i]
		local rest = math.sqrt(math.max(0.05, 1 - (lat / querEff) ^ 2))
		return math.max(2, bremsEff * last * rest + g * route.steig[i])
	end
	for q = #vb - 1, 1, -1 do
		local i, j = idx[q], idx[q + 1]
		local c = math.sqrt(vb[q + 1] ^ 2 + 2 * bremsAn(j, vb[q + 1]) * (S[j] - S[i]))
		if c < vb[q] then vb[q], warumT[q] = c, warumT[q + 1] end
	end
	if #vb > 0 then
		local d = S[idx[1]] - sAuto
		begrenze(math.sqrt(vb[1] ^ 2 + 2 * bremsAn(idx[1], vb[1]) * math.max(0, d - vorlauf)), warumT[1])
	end
	if route.limits[segIdx] then begrenze(route.limits[segIdx], "Tempolimit") end
	local restStrecke = S[#punkte] - sAuto
	-- Straße weiter voraus. Erst wenn die letzte Berechnung fertig ist: sie braucht über 1 s, ein Neustart würde sie jedes Mal abbrechen
	if endlos and restStrecke < CONFIG.HIGHWAY_LAENGE * 0.5 and fertigVersion == routenVersion then
		berechneRoute()
		if not aktiv then return end
	end
	local i0 = math.min(segIdx + 1, #punkte)
	if d0 < route.minOff[i0] - 3 or d0 > route.maxOff[i0] + 3 then begrenze(vMax * 0.5, "Zurück zur Route") end

	for _, zone in ipairs(CollectionService:GetTagged(CONFIG.TEMPOZONE_TAG)) do
		local lim = zone:IsA("BasePart") and zone:GetAttribute("Tempo")
		if type(lim) == "number" then
			local rel = zone.CFrame:PointToObjectSpace(pos)
			local h = zone.Size / 2
			if math.abs(rel.X) <= h.X and math.abs(rel.Y) <= h.Y + 10 and math.abs(rel.Z) <= h.Z then
				begrenze(lim, "Tempozone")
			end
		end
	end

	local fahrtCF = CFrame.lookAt(vorne, vorne + vor)
	if m.ampeln then
		for _, ampel in ipairs(CollectionService:GetTagged(CONFIG.AMPEL_TAG)) do
			if ampel:IsA("BasePart") and ampel:GetAttribute("Rot") == true and ampel.CFrame.LookVector:Dot(vor) < -0.3 then
				local rel = fahrtCF:PointToObjectSpace(ampel.Position)
				local abstand = -rel.Z - vorlauf
				local spur = ampel:GetAttribute("Breite") or 14
				if abstand > -1 - vorlauf and abstand < 150 and math.abs(rel.X) < spur then
					local anhalteweg = tempo * tempo / (2 * bremsEff * 1.6)
					if abstand > anhalteweg * 0.7 or tempo < 3 then
						begrenze(math.sqrt(2 * bremsEff * math.max(0, abstand - 2)), "Rote Ampel")
					end
				end
			end
		end
	end

	for _, abstand in ipairs({ 8, 20, 40 }) do
		if abstand > tempo * tempo / (2 * bremsEff) + 25 then break end
		local p = linienPunkt(route, segIdx, sAuto + abstand)
		local r = wirf(p + Vector3.new(0, 8, 0), Vector3.new(0, -40, 0), nil, bodenParams)
		if not r or r.Material == Enum.Material.Water then
			begrenze(math.sqrt(2 * bremsEff * math.max(0, abstand - 7 - vorlauf)), "Abgrund/Wasser voraus")
			break
		end
	end

	-- 4) PLANER: welche Linie ist gerade die schnellste, die sicher frei ist?
	local radius = math.clamp(math.min(profil.breite / 2 - 0.2, hoehe - 0.4), 0.4, 6)
	local sensorStart = vorne + Vector3.new(0, math.max(0, radius + 0.4 - hoehe), 0)
	if jetzt >= planer.naechste then
		local tP = os.clock()
		plane(route, segIdx, sAuto, d0, m0, sensorStart, sensorStart.Y - bodenY, radius + m.sicherheit,
			tempo, vZiel, m, math.max(2, bremsEff + g * neigung), querEff)
		-- schwaches Gerät (Handy)? Dann seltener planen statt zu ruckeln
		planer.ms += ((os.clock() - tP) * 1000 - planer.ms) * 0.05
		planer.naechste = jetzt + math.max(CONFIG.PLAN_TAKT, planer.ms > 4 and 0.05 or (planer.ms > 2 and 0.02 or 0))
	end
	begrenze(planer.vErlaubt, planer.grund or "Hindernis")
	if math.abs(planer.d) > 3 and grund == "Freie Fahrt" then grund = "Weiche aus" end
	-- Straße dicht (festes Hindernis, kein Vorbeikommen)? -> diese Stelle sperren und außen herum fahren
	if planer.blockiert then planer.dichtSeit += dt else planer.dichtSeit = 0 end
	-- Rennen: sieht er schon von weitem, dass jede Linie zu ist, biegt er sofort anders ab (nicht hinfahren und wenden)
	-- Sperren wirken nur auf dem Straßennetz: bei Navi/Direkt/Highway käme dieselbe Route wieder raus
	local umplanbar = not m.endlos and route.art:find("Straßen", 1, true) ~= nil
	local frueh = m.rennlinie and planer.allesZu and jetzt - letzteBerechnung > 1
	if umplanbar and (frueh or (planer.dichtSeit > 1.5 and jetzt - letzteBerechnung > 3)) then
		planer.dichtSeit = 0
		table.insert(sperren, { pos = planer.blockiert or planer.allesZu, bis = jetzt + CONFIG.SPERR_ZEIT })
		berechneRoute()
		if not aktiv then return end
	end

	-- 5) LENKEN: Zielpunkt auf der gewählten Linie, Soll-Krümmung (Pure Pursuit an der vorhergesagten
	--    Position) -> gelernte Lenkkennlinie -> gemessene Krümmung zurückführen (gegen Unter-/Übersteuern)
	local voraus = math.clamp(CONFIG.VORAUSSCHAU_MIN + math.abs(tempo) * CONFIG.VORAUSSCHAU_FAKTOR,
		CONFIG.VORAUSSCHAU_MIN, CONFIG.VORAUSSCHAU_MAX)
	local zp, zn = linienPunkt(route, idxP, sP + voraus)
	local zielPunkt = zp + zn * pfad(d0P, m0, planer.d, planer.Lt, planer.sH, voraus)

	local rel = flach(zielPunkt - posP)
	local x, z = rel:Dot(rechtsP), rel:Dot(vorP)
	local alpha = math.atan2(x, z) -- + = Ziel rechts
	local kappaSoll
	if math.abs(alpha) > math.rad(100) then
		kappaSoll = (alpha > 0 and 1 or -1) * gain
		begrenze(math.min(vMax * 0.3, 12), "Wende")
		-- Wendebogen zu (Poller, Wand)? Fast im Stand: Dreipunktwende – zurück mit Gegenlenken, wenn hinten frei
		if math.abs(tempo) < 6 and jetzt >= befreien.bis then
			local seite = alpha >= 0 and 1 or -1
			local bug = cf.Position + vor * (profil.laenge / 2)
			if hindernisStrahl(bug, (vor + rechtsP * seite * 0.8).Unit, 10, radius) then
				local zurueck = not hindernisStrahl(cf * profil.heckLokal, (-vor + rechtsP * seite * 0.8).Unit, 10, radius)
				befreien.bis = jetzt + (zurueck and 1.1 or 0.6)
				befreien.gas = zurueck and -0.7 or 0.4
				befreien.lenken = zurueck and -seite or seite
			end
		end
	else
		kappaSoll = 2 * math.sin(alpha) / math.max(math.sqrt(x * x + z * z), 1)
	end
	kappaSoll = math.clamp(kappaSoll, -gain, gain)
	if math.abs(kappaSoll) > 1e-4 then begrenze(math.sqrt(querEff / math.abs(kappaSoll)), "Kurve (Haftgrenze)") end

	local lenken = kappaSoll
	if kappaM and tempo > 3 then
		local fehlerK = kappaSoll - kappaM
		mess.kappaI = math.clamp(mess.kappaI * (1 - dt * 0.5) + fehlerK * dt, -0.2 * gain, 0.2 * gain)
		lenken += CONFIG.LENK_KP * fehlerK + CONFIG.LENK_KI * mess.kappaI
	else
		mess.kappaI *= math.max(0, 1 - dt * 2)
	end
	lenken = math.clamp(lenken / gain, -1, 1)
	local tz = CONFIG.LENK_TOTZONE
	lenken = math.abs(lenken) < tz and 0 or (lenken - math.sign(lenken) * tz) / (1 - tz)
	local glatt = CONFIG.LENK_GLAETTUNG + math.abs(tempo) * CONFIG.LENK_GLAETTUNG_TEMPO
	lenken = lenkenAlt + (lenken - lenkenAlt) * math.min(1, dt / glatt)
	lenkenAlt = lenken

	-- 6) GAS/BREMSE: Vorsteuerung aus gelernter Beschleunigung/Bremskraft + PI-Feinregelung
	local fehler = vZiel - tempo
	local aSoll = math.clamp(fehler / CONFIG.TEMPO_ZEITKONSTANTE, -bremsEff * 1.5 - g * neigung, kal.beschl[b] - g * neigung)
	local aMotor = aSoll + g * neigung -- bergauf braucht es mehr Gas, bergab weniger (oder Bremse)
	local vorsteuer = aMotor >= 0 and aMotor / math.max(kal.beschl[b], 1) or aMotor / math.max(kal.brems[b], 1)
	local gas = vorsteuer + CONFIG.GAS_KP * fehler + CONFIG.GAS_KI * integral
	if gas > -1 and gas < 1 then integral = math.clamp(integral + fehler * dt, -20, 20) end -- Anti-Windup
	if vZiel < 0.5 then integral = math.min(integral, 0) end
	gas = math.clamp(gas, -1, 1)
	if gas < 0 and tempo < 0.5 then gas = 0 end -- bremsen, nicht rückwärts

	-- 6b) ANLERNEN (nur in den ersten Sekunden mit einem neuen Automodell)
	if kalib.an and jetzt >= befreien.bis then
		gas, lenken, grund = kalibriere({ gas = gas, lenken = lenken, grund = grund, dt = dt, jetzt = jetzt, tempo = tempo,
			pos = pos, vor = vor, rechts = rechts, nAuto = nAuto, d0P = d0P, m0 = m0, kappaM = kappaM, beta = beta,
			kurve = math.abs(route.kappa[i0]), route = route, idx = segIdx, s = sAuto,
			gain = gain, vMax = vMax, vZiel = vZiel, amBoden = amBoden, eben = eben,
			minOff = route.minOff[i0], maxOff = route.maxOff[i0] })
		if kalib.an then lenkenAlt = lenken end -- Glättung setzt danach am echten Ausschlag an
	end

	-- 7) FESTGEFAHREN? Zurücksetzen/Rangieren, dann neue Route
	if jetzt < befreien.bis then
		gas, lenken, grund = befreien.gas, befreien.lenken, "Befreie mich"
		-- schon zu schnell und etwas in Fahrtrichtung? abbrechen und bremsen
		if math.abs(tempo) > 3 then
			local richtung = tempo > 0 and vor or -vor
			local start = tempo > 0 and cf.Position + vor * (profil.laenge / 2) or cf * profil.heckLokal
			if hindernisStrahl(start, richtung, tempo * tempo / (2 * math.max(bremsEff, 1)) + 2, radius) then
				gas, befreien.bis = tempo > 0 and -1 or 1, 0
			end
		end
	else
		if befreien.danachNeu then
			befreien.danachNeu = false
			berechneRoute()
			if not aktiv then return end
		end
		if (vZiel > 3 or grund == "Hindernis") and math.abs(tempo) < 1 then stehtSeit += dt else stehtSeit = 0 end
		if stehtSeit > 2.5 then
			stehtSeit = 0
			if jetzt - befreien.letzte > 15 then befreien.anzahl = 0 end
			befreien.anzahl += 1
			befreien.letzte = jetzt
			if befreien.anzahl > 4 then stop("Komme nicht weiter – Autopilot aus") return end
			local hintenFrei = not hindernisStrahl(cf * profil.heckLokal, -vor, 8, radius)
			local seite = alpha >= 0 and 1 or -1
			befreien.gas = hintenFrei and -1 or 1
			befreien.lenken = hintenFrei and -seite or seite
			befreien.bis = jetzt + 1 + 0.4 * befreien.anzahl
			befreien.danachNeu = true
		end
	end

	sitzSetzen(sitz, gas, lenken)
	mess.lenkenPrev2, mess.lenkenPrev, mess.gasPrev = mess.lenkenPrev, lenken, gas

	-- Anzeige
	tempoGlatt += (math.abs(tempo) - tempoGlatt) * math.min(dt * 2, 1)
	local eta = restStrecke / math.max(tempoGlatt, 5)
	zeile1.Text = ("Autopilot · %s · %d km/h"):format(m.name, math.floor(math.abs(tempo) * 1.008 + 0.5))
	if endlos then
		zeile2.Text = ("%s · %s"):format(grund, route.art)
	else
		zeile2.Text = ("%s · %d Studs · ~%d:%02d · %s"):format(grund, math.floor(restStrecke),
			math.floor(eta / 60), math.floor(eta % 60), route.art)
	end
	if jetzt < kalib.meldungBis then zeile2.Text = kalib.meldung end
	if profil.aChassis and not sitz:GetAttribute("AutopilotHook") then
		zeile2.Text = "A-Chassis: Hook im Drive-Skript fehlt (siehe ANLEITUNG.md)"
	end
	mess.takt = (os.clock() - t0) * 1000
	debugKugel(1, zielPunkt + Vector3.new(0, 3, 0), Color3.fromRGB(255, 220, 0))
	debugKugel(2, posP + Vector3.new(0, 3, 0), Color3.fromRGB(255, 0, 200))
	if debugAn then
		debugText.Text = ("Lenk-Kennlinie %.4f (%d Proben) · Krümmung soll %.4f / ist %.4f · Schlupf %.1f°\n"
			.. "Beschl %.0f · Bremse %.0f · Grip %.0f Studs/s² · Gas %.2f · Lenkung %.2f\n"
			.. "Linie: Versatz %.1f → Ziel %.1f (Korridor %.1f bis %.1f) · Rechenzeit %.2f ms")
			:format(gain, kal.proben, kappaSoll, kappaM or 0, mess.schlupf, kal.beschl[b], kal.brems[b], kal.grip,
				gas, lenken, d0, planer.d, route.minOff[i0], route.maxOff[i0], mess.takt)
	end
end

-- ============================== KARTE ==============================
local vorherigerKameraTyp

local function karteOeffnen()
	local sitz = aktuellerSitz()
	if not sitz or karteOffen then return end
	karteOffen = true
	karte.mitte = sitz.Position
	vorherigerKameraTyp = kamera().CameraType
	kamera().CameraType = Enum.CameraType.Scriptable
	panel.Visible = true
	fadenkreuz.Visible = UIS.GamepadEnabled
	zeigeModus()
	highlight = Instance.new("Highlight")
	highlight.Adornee = autoModell(sitz)
	highlight.FillColor = BLAU
	highlight.FillTransparency = 0.2
	highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	highlight.Parent = markerOrdner
end

local function karteSchliessen()
	if not karteOffen then return end
	karteOffen = false
	panel.Visible = false
	fadenkreuz.Visible = false
	karte.druck = nil
	kamera().CameraType = vorherigerKameraTyp or Enum.CameraType.Custom
	if highlight then
		highlight:Destroy()
		highlight = nil
	end
end

local function verschiebe(dx, dy)
	local cam = kamera()
	local proPixel = 2 * karte.zoom * math.tan(math.rad(cam.FieldOfView) / 2) / cam.ViewportSize.Y
	karte.mitte += (-KARTE_RECHTS * dx + KARTE_HOCH * dy) * proPixel
end

local function aktualisiereKarte(dt)
	karte.mitte += (KARTE_RECHTS * karte.stick.X + KARTE_HOCH * karte.stick.Y) * karte.zoom * dt
	if karte.zoomRein then karte.zoom *= (1 - dt) end
	if karte.zoomRaus then karte.zoom *= (1 + dt) end
	karte.zoom = math.clamp(karte.zoom, 60, 3000)
	kamera().CFrame = CFrame.lookAt(karte.mitte + OBEN * karte.zoom, karte.mitte, KARTE_HOCH)
end

local function waehleZiel(strahl)
	local liste = { markerOrdner }
	if player.Character then table.insert(liste, player.Character) end
	local sitz = aktuellerSitz()
	if sitz then table.insert(liste, autoModell(sitz)) end
	local p = RaycastParams.new()
	p.FilterType = Enum.RaycastFilterType.Exclude
	p.FilterDescendantsInstances = liste
	p.RespectCanCollide = true
	local r = workspace:Raycast(strahl.Origin, strahl.Direction * 10000, p)
	if not r then return end
	local mehr = mehrfach or UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
	if not mehr then
		stopps, naechsterStopp = { r.Position }, 1
	elseif #stopps - naechsterStopp + 1 < CONFIG.MAX_STOPPS then
		table.insert(stopps, r.Position)
	else
		hinweis.Text = "Maximal " .. CONFIG.MAX_STOPPS .. " Stopps."
		return
	end
	local offen = #stopps - naechsterStopp + 1
	hinweis.Text = (offen == 1 and "Ziel gesetzt." or (offen .. " Stopps gesetzt.")) .. " Modus wählen und losfahren."
	zeichneStopps()
end

local function setzeModus(n)
	local alt = CONFIG.MODI[modusNr]
	modusNr = (n - 1) % #CONFIG.MODI + 1
	local neu = CONFIG.MODI[modusNr]
	if aktiv and (alt.rennlinie ~= neu.rennlinie or alt.endlos ~= neu.endlos) then
		if neu.endlos or #stopps >= naechsterStopp then berechneRoute() else stop("Kein Ziel – Autopilot aus") end
	end
	integral = 0
	zeigeModus()
	zeichneStopps()
end

local function losfahren()
	local sitz = aktuellerSitz()
	if not sitz then return end
	if naechsterStopp > #stopps and not CONFIG.MODI[modusNr].endlos then
		hinweis.Text = "Erst ein Ziel antippen!"
		return
	end
	profil = erstelleProfil(sitz)
	setzeAusschluss({ profil.auto, markerOrdner, player.Character })
	karteSchliessen()
	aktiv = true
	route, segIdx = nil, 1
	integral, lenkenAlt, stehtSeit, umgekipptSeit = 0, 0, 0, 0
	befreien.bis, befreien.anzahl, befreien.danachNeu = 0, 0, false
	kal = neueKalibrierung()
	kalib.an = CONFIG.AUTO_KALIBRIEREN and not kal.fertig
	kalib.phase, kalib.richtung, kalib.haltSeit, kalib.faktor, kalib.pauseBis = "slalom", 1, 0, 1, 0
	kalib.fahrzeit, kalib.binZeit, kalib.bremsBis, kalib.meldungBis = 0, {}, 0, 0
	kalib.kG, kalib.sumG, kalib.n, kalib.binBogen, kalib.tUm, kalib.umOffen, kalib.falsch = 0, 0, 0, 0, 0.3, false, 0
	if kal.maxTempo and not profil.maxFest then profil.maxTempo = math.max(profil.maxTempo, kal.maxTempo) end
	mess.vPrev, mess.aGlatt, mess.kappaI = profil.sitz.AssemblyLinearVelocity:Dot(profil.sitz.CFrame.LookVector), 0, 0
	mess.lenkenPrev, mess.lenkenPrev2, mess.gasPrev = 0, 0, 0
	planer.d, planer.naechste, planer.vErlaubt, planer.grund = 0, 0, math.huge, nil
	status.Visible = true
	berechneRoute()
end

-- ============================== HAUPTSCHLEIFE ==============================
-- Karte im Bildtakt
RunService:BindToRenderStep("AutopilotKarte", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local sitz = aktuellerSitz()
	karteKnopf.Visible = sitz ~= nil and not karteOffen
	if karteOffen then
		if sitz then aktualisiereKarte(dt) else karteSchliessen() end
	end
end)

-- Regelung direkt vor jedem Physikschritt: kürzeste Reaktionszeit, und nach dem
-- Standard-Fahrskript (das im Bildtakt schreibt), damit unsere Werte gelten
local okSignal, physikSignal = pcall(function() return RunService.PreSimulation end)
if not okSignal or not physikSignal then physikSignal = RunService.Stepped end
physikSignal:Connect(function(a, b)
	if not aktiv then return end
	local dt = math.clamp(b or a, 1 / 240, 0.1) -- Stepped liefert (Zeit, dt), PreSimulation nur dt
	local ok, fehler = pcall(fahre, dt)
	if not ok then
		warn("[Autopilot] " .. tostring(fehler))
		stop("Fehler – Autopilot aus")
	end
end)

-- ============================== EINGABEN ==============================
local MANUELL = {
	[Enum.KeyCode.W] = true, [Enum.KeyCode.A] = true, [Enum.KeyCode.S] = true, [Enum.KeyCode.D] = true,
	[Enum.KeyCode.Up] = true, [Enum.KeyCode.Down] = true, [Enum.KeyCode.Left] = true, [Enum.KeyCode.Right] = true,
	[Enum.KeyCode.ButtonR2] = true, [Enum.KeyCode.ButtonL2] = true,
}
local MODUS_TASTEN = { [Enum.KeyCode.One] = 1, [Enum.KeyCode.Two] = 2, [Enum.KeyCode.Three] = 3, [Enum.KeyCode.Four] = 4 }

local function gleicherDruck(input)
	local d = karte.druck
	if not d then return false end
	if d.UserInputType == Enum.UserInputType.Touch then return input == d end
	return input.UserInputType == d.UserInputType
end

UIS.InputBegan:Connect(function(input, verarbeitet)
	local taste = input.KeyCode
	if verarbeitet then return end
	if taste == CONFIG.KARTEN_TASTE or taste == Enum.KeyCode.ButtonY then
		if karteOffen then karteSchliessen() else karteOeffnen() end
		return
	end
	if MODUS_TASTEN[taste] then setzeModus(MODUS_TASTEN[taste]) return end
	if taste == CONFIG.DEBUG_TASTE then
		debugAn = not debugAn
		debugRahmen.Visible = debugAn
		for _, k in pairs(debugTeile) do k.Transparency = debugAn and 0 or 1 end
		return
	end

	if karteOffen then
		local typ = input.UserInputType
		if typ == Enum.UserInputType.MouseButton1 or typ == Enum.UserInputType.Touch then
			if typ == Enum.UserInputType.Touch and karte.druck then
				karte.bewegt = true -- zweiter Finger = Zoom, kein Ziel
				return
			end
			karte.druck = input
			karte.start = Vector2.new(input.Position.X, input.Position.Y)
			karte.letzte = karte.start
			karte.bewegt = false
		elseif taste == Enum.KeyCode.ButtonX then
			local vp = kamera().ViewportSize
			waehleZiel(kamera():ViewportPointToRay(vp.X / 2, vp.Y / 2))
		elseif taste == Enum.KeyCode.ButtonB then
			karteSchliessen()
		elseif taste == Enum.KeyCode.DPadUp then
			losfahren()
		elseif taste == Enum.KeyCode.DPadLeft then
			setzeModus(modusNr - 1)
		elseif taste == Enum.KeyCode.DPadRight then
			setzeModus(modusNr + 1)
		elseif taste == Enum.KeyCode.ButtonL1 then
			karte.zoomRaus = true
		elseif taste == Enum.KeyCode.ButtonR1 then
			karte.zoomRein = true
		end
	elseif aktiv and MANUELL[taste] then
		stop("Manuell übernommen")
	end
end)

UIS.InputChanged:Connect(function(input)
	if not karteOffen then return end
	local typ = input.UserInputType
	if typ == Enum.UserInputType.MouseWheel then
		karte.zoom = math.clamp(karte.zoom * (1 - input.Position.Z * 0.12), 60, 3000)
	elseif (typ == Enum.UserInputType.MouseMovement and karte.druck
		and karte.druck.UserInputType == Enum.UserInputType.MouseButton1)
		or (typ == Enum.UserInputType.Touch and input == karte.druck) then
		local pos = Vector2.new(input.Position.X, input.Position.Y)
		if (pos - karte.start).Magnitude > 8 then karte.bewegt = true end
		if karte.bewegt then
			local delta = pos - karte.letzte
			verschiebe(delta.X, delta.Y)
		end
		karte.letzte = pos
	elseif input.KeyCode == Enum.KeyCode.Thumbstick1 then
		local s = Vector2.new(input.Position.X, input.Position.Y)
		karte.stick = s.Magnitude > 0.2 and s or Vector2.zero
	end
end)

UIS.InputEnded:Connect(function(input)
	local taste = input.KeyCode
	if taste == Enum.KeyCode.ButtonL1 then karte.zoomRaus = false end
	if taste == Enum.KeyCode.ButtonR1 then karte.zoomRein = false end
	if taste == Enum.KeyCode.Thumbstick1 then karte.stick = Vector2.zero end
	if karteOffen and gleicherDruck(input) then
		if not karte.bewegt then
			waehleZiel(kamera():ScreenPointToRay(karte.start.X, karte.start.Y))
		end
		karte.druck = nil
	end
end)

UIS.TouchPinch:Connect(function(_, skala, _, zustand)
	if not karteOffen then return end
	karte.bewegt = true
	if zustand == Enum.UserInputState.Begin then karte.pinchStart = karte.zoom end
	karte.zoom = math.clamp(karte.pinchStart / math.max(skala, 0.05), 60, 3000)
end)

karteKnopf.Activated:Connect(karteOeffnen)
zuKnopf.Activated:Connect(karteSchliessen)
losKnopf.Activated:Connect(losfahren)
stopKnopf.Activated:Connect(function() stop("Autopilot aus") end)
for i, b in ipairs(modusKnoepfe) do
	b.Activated:Connect(function() setzeModus(i) end)
end
mehrfachKnopf.Activated:Connect(function()
	mehrfach = not mehrfach
	mehrfachKnopf.Text = mehrfach and "Mehrere: An" or "Mehrere: Aus"
	mehrfachKnopf.BackgroundColor3 = mehrfach and BLAU or GRAU
end)
leerenKnopf.Activated:Connect(function()
	if aktiv and not CONFIG.MODI[modusNr].endlos then stop("Ziele gelöscht – Autopilot aus") end
	stopps, naechsterStopp = {}, 1
	zeichneStopps()
	hinweis.Text = "Ziele gelöscht. Tippe auf ein neues Ziel."
end)
autoKnopf.Activated:Connect(function()
	local sitz = aktuellerSitz()
	if sitz then karte.mitte = sitz.Position end
end)
