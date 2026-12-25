--[[ Wargames Cooldown Manager - Motor/Skins.lua
     Skins del bloque: cada skin decide el borde de los iconos (fino, grueso, doble, clásico de Blizzard o sin
     borde), su color (negro, el color de acento o el de tu clase), el brillo de cristal, la sombra, el halo
     de neón, el recorte del icono y el aspecto de las barras. El color de acento y la letra se eligen aparte.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local S = {}
A.Skins = S

local WHITE = "Interface\\Buttons\\WHITE8X8"
S.WHITE = WHITE
S.GLOW = A.MEDIA .. "glow"
S.BARRA = A.MEDIA .. "bar"

S.COLORES = {
	oro = { 1, 0.82, 0 }, bronce = { 0.72, 0.52, 0.24 }, cian = { 0, 0.78, 1 }, azul = { 0.25, 0.55, 1 },
	verde = { 0.35, 0.85, 0.35 }, morado = { 0.65, 0.45, 1 }, rojo = { 0.9, 0.2, 0.15 }, blanco = { 0.9, 0.9, 0.9 },
	naranja = { 1, 0.5, 0.15 },
}
S.ORDEN_COLORES = { "oro", "bronce", "naranja", "rojo", "verde", "cian", "azul", "morado", "blanco", "clase" }
S.NOMBRE_COLOR = { oro = "Oro", bronce = "Bronce", naranja = "Naranja", rojo = "Rojo", verde = "Verde", cian = "Cian",
	azul = "Azul", morado = "Morado", blanco = "Blanco", clase = "Color de clase", negro = "Negro" }

S.FUENTES = {
	{ "Fonts\\FRIZQT__.TTF", "Friz Quadrata" }, { "Fonts\\ARIALN.TTF", "Arial Narrow" },
	{ "Fonts\\MORPHEUS.TTF", "Morpheus" }, { "Fonts\\skurri.ttf", "Skurri" },
}

-- borde: pixel | doble | blizz | ninguno · colorBorde: negro | acento | clase | {r,g,b}
-- barras: cristal | plano | dividido
S.LISTA = {
	cristal  = { nombre = "Cristal", desc = "Borde fino, brillo de cristal y sombra suave.",
		borde = "pixel", grosor = 1, colorBorde = "negro", fondo = 0.6, cristal = true, sombra = true, zoom = 0.08, barras = "cristal" },
	plano    = { nombre = "Plano", desc = "Limpio, sin brillos ni sombras.",
		borde = "pixel", grosor = 1, colorBorde = "negro", fondo = 0.6, cristal = false, sombra = false, zoom = 0.08, barras = "plano" },
	contorno = { nombre = "Contorno", desc = "Borde con el color de acento y fondo transparente.",
		borde = "pixel", grosor = 1, colorBorde = "acento", fondo = 0.2, cristal = false, sombra = false, zoom = 0.08, barras = "plano" },
	grueso   = { nombre = "Grueso", desc = "Borde de 2 píxeles del color de acento y sombra.",
		borde = "pixel", grosor = 2, colorBorde = "acento", fondo = 0.6, cristal = false, sombra = true, zoom = 0.08, barras = "dividido" },
	bronce   = { nombre = "Wargames", desc = "Bronce y oscuro, como las ventanas de la comunidad.",
		borde = "doble", grosor = 2, colorBorde = { 0.62, 0.46, 0.22 }, fondo = 0.8, cristal = true, sombra = true, zoom = 0.08, barras = "cristal" },
	blizzard = { nombre = "Clásico", desc = "El marco de los botones de acción de Blizzard.",
		borde = "blizz", grosor = 0, colorBorde = "negro", fondo = 0, cristal = false, sombra = false, zoom = 0, barras = "plano" },
	neon     = { nombre = "Neón", desc = "Halo luminoso del color de acento alrededor de cada icono.",
		borde = "pixel", grosor = 1, colorBorde = "acento", fondo = 0.4, cristal = false, sombra = false, neon = true, zoom = 0.08, barras = "cristal" },
	minimo   = { nombre = "Mínimo", desc = "Solo el icono, sin borde ni fondo.",
		borde = "ninguno", grosor = 0, colorBorde = "negro", fondo = 0, cristal = false, sombra = false, zoom = 0.1, barras = "plano" },
	clase    = { nombre = "De clase", desc = "Borde del color de tu clase y sombra.",
		borde = "pixel", grosor = 1, colorBorde = "clase", fondo = 0.6, cristal = true, sombra = true, zoom = 0.08, barras = "cristal" },
	flotante = { nombre = "Flotante", desc = "Sin borde, con sombra profunda: los iconos parecen flotar.",
		borde = "ninguno", grosor = 0, colorBorde = "negro", fondo = 0, cristal = true, sombra = true, sombraFuerte = true, zoom = 0.08, barras = "cristal" },
}
S.ORDEN = { "cristal", "plano", "contorno", "grueso", "bronce", "blizzard", "neon", "minimo", "clase", "flotante" }

-- Skins propios: A.db.skinsPropios[n], clave "propio:n"
function S.EsPropio(clave) return type(clave) == "string" and clave:sub(1, 7) == "propio:" end
function S:Def(clave)
	if S.EsPropio(clave) then return A.db.skinsPropios[tonumber(clave:sub(8)) or 0] end
	return S.LISTA[clave or ""]
end
function S:Todas()
	local out = {}
	for _, k in ipairs(S.ORDEN) do out[#out + 1] = k end
	for i in ipairs(A.db.skinsPropios) do out[#out + 1] = "propio:" .. i end
	return out
end
-- Copia editable de un skin (todas las claves)
S.CAMPOS = { nombre = "Mi skin", desc = "", borde = "pixel", grosor = 1, colorBorde = "negro", fondo = 0.6, cristal = false,
	sombra = false, sombraFuerte = false, neon = false, zoom = 0.08, barras = "plano" }
function S:Copia(clave)
	local base = S:Def(clave) or S.LISTA.cristal
	local c = {}
	for k, v in pairs(S.CAMPOS) do if base[k] ~= nil then c[k] = A.Copiar(base[k]) else c[k] = A.Copiar(v) end end
	return c
end
function S:GuardarPropio(indice, datos)
	local l = A.db.skinsPropios
	indice = indice or (#l + 1)
	l[indice] = datos
	return "propio:" .. indice
end
function S:BorrarPropio(indice)
	local l = A.db.skinsPropios
	if not l[indice] then return end
	table.remove(l, indice)
	local cur = A.db.skin
	if S.EsPropio(cur) then
		local n = tonumber(cur:sub(8)) or 0
		if n == indice then A.db.skin = "cristal" elseif n > indice then A.db.skin = "propio:" .. (n - 1) end
	end
end

S.TEXTURAS = {
	{ "wargames", "Wargames", A.MEDIA .. "bar" }, { "blizzard", "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar" },
	{ "plano", "Plano", "Interface\\Buttons\\WHITE8X8" }, { "pulida", "Pulida", "Interface\\RaidFrame\\Raid-Bar-Hp-Fill" },
}
function S:TexturaBarra()
	for _, t in ipairs(S.TEXTURAS) do if t[1] == A.db.texturaBarra then return t[3] end end
	local r = A.db.texturaBarra
	if type(r) == "string" and r:find("\\") then return r end   -- ruta de SharedMedia (la pone un perfil)
	return S.BARRA
end

function S:Actual() return S:Def(A.db.skin) or S.LISTA.cristal end

function S.Color(v, porDefecto)
	if type(v) == "table" then return v end
	if v == "clase" then
		local c = RAID_CLASS_COLORS[A.Clase()]
		if c then return { c.r, c.g, c.b } end
	end
	if v == "negro" then return { 0, 0, 0 } end
	if v == "acento" then return S.Color(A.db.acento, S.COLORES.oro) end
	return S.COLORES[v or ""] or porDefecto or S.COLORES.oro
end

function S:Acento() return S.Color(A.db.acento, S.COLORES.oro) end

function S.Fuente(fs, tam, contorno)
	local c = contorno or A.db.contorno or "OUTLINE"
	fs:SetFont(A.db.fuente or "Fonts\\FRIZQT__.TTF", math.max(6, math.floor(tam * (A.db.multLetra or 1) + 0.01)), c ~= "NONE" and c or "")
end

-- ---------------------------------------------------------------- iconos

-- Piezas que necesita un icono (las crea Iconos:Nuevo): tex, cd, over, glow, neon, marco, sombra, cristal, texto, cuenta, atajo
function S:Icono(f, tam, fila, clave)
	local sk = (clave and S:Def(clave)) or S:Actual()
	local s = A.db.filas[fila] or {}
	f:SetWidth(tam); f:SetHeight(tam)
	local g = sk.grosor or 0
	local conBorde = sk.borde == "pixel" or sk.borde == "doble"
	f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = math.max(1, g) })
	local c = S.Color(sk.colorBorde)
	f:SetBackdropColor(0, 0, 0, sk.fondo or 0)
	f:SetBackdropBorderColor(c[1], c[2], c[3], conBorde and 1 or 0)
	local inset = conBorde and g or 0
	if sk.borde == "doble" then inset = g + 1 end
	f.tex:ClearAllPoints()
	f.tex:SetPoint("TOPLEFT", inset, -inset); f.tex:SetPoint("BOTTOMRIGHT", -inset, inset)
	local z = sk.zoom or 0.08
	f.tex:SetTexCoord(z, 1 - z, z, 1 - z)
	-- línea interior oscura del borde doble
	if sk.borde == "doble" then
		f.interior:ClearAllPoints()
		f.interior:SetPoint("TOPLEFT", g, -g); f.interior:SetPoint("BOTTOMRIGHT", -g, g)
		f.interior:SetBackdropBorderColor(0, 0, 0, 1)
		f.interior:Show()
	else
		f.interior:Hide()
	end
	-- marco clásico
	if sk.borde == "blizz" then
		f.marco:ClearAllPoints()
		f.marco:SetWidth(tam * 1.82); f.marco:SetHeight(tam * 1.82)
		f.marco:SetPoint("CENTER", 0, 0)
		f.marco:Show()
	else
		f.marco:Hide()
	end
	f.cd:ClearAllPoints(); f.cd:SetAllPoints(f.tex)
	-- cristal
	f.cristal:ClearAllPoints()
	f.cristal:SetPoint("TOPLEFT", f.tex, "TOPLEFT"); f.cristal:SetPoint("TOPRIGHT", f.tex, "TOPRIGHT")
	f.cristal:SetHeight(tam / 2)
	if f.cristal.SetGradientAlpha then f.cristal:SetGradientAlpha("VERTICAL", 1, 1, 1, 0, 1, 1, 1, 0.22) end
	if sk.cristal then f.cristal:Show() else f.cristal:Hide() end
	-- sombra
	local sp = tam * (sk.sombraFuerte and 0.32 or 0.18)
	f.sombra:ClearAllPoints()
	f.sombra:SetPoint("TOPLEFT", -sp, sp); f.sombra:SetPoint("BOTTOMRIGHT", sp, -sp)
	f.sombra:SetVertexColor(0, 0, 0, sk.sombraFuerte and 1 or (A.db.alfaSombra or 0.8))
	if sk.sombra then f.sombra:Show() else f.sombra:Hide() end
	-- neón
	local np = tam * 0.28
	f.neon:ClearAllPoints()
	f.neon:SetPoint("TOPLEFT", -np, np); f.neon:SetPoint("BOTTOMRIGHT", np, -np)
	local ac = S:Acento()
	f.neon:SetVertexColor(ac[1], ac[2], ac[3], A.db.alfaNeon or 0.55)
	if sk.neon then f.neon:Show() else f.neon:Hide() end
	-- brillo (habilidad lista / proc)
	local gs = A.db.tamBrillo or 0.38
	f.glow:ClearAllPoints()
	f.glow:SetPoint("TOPLEFT", -tam * gs, tam * gs); f.glow:SetPoint("BOTTOMRIGHT", tam * gs, -tam * gs)
	local gc = A.db.colorBrillo or { 1, 0.85, 0.3 }
	f.glow:SetVertexColor(gc[1], gc[2], gc[3], 1)
	-- textos
	S.Fuente(f.texto, tam * (s.escalaTexto or 0.42))
	S.Fuente(f.cuenta, tam * (s.escalaCuenta or 0.32))
	S.Fuente(f.atajo, tam * (s.escalaAtajo or 0.28))
	local function Pos(fs, punto, x, y)
		punto = punto or "CENTER"
		fs:ClearAllPoints()
		local dx = punto:find("RIGHT") and -2 or (punto:find("LEFT") and 2 or 0)
		local dy = punto:find("TOP") and -2 or (punto:find("BOTTOM") and 2 or 0)
		fs:SetPoint(punto, dx + (x or 0), dy + (y or 0))
	end
	Pos(f.texto, s.posTexto, s.xTexto, s.yTexto)
	Pos(f.cuenta, s.posCuenta)
	Pos(f.atajo, s.posAtajo)
	local c1, c2, c3 = s.colorTexto or { 1, 1, 1 }, s.colorCuenta or { 1, 1, 1 }, s.colorAtajo or { 0.85, 0.85, 0.85 }
	f.texto:SetTextColor(c1[1], c1[2], c1[3])
	f.cuenta:SetTextColor(c2[1], c2[2], c2[3])
	f.atajo:SetTextColor(c3[1], c3[2], c3[3])
	-- OmniCC y similares respetan esta marca: evita el número repetido
	f.cd.noCooldownCount = s.texto and true or nil
	if f.cd.SetReverse then f.cd:SetReverse(s.invertir and true or false) end
	f.cd:SetAlpha(s.barrido == false and 0 or (s.alfaBarrido or 1))
	f.tam = tam
end

-- ---------------------------------------------------------------- barras

-- Aspecto de una StatusBar (necesita b.fondo y b.borde)
function S:Barra(b)
	local sk = S:Actual()
	local tex = S:TexturaBarra()
	local fc = A.db.colores.fondoBarra
	b:SetStatusBarTexture(tex)
	b.fondo:SetTexture(tex); b.fondo:SetVertexColor(fc[1], fc[2], fc[3], A.db.alfaFondoBarra or 0.6)
	if not b.cristal then
		b.cristal = b:CreateTexture(nil, "OVERLAY")
		b.cristal:SetTexture(WHITE)
		b.marcas = {}
		for i = 1, 4 do
			local t = b:CreateTexture(nil, "OVERLAY")
			t:SetTexture(0, 0, 0, 0.6)
			t:SetWidth(1)
			b.marcas[i] = t
		end
		b.sombra = b:CreateTexture(nil, "BACKGROUND")
		b.sombra:SetTexture(S.GLOW)
		b.sombra:SetVertexColor(0, 0, 0, 0.75)
	end
	local h = b:GetHeight()
	b.cristal:ClearAllPoints()
	b.cristal:SetPoint("TOPLEFT", 0, 0); b.cristal:SetPoint("TOPRIGHT", 0, 0)
	b.cristal:SetHeight(math.max(1, h / 2))
	if b.cristal.SetGradientAlpha then b.cristal:SetGradientAlpha("VERTICAL", 1, 1, 1, 0.02, 1, 1, 1, 0.28) end
	if sk.barras == "cristal" then b.cristal:Show() else b.cristal:Hide() end
	for i, t in ipairs(b.marcas) do
		t:ClearAllPoints()
		t:SetPoint("TOP", b, "TOPLEFT", b:GetWidth() * i / 5, 0)
		t:SetPoint("BOTTOM", b, "BOTTOMLEFT", b:GetWidth() * i / 5, 0)
		if sk.barras == "dividido" then t:Show() else t:Hide() end
	end
	if b.borde then
		local conBorde = sk.borde == "pixel" or sk.borde == "doble" or sk.borde == "blizz"
		local c = sk.borde == "blizz" and { 0, 0, 0 } or S.Color(sk.colorBorde)
		b.borde:SetBackdrop({ edgeFile = WHITE, edgeSize = math.max(1, sk.grosor or 1) })
		b.borde:ClearAllPoints()
		local g = math.max(1, sk.grosor or 1)
		b.borde:SetPoint("TOPLEFT", -g, g); b.borde:SetPoint("BOTTOMRIGHT", g, -g)
		b.borde:SetBackdropBorderColor(c[1], c[2], c[3], 1)
		if conBorde then b.borde:Show() else b.borde:Hide() end
	end
	b.sombra:ClearAllPoints()
	b.sombra:SetPoint("TOPLEFT", -6, 6); b.sombra:SetPoint("BOTTOMRIGHT", 6, -6)
	if sk.sombra then b.sombra:Show() else b.sombra:Hide() end
end

-- Registro común de estilo (lo administra JaidenUI+). "" y 1 son los valores de serie.
do
	local E = _G.WargamesEstilo or {}; _G.WargamesEstilo = E; E.addons = E.addons or {}
	E.addons[A.ADDON or "WargamesCooldownManager"] = {
		claves = function() return { font = true, letra = true, barra = true, escala = true } end,
		leer = function()
			local d = A.db; if not d then return end
			local b = d.texturaBarra
			return { font = d.fuente ~= A.DEFAULTS.fuente and d.fuente or "", letra = d.multLetra or 1, barra = b ~= A.DEFAULTS.texturaBarra and b or "", escala = d.escala or 1 }
		end,
		poner = function(t)
			local d = A.db; if not d then return end
			if t.font then d.fuente = t.font ~= "" and t.font or A.DEFAULTS.fuente end
			if t.barra then d.texturaBarra = t.barra ~= "" and t.barra or A.DEFAULTS.texturaBarra end
			if t.letra then d.multLetra = t.letra end
			if t.escala then d.escala = t.escala end
			A:Aplicar()
		end,
	}
end
