--[[ OPTIONAL: Beispiel-Ampelschaltung
  Ort: ServerScriptService > Script "AmpelBeispiel"
  Jede Ampel = Part mit Tag "AutopilotAmpel" an der Haltelinie, Vorderseite (Front) zeigt
  zum ankommenden Verkehr, CanCollide aus. Attribut Gruppe = 1 oder 2:
  Gruppe 1 und 2 haben abwechselnd Grün (z. B. Nord/Süd gegen Ost/West).
]]
local CollectionService = game:GetService("CollectionService")
local GRUEN_ZEIT, RAEUM_ZEIT = 12, 3

local function schalte(gruenGruppe)
	for _, ampel in ipairs(CollectionService:GetTagged("AutopilotAmpel")) do
		local rot = (ampel:GetAttribute("Gruppe") or 1) ~= gruenGruppe
		ampel:SetAttribute("Rot", rot)
		if ampel:IsA("BasePart") then
			ampel.Color = rot and Color3.fromRGB(220, 40, 40) or Color3.fromRGB(40, 200, 70)
		end
	end
end

while true do
	for _, gruppe in ipairs({ 1, 2 }) do
		schalte(gruppe)
		task.wait(GRUEN_ZEIT)
		schalte(0) -- alle rot, damit die Kreuzung frei wird
		task.wait(RAEUM_ZEIT)
	end
end
