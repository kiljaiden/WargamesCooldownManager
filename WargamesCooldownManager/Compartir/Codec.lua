--[[ Wargames Cooldown Manager - Compartir/Codec.lua
     Texto para importar y exportar, al estilo de WeakAuras: la tabla se serializa, se comprime (LZW de 12 bits),
     se pasa a 64 caracteres seguros y lleva una suma de control para detectar textos cortados o tocados.
         !WCDM:1!<suma de control (4)><datos>
     Sin librerías: es Lua puro y sirve igual para el chat de addons y para copiar y pegar.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local K = {}
A.Codec = K

K.PREFIJO = "!WCDM:1!"
local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()"
local DE64 = {}
for i = 1, 64 do DE64[B64:sub(i, i)] = i - 1 end
local MAXDIC = 4096

-- ---------------------------------------------------------------- serializar

local function Valido(v)
	local t = type(v)
	if t == "number" then return v == v and v ~= math.huge and v ~= -math.huge end
	return t == "string" or t == "boolean" or t == "table"
end

local function Ser(v, out, prof)
	local t = type(v)
	if t == "string" then out[#out + 1] = "s" .. #v .. ":" .. v
	elseif t == "number" then out[#out + 1] = "n" .. ("%.14g"):format(v) .. ";"
	elseif t == "boolean" then out[#out + 1] = v and "T" or "F"
	elseif t == "table" then
		if prof > 30 then error("tabla demasiado profunda") end
		out[#out + 1] = "{"
		for k, x in pairs(v) do
			if Valido(k) and type(k) ~= "table" and Valido(x) then Ser(k, out, prof + 1); Ser(x, out, prof + 1) end
		end
		out[#out + 1] = "}"
	end
end

function K.Serializar(v)
	local out = {}
	Ser(v, out, 0)
	return table.concat(out)
end

-- Devuelve valor, siguiente posición (o nil si el texto no es válido)
local function Des(s, i, prof)
	local c = s:sub(i, i)
	if c == "s" then
		local p = s:find(":", i + 1, true)
		local n = p and tonumber(s:sub(i + 1, p - 1))
		if not n or n < 0 or p + n > #s then return nil end
		return s:sub(p + 1, p + n), p + n + 1
	elseif c == "n" then
		local p = s:find(";", i + 1, true)
		local n = p and tonumber(s:sub(i + 1, p - 1))
		if not n then return nil end
		return n, p + 1
	elseif c == "T" then return true, i + 1
	elseif c == "F" then return false, i + 1
	elseif c == "{" then
		if prof > 30 then return nil end
		local t = {}
		i = i + 1
		while true do
			if i > #s then return nil end
			if s:sub(i, i) == "}" then return t, i + 1 end
			local k, v
			k, i = Des(s, i, prof + 1)
			if k == nil or type(k) == "table" then return nil end
			v, i = Des(s, i, prof + 1)
			if v == nil then return nil end
			t[k] = v
		end
	end
	return nil
end

function K.Deserializar(s)
	local ok, v, fin = pcall(Des, s, 1, 0)
	if not ok or v == nil or fin ~= #s + 1 then return nil end
	return v
end

-- ---------------------------------------------------------------- comprimir (LZW)

function K.Comprimir(s)
	local dic, n = {}, 256
	for i = 0, 255 do dic[string.char(i)] = i end
	local w, out = "", {}
	for i = 1, #s do
		local c = s:sub(i, i)
		local wc = w .. c
		if dic[wc] then
			w = wc
		else
			out[#out + 1] = dic[w]
			if n < MAXDIC then dic[wc] = n; n = n + 1 end
			w = c
		end
	end
	if w ~= "" then out[#out + 1] = dic[w] end
	return out
end

function K.Descomprimir(codigos)
	if #codigos == 0 then return "" end
	local dic, n = {}, 256
	for i = 0, 255 do dic[i] = string.char(i) end
	local prev = dic[codigos[1]]
	if not prev then return nil end
	local out = { prev }
	for i = 2, #codigos do
		local k = codigos[i]
		local e = dic[k]
		if not e then
			if k == n then e = prev .. prev:sub(1, 1) else return nil end
		end
		out[#out + 1] = e
		if n < MAXDIC then dic[n] = prev .. e:sub(1, 1); n = n + 1 end
		prev = e
	end
	return table.concat(out)
end

-- ---------------------------------------------------------------- 64 caracteres y suma de control

local function A64(codigos)
	local out = {}
	for i, c in ipairs(codigos) do
		local hi, lo = math.floor(c / 64), c % 64
		out[i] = B64:sub(hi + 1, hi + 1) .. B64:sub(lo + 1, lo + 1)
	end
	return table.concat(out)
end

local function De64(s)
	if #s % 2 ~= 0 then return nil end
	local out = {}
	for i = 1, #s, 2 do
		local hi, lo = DE64[s:sub(i, i)], DE64[s:sub(i + 1, i + 1)]
		if not hi or not lo then return nil end
		out[#out + 1] = hi * 64 + lo
	end
	return out
end

local function Suma(s)
	local a, b = 1, 0
	for i = 1, #s do
		a = (a + s:byte(i)) % 65521
		b = (b + a) % 65521
	end
	return A64({ a % 4096, b % 4096 })
end

-- ---------------------------------------------------------------- API

function K.Codificar(tabla)
	local plano = K.Serializar(tabla)
	return K.PREFIJO .. Suma(plano) .. A64(K.Comprimir(plano))
end

-- Devuelve la tabla, o nil y el motivo
function K.Decodificar(texto)
	texto = (texto or ""):gsub("%s+", "")
	if texto == "" then return nil, "el texto está vacío" end
	if texto:sub(1, #K.PREFIJO) ~= K.PREFIJO then
		if texto:find("^!WA:") or texto:find("^!") then return nil, "es un texto de otro addon, no de Wargames Cooldown Manager" end
		return nil, "no es un texto de Wargames Cooldown Manager"
	end
	local resto = texto:sub(#K.PREFIJO + 1)
	local suma, datos = resto:sub(1, 4), resto:sub(5)
	local codigos = De64(datos)
	if not codigos then return nil, "el texto está cortado o tiene caracteres de más" end
	local plano = K.Descomprimir(codigos)
	if not plano then return nil, "el texto está dañado" end
	if Suma(plano) ~= suma then return nil, "el texto está incompleto o se modificó" end
	local t = K.Deserializar(plano)
	if type(t) ~= "table" then return nil, "el contenido no se pudo leer" end
	return t
end
