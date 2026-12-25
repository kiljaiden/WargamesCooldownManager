--[[ Wargames Cooldown Manager - Motor/Barras.lua
     Barras del bloque: vida, poder (y maná del druida en formas), recurso de clase (puntos de combo, runas,
     tótems) y barra de lanzamiento. Con el bloque unido van dentro de él; separado, cada una tiene su sitio.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local S = A.Skins
local B = {}
A.Barras = B

local ancla, vida, poder, mana
local segs = {}
local clase

-- los colores se leen de A.db.colores (todo editable en «Colores y textos»)
local PODER = { [0] = "poderMana", [1] = "poderIra", [2] = "poderFoco", [3] = "poderEnergia", [6] = "poderRunico" }
local RUNA = { "runaSangre", "runaProfana", "runaEscarcha", "runaMuerte" }
local TOTEM = { "totemFuego", "totemTierra", "totemAgua", "totemAire" }
local ORDEN_RUNA = { 1, 2, 5, 6, 3, 4 }
local function Col(k) return A.db.colores[k] or { 1, 1, 1 } end

local function db() return A.db.barras end

local function NuevaBarra(padre)
	local b = CreateFrame("StatusBar", nil, padre)
	b:SetMinMaxValues(0, 1)
	b.fondo = b:CreateTexture(nil, "BACKGROUND"); b.fondo:SetAllPoints()
	b.borde = CreateFrame("Frame", nil, b)
	b.texto = b:CreateFontString(nil, "OVERLAY")
	b.texto:SetPoint("CENTER", 0, 0)
	S.Fuente(b.texto, 10)
	return b
end

local function Abreviar(v)
	if v >= 1000000 then return ("%.1fm"):format(v / 1000000) end
	if v >= 10000 then return ("%.0fk"):format(v / 1000) end
	return tostring(v)
end

local function Formato(cur, max, modo)
	if modo == "ninguno" or max <= 0 then return "" end
	if modo == "porcentaje" then return math.floor(cur / max * 100 + 0.5) .. "%" end
	if modo == "ambos" then return Abreviar(cur) .. " · " .. math.floor(cur / max * 100 + 0.5) .. "%" end
	return Abreviar(cur)
end

-- Recurso de clase que toca ahora: "combo" (5), "runas" (6), "totems" (4) o nil
local function RecursoClase()
	if clase == "ROGUE" then return "combo", 5 end
	if clase == "DRUID" and UnitPowerType("player") == 3 then return "combo", 5 end
	if clase == "DEATHKNIGHT" then return "runas", 6 end
	if clase == "SHAMAN" then return "totems", 4 end
end

-- ---------------------------------------------------------------- recursos

function B:Ancho() return B.anchoUnido or db().ancho end

function B:Colocar()
	if not ancla then return end
	local d = db()
	local w = B:Ancho()
	ancla:SetWidth(w)
	local y = 0
	local function Pon(b, mostrar, alto)
		b:ClearAllPoints()
		if mostrar then
			b:SetHeight(alto); b:SetWidth(w)
			b:SetPoint("TOPLEFT", ancla, "TOPLEFT", 0, -y)
			S:Barra(b)
			S.Fuente(b.texto, math.min(d.tamTexto or 10, alto + 2))
			b:Show()
			y = y + alto + 2
		else
			b:Hide()
		end
	end
	Pon(vida, d.vida, d.altoVida)
	Pon(poder, d.poder, d.altoPoder)
	local mostrarMana = d.poder and d.manaFormas and clase == "DRUID" and UnitPowerType("player") ~= 0
	Pon(mana, mostrarMana, math.max(4, math.floor(d.altoPoder / 2)))
	local tipo, n = RecursoClase()
	B.tipo, B.n = tipo, n
	for i = 1, 6 do
		local s = segs[i]
		s:ClearAllPoints()
		if d.clase and tipo and i <= n then
			local hueco = 3
			local sw = (w - hueco * (n - 1)) / n
			s:SetHeight(d.altoClase); s:SetWidth(sw)
			s:SetPoint("TOPLEFT", ancla, "TOPLEFT", (i - 1) * (sw + hueco), -y)
			S:Barra(s)
			S.Fuente(s.texto, math.max(7, d.altoClase + 1))
			s:Show()
		else
			s:Hide()
		end
	end
	if d.clase and tipo then y = y + d.altoClase + 2 end
	ancla:SetHeight(math.max(4, y - 2))
	B.alto = (d.vida or d.poder or (d.clase and tipo)) and math.max(0, y - 2) or 0
	if not B.unido then
		ancla:SetScale(A.db.escala)
		A.Colocar(ancla, d.pos)
	end
end

-- Dentro del bloque unido (padre = nil la devuelve a su sitio). Devuelve el alto.
function B:Unir(padre, y, ancho)
	if not ancla then return 0 end
	if not padre then
		if B.unido then
			B.unido, B.anchoUnido = nil, nil
			ancla:SetParent(UIParent)
			B:Colocar()
		end
		return 0
	end
	local rehacer = B.unido ~= padre or B.anchoUnido ~= ancho
	B.unido, B.anchoUnido = padre, ancho
	ancla:SetParent(padre)
	ancla:SetScale(1)
	if rehacer then B:Colocar() end
	ancla:ClearAllPoints()
	ancla:SetPoint("TOP", padre, "TOP", 0, -y)
	if not db().activo then ancla:Hide(); return 0 end
	return B.alto or ancla:GetHeight()
end

local function ColorClase()
	local c = RAID_CLASS_COLORS[clase or ""]
	if c then return c.r, c.g, c.b end
	return 0.2, 0.85, 0.3
end

function B:Actualizar(alfa, prev)
	if not ancla then return end
	local d = db()
	if not d.activo or not A.db.activo or alfa <= 0 then ancla:Hide(); return end
	ancla:Show()
	ancla:SetAlpha(B.unido and 1 or alfa)
	local tipo = RecursoClase()
	local pt = UnitPowerType("player")
	if tipo ~= B.tipo or pt ~= B.ultimoPoder then B.ultimoPoder = pt; B:Colocar(); if A.Iconos then A.Iconos.cambio = true end end
	if vida:IsShown() then
		local cur, max = UnitHealth("player") or 0, UnitHealthMax("player") or 0
		vida:SetValue(max > 0 and cur / max or 0)
		if d.colorClaseVida then vida:SetStatusBarColor(ColorClase()) else vida:SetStatusBarColor(unpack(Col("vida"))) end
		vida.texto:SetText(Formato(cur, max, d.textoVida))
	end
	if poder:IsShown() then
		local cur, max = UnitPower("player", pt) or 0, UnitPowerMax("player", pt) or 0
		poder:SetValue(max > 0 and cur / max or 0)
		poder:SetStatusBarColor(unpack(Col(PODER[pt] or "poderMana")))
		poder.texto:SetText(Formato(cur, max, d.textoPoder))
	end
	if mana:IsShown() then
		local cur, max = UnitPower("player", 0) or 0, UnitPowerMax("player", 0) or 0
		mana:SetValue(max > 0 and cur / max or 0)
		mana:SetStatusBarColor(unpack(Col("poderMana")))
		mana.texto:SetText("")
	end
	if not d.clase then return end
	local now = GetTime()
	if B.tipo == "combo" then
		local cp = GetComboPoints("player", "target") or 0
		if prev and cp == 0 then cp = 3 end
		for i = 1, 5 do
			local s = segs[i]
			s:SetValue(i <= cp and 1 or 0)
			local a, z, t = Col("comboInicio"), Col("comboFin"), (i - 1) / 4
			s:SetStatusBarColor(a[1] + (z[1] - a[1]) * t, a[2] + (z[2] - a[2]) * t, a[3] + (z[3] - a[3]) * t)
			s.texto:SetText("")
		end
	elseif B.tipo == "runas" then
		for i, runa in ipairs(ORDEN_RUNA) do
			local s = segs[i]
			local inicio, dur, lista = GetRuneCooldown(runa)
			local c = Col(RUNA[GetRuneType(runa) or 1] or RUNA[1])
			if lista or not inicio or not dur or dur <= 0 then
				s:SetValue(1); s:SetStatusBarColor(c[1], c[2], c[3]); s.texto:SetText("")
			else
				local resta = inicio + dur - now
				s:SetValue(1 - resta / dur)
				s:SetStatusBarColor(c[1] * 0.5, c[2] * 0.5, c[3] * 0.5)
				s.texto:SetText(d.textoClase and math.ceil(resta) or "")
			end
		end
	elseif B.tipo == "totems" then
		for i = 1, 4 do
			local s = segs[i]
			local hay, _, inicio, dur = GetTotemInfo(i)
			local c = Col(TOTEM[i])
			s:SetStatusBarColor(c[1], c[2], c[3])
			if hay and dur and dur > 0 then
				local resta = inicio + dur - now
				s:SetValue(math.max(0, resta / dur))
				s.texto:SetText(d.textoClase and (resta >= 60 and ("%dm"):format(math.ceil(resta / 60)) or math.ceil(resta)) or "")
			else
				s:SetValue(prev and 0.6 or 0)
				s.texto:SetText("")
			end
		end
	end
end

-- ---------------------------------------------------------------- lanzamiento

function B:EstiloLanz()
	local b = B.lanz
	if not b then return end
	local cb = A.db.lanzamiento
	local h = cb.alto
	b:SetHeight(h)
	local inv = cb.invertir and true or false
	b.icono:ClearAllPoints()
	b.icono:SetWidth(h); b.icono:SetHeight(h)
	if inv then b.icono:SetPoint("LEFT", b, "RIGHT", 2, 0) else b.icono:SetPoint("RIGHT", b, "LEFT", -2, 0) end
	if cb.icono then b.icono:Show() else b.icono:Hide() end
	local tf = math.max(8, math.min(14, h - 4))
	S.Fuente(b.nombre, tf); S.Fuente(b.tiempo, tf)
	b.nombre:ClearAllPoints(); b.tiempo:ClearAllPoints()
	if inv then
		b.tiempo:SetPoint("LEFT", 4, 0)
		b.nombre:SetPoint("RIGHT", -4, 0); b.nombre:SetPoint("LEFT", b.tiempo, "RIGHT", 4, 0); b.nombre:SetJustifyH("RIGHT")
	else
		b.nombre:SetPoint("LEFT", 4, 0); b.nombre:SetPoint("RIGHT", b.tiempo, "LEFT", -4, 0); b.nombre:SetJustifyH("LEFT")
		b.tiempo:SetPoint("RIGHT", -4, 0)
	end
	b.invertida = inv
	if cb.tiempo then b.tiempo:Show() else b.tiempo:Hide() end
	b.chispa:SetHeight(h * 2)
	S:Barra(b)
	if not A.db.unido then
		b:SetParent(UIParent)
		b:SetScale(A.db.escala)
		A.Colocar(b, cb.pos)
		b:SetWidth(cb.ancho)
	end
	if cb.ocultarBlizz and CastingBarFrame then
		CastingBarFrame:UnregisterAllEvents()
		CastingBarFrame:Hide()
	end
end

local function LanzActualizar(b)
	local cb = A.db.lanzamiento
	if not cb.activo or not A.db.activo then if b:IsShown() then b:Hide() end; return end
	local nombre, _, texto, tex, ini, fin = UnitCastingInfo("player")
	local canal = false
	if not nombre then
		nombre, _, texto, tex, ini, fin = UnitChannelInfo("player")
		canal = nombre ~= nil
	end
	local now = GetTime() * 1000
	local valor, resta
	if nombre and ini and fin and fin > ini then
		valor = (now - ini) / (fin - ini)
		if canal then valor = 1 - valor end
		resta = math.max(0, (fin - now) / 1000)
	elseif A.Iconos and A.Iconos:Previsualizando() then
		nombre, tex, canal = "Lanzamiento de ejemplo", "Interface\\Icons\\Spell_Holy_HolyBolt", false
		valor = (GetTime() % 2.5) / 2.5
		resta = 2.5 - valor * 2.5
	end
	if not nombre then
		if b:IsShown() then b:Hide() end
		return
	end
	if not b:IsShown() then b:Show() end
	valor = math.max(0, math.min(1, valor))
	b:SetValue(valor)
	local c = canal and Col("canal") or (cb.color == "acento" and S:Acento()) or Col("lanzamiento")
	b:SetStatusBarColor(c[1], c[2], c[3])
	b.icono:SetTexture(tex)
	b.nombre:SetText(texto or nombre)
	b.tiempo:SetText(("%.1f"):format(resta))
	b.chispa:ClearAllPoints()
	b.chispa:SetPoint("CENTER", b, "LEFT", b:GetWidth() * valor, 0)
end

-- ---------------------------------------------------------------- arranque

local function Movible(f, punto, etiqueta)
	f:SetMovable(true); f:SetClampedToScreen(true)
	f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", function(s) s:StartMoving() end)
	f:SetScript("OnDragStop", function(s) s:StopMovingOrSizing(); A.GuardarPunto(s, punto()) end)
	f.marcaMover = f:CreateTexture(nil, "BACKGROUND")
	f.marcaMover:SetPoint("TOPLEFT", -4, 4); f.marcaMover:SetPoint("BOTTOMRIGHT", 4, -4)
	f.marcaMover:SetTexture(0.83, 0.63, 0.09, 0.25); f.marcaMover:Hide()
	f.etiqueta = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.etiqueta:SetPoint("BOTTOM", f, "TOP", 0, 6)
	f.etiqueta:SetText(etiqueta); f.etiqueta:Hide()
end
B.Movible = Movible

function B:Iniciar()
	clase = A.Clase()
	ancla = CreateFrame("Frame", "WargamesCDM_Barras", UIParent)
	ancla:SetFrameStrata("MEDIUM")
	Movible(ancla, function() return db().pos end, "Barras de recursos")
	vida, poder, mana = NuevaBarra(ancla), NuevaBarra(ancla), NuevaBarra(ancla)
	for i = 1, 6 do segs[i] = NuevaBarra(ancla) end
	B.ancla = ancla

	local b = CreateFrame("StatusBar", "WargamesCDM_Lanzamiento", UIParent)
	b:SetMinMaxValues(0, 1)
	b:SetFrameStrata("MEDIUM")
	b.fondo = b:CreateTexture(nil, "BACKGROUND"); b.fondo:SetAllPoints()
	b.borde = CreateFrame("Frame", nil, b)
	b.icono = b:CreateTexture(nil, "ARTWORK"); b.icono:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.nombre = b:CreateFontString(nil, "OVERLAY")
	b.tiempo = b:CreateFontString(nil, "OVERLAY"); b.tiempo:SetJustifyH("RIGHT")
	b.chispa = b:CreateTexture(nil, "OVERLAY")
	b.chispa:SetTexture("Interface\\CastingBar\\UI-CastingBar-Spark"); b.chispa:SetBlendMode("ADD"); b.chispa:SetWidth(12)
	Movible(b, function() return A.db.lanzamiento.pos end, "Barra de lanzamiento")
	b:Hide()
	B.lanz = b
	B:EstiloLanz()
	b:SetScript("OnUpdate", LanzActualizar)
	-- la barra oculta no recibe OnUpdate: un vigía la enciende cuando empieza un lanzamiento
	local vigia, acc = CreateFrame("Frame"), 0
	vigia:SetScript("OnUpdate", function(_, e)
		acc = acc + e
		if acc < 0.05 then return end
		acc = 0
		if not b:IsShown() then LanzActualizar(b) end
	end)
	B:Colocar()
end

function B:Desbloquear(on)
	local sueltas = not A.db.unido
	for _, f in ipairs({ ancla, B.lanz }) do
		if f then
			f:EnableMouse(on and sueltas)
			if on and sueltas then f.marcaMover:Show(); f.etiqueta:Show() else f.marcaMover:Hide(); f.etiqueta:Hide() end
		end
	end
end
