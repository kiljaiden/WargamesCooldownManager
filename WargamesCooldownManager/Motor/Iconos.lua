--[[ Wargames Cooldown Manager - Motor/Iconos.lua
     El bloque en pantalla: iconos de cada fila, su estado (reutilización, aura, objeto, consumible), la
     colocación según la distribución, el modo mover y las alertas al quedar lista una habilidad.
     Basado en el gestor de reutilizaciones de Centinela. Novedades: qué mostrar por entrada (siempre, solo en
     reutilización, solo lista, recordatorio de aura que falta), destello y sonido al quedar lista, atajo de
     teclado en el icono y brillo por entrada.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local S, Di, L, B, D = A.Skins, A.Dist, A.Listas, A.Barras, A.Datos
local I = { anclas = {}, iconos = {}, entradas = {} }
A.Iconos = I

local visibles = {}
for _, g in ipairs(A.FILAS) do visibles[g] = {} end
local firmas = {}

local function Restante(seg)
	if seg >= 3600 then return ("%dh"):format(math.ceil(seg / 3600)) end
	if seg >= 60 then return ("%dm"):format(math.ceil(seg / 60)) end
	if seg < (A.db.decimales or 3) then return ("%.1f"):format(seg) end
	return tostring(math.floor(seg + 0.5))
end

function I:Previsualizando()
	return A.desbloqueado or (A.VentanaAbierta and A:VentanaAbierta()) or false
end

-- ---------------------------------------------------------------- atajos de teclado

local atajos = {}
local function CmdDeRanura(r)
	if r <= 12 then return "ACTIONBUTTON" .. r end
	if r >= 25 and r <= 36 then return "MULTIACTIONBAR3BUTTON" .. (r - 24) end
	if r >= 37 and r <= 48 then return "MULTIACTIONBAR4BUTTON" .. (r - 36) end
	if r >= 49 and r <= 60 then return "MULTIACTIONBAR2BUTTON" .. (r - 48) end
	if r >= 61 and r <= 72 then return "MULTIACTIONBAR1BUTTON" .. (r - 60) end
	if r >= 73 then return "ACTIONBUTTON" .. ((r - 73) % 12 + 1) end
end
local function Corto(k)
	k = k:upper()
	k = k:gsub("SHIFT%-", "S"):gsub("CTRL%-", "C"):gsub("ALT%-", "A"):gsub("MOUSEWHEELUP", "RU"):gsub("MOUSEWHEELDOWN", "RD")
	k = k:gsub("BUTTON", "M"):gsub("NUMPAD", "N"):gsub("SPACE", "Sp")
	return k
end
function I:LeerAtajos()
	wipe(atajos)
	for r = 1, 120 do
		local tipo, id, sub, idHechizo = GetActionInfo(r)
		local nombre
		if tipo == "spell" then
			nombre = (idHechizo and GetSpellInfo(idHechizo)) or (id and GetSpellName(id, sub or "spell"))
		elseif tipo == "item" then
			nombre = id and GetItemInfo(id)
		elseif tipo == "macro" then
			nombre = id and (GetMacroSpell(id) or GetMacroItem(id))
		end
		if nombre and not atajos[nombre] then
			local cmd = CmdDeRanura(r)
			local k = cmd and GetBindingKey(cmd)
			if k then atajos[nombre] = Corto(k) end
		end
	end
	I.cambio = true
end

-- ---------------------------------------------------------------- iconos

local function NuevoIcono(padre)
	local f = CreateFrame("Frame", nil, padre)
	f:SetBackdrop({ bgFile = S.WHITE, edgeFile = S.WHITE, edgeSize = 1 })
	f.sombra = f:CreateTexture(nil, "BACKGROUND", nil, -1)
	f.sombra:SetTexture(S.GLOW)
	f.neon = f:CreateTexture(nil, "BACKGROUND")
	f.neon:SetTexture(S.GLOW); f.neon:SetBlendMode("ADD")
	f.tex = f:CreateTexture(nil, "ARTWORK")
	f.cristal = f:CreateTexture(nil, "OVERLAY")
	f.cristal:SetTexture(S.WHITE)
	f.interior = CreateFrame("Frame", nil, f)
	f.interior:SetBackdrop({ edgeFile = S.WHITE, edgeSize = 1 })
	f.cd = CreateFrame("Cooldown", nil, f)
	f.over = CreateFrame("Frame", nil, f)
	f.over:SetAllPoints()
	f.over:SetFrameLevel(f.cd:GetFrameLevel() + 2)
	f.marco = f.over:CreateTexture(nil, "ARTWORK")
	f.marco:SetTexture("Interface\\Buttons\\UI-Quickslot2")
	f.glow = f.over:CreateTexture(nil, "BACKGROUND")
	f.glow:SetTexture(S.GLOW); f.glow:SetBlendMode("ADD"); f.glow:Hide()
	f.texto = f.over:CreateFontString(nil, "OVERLAY")
	f.texto:SetPoint("CENTER", 0, 0)
	f.cuenta = f.over:CreateFontString(nil, "OVERLAY")
	f.cuenta:SetPoint("BOTTOMRIGHT", -2, 2)
	f.atajo = f.over:CreateFontString(nil, "OVERLAY")
	f.atajo:SetPoint("TOPRIGHT", -2, -2)
	S.Fuente(f.texto, 12); S.Fuente(f.cuenta, 10); S.Fuente(f.atajo, 9)
	return f
end

I.NuevoIcono = NuevoIcono

-- ---------------------------------------------------------------- objetos

local nombresProc, estadoProc, vistoUso = {}, {}, {}
local SIEMPRE

local function NombresProc(id)
	local n = nombresProc[id]
	if n == nil then
		n = false
		local datos = D.ItemProcs and D.ItemProcs[id]
		if datos then
			n = {}
			local visto = {}
			for _, sp in ipairs(datos.buffs) do
				local x = GetSpellInfo(sp)
				if x and not visto[x] then visto[x] = true; n[#n + 1] = x end
			end
			if #n == 0 then n = false end
		end
		nombresProc[id] = n
	end
	return n
end

local info = {}
local function EstadoObjeto(e, now)
	if not SIEMPRE then
		SIEMPRE = {}
		for _, s in ipairs(D.ItemSlots or {}) do if s.always then SIEMPRE[s.slot] = true end end
	end
	info.icon, info.active, info.expires, info.duration, info.stacks = nil, false, nil, nil, nil
	info.cdStart, info.cdDur, info.count, info.passive = nil, nil, nil, false
	local id, start, dur, enable, link
	if e.slot then
		link = GetInventoryItemLink("player", e.slot)
		if not link then return nil end
		id = tonumber(link:match("item:(%d+)"))
		info.icon = GetInventoryItemTexture("player", e.slot)
		start, dur, enable = GetInventoryItemCooldown("player", e.slot)
	else
		id = e.item
		info.icon = GetItemIcon(id)
		info.count = GetItemCount(id) or 0
		start, dur, enable = GetItemCooldown(id)
	end
	if not id then return nil end
	local enCD = (start and dur and start > 0 and dur > 1.5) and true or false
	local nombres = NombresProc(id)
	local st = estadoProc[id]
	if nombres then
		for i = 1, #nombres do
			local name, _, _, count, _, duration, expires = UnitAura("player", nombres[i], nil, "HELPFUL")
			if name then
				info.active, info.duration, info.expires, info.stacks = true, duration, expires, count
				if duration and duration > 0 and expires then
					if not st then st = {}; estadoProc[id] = st end
					st.procAt = expires - duration
				end
				break
			end
		end
		local icd = D.ItemProcs[id].icd or 0
		if not info.active and st and st.procAt and icd > 0 and now < st.procAt + icd then
			info.cdStart, info.cdDur = st.procAt, icd
		end
	end
	if enCD and not info.cdStart then info.cdStart, info.cdDur = start, dur end
	if e.slot then
		if enCD then vistoUso[link] = true end
		local usable = vistoUso[link] or (GetItemSpell(link) ~= nil) or (enable == 1 and enCD)
		if not (usable or nombres or SIEMPRE[e.slot]) then return nil end
		info.passive = not usable and not nombres
	elseif info.count <= 0 and not enCD then
		return nil
	end
	return info
end

-- ---------------------------------------------------------------- construcción

function I:Reconstruir()
	if not I.listo then return end
	for _, g in ipairs(A.FILAS) do
		local entradas = {}
		for _, e in ipairs(L:De(g)) do
			if L.Nombre(e) and L.Conocido(e, g) then
				local harmful = e.harmful or (g == "perjuicios" and e.harmful == nil)
				local cualquiera = e.any or g == "procs"
				entradas[#entradas + 1] = { e = e, nombre = L.Nombre(e), icono = L.Icono(e),
					unidad = e.unit or (g == "perjuicios" and "target" or "player"), fijo = e.icono ~= nil,
					filtro = (harmful and "HARMFUL" or "HELPFUL") .. (cualquiera and "" or "|PLAYER") }
			end
		end
		I.entradas[g] = entradas
		local pool = I.iconos[g]
		local tam = Di:Tam(g)
		for i = 1, #entradas do
			pool[i] = pool[i] or NuevoIcono(I.anclas[g])
			S:Icono(pool[i], tam, g)
			pool[i].tex:SetTexture(entradas[i].icono)
			pool[i].cdInicio, pool[i].cdDur, pool[i].enCD = nil, nil, nil
		end
		for i = #entradas + 1, #pool do pool[i]:Hide() end
		firmas[g] = nil
	end
	B:Colocar()
	B:EstiloLanz()
	I:Actualizar(true)
end

-- Fila de iconos centrada en "padre". Devuelve el alto ocupado.
local function PonerFila(vis, padre, punto, y, tam, across, sep, repartir, ancho, arriba)
	local n = #vis
	if n == 0 then return 0 end
	across = math.max(1, across)
	local filas = math.ceil(n / across)
	for i, f in ipairs(vis) do
		local fila = math.floor((i - 1) / across)
		local col = (i - 1) % across
		local enFila = math.min(across, n - fila * across)
		local hueco = sep
		if repartir and enFila > 1 and ancho then hueco = math.max(sep, (ancho - enFila * tam) / (enFila - 1)) end
		local w = enFila * tam + (enFila - 1) * hueco
		local x = -w / 2 + col * (tam + hueco) + tam / 2
		local yy = y + (arriba and 1 or -1) * (fila * (tam + sep) + tam / 2)
		f:ClearAllPoints()
		f:SetPoint("CENTER", padre, punto, x, yy)
		f:Show()
	end
	return filas * tam + (filas - 1) * sep
end

local function ColocarSuelta(g, vis)
	local s = A.db.filas[g]
	local a = I.anclas[g]
	local h = PonerFila(vis, a, s.crecerArriba and "BOTTOM" or "TOP", 0, s.tam, s.porFila, s.sep, false, nil, s.crecerArriba)
	a:SetWidth(math.max(s.tam, math.min(s.porFila, #vis) * (s.tam + s.sep) - s.sep))
	a:SetHeight(math.max(s.tam, h))
end

function I:ColocarBloque()
	local d = A.db
	local bloque = I.bloque
	local p = Di:Actual()
	local ancho, sep, sepF = d.ancho, d.sepIconos, d.sepFilas
	local y = 0
	I.alturas = I.alturas or {}
	wipe(I.alturas)
	local function Iconos(g)
		if not d.filas[g].activa then return end
		I.alturas[g] = y
		local h = PonerFila(visibles[g], bloque, "TOP", -y, Di:Tam(g, p), p.across[g] or 6, sep, p.justify, ancho, false)
		if h > 0 then y = y + h + sepF end
	end
	local arribaBarras = 0
	local function Barras()
		arribaBarras = y
		if d.barras.activo then
			I.alturas.barras = y
			local h = B:Unir(bloque, y, ancho)
			if h > 0 then y = y + h + sepF end
		else
			B:Unir(nil)
		end
		local cb = d.lanzamiento
		if cb.activo and (cb.reservar or B.lanz:IsShown()) then
			B.lanz:SetParent(bloque)
			B.lanz:SetScale(1)
			B.lanz:ClearAllPoints()
			local iw = cb.icono and (cb.alto + 2) or 0
			B.lanz:SetPoint("TOPLEFT", bloque, "TOP", -ancho / 2 + (cb.invertir and 0 or iw), -y)
			B.lanz:SetWidth(ancho - iw)
			y = y + cb.alto + sepF
		end
	end
	for _, g in ipairs(p.order or Di.ORDEN_BASE) do
		if g == "barras" then
			Barras()
			if p.sides and d.filas.utilidad.activa then
				local vis = visibles.utilidad
				local tam = Di:Tam("utilidad", p)
				local mitad = math.ceil(#vis / 2)
				for i, f in ipairs(vis) do
					local izq = i <= mitad
					local idx = izq and (i - 1) or (i - mitad - 1)
					local col, fila = idx % 2, math.floor(idx / 2)
					local x = (izq and -1 or 1) * (ancho / 2 + sepF + tam / 2 + col * (tam + sep))
					f:ClearAllPoints()
					f:SetPoint("CENTER", bloque, "TOP", x, -(arribaBarras + fila * (tam + sep) + tam / 2))
					f:Show()
				end
				y = math.max(y, arribaBarras + math.ceil(mitad / 2) * (tam + sep) + sepF)
			end
		elseif not (p.sides and g == "utilidad") then
			Iconos(g)
		end
	end
	bloque:SetWidth(ancho)
	bloque:SetHeight(math.max(10, y - sepF))
end

-- ---------------------------------------------------------------- estado de cada icono

local function Brillo(f, en, s, activo)
	local b = en.e.brillo or "fila"
	local on = activo and ((b == "si") or (b == "fila" and s.brillo))
	if on then f.glow:Show() else f.glow:Hide() end
end

local function Alerta(f, en, now, enCombate)
	local al = A.db.alertas
	if al.soloCombate and not enCombate then return end
	local destello = en.e.alerta
	if destello == nil then destello = al.destello end
	if destello then f.destello = now end
	if en.e.sonido or al.sonido then PlaySoundFile(al.sonidoArchivo or "Sound\\Interface\\AuctionWindowOpen.wav") end
end

local function PonCD(f, inicio, dur)
	if f.cdInicio ~= inicio or f.cdDur ~= dur then f.cd:SetCooldown(inicio, dur); f.cdInicio, f.cdDur = inicio, dur end
	f.cd:Show()
end
local function SinCD(f) f.cd:Hide(); f.cdInicio, f.cdDur = nil, nil end

-- Devuelve true si el icono se ve
local function Hechizo(f, en, s, d, now, enCombate, prev)
	local inicio, dur = GetSpellCooldown(en.nombre)
	local enCD = inicio and dur and inicio > 0 and dur > 1.5 and true or false
	if f.enCD and not enCD then Alerta(f, en, now, enCombate) end
	f.enCD = enCD
	if enCD then
		PonCD(f, inicio, dur)
		f.texto:SetText(s.texto and Restante(inicio + dur - now) or "")
		f.tex:SetDesaturated(s.desaturar and true or false)
	else
		if d.gcd and inicio and dur and inicio > 0 and dur > 0 then PonCD(f, inicio, dur) else SinCD(f) end
		f.texto:SetText("")
		f.tex:SetDesaturated(false)
	end
	local usable, sinMana = IsUsableSpell(en.nombre)
	local col = d.colores
	if sinMana and d.colorMana then f.tex:SetVertexColor(unpack(col.mana))
	elseif d.colorAlcance and UnitExists("target") and IsSpellInRange(en.nombre, "target") == 0 then f.tex:SetVertexColor(unpack(col.alcance))
	elseif not usable and not enCD and d.colorUsable then f.tex:SetVertexColor(unpack(col.inutil))
	else f.tex:SetVertexColor(1, 1, 1) end
	f.cuenta:SetText("")
	f:SetAlpha(1)
	Brillo(f, en, s, not enCD and usable and enCombate)
	local m = en.e.mostrar or "siempre"
	if prev or m == "siempre" then return true end
	if m == "encd" then return enCD end
	if m == "listo" then return not enCD end
	return true
end

local function Aura(f, en, s, now, prev)
	local name, _, icon, count, _, duration, expires = UnitAura(en.unidad, en.nombre, nil, en.filtro)
	local m = en.e.mostrar or "activo"
	if name then
		if icon and not en.fijo then f.tex:SetTexture(icon) end
		f.tex:SetDesaturated(false); f.tex:SetVertexColor(1, 1, 1)
		f:SetAlpha(1)
		if duration and duration > 0 and expires then
			PonCD(f, expires - duration, duration)
			f.texto:SetText(s.texto and Restante(expires - now) or "")
		else
			SinCD(f); f.texto:SetText("")
		end
		f.cuenta:SetText((count and count > 1) and count or "")
		Brillo(f, en, s, true)
		return m ~= "falta" or prev
	end
	SinCD(f); f.cuenta:SetText(""); f.glow:Hide()
	if m == "falta" then
		-- recordatorio: en rojo mientras falte
		f.tex:SetTexture(en.icono); f.tex:SetDesaturated(true); f.tex:SetVertexColor(unpack(A.db.colores.falta))
		f:SetAlpha(1); f.texto:SetText("|cffff4444!|r")
		return true
	end
	f.texto:SetText("")
	if m == "siempre" or s.inactivos or prev then
		f.tex:SetDesaturated(true); f.tex:SetVertexColor(1, 1, 1)
		f:SetAlpha(s.alfaInactivo or 0.35)
		return true
	end
	return false
end

local function Consumible(f, en, s, now)
	local name, icon, duration, expires, comiendo = L.BuscarConsumible(en.e.consumable)
	f.cuenta:SetText(""); f.glow:Hide()
	if name then
		f.tex:SetTexture((not en.fijo and icon) or en.icono)
		f.tex:SetDesaturated(false)
		local resta = (expires and expires > 0) and (expires - now) or nil
		local avisa = en.e.consumable == "flask" and (A.db.avisoFrasco or 300) or (A.db.avisoComida or 120)
		if comiendo then f.tex:SetVertexColor(unpack(A.db.colores.comiendo))
		elseif resta and resta < avisa then f.tex:SetVertexColor(unpack(A.db.colores.pocoTiempo))
		else f.tex:SetVertexColor(1, 1, 1) end
		f:SetAlpha(1)
		if duration and duration > 0 and expires then
			PonCD(f, expires - duration, duration)
			f.texto:SetText(s.texto and Restante(expires - now) or "")
		else SinCD(f); f.texto:SetText("") end
	else
		f.tex:SetTexture(en.icono); f.tex:SetDesaturated(true); f.tex:SetVertexColor(unpack(A.db.colores.falta))
		f:SetAlpha(1); SinCD(f)
		f.texto:SetText("|cffff4444!|r")
	end
	return true
end

local function Objeto(f, en, s, now, enCombate, prev)
	local inf = EstadoObjeto(en.e, now)
	if not inf then
		if not prev then f.enCD = nil; return false end
		f.tex:SetTexture(en.icono); f.tex:SetDesaturated(true); f.tex:SetVertexColor(1, 1, 1)
		f:SetAlpha(s.alfaInactivo or 0.35); SinCD(f)
		f.texto:SetText(""); f.cuenta:SetText(""); f.glow:Hide()
		return true
	end
	if inf.icon and not en.fijo then f.tex:SetTexture(inf.icon) end
	f.tex:SetVertexColor(1, 1, 1)
	f:SetAlpha(inf.passive and 0.6 or 1)
	local enCD = inf.cdStart and not inf.active and true or false
	if f.enCD and not enCD and not inf.active then Alerta(f, en, now, enCombate) end
	f.enCD = enCD
	if inf.active then
		f.tex:SetDesaturated(false)
		if inf.duration and inf.duration > 0 and inf.expires then
			PonCD(f, inf.expires - inf.duration, inf.duration)
			f.texto:SetText(s.texto and Restante(inf.expires - now) or "")
		else SinCD(f); f.texto:SetText("") end
		f.cuenta:SetText((inf.stacks and inf.stacks > 1) and inf.stacks or "")
		Brillo(f, en, s, true)
	elseif inf.cdStart then
		PonCD(f, inf.cdStart, inf.cdDur)
		f.texto:SetText(s.texto and Restante(inf.cdStart + inf.cdDur - now) or "")
		f.tex:SetDesaturated(s.desaturar and true or false)
		f.cuenta:SetText((inf.count and inf.count > 1) and inf.count or "")
		f.glow:Hide()
	else
		SinCD(f); f.texto:SetText("")
		f.tex:SetDesaturated(false)
		f.cuenta:SetText((inf.count and inf.count > 1) and inf.count or "")
		f.glow:Hide()
	end
	local m = en.e.mostrar or "siempre"
	if prev or m == "siempre" then return true end
	if m == "encd" then return enCD end
	if m == "listo" then return not enCD end
	return true
end

function I:Actualizar(forzar)
	if not I.bloque then return end
	local d = A.db
	local enCombate = UnitAffectingCombat("player")
	local oculto = not d.activo or UnitHasVehicleUI("player")
	local prev = I:Previsualizando()
	local alfa = (enCombate or prev or (d.conObjetivo and UnitExists("target"))) and 1 or d.alfaFuera
	local now = GetTime()
	if oculto or alfa <= 0 then
		I.bloque:Hide()
		for _, g in ipairs(A.FILAS) do I.anclas[g]:Hide() end
		B:Actualizar(0)
		return
	end
	I.bloque:Show()
	I.bloque:SetAlpha(alfa)
	I.bloque:SetScale(d.escala)
	local cambio = forzar or I.cambio
	I.cambio = nil
	local pulso = 0.55 + 0.45 * math.abs(math.sin(now * (d.velocidadPulso or 4)))
	local estilo = d.estiloBrillo
	for _, g in ipairs(A.FILAS) do
		local s = d.filas[g]
		local a = I.anclas[g]
		local vis = visibles[g]
		wipe(vis)
		if not s.activa then
			a:Hide()
		else
			a:Show()
			a:SetAlpha((d.unido and 1 or alfa) * (s.alfaFila or 1))
			a:SetScale(d.unido and 1 or d.escala)
			local firma = ""
			for i, en in ipairs(I.entradas[g] or {}) do
				local f = I.iconos[g][i]
				local ver
				if A.OBJ[g] then ver = Objeto(f, en, s, now, enCombate, prev)
				elseif en.e.consumable then ver = Consumible(f, en, s, now)
				elseif A.AURA[g] then ver = Aura(f, en, s, now, prev)
				else ver = Hechizo(f, en, s, d, now, enCombate, prev) end
				-- atajo de teclado
				if s.atajo and not A.AURA[g] then f.atajo:SetText(atajos[en.nombre] or "") else f.atajo:SetText("") end
				-- brillo que late y destello al quedar lista
				if f.glow:IsShown() then
					if estilo == "pulso" then f.glow:SetAlpha(pulso) else f.glow:SetAlpha(1) end
				end
				if f.destello then
					local t = now - f.destello
					if t < 0.8 then
						f.glow:Show(); f.glow:SetAlpha(1 - t / 0.8)
					else
						f.destello = nil
						if not (en.e.brillo == "si" or (en.e.brillo ~= "no" and s.brillo)) then f.glow:Hide() end
					end
				end
				if ver then vis[#vis + 1] = f; firma = firma .. i .. "," else f:Hide() end
			end
			if firma ~= firmas[g] then firmas[g] = firma; cambio = true end
			if not d.unido and cambio then ColocarSuelta(g, vis) end
			if not d.unido and prev then
				if #vis == 0 then a:SetWidth(s.tam * 3); a:SetHeight(s.tam) end
				a.marcaMover:Show(); a.etiqueta:Show()
			else
				a.marcaMover:Hide(); a.etiqueta:Hide()
			end
		end
	end
	local firmaLanz = B.lanz:IsShown() and "c" or ""
	if firmaLanz ~= I.firmaLanz then I.firmaLanz = firmaLanz; cambio = true end
	if d.unido and cambio then I:ColocarBloque() end
	if d.unido and prev then I.bloque.marcaMover:Show(); I.bloque.etiqueta:Show()
	else I.bloque.marcaMover:Hide(); I.bloque.etiqueta:Hide() end
	B:Actualizar(alfa, prev)
end

-- ---------------------------------------------------------------- ajustes, mover y arranque

function I:Aplicar()
	if not I.bloque then return end
	local d = A.db
	Di:Limpiar()
	A.Colocar(I.bloque, d.pos)
	for _, g in ipairs(A.FILAS) do
		local a = I.anclas[g]
		a:ClearAllPoints()
		if d.unido then a:SetParent(I.bloque); a:SetPoint("TOP", I.bloque, "TOP", 0, 0)
		else a:SetParent(UIParent); A.Colocar(a, d.filas[g].pos) end
	end
	if not d.unido then
		B:Unir(nil)
		B.lanz:SetParent(UIParent)
	end
	I:Desbloquear(A.desbloqueado)
	I:Reconstruir()
end

function I:Desbloquear(on)
	A.desbloqueado = on and true or false
	if not I.bloque then return end
	local d = A.db
	for _, g in ipairs(A.FILAS) do I.anclas[g]:EnableMouse(A.desbloqueado and not d.unido) end
	I.bloque:EnableMouse(A.desbloqueado and d.unido)
	B:Desbloquear(A.desbloqueado)
	I:Actualizar(true)
	if A.RefrescarVentana then A:RefrescarVentana() end
end

function I:Reubicar()
	local d, def = A.db, A.DEFAULTS
	d.pos = A.Copiar(def.pos)
	for _, g in ipairs(A.FILAS) do d.filas[g].pos = A.Copiar(def.filas[g].pos) end
	d.barras.pos = A.Copiar(def.barras.pos)
	d.lanzamiento.pos = A.Copiar(def.lanzamiento.pos)
	I:Aplicar()
end

-- Unir o separar las filas. Al separar, cada fila se queda donde estaba dentro del bloque.
function I:Unir(on)
	local d = A.db
	on = on and true or false
	if d.unido == on then return end
	if not on and I.bloque:GetTop() and I.alturas then
		local es = I.bloque:GetEffectiveScale()
		local cx = (I.bloque:GetLeft() + I.bloque:GetRight()) / 2 * es
		local top = I.bloque:GetTop() * es
		local p = Di:Actual()
		local ues = UIParent:GetEffectiveScale() * (d.escala or 1)
		for _, g in ipairs(A.FILAS) do
			local s = d.filas[g]
			s.tam = Di:Tam(g, p)
			s.porFila = (p.sides and g == "utilidad") and 4 or (p.across[g] or 6)
			s.sep = d.sepIconos
			s.crecerArriba = false
			if I.alturas[g] then
				s.pos = { "TOP", "BOTTOMLEFT", math.floor(cx / ues + 0.5), math.floor((top - I.alturas[g] * es) / ues + 0.5) }
			end
		end
		if I.alturas.barras then
			d.barras.ancho = d.ancho
			d.barras.pos = { "TOP", "BOTTOMLEFT", math.floor(cx / ues + 0.5), math.floor((top - I.alturas.barras * es) / ues + 0.5) }
		end
	end
	d.unido = on
	I:Aplicar()
end

function I:Iniciar()
	local d = A.db
	local bloque = CreateFrame("Frame", "WargamesCDM_Bloque", UIParent)
	bloque:SetFrameStrata("MEDIUM")
	bloque:SetWidth(d.ancho); bloque:SetHeight(40)
	B.Movible(bloque, function() return A.db.pos end, "Wargames Cooldown Manager")
	I.bloque = bloque
	for _, g in ipairs(A.FILAS) do
		local a = CreateFrame("Frame", "WargamesCDM_" .. g, bloque)
		a:SetWidth(100); a:SetHeight(30)
		a:SetFrameStrata("MEDIUM")
		B.Movible(a, function() return A.db.filas[g].pos end, A.NOMBRE_FILA[g])
		I.anclas[g] = a
		I.iconos[g] = {}
		I.entradas[g] = {}
	end
	B:Iniciar()
	I.listo = true
	local acc = 0
	local motor = CreateFrame("Frame")
	motor:SetScript("OnUpdate", function(_, e)
		acc = acc + e
		if acc < (A.db.intervalo or 0.1) then return end
		acc = 0
		I:Actualizar()
	end)
	local function Rehacer() I:Reconstruir() end
	for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "ACTIVE_TALENT_GROUP_CHANGED", "PLAYER_TALENT_UPDATE" }) do
		A:On(e, function() if A.RefrescarVentana then A:RefrescarVentana() end; Rehacer() end)
	end
	A:On("UNIT_INVENTORY_CHANGED", function(_, u) if u == "player" then Rehacer() end end)
	local function Atajos() I:LeerAtajos() end
	for _, e in ipairs({ "ACTIONBAR_SLOT_CHANGED", "UPDATE_BINDINGS", "PLAYER_ENTERING_WORLD", "UPDATE_BONUS_ACTIONBAR" }) do A:On(e, Atajos) end
	I:LeerAtajos()
	I:Aplicar()
end
