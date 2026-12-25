--[[ Wargames Cooldown Manager - UI/Ventana.lua: ventana principal.
     Columna de secciones a la izquierda (filas, diseño y compartir) y la página elegida a la derecha.
     Mientras la ventana está abierta el bloque se ve con todos sus iconos (vista previa).
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema

local ANCHO, ALTO = 980, 640
local V = { paginas = {}, nav = {} }
A.V = V

-- Secciones de la columna izquierda: { cab = título } o { clave, texto, icono }
A.NAV = {
	{ cab = "Habilidades" },
}
for _, g in ipairs(A.FILAS) do A.NAV[#A.NAV + 1] = { clave = "fila:" .. g, texto = A.NOMBRE_FILA[g], icono = A.ICONO_FILA[g] } end
for _, x in ipairs({
	{ cab = "Diseño" },
	{ clave = "dist", texto = "Distribución", icono = "Interface\\Icons\\INV_Misc_Map_01" },
	{ clave = "skins", texto = "Skins y aspecto", icono = "Interface\\Icons\\INV_Misc_Gem_Variety_01" },
	{ clave = "barras", texto = "Barras", icono = "Interface\\Icons\\INV_Potion_51" },
	{ clave = "colores", texto = "Colores y textos", icono = "Interface\\Icons\\INV_Misc_Gem_Pearl_04" },
	{ clave = "general", texto = "General y alertas", icono = "Interface\\Icons\\INV_Misc_Gear_01" },
	{ clave = "perfiles", texto = "Perfiles", icono = "Interface\\Icons\\INV_Misc_Note_02" },
	{ cab = "Compartir" },
	{ clave = "compartir", texto = "Importar y exportar", icono = "Interface\\Icons\\INV_Letter_15" },
	{ clave = "enviar", texto = "Enviar y publicar", icono = "Interface\\Icons\\Spell_Arcane_PortalDalaran" },
	{ clave = "plantillas", texto = "Plantillas y recibidos", icono = "Interface\\Icons\\INV_Misc_Book_09" },
}) do A.NAV[#A.NAV + 1] = x end

A.Paginas = {}   -- [clave] = function(marco) ... end  (Paginas.lua)

local function Mostrar(f, v) if v then f:Show() else f:Hide() end end

function A:VentanaAbierta() return V.f and V.f:IsShown() end

local function PintarNav()
	for _, b in ipairs(V.nav) do
		Mostrar(b.sel, b.d.clave == V.actual)
	end
end

function A:IrA(clave)
	if not V.f then return end
	V.actual = clave
	for k, p in pairs(V.paginas) do p:Hide() end
	local p = V.paginas[clave]
	if not p then
		local base, arg = clave:match("^(%w+):?(.*)$")
		local construir = A.Paginas[base]
		if not construir then return end
		p = CreateFrame("Frame", nil, V.cuerpo)
		p:SetAllPoints()
		construir(p, arg ~= "" and arg or nil)
		V.paginas[clave] = p
	end
	p:Show()
	if p.Refrescar then p:Refrescar() end
	PintarNav()
end

function A:RefrescarVentana()
	if not A:VentanaAbierta() then return end
	local p = V.paginas[V.actual or ""]
	if p and p.Refrescar then p:Refrescar() end
	V.mover.texto:SetText(A.desbloqueado and "Bloquear" or "Mover")
	local n = #A.Red:Conocidos()
	V.pie:SetText((n > 0 and (n .. " jugador" .. (n == 1 and "" or "es") .. " con el addon a la vista   ") or "") ..
		A.ColorClase(A.Clase()) .. UnitName("player") .. "|r · especialización " .. A.Spec())
end

local function Crear()
	local f = CreateFrame("Frame", "WargamesCDMFrame", UIParent)
	f:SetWidth(ANCHO); f:SetHeight(ALTO)
	f:SetFrameStrata("HIGH"); f:SetToplevel(true); f:SetClampedToScreen(true)
	f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	f:SetScript("OnDragStop", function(s)
		s:StopMovingOrSizing()
		local p, _, rp, x, y = s:GetPoint()
		A.db.ventana.pos = { p, rp, x, y }
	end)
	T:Panel(f, "fondo", "borde", 0.97)
	if T:Kit() then
		local roca = f:CreateTexture(nil, "BACKGROUND", nil, 1)
		roca:SetTexture(T.ROCA); roca:SetPoint("TOPLEFT", 1, -1); roca:SetPoint("BOTTOMRIGHT", -1, 1); roca:SetAlpha(0.35)
	end
	tinsert(UISpecialFrames, "WargamesCDMFrame")

	-- cabecera
	local logo = f:CreateTexture(nil, "ARTWORK")
	logo:SetTexture("Interface\\AddOns\\WargamesCooldownManager\\Media\\Logo"); logo:SetWidth(34); logo:SetHeight(34); logo:SetPoint("TOPLEFT", 12, -12)
	logo:SetTexCoord(0, 1, 0, 1)
	local tit = T:Texto(f, 22, "oro", "Fonts\\MORPHEUS.TTF"); tit:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, 2); tit:SetText("Wargames Cooldown Manager")
	local sub = T:Texto(f, 10, "tenue"); sub:SetPoint("TOPLEFT", tit, "BOTTOMLEFT", 0, -2)
	sub:SetText("Tus habilidades, auras, procs y objetos · skins · distribuciones · compartir   " .. A.VERSION)

	local x = T:Boton(f, "X", 24, 24); x:SetPoint("TOPRIGHT", -12, -14); x:SetScript("OnClick", function() f:Hide() end)
	local exp = T:Boton(f, "Exportar", 90, 24); exp:SetPoint("RIGHT", x, "LEFT", -6, 0)
	exp:SetScript("OnClick", function() A:AbrirExportar() end)
	T:Ayuda(exp, "Exportar", "Genera un texto !WCDM:1!... con tu configuración para pegarlo donde quieras, como en WeakAuras.")
	local imp = T:Boton(f, "Importar", 90, 24); imp:SetPoint("RIGHT", exp, "LEFT", -6, 0)
	imp:SetScript("OnClick", function() A:AbrirImportar() end)
	T:Ayuda(imp, "Importar", "Pega un texto !WCDM:1!... que te pasó otro jugador. Antes de aplicarlo verás qué trae.")
	V.mover = T:Boton(f, "Mover", 90, 24, "rojo"); V.mover:SetPoint("RIGHT", imp, "LEFT", -6, 0)
	V.mover:SetScript("OnClick", function() A.Iconos:Desbloquear(not A.desbloqueado) end)
	T:Ayuda(V.mover, "Mover", "Arrastra el bloque (o cada fila, si están sueltas) a donde quieras. Pulsa otra vez para fijarlo.")
	local onoff = T:Boton(f, "", 110, 24); onoff:SetPoint("RIGHT", V.mover, "LEFT", -6, 0)
	local function Onoff() onoff.texto:SetText(A.db.activo and "|cff55dd55Activado|r" or "|cffff5040Desactivado|r") end
	onoff:SetScript("OnClick", function() A.db.activo = not A.db.activo; Onoff(); A:Aplicar() end)
	T:Ayuda(onoff, "Encender o apagar", "Muestra u oculta todo el gestor (/wcdm on · /wcdm off).")
	V.onoff = Onoff

	-- columna de secciones
	local izq = CreateFrame("Frame", nil, f)
	izq:SetPoint("TOPLEFT", 12, -58); izq:SetPoint("BOTTOMLEFT", 12, 34); izq:SetWidth(200)
	T:Panel(izq, "panel", "bordeSuave", 0.9)
	local y = 6
	for _, d in ipairs(A.NAV) do
		if d.cab then
			local t = T:Texto(izq, 14, "oro", "Fonts\\MORPHEUS.TTF")
			t:SetPoint("TOPLEFT", 10, -y - 4); t:SetText(d.cab)
			y = y + 26
		else
			local b = CreateFrame("Button", nil, izq)
			b:SetHeight(26); b:SetPoint("TOPLEFT", 4, -y); b:SetPoint("TOPRIGHT", -4, -y)
			b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetTexture(T.WHITE); b.sel:SetAllPoints(); b.sel:SetVertexColor(0.83, 0.63, 0.09, 0.22); b.sel:Hide()
			local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
			local ico = b:CreateTexture(nil, "ARTWORK"); ico:SetWidth(20); ico:SetHeight(20); ico:SetPoint("LEFT", 6, 0)
			ico:SetTexture(d.icono); ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
			local txt = T:Texto(b, 12); txt:SetPoint("LEFT", ico, "RIGHT", 8, 0); txt:SetPoint("RIGHT", -4, 0); txt:SetText(d.texto)
			b.d = d
			b:SetScript("OnClick", function() A:IrA(d.clave) end)
			V.nav[#V.nav + 1] = b
			y = y + 27
		end
	end

	-- cuerpo
	local cuerpo = CreateFrame("Frame", nil, f)
	cuerpo:SetPoint("TOPLEFT", izq, "TOPRIGHT", 8, 0); cuerpo:SetPoint("BOTTOMRIGHT", -12, 34)
	T:Panel(cuerpo, "panel", "bordeSuave", 0.9)
	V.cuerpo = cuerpo

	-- pie
	local pie = T:Texto(f, 10, "tenue"); pie:SetPoint("BOTTOMLEFT", 14, 12); pie:SetText(A.DEDICATORIA)
	V.pie = T:Texto(f, 10, "tenue"); V.pie:SetPoint("BOTTOMRIGHT", -14, 12); V.pie:SetJustifyH("RIGHT")

	f:SetScript("OnShow", function() Onoff(); A.Iconos:Actualizar(true); A:RefrescarVentana() end)
	f:SetScript("OnHide", function() A.Iconos:Actualizar(true) end)
	V.f = f
	f:Hide()
end

-- Mayús+clic en hechizos y objetos: escribe el enlace en la caja que tenga el foco dentro de la ventana
local function EngancharEnlaces()
	local orig = ChatEdit_InsertLink
	ChatEdit_InsertLink = function(texto, ...)
		if texto and V.f and V.f:IsShown() and V.foco and V.foco:HasFocus() then
			V.foco:SetText(texto)
			return true
		end
		return orig(texto, ...)
	end
end

function A:Abrir(pagina)
	if not V.f then Crear(); EngancharEnlaces() end
	local f = V.f
	f:SetScale(A.db.ventana.escala or 1)
	f:ClearAllPoints()
	local p = A.db.ventana.pos
	if p then f:SetPoint(p[1], UIParent, p[2], p[3], p[4]) else f:SetPoint("CENTER") end
	f:Show()
	A:IrA(pagina or V.actual or "fila:esenciales")
	if not A.db.vistoBienvenida then
		A.db.vistoBienvenida = true
		A:Print("bienvenido. Elige una fila a la izquierda para añadir o quitar habilidades; arrastra hechizos desde tu libro a la lista.")
	end
end

function A:Alternar()
	if A:VentanaAbierta() then V.f:Hide() else A:Abrir() end
end
