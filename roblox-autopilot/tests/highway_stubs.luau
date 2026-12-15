-- Nachbau der Roblox-Teile, die der Planer braucht: Vector3, eine gerade Route entlang X, keine Wände.
local M = {}
local V = {}
local function vec(x, y, z) return setmetatable({ X = x, Y = y, Z = z }, V) end
V.__index = function(t, k)
	if k == "Magnitude" then return math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) end
	if k == "Unit" then local l = math.sqrt(t.X * t.X + t.Y * t.Y + t.Z * t.Z) return vec(t.X / l, t.Y / l, t.Z / l) end
	return M[k]
end
V.__add = function(a, b) return vec(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
V.__sub = function(a, b) return vec(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
V.__mul = function(a, b)
	if type(a) == "number" then a, b = b, a end
	return vec(a.X * b, a.Y * b, a.Z * b)
end
V.__div = function(a, b) return vec(a.X / b, a.Y / b, a.Z / b) end
V.__unm = function(a) return vec(-a.X, -a.Y, -a.Z) end
V.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
function M.Dot(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
function M.Lerp(a, b, t) return a + (b - a) * t end
local Vector3 = { new = vec, zero = vec(0, 0, 0) }

local CONFIG = { AUSWEICH_MAX = 10, AUSWEICH_SCHRITT = 2, LINIEN_ABSTAND = 4, VORHERSAGE_SEKUNDEN = 3 }
local profil = { breite = 7, laenge = 14 }
local function flach(v) return Vector3.new(v.X, 0, v.Z) end
local function einheit(v) local l = v.Magnitude return l > 1e-6 and v / l or Vector3.zero end
local function projiziere(a, b, p)
	local ab = flach(b - a)
	local l2 = ab:Dot(ab)
	if l2 < 1e-6 then return a end
	return a:Lerp(b, math.clamp(flach(p - a):Dot(ab) / l2, 0, 1))
end
local NPC = {} -- vom Test gesetzt: { p, v, r, L, B }
local function sammleAgenten() return NPC end
local function hindernisStrahl() return nil end -- NPC-Autos ohne Kollision: kein Strahl trifft sie
local NRM = Vector3.new(0, 0, 1)
local function linienPunkt(_, _, s)
	return Vector3.new(s, 0, 0), NRM, math.clamp(math.floor(s / 4) + 1, 1, 499)
end
