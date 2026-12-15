--[[ AUTOPILOT – Server
  Ort: ServerScriptService > Script "AutopilotServer"
  Berechnet Routen mit PathfindingService (für Maps ohne eigenes Straßennetz).
  Optionale Attribute an diesem Script: AgentRadius (Standard 6), AgentHeight (Standard 6)
]]
local PathfindingService = game:GetService("PathfindingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local LIMIT_ANZAHL, LIMIT_FENSTER = 20, 10 -- höchstens 20 Anfragen pro 10 s pro Spieler

local remote = Instance.new("RemoteFunction")
remote.Name = "AutopilotPfad"
remote.Parent = ReplicatedStorage

local anfragen = {}

local function erlaubt(player)
	local jetzt = os.clock()
	local neu = {}
	for _, t in ipairs(anfragen[player] or {}) do
		if jetzt - t < LIMIT_FENSTER then table.insert(neu, t) end
	end
	anfragen[player] = neu
	if #neu >= LIMIT_ANZAHL then return false end
	table.insert(neu, jetzt)
	return true
end

local function gueltig(v)
	-- v == v ist false bei NaN
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 100000
end

remote.OnServerInvoke = function(player, von, nach)
	if not (gueltig(von) and gueltig(nach)) or not erlaubt(player) then return nil end

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local sitz = hum and hum.SeatPart
	if not (sitz and sitz:IsA("VehicleSeat")) then return nil end

	local pfad = PathfindingService:CreatePath({
		AgentRadius = script:GetAttribute("AgentRadius") or 6,
		AgentHeight = script:GetAttribute("AgentHeight") or 6,
		AgentCanJump = false,
		AgentCanClimb = false,
		WaypointSpacing = 10,
		Costs = {
			Water = math.huge,            -- nie durchs Wasser
			AutopilotVermeiden = math.huge, -- PathfindingModifier mit diesem Label = Sperrzone
		},
	})
	local ok = pcall(function() pfad:ComputeAsync(von, nach) end)
	if not ok or pfad.Status ~= Enum.PathStatus.Success then return nil end

	local punkte = {}
	for _, wp in ipairs(pfad:GetWaypoints()) do
		table.insert(punkte, wp.Position)
	end
	return punkte
end

Players.PlayerRemoving:Connect(function(p) anfragen[p] = nil end)
