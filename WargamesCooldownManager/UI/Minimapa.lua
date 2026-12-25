--[[ Wargames Cooldown Manager - UI/Minimapa.lua
     Botón en el borde del minimapa: clic izquierdo abre el gestor, clic derecho entra o sale del modo mover.
     Se arrastra alrededor del minimapa.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local M = {}
A.Minimapa = M

local function Colocar(b)
	local ang = math.rad(A.db.minimapa.angulo or 210)
	b:ClearAllPoints()
	b:SetPoint("CENTER", Minimap, "CENTER", math.cos(ang) * 80, math.sin(ang) * 80)
end

function M:Crear()
	if M.b then return end
	local b = CreateFrame("Button", "WargamesCDMMinimapa", Minimap)
	b:SetWidth(31); b:SetHeight(31)
	b:SetFrameStrata("MEDIUM"); b:SetFrameLevel(8)
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local ico = b:CreateTexture(nil, "BACKGROUND")
	ico:SetTexture("Interface\\AddOns\\WargamesCooldownManager\\Media\\Emblema")
	ico:SetWidth(20); ico:SetHeight(20); ico:SetPoint("TOPLEFT", 7, -5)
	ico:SetTexCoord(0, 1, 0, 1)
	local borde = b:CreateTexture(nil, "OVERLAY")
	borde:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	borde:SetWidth(53); borde:SetHeight(53); borde:SetPoint("TOPLEFT")
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetScript("OnClick", function(_, boton)
		if boton == "RightButton" then A.Iconos:Desbloquear(not A.desbloqueado) else A:Alternar() end
	end)
	b:SetScript("OnDragStart", function(s)
		s:SetScript("OnUpdate", function()
			local mx, my = Minimap:GetCenter()
			local cx, cy = GetCursorPosition()
			local es = Minimap:GetEffectiveScale()
			A.db.minimapa.angulo = math.deg(math.atan2(cy / es - my, cx / es - mx))
			Colocar(s)
		end)
	end)
	b:SetScript("OnDragStop", function(s) s:SetScript("OnUpdate", nil) end)
	b:SetScript("OnEnter", function(s)
		GameTooltip:SetOwner(s, "ANCHOR_LEFT")
		GameTooltip:AddLine("Wargames Cooldown Manager", 1, 0.82, 0)
		GameTooltip:AddLine("Clic: abrir el gestor", 1, 1, 1)
		GameTooltip:AddLine("Clic derecho: " .. (A.desbloqueado and "fijar el bloque" or "mover el bloque"), 1, 1, 1)
		GameTooltip:AddLine("Arrastra para moverme", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	M.b = b
	M:Actualizar()
end

function M:Actualizar()
	if not M.b then return end
	Colocar(M.b)
	if A.db.minimapa.oculto then M.b:Hide() else M.b:Show() end
end
