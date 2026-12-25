--[[ Wargames Cooldown Manager - Motor/Listas.lua
     Listas de cada fila, por personaje y especialización (doble talento).
     Una entrada es una tabla:
        id / name     hechizo (por ID o por nombre; se compara por NOMBRE, vale para cualquier rango)
        item / slot   objeto (por ID) o ranura de equipo (13 y 14 = abalorios)
        consumable    "flask" | "food" (frasco y comida, en Beneficios)
        unit, harmful, any   en las filas de auras: de quién, si es perjuicio y si vale la de cualquiera
     Opciones nuevas de cada entrada:
        mostrar   hechizos/objetos: "siempre" | "encd" (solo en reutilización) | "listo" (solo cuando está listo)
                  auras: "activo" | "siempre" | "falta" (recordatorio: se ve en rojo si NO la tienes)
        alerta    nil = la general · true / false (destello al quedar lista)
        sonido    true = suena al quedar lista
        brillo    "fila" | "si" | "no"
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local D = A.Datos
local L = {}
A.Listas = L

-- ---------------------------------------------------------------- frascos y comida

L.CONSUMIBLES = {
	flask = { icon = 53755,
		flasks = { 53755, 53760, 54212, 53758, 53752, 62380, 67016, 67017, 67018, 17627, 28518, 28519, 28520, 28521, 28540 },
		battle = { 53748, 53749, 53746, 60340, 60341, 60344, 60345, 60346, 33721, 28497, 54452 },
		guardian = { 53751, 53763, 53764, 60343, 60347, 53747, 39627, 39628, 28509, 28514 } },
	food = { icon = 57399,
		food = { 57399, 57079, 57111, 57325, 57327, 57329, 57332, 57334, 57356, 57358, 57360, 57363, 57365,
			57367, 57371, 57373, 59230, 65247, 66623, 43722 },
		eating = { 433, 45548, 57073 } },
}
L.NOMBRE_CONSUMIBLE = { flask = "Frasco o elixires", food = "Bien alimentado" }
L.NOMBRE_RANURA = {
	[13] = "Abalorio 1", [14] = "Abalorio 2", [10] = "Manos", [6] = "Cintura", [15] = "Espalda",
	[8] = "Pies", [11] = "Anillo 1", [12] = "Anillo 2", [16] = "Mano principal",
}

local nombresConsum
local function NombresConsum()
	if nombresConsum then return nombresConsum end
	nombresConsum = {}
	for tipo, def in pairs(L.CONSUMIBLES) do
		local sets = {}
		for k, lista in pairs(def) do
			if type(lista) == "table" then
				sets[k] = {}
				for _, id in ipairs(lista) do local n = GetSpellInfo(id); if n then sets[k][n] = true end end
			end
		end
		nombresConsum[tipo] = sets
	end
	return nombresConsum
end

-- nombre, icono, duración, expira (o nil si falta); el quinto valor es true mientras se come
function L.BuscarConsumible(tipo)
	local sets = NombresConsum()[tipo]
	if not sets then return nil end
	local battle, guardian, eating
	for i = 1, 40 do
		local name, _, icon, _, _, duration, expires = UnitAura("player", i, "HELPFUL")
		if not name then break end
		if tipo == "flask" then
			if sets.flasks[name] then return name, icon, duration, expires end
			if sets.battle[name] then battle = { name, icon, duration, expires } end
			if sets.guardian[name] then guardian = { name, icon, duration, expires } end
		else
			if sets.food[name] then return name, icon, duration, expires end
			if sets.eating[name] then eating = { name, icon, duration, expires } end
		end
	end
	if battle and guardian then
		local e = (battle[4] or 0) < (guardian[4] or 0) and battle or guardian
		return e[1], e[2], e[3], e[4]
	end
	if eating then return eating[1], eating[2], eating[3], eating[4], true end
	return nil
end

-- ---------------------------------------------------------------- nombre, icono y si se conoce

function L.Nombre(e)
	if e.consumable then return L.NOMBRE_CONSUMIBLE[e.consumable] end
	if e.slot then return L.NOMBRE_RANURA[e.slot] or ("Ranura " .. e.slot) end
	if e.item then return (GetItemInfo(e.item)) or ("Objeto " .. e.item) end
	if e.id then
		local n = GetSpellInfo(e.id)
		if n then return n end
	end
	return e.name
end

-- Icono elegido por el jugador: ID de hechizo, ID de objeto (con «i»), nombre de icono o ruta
function L.IconoPropio(v)
	if type(v) == "number" then return (select(3, GetSpellInfo(v))) end
	if type(v) ~= "string" or v == "" then return nil end
	local item = tonumber(v:match("^[iI](%d+)$"))
	if item then return GetItemIcon(item) end
	local n = tonumber(v)
	if n then return (select(3, GetSpellInfo(n))) end
	if v:find("\\") then return v end
	return "Interface\\Icons\\" .. v
end

function L.Icono(e)
	if e.icono then
		local t = L.IconoPropio(e.icono)
		if t then return t end
	end
	if e.consumable then
		local def = L.CONSUMIBLES[e.consumable]
		return (def and select(3, GetSpellInfo(def.icon))) or "Interface\\Icons\\INV_Alchemy_EndlessFlask_06"
	end
	if e.slot then return GetInventoryItemTexture("player", e.slot) or "Interface\\Icons\\INV_Jewelry_Talisman_07" end
	if e.item then return (GetItemIcon and GetItemIcon(e.item)) or "Interface\\Icons\\INV_Misc_QuestionMark" end
	local _, _, icon = GetSpellInfo(e.id or e.name or "")
	if not icon and e.name then icon = GetSpellTexture(e.name) end
	return icon or "Interface\\Icons\\INV_Misc_QuestionMark"
end

-- Un hechizo está aprendido si el libro lo encuentra por nombre
function L.Conocido(e, fila)
	if A.AURA[fila] or e.slot or e.item or e.consumable then return true end
	local n = L.Nombre(e)
	return n and GetSpellInfo(n) ~= nil
end

-- Texto escrito (nombre, ID o enlace) -> entrada
function L.LeerHechizo(texto)
	texto = A.Trim(texto)
	if texto == "" then return nil end
	local id = tonumber(texto:match("|Hspell:(%d+)")) or tonumber(texto:match("^#?(%d+)$"))
	if id then
		if GetSpellInfo(id) then return { id = id } end
		return nil
	end
	texto = texto:match("|h%[(.-)%]|h") or texto
	local nombre = GetSpellInfo(texto)
	return { name = nombre or texto }
end

function L.LeerObjeto(texto)
	texto = A.Trim(texto)
	if texto == "" then return nil end
	local id = tonumber(texto:match("item:(%d+)")) or tonumber(texto:match("^#?(%d+)$"))
	if not id then
		local _, link = GetItemInfo(texto)
		id = link and tonumber(link:match("item:(%d+)"))
	end
	if id and id > 0 then return { item = id } end
	return nil
end

-- ---------------------------------------------------------------- listas por defecto

local function EsPerjuicio(e) return e.unit == "target" and e.harmful end

function L.ProcsPorDefecto(saltar)
	local out, visto = {}, {}
	for _, src in ipairs({ D.ClassProcs[A.Clase()] or {}, D.CommonProcs or {} }) do
		for _, id in ipairs(src) do
			local n = GetSpellInfo(id)
			if n and not visto[n] and not (saltar and saltar[n]) then
				visto[n] = true
				out[#out + 1] = { id = id }
			end
		end
	end
	return out
end

function L.ObjetosPorDefecto()
	local out = {}
	for _, s in ipairs(D.ItemSlotDefaults or { 13, 14 }) do out[#out + 1] = { slot = s } end
	return out
end

local DE_DATOS = { essential = "esenciales", utility = "utilidad", buffs = "beneficios" }

function L.PorDefecto()
	local def = D.ClassCDM[A.Clase()] or {}
	local out = { esenciales = {}, utilidad = {}, beneficios = {}, perjuicios = {}, objetos = L.ObjetosPorDefecto(), procs = L.ProcsPorDefecto() }
	local esProc = {}
	for _, e in ipairs(out.procs) do esProc[GetSpellInfo(e.id) or ""] = true end
	for clave, fila in pairs(DE_DATOS) do
		for _, v in ipairs(def[clave] or {}) do
			local e = type(v) == "table" and A.Copiar(v) or { id = v }
			local destino = (fila == "beneficios" and EsPerjuicio(e)) and "perjuicios" or fila
			if not (destino == "beneficios" and esProc[GetSpellInfo(e.id or 0) or ""]) then
				out[destino][#out[destino] + 1] = e
			end
		end
	end
	out.beneficios[#out.beneficios + 1] = { consumable = "flask" }
	out.beneficios[#out.beneficios + 1] = { consumable = "food" }
	return out
end

-- Listas del personaje y especialización actuales (se crean con las de la clase)
function L:Todas(spec)
	local pjs = A.db.personajes
	local clave = A.ClavePJ()
	pjs[clave] = pjs[clave] or { clase = A.Clase() }
	spec = spec or A.Spec()
	local listas = pjs[clave][spec]
	if not listas then
		listas = L.PorDefecto()
		pjs[clave][spec] = listas
	end
	for _, f in ipairs(A.FILAS) do listas[f] = listas[f] or {} end
	return listas
end

function L:De(fila) return L:Todas()[fila] end

function L:Buscar(fila, nombre)
	for i, e in ipairs(L:De(fila)) do if L.Nombre(e) == nombre then return i end end
end

function L:Anadir(fila, e)
	if not e then return false end
	local lista = L:De(fila)
	local nombre = L.Nombre(e)
	if not nombre then return false end
	for _, x in ipairs(lista) do
		if L.Nombre(x) == nombre and (x.unit or "player") == (e.unit or "player") then return false end
	end
	if fila == "perjuicios" then e.unit = e.unit or "target"; if e.harmful == nil then e.harmful = true end end
	lista[#lista + 1] = e
	A:Aplicar()
	return true
end

function L:Quitar(fila, i) table.remove(L:De(fila), i); A:Aplicar() end

function L:Mover(fila, i, delta)
	local lista = L:De(fila)
	local j = i + delta
	if j < 1 or j > #lista then return end
	lista[i], lista[j] = lista[j], lista[i]
	A:Aplicar()
	return j
end

-- Pasa una entrada a otra fila
function L:CambiarFila(fila, i, destino)
	local e = table.remove(L:De(fila), i)
	if not e then return end
	if destino == "perjuicios" then e.unit = "target"; e.harmful = true
	elseif destino == "beneficios" or destino == "procs" then if e.unit == "target" and e.harmful then e.unit, e.harmful = nil, nil end end
	table.insert(L:De(destino), e)
	A:Aplicar()
end

function L:Restablecer(fila)
	if fila then L:Todas()[fila] = L.PorDefecto()[fila]
	else A.db.personajes[A.ClavePJ()][A.Spec()] = L.PorDefecto() end
	A:Aplicar()
end

function L:CopiarOtraSpec()
	local spec = A.Spec()
	local otra = L:Todas(spec == 1 and 2 or 1)
	A.db.personajes[A.ClavePJ()][spec] = A.Copiar(otra)
	A:Aplicar()
end

-- ---------------------------------------------------------------- sugerencias

function L:LibroDeHechizos()
	local out, visto = {}, {}
	local i = 1
	while i <= 1000 do
		local n = GetSpellName(i, "spell")
		if not n then break end
		if not visto[n] and not IsPassiveSpell(i, "spell") then
			visto[n] = true
			out[#out + 1] = { nombre = n, icono = GetSpellTexture(i, "spell"), e = { name = n } }
		end
		i = i + 1
	end
	table.sort(out, function(a, b) return a.nombre < b.nombre end)
	return out
end

-- Sugeridos para una fila (lo que trae la clase y aún no está en la lista)
function L:Sugeridos(fila)
	local def = D.ClassCDM[A.Clase()] or {}
	local out, visto = {}, {}
	for _, e in ipairs(L:De(fila)) do visto[L.Nombre(e) or ""] = true end
	local function Mete(e)
		local n = L.Nombre(e)
		if n and not visto[n] then visto[n] = true; out[#out + 1] = { nombre = n, icono = L.Icono(e), e = e } end
	end
	if fila == "procs" then
		for _, e in ipairs(L.ProcsPorDefecto()) do Mete(e) end
	elseif fila == "objetos" then
		for _, s in ipairs(D.ItemSlots or {}) do Mete({ slot = s.slot }) end
		for _, id in ipairs(D.ItemSuggestions or {}) do if GetItemInfo(id) then Mete({ item = id }) end end
	elseif fila == "beneficios" or fila == "perjuicios" then
		if fila == "beneficios" then Mete({ consumable = "flask" }); Mete({ consumable = "food" }) end
		for _, v in ipairs(def.buffs or {}) do
			local e = type(v) == "table" and v or { id = v }
			if (fila == "perjuicios") == (EsPerjuicio(e) and true or false) then Mete(A.Copiar(e)) end
		end
	else
		local src = fila == "esenciales" and def.essential or def.utility
		for _, v in ipairs(src or {}) do
			local e = { id = v }
			if L.Conocido(e, fila) then Mete(e) end
		end
	end
	return out
end
