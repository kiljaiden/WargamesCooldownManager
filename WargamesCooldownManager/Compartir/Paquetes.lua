--[[ Wargames Cooldown Manager - Compartir/Paquetes.lua
     Un paquete es lo que se exporta, se envía o se guarda como plantilla. Lleva las partes que elijas:
        listas        las habilidades de cada fila (de tu especialización actual)
        aspecto       skin, color de acento, letra, brillo y opciones visuales de cada fila
        distribucion  distribución (y su definición si es propia), ancho, separaciones, tamaños
        barras        barras de recursos y de lanzamiento (sin sus posiciones)
     Al importar, todo se limpia: solo entran claves y valores que el addon conoce.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local P = {}
A.Paquetes = P

P.PARTES = { "listas", "aspecto", "distribucion", "barras" }
P.NOMBRE_PARTE = { listas = "Habilidades de cada fila", aspecto = "Skin y aspecto", distribucion = "Distribución y tamaños", barras = "Barras de recursos y lanzamiento" }

local ASPECTO = { "skin", "acento", "fuente", "contorno", "estiloBrillo", "colorBrillo", "tamBrillo", "velocidadPulso", "colores",
	"decimales", "avisoFrasco", "avisoComida", "texturaBarra", "alfaFondoBarra", "alfaNeon", "alfaSombra" }
local ASPECTO_FILA = { "texto", "escalaTexto", "desaturar", "brillo", "alfaInactivo", "barrido", "invertir", "atajo", "inactivos",
	"posTexto", "xTexto", "yTexto", "colorTexto", "posCuenta", "escalaCuenta", "colorCuenta", "posAtajo", "escalaAtajo", "colorAtajo",
	"alfaFila", "alfaBarrido" }
local PUNTOS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local DIST = { "ancho", "sepFilas", "sepIconos", "extraFila", "unido", "escala" }
local DIST_FILA = { "activa", "tam", "sep", "porFila", "crecerArriba" }

-- ---------------------------------------------------------------- limpieza

local VALORES = {
	unit = { player = true, target = true, focus = true, pet = true },
	consumable = { flask = true, food = true },
	mostrar = { siempre = true, encd = true, listo = true, activo = true, falta = true },
	brillo = { fila = true, si = true, no = true },
}
local function LimpiarEntrada(e)
	if type(e) ~= "table" then return nil end
	local c = {}
	if type(e.id) == "number" and e.id > 0 then c.id = math.floor(e.id) end
	if type(e.name) == "string" and e.name ~= "" then c.name = e.name:sub(1, 80) end
	if type(e.item) == "number" and e.item > 0 then c.item = math.floor(e.item) end
	if type(e.slot) == "number" and e.slot >= 1 and e.slot <= 19 then c.slot = math.floor(e.slot) end
	for k, set in pairs(VALORES) do if type(e[k]) == "string" and set[e[k]] then c[k] = e[k] end end
	for _, k in ipairs({ "harmful", "any", "alerta", "sonido" }) do if type(e[k]) == "boolean" then c[k] = e[k] end end
	if type(e.icono) == "string" and e.icono ~= "" then c.icono = e.icono:sub(1, 120) elseif type(e.icono) == "number" then c.icono = e.icono end
	if not (c.id or c.name or c.item or c.slot or c.consumable) then return nil end
	return c
end

-- Copia de "src" a "dst" solo las claves de "def" con el mismo tipo
local function CopiarConocido(dst, src, def, saltar)
	if type(src) ~= "table" then return end
	for k, v in pairs(def) do
		if not (saltar and saltar[k]) and src[k] ~= nil and type(src[k]) == type(v) then
			if type(v) == "table" then
				if v[1] ~= nil then
					-- listas de números (colores): mismo largo y números
					local ok = #src[k] == #v
					for i = 1, #v do if type(src[k][i]) ~= type(v[i]) then ok = false end end
					if ok then dst[k] = A.Copiar(src[k]) end
				elseif next(v) then
					dst[k] = dst[k] or {}
					CopiarConocido(dst[k], src[k], v, saltar)
				end
			else
				dst[k] = src[k]
			end
		end
	end
end

-- ---------------------------------------------------------------- crear

function P:Crear(partes, nombre)
	local d = A.db
	local p = { wcdm = 1, nombre = A.Trim(nombre or "") ~= "" and nombre or (UnitName("player") .. " - " .. (A.NOMBRE_CLASE[A.Clase()] or "")),
		autor = UnitName("player"), clase = A.Clase(), fecha = time(), version = A.VERSION }
	if partes.listas then
		p.listas = {}
		for _, g in ipairs(A.FILAS) do
			p.listas[g] = {}
			for _, e in ipairs(A.Listas:De(g)) do p.listas[g][#p.listas[g] + 1] = LimpiarEntrada(e) end
		end
	end
	if partes.aspecto then
		p.aspecto = { filas = {} }
		for _, k in ipairs(ASPECTO) do p.aspecto[k] = A.Copiar(d[k]) end
		if A.Skins.EsPropio(d.skin) then p.aspecto.skinDef = A.Copiar(A.Skins:Def(d.skin)) end
		for _, g in ipairs(A.FILAS) do
			p.aspecto.filas[g] = {}
			for _, k in ipairs(ASPECTO_FILA) do p.aspecto.filas[g][k] = d.filas[g][k] end
		end
	end
	if partes.distribucion then
		p.distribucion = { clave = d.distribucion, filas = {} }
		if A.Dist.EsPropia(d.distribucion) then p.distribucion.def = A.Copiar(A.Dist:Def(d.distribucion)) end
		for _, k in ipairs(DIST) do p.distribucion[k] = d[k] end
		for _, g in ipairs(A.FILAS) do
			p.distribucion.filas[g] = {}
			for _, k in ipairs(DIST_FILA) do p.distribucion.filas[g][k] = d.filas[g][k] end
		end
	end
	if partes.barras then
		p.barras = { barras = A.Copiar(d.barras), lanzamiento = A.Copiar(d.lanzamiento) }
		p.barras.barras.pos, p.barras.lanzamiento.pos = nil, nil
	end
	return p
end

-- ---------------------------------------------------------------- leer y describir

function P:Valido(p)
	if type(p) ~= "table" or p.wcdm ~= 1 then return false end
	return p.listas ~= nil or p.aspecto ~= nil or p.distribucion ~= nil or p.barras ~= nil
end

function P:Tiene(p) local t = {}; for _, k in ipairs(P.PARTES) do t[k] = p[k] ~= nil end; return t end

-- Líneas para la vista previa
function P:Describir(p)
	local out = {}
	if type(p.listas) == "table" then
		local partes = {}
		for _, g in ipairs(A.FILAS) do
			local n = type(p.listas[g]) == "table" and #p.listas[g] or 0
			if n > 0 then partes[#partes + 1] = n .. " " .. A.NOMBRE_FILA[g]:lower() end
		end
		out[#out + 1] = "|cffd4a017Habilidades:|r " .. (#partes > 0 and table.concat(partes, ", ") or "listas vacías")
	end
	if type(p.aspecto) == "table" then
		local sk = type(p.aspecto.skinDef) == "table" and p.aspecto.skinDef or A.Skins.LISTA[p.aspecto.skin or ""]
		out[#out + 1] = "|cffd4a017Aspecto:|r skin " .. (sk and sk.nombre or "?") .. " · color " .. (A.Skins.NOMBRE_COLOR[p.aspecto.acento or ""] or "propio")
	end
	if type(p.distribucion) == "table" then
		local dd = p.distribucion
		local nombre = (type(dd.def) == "table" and dd.def.nombre) or (A.Dist.SERIE[dd.clave or ""] and A.Dist.SERIE[dd.clave].nombre) or "?"
		out[#out + 1] = "|cffd4a017Distribución:|r " .. tostring(nombre) .. (dd.unido == false and " (filas sueltas)" or "") ..
			(dd.ancho and (" · " .. dd.ancho .. " px de ancho") or "")
	end
	if type(p.barras) == "table" then out[#out + 1] = "|cffd4a017Barras:|r vida, poder, recurso de clase y lanzamiento" end
	return out
end

-- ---------------------------------------------------------------- aplicar

-- partes = { listas = true, ... } (solo las marcadas y que el paquete trae)
function P:Aplicar(p, partes)
	if not P:Valido(p) then return false end
	local d = A.db
	local hecho = {}
	if partes.listas and type(p.listas) == "table" then
		local listas = A.Listas:Todas()
		for _, g in ipairs(A.FILAS) do
			if type(p.listas[g]) == "table" then
				local nueva = {}
				for _, e in ipairs(p.listas[g]) do
					local c = LimpiarEntrada(e)
					if c then nueva[#nueva + 1] = c end
				end
				listas[g] = nueva
			end
		end
		hecho[#hecho + 1] = "habilidades"
	end
	if partes.aspecto and type(p.aspecto) == "table" then
		local a = p.aspecto
		if type(a.skinDef) == "table" then
			-- skin propio: se limpia campo a campo y se guarda (o reemplaza el del mismo nombre)
			local sk = A.Skins:Copia("cristal")
			for k, v in pairs(A.Skins.CAMPOS) do if type(a.skinDef[k]) == type(v) then sk[k] = a.skinDef[k] end end
			local BORDES, BARRAS = { pixel = true, doble = true, blizz = true, ninguno = true }, { cristal = true, plano = true, dividido = true }
			if not BORDES[sk.borde] then sk.borde = "pixel" end
			if not BARRAS[sk.barras] then sk.barras = "plano" end
			local cb = a.skinDef.colorBorde
			if type(cb) == "table" and type(cb[1]) == "number" and type(cb[2]) == "number" and type(cb[3]) == "number" then sk.colorBorde = { cb[1], cb[2], cb[3] }
			elseif cb == "negro" or cb == "acento" or cb == "clase" then sk.colorBorde = cb else sk.colorBorde = "negro" end
			sk.grosor = math.max(0, math.min(6, math.floor(sk.grosor)))
			sk.nombre = sk.nombre:sub(1, 30)
			local idx
			for i, x in ipairs(d.skinsPropios) do if x.nombre == sk.nombre then idx = i end end
			d.skin = A.Skins:GuardarPropio(idx, sk)
		elseif A.Skins.LISTA[a.skin or ""] then d.skin = a.skin end
		if type(a.acento) == "string" and (A.Skins.COLORES[a.acento] or a.acento == "clase") then d.acento = a.acento end
		for _, f in ipairs(A.Skins.FUENTES) do if f[1] == a.fuente then d.fuente = a.fuente end end
		if a.contorno == "OUTLINE" or a.contorno == "THICKOUTLINE" or a.contorno == "NONE" then d.contorno = a.contorno end
		if a.estiloBrillo == "pulso" or a.estiloBrillo == "fijo" then d.estiloBrillo = a.estiloBrillo end
		CopiarConocido(d, a, { colorBrillo = A.DEFAULTS.colorBrillo, tamBrillo = 0, velocidadPulso = 0, colores = A.DEFAULTS.colores,
			decimales = 0, avisoFrasco = 0, avisoComida = 0, texturaBarra = "", alfaFondoBarra = 0, alfaNeon = 0, alfaSombra = 0 })
		if type(a.filas) == "table" then
			for _, g in ipairs(A.FILAS) do
				local sel = {}
				for _, k in ipairs(ASPECTO_FILA) do sel[k] = A.DEFAULTS.filas[g][k] end
				CopiarConocido(d.filas[g], a.filas[g], sel)
				for _, k in ipairs({ "posTexto", "posCuenta", "posAtajo" }) do
					if not PUNTOS[d.filas[g][k] or ""] then d.filas[g][k] = A.DEFAULTS.filas[g][k] end
				end
			end
		end
		hecho[#hecho + 1] = "aspecto"
	end
	if partes.distribucion and type(p.distribucion) == "table" then
		local dd = p.distribucion
		if type(dd.def) == "table" and type(dd.def.across) == "table" then
			local def = A.Dist:CopiaEditable("piramide")
			def.nombre = (type(dd.def.nombre) == "string" and dd.def.nombre:sub(1, 30)) or "Importada"
			for _, g in ipairs(A.FILAS) do
				local n = tonumber(dd.def.across[g])
				if n then def.across[g] = math.max(1, math.min(16, math.floor(n))) end
			end
			if type(dd.def.order) == "table" then
				local ok, visto, orden = true, {}, {}
				for _, g in ipairs(dd.def.order) do
					if (g == "barras" or A.NOMBRE_FILA[g]) and not visto[g] then visto[g] = true; orden[#orden + 1] = g else ok = false end
				end
				if ok and #orden > 0 then def.order = orden end
			end
			def.sides, def.justify = dd.def.sides == true, dd.def.justify == true
			-- si ya hay una propia con ese nombre, se reemplaza
			local idx
			for i, x in ipairs(A.Dist:Propias()) do if x.nombre == def.nombre then idx = i end end
			d.distribucion = A.Dist:Guardar(idx, def)
		elseif A.Dist.SERIE[dd.clave or ""] then
			d.distribucion = dd.clave
		end
		local sel = {}
		for _, k in ipairs(DIST) do sel[k] = A.DEFAULTS[k] end
		CopiarConocido(d, dd, sel)
		if type(dd.filas) == "table" then
			for _, g in ipairs(A.FILAS) do
				local s = {}
				for _, k in ipairs(DIST_FILA) do s[k] = A.DEFAULTS.filas[g][k] end
				CopiarConocido(d.filas[g], dd.filas[g], s)
			end
		end
		hecho[#hecho + 1] = "distribución"
	end
	if partes.barras and type(p.barras) == "table" then
		CopiarConocido(d.barras, p.barras.barras, A.DEFAULTS.barras, { pos = true })
		CopiarConocido(d.lanzamiento, p.barras.lanzamiento, A.DEFAULTS.lanzamiento, { pos = true })
		hecho[#hecho + 1] = "barras"
	end
	A.Dist:Limpiar()
	A.Iconos:Aplicar()
	if A.RefrescarVentana then A:RefrescarVentana() end
	return true, hecho
end

-- ---------------------------------------------------------------- plantillas

function P:GuardarPlantilla(p)
	local l = A.db.plantillas
	for i, x in ipairs(l) do
		if x.nombre == p.nombre then l[i] = p; return i end
	end
	l[#l + 1] = p
	return #l
end

function P:BorrarPlantilla(i) table.remove(A.db.plantillas, i) end
