--[[ Perfiles.lua - pieza común de los addons de la Comunidad Wargames (WoW 3.3.5a)
     Perfiles con nombre para un addon que guarda sus ajustes en una sola tabla. Cada personaje usa el suyo.

     El addon sigue leyendo A.db.loquesea como siempre: el perfil en uso vive en la raíz de la base de datos y aquí
     se guarda una copia por perfil (db.perfiles) y qué perfil usa cada personaje (db.perfilDe).
     Exportar e importar es texto: solo viajan los ajustes, nunca lo que el addon marque en «fuera» (récords, apodos,
     personajes...). Al importar no se ejecuta nada y solo entran claves conocidas, con el mismo tipo que las de serie.

     Uso (en ADDON_LOADED, con la base de datos ya rellena):
       ns.Perfiles:Init({ addon = "MiAddon", db = A.db, serie = A.DEFAULTS, fuera = { records = true },
                          extra = function(clave, valor) return valorLimpio end,   -- listas y casos propios (opcional)
                          aplicar = function() ... end })
       P:Actual()  P:Lista()  P:Usar(n)  P:Crear(n)  P:Borrar(n)  P:DeSerie()  P:Exportar()  P:Importar(texto, n)
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local P = { GENERAL = "General" }
ns.Perfiles = P

local function Copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = Copiar(v) end
	return c
end
local function Clave() return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?") end
local function Nombre(n) return ((tostring(n or "")):gsub("[|%c]", ""):gsub("^%s+", ""):gsub("%s+$", "")):sub(1, 40) end

local function Extraer()
	local t = {}
	for k in pairs(P.o.serie) do if not P.o.fuera[k] then t[k] = Copiar(P.o.db[k]) end end
	return t
end
local function Poner(t)
	for k, v in pairs(P.o.serie) do
		if not P.o.fuera[k] then
			if t[k] ~= nil then P.o.db[k] = Copiar(t[k]) else P.o.db[k] = Copiar(v) end
		end
	end
end

function P:Init(o)
	o.fuera = o.fuera or {}
	self.o = o
	local db = o.db
	db.perfiles, db.perfilDe = db.perfiles or {}, db.perfilDe or {}
	db.perfilActivo = db.perfilActivo or self.GENERAL
	local mio = db.perfilDe[Clave()] or self.GENERAL
	if mio ~= db.perfilActivo then
		if db.perfiles[mio] then Poner(db.perfiles[mio]) else db.perfilDe[Clave()] = nil; mio = db.perfilActivo == self.GENERAL and mio or self.GENERAL; if db.perfiles[mio] then Poner(db.perfiles[mio]) end end
		db.perfilActivo = mio
	end
	self:Guardar()
end
--- Copia lo que hay en uso a su perfil. Se llama sola al salir o recargar.
function P:Guardar() if self.o then self.o.db.perfiles[self.o.db.perfilActivo] = Extraer() end end
function P:Actual() return self.o.db.perfilActivo end
function P:Hay(n) return self.o.db.perfiles[n] ~= nil end
function P:Lista()
	local l = {}
	for n in pairs(self.o.db.perfiles) do l[#l + 1] = n end
	table.sort(l, function(a, b) if (a == P.GENERAL) ~= (b == P.GENERAL) then return a == P.GENERAL end return a:lower() < b:lower() end)
	return l
end
function P:Cuantos(n)
	local c = 0
	for _, v in pairs(self.o.db.perfilDe) do if v == n then c = c + 1 end end
	return c
end
function P:Usar(n)
	local db = self.o.db
	if not db.perfiles[n] then return nil, "ese perfil no existe" end
	self:Guardar()
	db.perfilDe[Clave()] = n ~= self.GENERAL and n or nil
	db.perfilActivo = n
	Poner(db.perfiles[n])
	self.o.aplicar()
	return true
end
--- Perfil nuevo a partir de lo que tienes ahora, y pasa a usarlo.
function P:Crear(n)
	n = Nombre(n)
	if n == "" then return nil, "ponle un nombre" end
	if self.o.db.perfiles[n] then return nil, "ya hay un perfil con ese nombre" end
	self.o.db.perfiles[n] = Extraer()
	return self:Usar(n)
end
function P:Borrar(n)
	local db = self.o.db
	if n == self.GENERAL then return nil, "el perfil General no se borra" end
	if n == db.perfilActivo then return nil, "es el que estás usando: cambia a otro antes" end
	db.perfiles[n] = nil
	for k, v in pairs(db.perfilDe) do if v == n then db.perfilDe[k] = nil end end
	return true
end
--- El perfil en uso vuelve a los valores de serie.
function P:DeSerie() Poner({}); self:Guardar(); self.o.aplicar() end

-- ---------------------------------------------------------------- texto
local function Num(n) return (("%.4f"):format(n):gsub("0+$", ""):gsub("%.$", "")) end
local function Escribir(v, s)
	local t = type(v)
	if t == "number" then s[#s + 1] = "n" .. Num(v) .. ";"
	elseif t == "boolean" then s[#s + 1] = v and "t" or "f"
	elseif t == "string" then s[#s + 1] = "s" .. v:gsub("[^%w%._%-]", function(c) return ("%%%02X"):format(c:byte()) end) .. ";"
	elseif t == "table" then
		s[#s + 1] = "("
		for k, x in pairs(v) do
			local tk, tx = type(k), type(x)
			if (tk == "string" or tk == "number") and (tx == "table" or tx == "string" or tx == "number" or tx == "boolean") then Escribir(k, s); Escribir(x, s) end
		end
		s[#s + 1] = ")"
	end
end
local function Leer(s, i, hondo)
	local c = s:sub(i, i)
	if c == "t" then return true, i + 1 elseif c == "f" then return false, i + 1
	elseif c == "n" then local a, b = s:match("^(%-?%d+%.?%d*);()", i + 1); if not a then error("n") end return tonumber(a), b
	elseif c == "s" then
		local a, b = s:match("^([%w%._%-%%]*);()", i + 1); if not a then error("s") end
		return (a:gsub("%%(%x%x)", function(h) return string.char(tonumber(h, 16)) end)), b
	elseif c == "(" and hondo < 12 then
		local t = {}
		i = i + 1
		while s:sub(i, i) ~= ")" do
			if i > #s then error("fin") end
			local k, v
			k, i = Leer(s, i, hondo + 1); v, i = Leer(s, i, hondo + 1)
			if type(k) ~= "string" and type(k) ~= "number" then error("k") end
			t[k] = v
		end
		return t, i + 1
	end
	error("?")
end
local function Suma(s) local a, b = 1, 0; for i = 1, #s do a = (a + s:byte(i)) % 65521; b = (b + a) % 65521 end return ("%04x%04x"):format(b, a) end

local ANCLA = { TOPLEFT = 1, TOP = 1, TOPRIGHT = 1, LEFT = 1, CENTER = 1, RIGHT = 1, BOTTOMLEFT = 1, BOTTOM = 1, BOTTOMRIGHT = 1 }
local function Valor(v, d)
	if type(v) ~= type(d) then return nil end
	if type(v) == "number" then return (v == v and v >= -5000 and v <= 5000) and v or nil end
	if type(v) == "string" then
		if ANCLA[d] and not ANCLA[v] then return nil end
		return (v:gsub("[|%c]", "")):sub(1, 200)
	end
	return v
end
--- Copia de «t» solo con lo que hay en «serie» y del mismo tipo. Lo que falte o no valga, de serie.
function P.Limpiar(t, serie)
	local r = Copiar(serie)
	if type(t) ~= "table" then return r end
	if serie[1] ~= nil then
		local l = {}
		for i = 1, #serie do local v = Valor(t[i], serie[i]); if v == nil then return r end l[i] = v end
		return l
	end
	for k, d in pairs(serie) do
		if type(d) == "table" then if next(d) ~= nil then r[k] = P.Limpiar(t[k], d) end
		else local v = Valor(t[k], d); if v ~= nil then r[k] = v end end
	end
	return r
end

function P:Exportar()
	self:Guardar()
	local s = {}
	Escribir({ n = self:Actual(), p = self.o.db.perfiles[self:Actual()] }, s)
	s = table.concat(s)
	return "WGP1:" .. self.o.addon .. ":" .. s .. ":" .. Suma(s)
end
--- Texto -> perfil nuevo (no toca el que usas). Devuelve su nombre, o nil y el motivo.
function P:Importar(texto, n)
	texto = tostring(texto or ""):gsub("%s", "")
	local addon, s, suma = texto:match("^WGP1:([%w_]+):(.+):(%x+)$")
	if not addon then return nil, texto:find("^WGP1:") and "el texto está cortado" or "ese texto no es un perfil" end
	if addon ~= self.o.addon then return nil, "ese perfil es de otro addon (" .. addon .. ")" end
	if Suma(s) ~= suma then return nil, "el texto está dañado o cortado" end
	local ok, t = pcall(Leer, s, 1, 0)
	if not ok or type(t) ~= "table" or type(t.p) ~= "table" then return nil, "el texto está dañado" end
	local serie = {}
	for k, v in pairs(self.o.serie) do if not self.o.fuera[k] then serie[k] = v end end
	local p = P.Limpiar(t.p, serie)
	if self.o.extra then for k in pairs(serie) do
		if t.p[k] ~= nil then local x = self.o.extra(k, t.p[k], P.Limpiar); if x ~= nil then p[k] = x end end
	end end
	n = Nombre(n); if n == "" then n = Nombre(t.n) end
	if n == "" or n == self.GENERAL then n = "Importado" end
	local base, i = n, 1
	while self.o.db.perfiles[n] do i = i + 1; n = base .. " " .. i end
	self.o.db.perfiles[n] = p
	return n
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:SetScript("OnEvent", function() P:Guardar() end)
