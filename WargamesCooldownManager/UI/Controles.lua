--[[ Wargames Cooldown Manager - UI/Controles.lua
     Formularios: casillas, deslizadores, opciones en botones, muestras de color y botones, colocados uno
     debajo de otro. Cada control lee su valor con get() y lo guarda con set(v); al cambiar se aplica al bloque.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T = A.Tema
local Co = {}
A.Controles = Co

local nDesl = 0

local function Plano(b, sel)
	if sel then
		b:SetBackdropColor(0.83, 0.63, 0.09, 0.85); b:SetBackdropBorderColor(1, 0.82, 0, 1)
		b.texto:SetTextColor(0.1, 0.07, 0.02)
	else
		b:SetBackdropColor(T.c.panel2[1], T.c.panel2[2], T.c.panel2[3], 0.95); b:SetBackdropBorderColor(T:C("bordeSuave"))
		b.texto:SetTextColor(T:C("texto"))
	end
end

-- Botón plano pequeño (para opciones)
function Co.Chip(padre, texto, w, h)
	local b = CreateFrame("Button", nil, padre)
	b:SetWidth(w or 60); b:SetHeight(h or 20)
	b:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 })
	b.texto = T:Texto(b, 11)
	b.texto:SetPoint("CENTER"); b.texto:SetJustifyH("CENTER")
	b.texto:SetText(texto)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.12)
	b.Marcar = Plano
	Plano(b, false)
	return b
end

local F = {}
F.__index = F

-- padre, x, y (desde arriba a la izquierda), ancho
function Co.Form(padre, x, y, w)
	local f = setmetatable({ padre = padre, x = x, y = y, y0 = y, w = w, ctl = {} }, F)
	f.alCambiar = function() A:Aplicar() end
	return f
end

function F:Refrescar()
	for _, c in ipairs(self.ctl) do if c.Leer then c:Leer() end end
end

function F:Cambio()
	if self.alCambiar then self.alCambiar() end
	self:Refrescar()
end

function F:Espacio(n) self.y = self.y + (n or 8) end

function F:Titulo(texto, sub)
	local t = T:Texto(self.padre, 15, "oro", "Fonts\\MORPHEUS.TTF")
	t:SetPoint("TOPLEFT", self.x, -self.y); t:SetText(texto)
	self.y = self.y + 20
	if sub then
		local s = T:Texto(self.padre, 10, "tenue")
		s:SetPoint("TOPLEFT", self.x, -self.y); s:SetWidth(self.w); s:SetText(sub)
		self.y = self.y + math.max(14, math.ceil(s:GetStringHeight()) + 2)
	end
	self.y = self.y + 4
	return t
end

function F:Nota(texto, color)
	local s = T:Texto(self.padre, 10, color or "tenue")
	s:SetPoint("TOPLEFT", self.x, -self.y); s:SetWidth(self.w); s:SetText(texto)
	self.y = self.y + math.max(14, math.ceil(s:GetStringHeight()) + 4)
	return s
end

