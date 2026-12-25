--[[ Wargames Cooldown Manager - Compartir/Red.lua (modo compartir)
     El mismo sistema de Wargames Macros: el paquete se manda por mensajes de addon a un jugador, al grupo, a
     la banda o a la hermandad; se puede publicar en el chat como enlace «[CDM WGM: nombre]» que quien tenga el
     addon pulsa para pedirlo. Nada se aplica solo: quien recibe ve qué trae y elige qué partes acepta.

     Mensajes (prefijo WGCDM, campos separados por tabulador):
       H id partes versión nombre   cabecera          D id n trozo         trozo n (texto !WCDM:1!...)
       K id 1|0                     aceptado o no     R nombre             pide un paquete publicado
       X nombre                     ya no se comparte P / Y versión        quién tiene el addon / respuesta
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local R = {}
A.Red = R

local PREFIJO = "WGCDM"
local TROZO = 220
R.conocidos = {}   -- [nombre] = { version, visto }

-- ---------------------------------------------------------------- envío con freno

local cola = {}
local envio = CreateFrame("Frame")
local espera = 0
envio:Hide()
envio:SetScript("OnUpdate", function(self, e)
	espera = espera - e
	if espera > 0 then return end
	local m = table.remove(cola, 1)
	if not m then self:Hide(); return end
	SendAddonMessage(PREFIJO, m[1], m[2], m[3])
	espera = 0.12
end)
local function Mandar(msg, canal, destino)
	cola[#cola + 1] = { msg, canal, destino }
	envio:Show()
end

local function NuevoId()
	local t = {}
	for i = 1, 5 do t[i] = string.char(math.random(97, 122)) end
	return table.concat(t)
end

local function Limpio(s) return (tostring(s or ""):gsub("[\t\n|]", " ")) end

-- canal: WHISPER (con destino), PARTY, RAID, GUILD
function R:Enviar(paquete, canal, destino)
	if canal == "WHISPER" then
		destino = A.Trim(destino)
		if destino == "" then A:Print("escribe el nombre del personaje."); return end
		destino = destino:sub(1, 1):upper() .. destino:sub(2)
		if destino == UnitName("player") then A:Print("no puedes compartir contigo mismo."); return end
	elseif canal == "GUILD" and not IsInGuild() then A:Print("no estás en una hermandad."); return
	elseif canal == "RAID" and GetNumRaidMembers() == 0 then A:Print("no estás en banda."); return
	elseif canal == "PARTY" and GetNumPartyMembers() == 0 then A:Print("no estás en grupo."); return end
	local datos = A.Codec.Codificar(paquete)
	local id = NuevoId()
	local partes = math.ceil(#datos / TROZO)
	Mandar(table.concat({ "H", id, partes, A.VERSION, Limpio(paquete.nombre) }, "\t"), canal, destino)
	for i = 1, partes do
		Mandar(table.concat({ "D", id, i, datos:sub((i - 1) * TROZO + 1, i * TROZO) }, "\t"), canal, destino)
	end
	local a = canal == "WHISPER" and destino or ({ PARTY = "el grupo", RAID = "la banda", GUILD = "la hermandad" })[canal]
	A:Print(("enviando «%s» a %s (%d mensajes)..."):format(paquete.nombre or "?", a, partes + 1))
	if canal == "WHISPER" and not R.conocidos[destino] then
		A:Despues(4, function()
			if not R.conocidos[destino] then
				A:Print(destino .. " aún no ha respondido. Si no tiene Wargames Cooldown Manager, usa «Exportar» y pásale el texto.")
			end
		end)
	end
end

-- ---------------------------------------------------------------- quién tiene el addon

function R:Buscar(avisar)
	if IsInGuild() then SendAddonMessage(PREFIJO, "P", "GUILD") end
	if GetNumRaidMembers() > 0 then SendAddonMessage(PREFIJO, "P", "RAID")
	elseif GetNumPartyMembers() > 0 then SendAddonMessage(PREFIJO, "P", "PARTY") end
	if avisar then
		A:Despues(3, function()
			local n = R:Conocidos()
			A:Print(#n > 0 and ("con el addon: " .. table.concat(n, ", ")) or "nadie más con el addon en tu hermandad o grupo.")
		end)
	end
end

function R:Conocidos()
	local n = {}
	for nombre in pairs(R.conocidos) do n[#n + 1] = nombre end
	table.sort(n)
	return n
end

-- ---------------------------------------------------------------- recepción

local buffers = {}

local function EsConocido(nombre)
	for i = 1, GetNumFriends() do if GetFriendInfo(i) == nombre then return true end end
	if IsInGuild() then
		for i = 1, GetNumGuildMembers(true) do if GetGuildRosterInfo(i) == nombre then return true end end
	end
	for i = 1, GetNumRaidMembers() do if UnitName("raid" .. i) == nombre then return true end end
	for i = 1, GetNumPartyMembers() do if UnitName("party" .. i) == nombre then return true end end
end

local function Admite(de)
	local modo = A.db.aceptar
	if modo == "nadie" then return false end
	if modo == "conocidos" then return EsConocido(de) end
	return true
end

function R:Responder(de, id, ok)
	if de and id then SendAddonMessage(PREFIJO, table.concat({ "K", id, ok and 1 or 0 }, "\t"), "WHISPER", de) end
end

local function Completo(de, b)
	local p, err = A.Codec.Decodificar(table.concat(b.trozos))
	if not p or not A.Paquetes:Valido(p) then
		A:Print(("llegó un paquete de %s, pero no se pudo leer (%s)."):format(de, err or "no es válido"))
		return
	end
	-- se guarda en Recibidos y se abre la revisión
	table.insert(A.db.recibidos, 1, { de = de, cuando = time(), id = b.id, paquete = p })
	while #A.db.recibidos > 20 do table.remove(A.db.recibidos) end
	A:Print(("%s te comparte «%s». Revísalo antes de aplicarlo."):format(de, p.nombre or "?"))
	PlaySound("TellMessage")
	if A.Revisar then A:Revisar(p, de, b.id) end
end

local function AlRecibir(msg, canal, de)
	if de == UnitName("player") then return end
	local tipo, a, b2, c, d = strsplit("\t", msg, 5)
	if tipo == "P" then
		R.conocidos[de] = R.conocidos[de] or { visto = time() }
		SendAddonMessage(PREFIJO, "Y\t" .. A.VERSION, "WHISPER", de)
	elseif tipo == "Y" then
		R.conocidos[de] = { version = a, visto = time() }
	elseif tipo == "H" then
		R.conocidos[de] = R.conocidos[de] or { version = c, visto = time() }
		if not Admite(de) then return end
		local n = tonumber(b2) or 0
		if n < 1 or n > 400 then return end
		buffers[de .. a] = { id = a, partes = n, trozos = {}, llegados = 0, desde = GetTime(), nombre = d }
	elseif tipo == "D" then
		local buf = buffers[de .. (a or "")]
		local n = tonumber(b2)
		if not buf or not n or n < 1 or n > buf.partes or buf.trozos[n] then return end
		buf.trozos[n] = c or ""
		buf.llegados = buf.llegados + 1
		if buf.llegados >= buf.partes then
			buffers[de .. a] = nil
			Completo(de, buf)
		end
	elseif tipo == "K" then
		if b2 == "1" then A:Print(de .. " aceptó tu configuración.") else A:Print(de .. " rechazó tu configuración.") end
	elseif tipo == "R" then
		local texto = A.db.publicados[a or ""]
		local p = texto and A.Codec.Decodificar(texto)
		if p then R:Enviar(p, "WHISPER", de)
		else SendAddonMessage(PREFIJO, "X\t" .. (a or ""), "WHISPER", de) end
	elseif tipo == "X" then
		A:Print(de .. " ya no comparte «" .. (a or "?") .. "».")
	end
end

-- limpia paquetes que se quedaron a medias
local limpia = CreateFrame("Frame")
local tLimpia = 0
limpia:SetScript("OnUpdate", function(_, e)
	tLimpia = tLimpia + e
	if tLimpia < 30 then return end
	tLimpia = 0
	local ahora = GetTime()
	for k, b in pairs(buffers) do if ahora - b.desde > 180 then buffers[k] = nil end end
end)

-- ---------------------------------------------------------------- enlaces en el chat

local MARCA = "%[CDM WGM: ([^%]]+)%]"

function R:Publicar(paquete, canal)
	if canal == "GUILD" and not IsInGuild() then A:Print("no estás en una hermandad."); return end
	if canal == "RAID" and GetNumRaidMembers() == 0 then A:Print("no estás en banda."); return end
	if canal == "PARTY" and GetNumPartyMembers() == 0 then A:Print("no estás en grupo."); return end
	local nombre = Limpio(paquete.nombre):gsub("[%[%]]", ""):sub(1, 40)
	A.db.publicados[nombre] = A.Codec.Codificar(paquete)
	SendChatMessage("[CDM WGM: " .. nombre .. "]", canal)
end

local function Filtro(self, event, msg, autor, ...)
	if not msg:find("[CDM WGM:", 1, true) then return false end
	local nuevo = msg:gsub(MARCA, function(nombre)
		return "|cffd4a017|Hwgcdm:" .. autor .. ":" .. nombre .. "|h[Gestor CD: " .. nombre .. "]|h|r"
	end)
	return false, nuevo, autor, ...
end

function R:Iniciar()
	A:On("CHAT_MSG_ADDON", function(_, prefijo, msg, canal, de)
		if prefijo == PREFIJO and msg and de then AlRecibir(msg, canal, de) end
	end)
	for _, e in ipairs({ "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
		"CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
		"CHAT_MSG_CHANNEL" }) do
		ChatFrame_AddMessageEventFilter(e, Filtro)
	end
	local orig = SetItemRef
	SetItemRef = function(link, texto, boton, ...)
		local autor, nombre = (link or ""):match("^wgcdm:([^:]+):(.+)$")
		if autor then
			if autor == UnitName("player") then
				local t = A.db.publicados[nombre]
				local p = t and A.Codec.Decodificar(t)
				if p and A.Revisar then A:Revisar(p, nil, nil) else A:Print("es tu propia configuración.") end
			else
				SendAddonMessage(PREFIJO, "R\t" .. nombre, "WHISPER", autor)
				A:Print(("pidiendo «%s» a %s..."):format(nombre, autor))
			end
			return
		end
		return orig(link, texto, boton, ...)
	end
	A:Despues(8, function() R:Buscar(false) end)
end
