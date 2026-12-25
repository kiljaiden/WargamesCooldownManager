--[[ Wargames Cooldown Manager - Core.lua (WoW 3.3.5a)
     Base de datos, ajustes por defecto, eventos, temporizadores y órdenes.
     Nació del gestor de reutilizaciones de Centinela; este addon funciona solo, sin Centinela.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local ADDON, ns = ...
local A = {}
ns.A = A
_G.WargamesCDM = A

A.ADDON = ADDON
A.VERSION = GetAddOnMetadata(ADDON, "Version") or "1.0.0"
A.COLOR = "|cffd4a017"
A.NOMBRE = "Wargames Cooldown Manager"
A.DEDICATORIA = "Creado por Don Arequipa - Líder de la Comunidad Wargames"
A.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- Filas del bloque, de arriba abajo por defecto
A.FILAS = { "esenciales", "utilidad", "objetos", "beneficios", "procs", "perjuicios" }
A.AURA = { beneficios = true, procs = true, perjuicios = true }
A.OBJ = { objetos = true }
A.NOMBRE_FILA = {
	esenciales = "Esenciales", utilidad = "Utilidad", objetos = "Objetos y abalorios",
	beneficios = "Beneficios", procs = "Procs", perjuicios = "Perjuicios en el objetivo",
}
A.ICONO_FILA = {
	esenciales = "Interface\\Icons\\Ability_Warrior_BattleShout", utilidad = "Interface\\Icons\\Spell_Nature_Polymorph",
	objetos = "Interface\\Icons\\INV_Jewelry_Talisman_07", beneficios = "Interface\\Icons\\Spell_Holy_WordFortitude",
	procs = "Interface\\Icons\\Spell_Holy_SurgeOfLight", perjuicios = "Interface\\Icons\\Spell_Shadow_CurseOfTounges",
}

local function Fila(tam, porFila, extra)
	local t = { activa = true, tam = tam, sep = 3, porFila = porFila, texto = true, escalaTexto = 0.42,
		desaturar = true, brillo = false, crecerArriba = false, inactivos = false,
		alfaInactivo = 0.35, barrido = true, invertir = false, atajo = true, pos = { "CENTER", "CENTER", 0, -200 },
		-- textos del icono (todo editable en «Aspecto de la fila»)
		posTexto = "CENTER", xTexto = 0, yTexto = 0, colorTexto = { 1, 1, 1 },
		posCuenta = "BOTTOMRIGHT", escalaCuenta = 0.32, colorCuenta = { 1, 1, 1 },
		posAtajo = "TOPRIGHT", escalaAtajo = 0.28, colorAtajo = { 0.85, 0.85, 0.85 },
		alfaFila = 1, alfaBarrido = 1 }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end

A.DEFAULTS = {
	activo = true, escala = 1, alfaFuera = 1, conObjetivo = true, gcd = false,
	colorAlcance = true, colorMana = true, colorUsable = true,
	unido = true, distribucion = "piramide", ancho = 280, sepFilas = 3, sepIconos = 3, extraFila = 0,
	pos = { "CENTER", "CENTER", 0, -140 },
	-- aspecto
	skin = "cristal", acento = "oro", fuente = "Fonts\\FRIZQT__.TTF", contorno = "OUTLINE", multLetra = 1,
	estiloBrillo = "pulso", colorBrillo = { 1, 0.85, 0.3 }, tamBrillo = 0.38, velocidadPulso = 4,
	skinsPropios = {},     -- skins creados por el jugador (clave "propio:n")
	-- números y avisos
	decimales = 3, avisoFrasco = 300, avisoComida = 120, intervalo = 0.1,
	-- todos los colores que usa el bloque
	colores = {
		alcance = { 1, 0.25, 0.25 }, mana = { 0.35, 0.45, 1 }, inutil = { 0.45, 0.45, 0.45 }, falta = { 1, 0.25, 0.25 },
		pocoTiempo = { 1, 0.85, 0.3 }, comiendo = { 0.6, 0.85, 1 },
		vida = { 0.2, 0.85, 0.3 }, poderMana = { 0.2, 0.45, 1 }, poderIra = { 0.9, 0.15, 0.15 }, poderFoco = { 1, 0.5, 0.25 },
		poderEnergia = { 1, 0.9, 0.2 }, poderRunico = { 0, 0.82, 1 },
		comboInicio = { 1, 0.85, 0.1 }, comboFin = { 1, 0.25, 0.1 },
		runaSangre = { 1, 0.2, 0.2 }, runaProfana = { 0.2, 0.9, 0.3 }, runaEscarcha = { 0.2, 0.7, 1 }, runaMuerte = { 0.75, 0.35, 0.95 },
		totemFuego = { 1, 0.45, 0.1 }, totemTierra = { 0.6, 0.4, 0.2 }, totemAgua = { 0.2, 0.6, 1 }, totemAire = { 0.75, 0.85, 1 },
		lanzamiento = { 0.65, 0.45, 1 }, canal = { 0.3, 0.8, 0.4 }, fondoBarra = { 0, 0, 0 },
	},
	texturaBarra = "wargames", alfaFondoBarra = 0.6, alfaNeon = 0.55, alfaSombra = 0.8,
	-- alertas al quedar lista una habilidad (cada entrada puede tener las suyas)
	alertas = { destello = true, sonido = false, sonidoArchivo = "Sound\\Interface\\AuctionWindowOpen.wav", soloCombate = true },
	-- barras de vida, poder y recurso de clase
	barras = { activo = true, vida = true, poder = true, clase = true, manaFormas = true, altoVida = 10, altoPoder = 12, altoClase = 7,
		textoVida = "porcentaje", textoPoder = "valor", colorClaseVida = true, textoClase = true, tamTexto = 10,
		pos = { "CENTER", "CENTER", 0, -175 }, ancho = 250 },
	lanzamiento = { activo = true, alto = 18, icono = true, tiempo = true, ocultarBlizz = false, reservar = false, invertir = false,
		color = "morado", pos = { "CENTER", "CENTER", 0, -210 }, ancho = 250 },
	filas = {
		esenciales = Fila(42, 8, { pos = { "CENTER", "CENTER", 0, -215 } }),
		utilidad   = Fila(32, 10, { pos = { "CENTER", "CENTER", 0, -262 } }),
		objetos    = Fila(34, 10, { brillo = true, pos = { "CENTER", "CENTER", -220, -215 } }),
		beneficios = Fila(34, 10, { desaturar = false, crecerArriba = true, pos = { "CENTER", "CENTER", 0, -125 } }),
		procs      = Fila(38, 10, { desaturar = false, brillo = true, crecerArriba = true, pos = { "CENTER", "CENTER", 0, -75 } }),
		perjuicios = Fila(30, 10, { desaturar = false, pos = { "CENTER", "CENTER", 0, -310 } }),
	},
	distPropias = {},      -- distribuciones creadas por el jugador
	plantillas = {},       -- configuraciones guardadas (propias o importadas)
	recibidos = {},        -- paquetes que llegaron de otros jugadores
	publicados = {},       -- [nombre] = texto del paquete publicado en el chat
	aceptar = "todos",     -- todos | conocidos | nadie
	minimapa = { angulo = 210, oculto = false },
	ventana = { escala = 1 },
	personajes = {},       -- ["Nombre - Reino"] = { clase, [1] = listas, [2] = listas }
	vistoBienvenida = false,
}

-- ---------------------------------------------------------------- utilidades

function A:Print(msg)
	DEFAULT_CHAT_FRAME:AddMessage(A.COLOR .. "Wargames CDM|r: " .. tostring(msg))
end

function A.Trim(s) return ((s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end

function A.Copiar(t)
	if type(t) ~= "table" then return t end
	local c = {}
	for k, v in pairs(t) do c[k] = A.Copiar(v) end
	return c
end

-- Rellena en "t" lo que falte de "def" (sin pisar lo que ya hay)
function A.Rellenar(t, def)
	for k, v in pairs(def) do
		if t[k] == nil then
			t[k] = A.Copiar(v)
		elseif type(v) == "table" and type(t[k]) == "table" and next(v) and not v[1] then
			A.Rellenar(t[k], v)
		end
	end
	return t
end

local pend = {}
local timers = CreateFrame("Frame")
timers:SetScript("OnUpdate", function()
	if #pend == 0 then return end
	local now = GetTime()
	for i = #pend, 1, -1 do
		local t = pend[i]
		if now >= t.at then table.remove(pend, i); t.fn() end
	end
end)
function A:Despues(seg, fn) pend[#pend + 1] = { at = GetTime() + seg, fn = fn } end

function A.ClavePJ() return (UnitName("player") or "?") .. " - " .. (GetRealmName() or "?") end
function A.Spec() return (GetActiveTalentGroup and GetActiveTalentGroup()) or 1 end
function A.Clase() local _, c = UnitClass("player"); return c or "WARRIOR" end

function A.ColorClase(clase)
	local c = clase and RAID_CLASS_COLORS and RAID_CLASS_COLORS[clase]
	return c and ("|cff%02x%02x%02x"):format(c.r * 255, c.g * 255, c.b * 255) or "|cffffffff"
end

A.NOMBRE_CLASE = {
	WARRIOR = "Guerrero", PALADIN = "Paladín", HUNTER = "Cazador", ROGUE = "Pícaro", PRIEST = "Sacerdote",
	DEATHKNIGHT = "Caballero de la Muerte", SHAMAN = "Chamán", MAGE = "Mago", WARLOCK = "Brujo", DRUID = "Druida",
}

-- Punto guardado { punto, puntoRelativo, x, y } relativo a UIParent
function A.Colocar(f, p)
	f:ClearAllPoints()
	f:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end
function A.GuardarPunto(f, p)
	local a, _, b, x, y = f:GetPoint()
	p[1], p[2], p[3], p[4] = a, b, math.floor(x + 0.5), math.floor(y + 0.5)
end

-- ---------------------------------------------------------------- eventos

local manejadores = {}
local ev = CreateFrame("Frame")
ev:SetScript("OnEvent", function(_, evento, ...)
	for _, fn in ipairs(manejadores[evento]) do fn(evento, ...) end
end)
function A:On(evento, fn)
	if not manejadores[evento] then manejadores[evento] = {}; ev:RegisterEvent(evento) end
	table.insert(manejadores[evento], fn)
end

A:On("ADDON_LOADED", function(_, nombre)
	if nombre ~= ADDON then return end
	WargamesCDMDB = WargamesCDMDB or {}
	A.db = A.Rellenar(WargamesCDMDB, A.DEFAULTS)
	-- perfiles: aspecto, filas, posiciones y barras. Las habilidades van por personaje y no cambian con el perfil
	ns.Perfiles:Init({ addon = ADDON, db = A.db, serie = A.DEFAULTS,
		fuera = { skinsPropios = true, distPropias = true, plantillas = true, recibidos = true, publicados = true, aceptar = true,
			minimapa = true, ventana = true, personajes = true, vistoBienvenida = true },
		extra = function(k, v, Limpiar)
			if k == "acento" and type(v) == "table" then return Limpiar(v, { 1, 0.82, 0 }) end
			if (k == "skin" or k == "distribucion") and type(v) == "string" and v:find(":") then return A.DEFAULTS[k] end   -- los propios no viajan
		end,
		aplicar = function() A.Rellenar(A.db, A.DEFAULTS); A:Aplicar(); if A.RefrescarVentana then A:RefrescarVentana() end end })
	A.Perfiles = ns.Perfiles
end)

A:On("PLAYER_LOGIN", function()
	local pj = A.db.personajes[A.ClavePJ()]
	if pj then pj.clase = A.Clase() end
	A.listo = true
	if A.Iconos then A.Iconos:Iniciar() end
	if A.Red then A.Red:Iniciar() end
	if A.Minimapa then A.Minimapa:Crear() end
	A:Print("/wcdm abre el gestor. " .. A.DEDICATORIA .. ".")
end)

-- Avisa a todas las piezas de que algo cambió (listas, aspecto, distribución)
function A:Aplicar()
	if A.Iconos and A.listo then A.Iconos:Aplicar() end
end

-- ---------------------------------------------------------------- órdenes

SLASH_WARGAMESCDM1 = "/wcdm"
SLASH_WARGAMESCDM2 = "/cdm"
SLASH_WARGAMESCDM3 = "/gestorcd"
SlashCmdList["WARGAMESCDM"] = function(msg)
	local original = A.Trim(msg)
	msg = original:lower()
	if msg == "mover" then A.Iconos:Desbloquear(not A.desbloqueado)
	elseif msg == "on" or msg == "off" then
		A.db.activo = msg == "on"; A:Aplicar(); A:Print(A.db.activo and "activado." or "desactivado.")
	elseif msg == "importar" then A:AbrirImportar()
	elseif msg == "exportar" then A:AbrirExportar()
	elseif msg == "quien" or msg == "quién" then A.Red:Buscar(true)
	elseif msg:match("^perfil") then
		local n = A.Trim(original:sub(7))
		if n == "" then A:Print("perfil «" .. A.Perfiles:Actual() .. "». Tienes: " .. table.concat(A.Perfiles:Lista(), ", ") .. ".")
		else local ok, e = A.Perfiles:Usar(n); A:Print(ok and ("perfil «" .. n .. "» puesto.") or (e .. ".")) end
	elseif msg == "reset" then A.Iconos:Reubicar(); A:Print("posiciones por defecto.")
	elseif msg == "ayuda" then
		A:Print("/wcdm abre el gestor · /wcdm mover · /wcdm on|off · /wcdm importar · /wcdm exportar · /wcdm quien · /wcdm perfil [nombre] · /wcdm reset")
	else A:Abrir() end
end