function F:Casilla(texto, get, set, ayuda, visible)
	local c = T:Casilla(self.padre, 22)
	c:SetPoint("TOPLEFT", self.x - 3, -self.y + 2)
	c.txt = T:Texto(c, 11); c.txt:SetPoint("LEFT", c, "RIGHT", 2, 1); c.txt:SetText(texto)
	c:SetHitRectInsets(0, -math.min(self.w - 20, c.txt:GetStringWidth() + 6), 0, 0)
	local f = self
	c:SetScript("OnClick", function(s) set(s:GetChecked() and true or false); f:Cambio() end)
	if ayuda then T:Ayuda(c, texto, ayuda) end
	function c:Leer()
		if visible then if visible() then self:Show() else self:Hide() end end
		self:SetChecked(get() and true or false)
	end
	self.ctl[#self.ctl + 1] = c
	self.y = self.y + 22
	return c
end

-- formato(v) -> texto del valor
function F:Deslizador(texto, min, max, paso, get, set, formato)
	nDesl = nDesl + 1
	local nombre = "WargamesCDMDesl" .. nDesl
	local s = CreateFrame("Slider", nombre, self.padre, "OptionsSliderTemplate")
	s:SetWidth(self.w - 10); s:SetHeight(16)
	s:SetPoint("TOPLEFT", self.x + 4, -self.y - 14)
	s:SetMinMaxValues(min, max); s:SetValueStep(paso)
	_G[nombre .. "Low"]:SetText(""); _G[nombre .. "High"]:SetText("")
	local et = _G[nombre .. "Text"]
	et:ClearAllPoints(); et:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 2)
	et:SetFont("Fonts\\FRIZQT__.TTF", 11); et:SetTextColor(T:C("texto"))
	local val = T:Texto(s, 11, "oro"); val:SetPoint("BOTTOMRIGHT", s, "TOPRIGHT", 0, 2); val:SetJustifyH("RIGHT")
	local f = self
	local leyendo
	local function Fmt(v) return formato and formato(v) or (paso < 1 and ("%.2f"):format(v) or tostring(math.floor(v + 0.5))) end
	s:SetScript("OnValueChanged", function(_, v)
		v = math.floor(v / paso + 0.5) * paso
		val:SetText(Fmt(v))
		if leyendo then return end
		set(v)
		if f.alCambiar then f.alCambiar() end
	end)
	et:SetText(texto)
	function s:Leer()
		leyendo = true
		local v = get() or min
		self:SetValue(v)
		val:SetText(Fmt(v))
		leyendo = false
	end
	self.ctl[#self.ctl + 1] = s
	self.y = self.y + 38
	return s
end

-- items = { { valor, texto }, ... }
function F:Opciones(texto, items, get, set, anchoBoton)
	if texto then
		local t = T:Texto(self.padre, 11); t:SetPoint("TOPLEFT", self.x, -self.y); t:SetText(texto)
		self.y = self.y + 15
	end
	local bw = anchoBoton or 70
	local porFila = math.max(1, math.floor((self.w + 3) / (bw + 3)))
	local botones = {}
	local f = self
	for i, it in ipairs(items) do
		local b = Co.Chip(self.padre, it[2], bw, 20)
		local col, fila = (i - 1) % porFila, math.floor((i - 1) / porFila)
		b:SetPoint("TOPLEFT", self.x + col * (bw + 3), -self.y - fila * 23)
		b:SetScript("OnClick", function() set(it[1]); f:Cambio() end)
		if it[3] then T:Ayuda(b, it[2], it[3]) end
		botones[i] = b
	end
	local ctl = {}
	function ctl:Leer()
		local v = get()
		for i, it in ipairs(items) do botones[i]:Marcar(it[1] == v) end
	end
	self.ctl[#self.ctl + 1] = ctl
	self.y = self.y + math.ceil(#items / porFila) * 23 + 4
	return botones
end

-- Elegir de una lista larga (fuentes, texturas) con dos flechas. lista() -> { { valor, nombre }, ... }
function F:Rueda(texto, lista, get, set)
	local t = T:Texto(self.padre, 11); t:SetPoint("TOPLEFT", self.x, -self.y); t:SetText(texto)
	self.y = self.y + 15
	local f, ctl = self, {}
	local n = T:Texto(self.padre, 11, "oro"); n:SetPoint("TOPLEFT", self.x + 28, -self.y - 4); n:SetWidth(self.w - 58); n:SetHeight(13); n:SetJustifyH("CENTER")
	local function Donde(l) local v = get(); for i, o in ipairs(l) do if o[1] == v then return i end end end
	local function Mueve(d) local l = lista(); local i = (((Donde(l) or 1) - 1 + d) % #l) + 1; set(l[i][1]); f:Cambio() end
	local a = Co.Chip(self.padre, "<", 24, 20); a:SetPoint("TOPLEFT", self.x, -self.y); a:SetScript("OnClick", function() Mueve(-1) end)
	local b = Co.Chip(self.padre, ">", 24, 20); b:SetPoint("TOPLEFT", self.x + self.w - 28, -self.y); b:SetScript("OnClick", function() Mueve(1) end)
	function ctl:Leer() local l = lista(); local i = Donde(l); n:SetText(i and l[i][2] or tostring(get() or ""):match("([^\\/]+)$") or "") end
	self.ctl[#self.ctl + 1] = ctl
	self.y = self.y + 27
end

-- Muestras de color: claves de A.Skins.COLORES (y "clase")
function F:Colores(texto, claves, get, set)
	if texto then
		local t = T:Texto(self.padre, 11); t:SetPoint("TOPLEFT", self.x, -self.y); t:SetText(texto)
		self.y = self.y + 15
	end
	local cuadros = {}
	local f = self
	for i, k in ipairs(claves) do
		local b = CreateFrame("Button", nil, self.padre)
		b:SetWidth(22); b:SetHeight(22)
		b:SetPoint("TOPLEFT", self.x + (i - 1) * 26, -self.y)
		b:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 2 })
		local c = A.Skins.Color(k)
		b:SetBackdropColor(c[1], c[2], c[3], 1)
		b:SetScript("OnClick", function() set(k); f:Cambio() end)
		T:Ayuda(b, A.Skins.NOMBRE_COLOR[k] or k)
		cuadros[i] = b
	end
	local ctl = {}
	function ctl:Leer()
		local v = get()
		for i, k in ipairs(claves) do
			if k == v then cuadros[i]:SetBackdropBorderColor(1, 1, 1, 1) else cuadros[i]:SetBackdropBorderColor(0, 0, 0, 1) end
		end
	end
	self.ctl[#self.ctl + 1] = ctl
	self.y = self.y + 28
	return cuadros
end

function F:Boton(texto, fn, estilo, ancho, ayuda)
	local b = T:Boton(self.padre, texto, ancho or math.min(self.w, 180), 22, estilo)
	b:SetPoint("TOPLEFT", self.x, -self.y)
	b:SetScript("OnClick", fn)
	if ayuda then T:Ayuda(b, texto, ayuda) end
	self.y = self.y + 26
	return b
end

-- Varios botones en una fila: { { texto, fn, estilo, ayuda }, ... }
function F:Botones(lista)
	local hueco = 4
	local w = math.floor((self.w - hueco * (#lista - 1)) / #lista)
	local out = {}
	for i, d in ipairs(lista) do
		local b = T:Boton(self.padre, d[1], w, 22, d[3])
		b:SetPoint("TOPLEFT", self.x + (i - 1) * (w + hueco), -self.y)
		b:SetScript("OnClick", d[2])
		if d[4] then T:Ayuda(b, d[1], d[4]) end
		out[i] = b
	end
	self.y = self.y + 26
	return out
end

-- Color libre con la rueda de colores del juego. get() -> { r, g, b }; set({ r, g, b })
function Co.ElegirColor(actual, alCambiar)
	local r, g, b = actual[1], actual[2], actual[3]
	local cp = ColorPickerFrame
	cp:Hide()
	cp.hasOpacity = false
	cp.previousValues = { r, g, b }
	cp.func = function() local nr, ng, nb = cp:GetColorRGB(); alCambiar({ nr, ng, nb }) end
	cp.cancelFunc = function(prev) prev = prev or cp.previousValues; alCambiar({ prev[1] or r, prev[2] or g, prev[3] or b }) end
	cp:SetColorRGB(r, g, b)
	cp:SetFrameStrata("FULLSCREEN_DIALOG")
	ShowUIPanel(cp)
end

function F:Color(texto, get, set, ayuda)
	local b = CreateFrame("Button", nil, self.padre)
	b:SetWidth(18); b:SetHeight(18)
	b:SetPoint("TOPLEFT", self.x, -self.y)
	b:SetBackdrop({ bgFile = T.WHITE, edgeFile = T.WHITE, edgeSize = 1 })
	b:SetBackdropBorderColor(0, 0, 0, 1)
	b.txt = T:Texto(b, 11); b.txt:SetPoint("LEFT", b, "RIGHT", 6, 0); b.txt:SetText(texto)
	b:SetHitRectInsets(0, -math.min(self.w - 24, b.txt:GetStringWidth() + 6), 0, 0)
	local f = self
	b:SetScript("OnClick", function()
		Co.ElegirColor(get() or { 1, 1, 1 }, function(c) set(c); b:SetBackdropColor(c[1], c[2], c[3], 1); if f.alCambiar then f.alCambiar() end end)
	end)
	T:Ayuda(b, texto, ayuda or "Pulsa para elegir el color.")
	function b:Leer() local c = get() or { 1, 1, 1 }; self:SetBackdropColor(c[1], c[2], c[3], 1) end
	self.ctl[#self.ctl + 1] = b
	self.y = self.y + 22
	return b
end

-- Caja de texto con etiqueta. get() -> texto; set(texto) al pulsar Intro o salir de la caja
function F:CajaTexto(texto, get, set, ancho, pista)
	local t = T:Texto(self.padre, 11); t:SetPoint("TOPLEFT", self.x, -self.y); t:SetText(texto)
	self.y = self.y + 15
	local e = A.CajaPista(self.padre, ancho or self.w, pista)
	e:SetPoint("TOPLEFT", self.x, -self.y)
	local f = self
	local function Guardar(s) set(s:GetText() or ""); s:ClearFocus(); if f.alCambiar then f.alCambiar() end end
	e:SetScript("OnEnterPressed", Guardar)
	e:HookScript("OnEditFocusLost", function(s) if s.cambiado then s.cambiado = nil; set(s:GetText() or ""); if f.alCambiar then f.alCambiar() end end end)
	e:HookScript("OnTextChanged", function(s, user) if user then s.cambiado = true end end)
	function e:Leer() if not self:HasFocus() then self:SetText(get() or "") end end
	self.ctl[#self.ctl + 1] = e
	self.y = self.y + 26
	return e
end

-- Control a medida: leer() se llama al refrescar
function F:Propio(leer)
	self.ctl[#self.ctl + 1] = { Leer = leer }
end
