--[[ Wargames Cooldown Manager - Motor/Distribuciones.lua
     Cómo se reparte el bloque: cuántos iconos caben por fila en cada grupo y el orden de las filas de arriba
     abajo ("barras" = vida, poder, recurso de clase y lanzamiento). Las 28 de Centinela más las propias.
       sides   = la fila de Utilidad va en dos columnas a los lados de las barras
       justify = los iconos se reparten a lo ancho del bloque
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local Di = {}
A.Dist = Di

Di.ORDEN_BASE = { "esenciales", "barras", "utilidad", "objetos", "beneficios", "procs", "perjuicios" }

local function P(nombre, e, u, o, b, pr, pe, extra)
	local t = { nombre = nombre, across = { esenciales = e, utilidad = u, objetos = o, beneficios = b, procs = pr, perjuicios = pe } }
	for k, v in pairs(extra or {}) do t[k] = v end
	return t
end
local function O(...) return { ... } end

Di.SERIE = {
	piramide   = P("Pirámide", 6, 5, 4, 4, 4, 3),
	ancha      = P("Ancha", 8, 8, 8, 8, 8, 8),
	centro     = P("Columna central", 6, 6, 6, 6, 6, 6),
	repartida  = P("Repartida", 6, 6, 6, 6, 6, 6, { justify = true }),
	laterales  = P("Laterales", 6, 2, 4, 4, 4, 3, { sides = true }),
	doble      = P("Doble fila", 4, 6, 6, 6, 6, 6),
	embudo     = P("Embudo", 3, 4, 5, 5, 5, 6),
	compacta   = P("Compacta", 8, 8, 8, 8, 8, 8),
	panorama   = P("Panorámica", 10, 10, 10, 10, 10, 10),
	torre      = P("Torre", 4, 4, 4, 4, 4, 4),
	estrecha   = P("Estrecha", 5, 5, 5, 5, 5, 5),
	diamante   = P("Diamante", 4, 6, 8, 6, 4, 3),
	reloj      = P("Reloj de arena", 8, 5, 3, 3, 5, 8),
	ola        = P("Ola", 6, 4, 6, 4, 6, 4),
	escalera   = P("Escalera", 8, 7, 6, 5, 4, 3),
	barrasArriba = P("Barras arriba", 6, 6, 6, 6, 6, 6, { order = O("barras", "esenciales", "utilidad", "objetos", "beneficios", "procs", "perjuicios") }),
	barrasAbajo  = P("Barras abajo", 6, 6, 6, 6, 6, 6, { order = O("perjuicios", "procs", "beneficios", "objetos", "utilidad", "esenciales", "barras") }),
	aurasArriba  = P("Auras arriba", 6, 6, 5, 6, 6, 5, { order = O("beneficios", "procs", "perjuicios", "esenciales", "barras", "utilidad", "objetos") }),
	barrasMedio  = P("Barras en medio", 6, 6, 6, 6, 6, 6, { order = O("esenciales", "utilidad", "barras", "objetos", "beneficios", "procs", "perjuicios") }),
	tanque     = P("Tanque", 6, 6, 5, 6, 5, 8, { order = O("perjuicios", "esenciales", "barras", "utilidad", "beneficios", "objetos", "procs") }),
	sanador    = P("Sanador", 5, 6, 5, 6, 5, 5, { order = O("barras", "utilidad", "esenciales", "beneficios", "procs", "objetos", "perjuicios") }),
	lanzador   = P("Lanzador", 7, 6, 5, 6, 6, 5, { order = O("esenciales", "barras", "procs", "beneficios", "utilidad", "objetos", "perjuicios") }),
	cuerpo     = P("Cuerpo a cuerpo", 7, 6, 5, 6, 6, 5, { order = O("procs", "beneficios", "esenciales", "barras", "utilidad", "perjuicios", "objetos") }),
	jcj        = P("JcJ", 6, 7, 5, 6, 5, 7, { order = O("perjuicios", "esenciales", "utilidad", "barras", "beneficios", "procs", "objetos") }),
	foco       = P("Foco", 5, 8, 8, 8, 8, 5, { order = O("esenciales", "perjuicios", "barras", "utilidad", "objetos", "beneficios", "procs") }),
	ladosAncha = P("Laterales ancha", 8, 2, 6, 6, 6, 6, { sides = true }),
	ladosAuras = P("Laterales con auras", 6, 2, 6, 6, 6, 4, { sides = true, order = O("beneficios", "procs", "esenciales", "barras", "objetos", "perjuicios") }),
	extendida  = P("Extendida", 8, 8, 8, 8, 8, 8, { justify = true }),
}
Di.ORDEN_SERIE = { "piramide", "ancha", "centro", "repartida", "laterales", "doble", "embudo",
	"compacta", "panorama", "torre", "estrecha", "diamante", "reloj", "ola", "escalera",
	"barrasArriba", "barrasAbajo", "aurasArriba", "barrasMedio", "tanque", "sanador", "lanzador", "cuerpo", "jcj", "foco",
	"ladosAncha", "ladosAuras", "extendida" }

local cache = {}

function Di.EsPropia(clave) return type(clave) == "string" and clave:sub(1, 7) == "propia:" end

function Di:Propias() return A.db.distPropias end

function Di:Def(clave)
	if Di.EsPropia(clave) then return Di:Propias()[tonumber(clave:sub(8)) or 0] end
	return Di.SERIE[clave or ""]
end

function Di:Nombre(clave)
	local d = Di:Def(clave)
	return d and d.nombre or "?"
end

function Di:Todas()
	local out = {}
	for _, k in ipairs(Di.ORDEN_SERIE) do out[#out + 1] = k end
	for i in ipairs(Di:Propias()) do out[#out + 1] = "propia:" .. i end
	return out
end

-- Copia editable (toda distribución lleva todas las filas en su orden)
function Di:CopiaEditable(clave)
	local p = Di:Def(clave) or Di.SERIE.piramide
	local c = { nombre = p.nombre, across = {}, order = {}, sides = p.sides and true or false, justify = p.justify and true or false }
	for _, g in ipairs(A.FILAS) do c.across[g] = p.across[g] or 6 end
	local visto = {}
	for _, g in ipairs(p.order or Di.ORDEN_BASE) do c.order[#c.order + 1] = g; visto[g] = true end
	for _, g in ipairs(Di.ORDEN_BASE) do if not visto[g] then c.order[#c.order + 1] = g end end
	return c
end

function Di:Guardar(indice, datos)
	local l = Di:Propias()
	indice = indice or (#l + 1)
	l[indice] = datos
	wipe(cache)
	return "propia:" .. indice
end

function Di:Borrar(indice)
	local l = Di:Propias()
	if not l[indice] then return end
	table.remove(l, indice)
	wipe(cache)
	local cur = A.db.distribucion
	if Di.EsPropia(cur) then
		local n = tonumber(cur:sub(8)) or 0
		if n == indice then A.db.distribucion = "piramide" elseif n > indice then A.db.distribucion = "propia:" .. (n - 1) end
	end
end

function Di:Limpiar() wipe(cache) end

-- Distribución en uso, con los iconos extra por fila
function Di:Actual()
	local base = Di:Def(A.db.distribucion) or Di.SERIE.piramide
	local extra = A.db.extraFila or 0
	if extra <= 0 then return base end
	local clave = tostring(A.db.distribucion) .. ":" .. extra
	local p = cache[clave]
	if not p then
		p = { across = {}, sides = base.sides, justify = base.justify, order = base.order }
		for g, n in pairs(base.across) do p.across[g] = n + ((base.sides and g == "utilidad") and 0 or extra) end
		cache[clave] = p
	end
	return p
end

-- Tamaño de icono: en el bloque unido todas las filas comparten tamaño (el de la fila más ancha)
function Di:Tam(g, p)
	local d = A.db
	if not d.unido then return d.filas[g].tam end
	p = p or Di:Actual()
	local maxA = 1
	for k, a in pairs(p.across) do if not (p.sides and k == "utilidad") then maxA = math.max(maxA, a) end end
	local tam = math.floor((d.ancho - (maxA - 1) * d.sepIconos) / maxA)
	if p.sides and g == "utilidad" then tam = math.floor(tam * 0.85) end
	return math.max(12, tam)
end
