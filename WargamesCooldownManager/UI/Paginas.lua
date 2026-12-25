--[[ Wargames Cooldown Manager - UI/Paginas.lua
     Páginas de la ventana: una por fila (lista de habilidades, sugeridos, opciones de cada entrada y de la fila),
     distribución (galería y distribuciones propias), skins, barras, general, compartir y plantillas.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, L, S, Di = A.Tema, A.Controles, A.Listas, A.Skins, A.Dist
local Pg = A.Paginas

local function Mostrar(f, v) if v then f:Show() else f:Hide() end end

-- ---------------------------------------------------------------- lista con desplazamiento

-- botones = { { texto, fn(indice, dato), ayuda }, ... } a la derecha de cada fila
function A.ListaSimple(padre, nFilas, alto, botones)
	local Ls = CreateFrame("Frame", nil, padre)
	T:Panel(Ls, "fondo", "bordeSuave", 0.85)
	Ls.filas, Ls.datos, Ls.desde = {}, {}, 0
	Ls:SetHeight(nFilas * alto + 8)
	for k = 1, nFilas do
		local b = CreateFrame("Button", nil, Ls)
		b:SetHeight(alto); b:SetPoint("TOPLEFT", 4, -4 - (k - 1) * alto); b:SetPoint("TOPRIGHT", -4, -4 - (k - 1) * alto)
		b.sel = b:CreateTexture(nil, "BACKGROUND"); b.sel:SetTexture(T.WHITE); b.sel:SetAllPoints(); b.sel:SetVertexColor(0.83, 0.63, 0.09, 0.22); b.sel:Hide()
		local hl = b:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
		b.ico = b:CreateTexture(nil, "ARTWORK"); b.ico:SetWidth(alto - 4); b.ico:SetHeight(alto - 4); b.ico:SetPoint("LEFT", 2, 0)
		b.ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		local derecha = -4
		b.bot = {}
		for j = #(botones or {}), 1, -1 do
			local d = botones[j]
			local x = Co.Chip(b, d[1], 22, alto - 8)
			x:SetPoint("RIGHT", derecha, 0)
			derecha = derecha - 24
			x:SetScript("OnClick", function() if b.d then d[2](Ls.desde + k, b.d) end end)
			if d[3] then T:Ayuda(x, d[3]) end
			b.bot[j] = x
		end
		b.txt = T:Texto(b, 12); b.txt:SetPoint("TOPLEFT", b, "TOPLEFT", alto + 4, -3); b.txt:SetPoint("TOPRIGHT", b, "TOPRIGHT", derecha - 2, -3)
		b.txt:SetHeight(14)
		b.sub = T:Texto(b, 9, "tenue"); b.sub:SetPoint("BOTTOMLEFT", b, "BOTTOMLEFT", alto + 4, 3); b.sub:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", derecha - 2, 3)
		b.sub:SetHeight(11)
		b:SetScript("OnClick", function() if b.d then Ls.elegido = Ls.desde + k; Ls:Pintar(); if Ls.alElegir then Ls.alElegir(Ls.elegido, b.d) end end end)
		b:SetScript("OnEnter", function(s) if s.d and Ls.alEntrar then Ls.alEntrar(s, s.d) end end)
		b:SetScript("OnLeave", function() GameTooltip:Hide() end)
		b:RegisterForDrag("LeftButton")
		Ls.filas[k] = b
	end
	Ls.vacio = T:Texto(Ls, 11, "tenue"); Ls.vacio:SetPoint("TOP", 0, -30); Ls.vacio:SetWidth(260); Ls.vacio:SetJustifyH("CENTER")
	function Ls:Poner(datos) self.datos = datos; self.desde = math.max(0, math.min(self.desde, #datos - nFilas)); self:Pintar() end
	function Ls:Pintar()
		for k, b in ipairs(self.filas) do
			local d = self.datos[self.desde + k]
			b.d = d
			if d then
				b.ico:SetTexture(d.icono or "Interface\\Icons\\INV_Misc_QuestionMark")
				b.txt:SetText(d.texto or "")
				b.sub:SetText(d.sub or "")
				Mostrar(b.sel, self.elegido == self.desde + k)
				b:Show()
			else b:Hide() end
		end
		self.vacio:SetText(#self.datos == 0 and (self.textoVacio or "") or "")
	end
	Ls:EnableMouseWheel(true)
	Ls:SetScript("OnMouseWheel", function(s, d)
		s.desde = math.min(math.max(0, #s.datos - nFilas), math.max(0, s.desde - d * 2)); s:Pintar()
	end)
	return Ls
end

local function Caja(padre, w, pista)
	local e = T:Caja(padre, w, 22)
	local p = T:Texto(e, 10, "tenue"); p:SetPoint("LEFT", 8, 0); p:SetText(pista or "")
	e:HookScript("OnEditFocusGained", function(s) p:Hide(); A.V.foco = s end)
	e:HookScript("OnEditFocusLost", function(s) Mostrar(p, (s:GetText() or "") == "") end)
	e:HookScript("OnTextChanged", function(s) if (s:GetText() or "") ~= "" then p:Hide() elseif not s:HasFocus() then p:Show() end end)
	return e
end
A.CajaPista = Caja

local function Cabecera(p, icono, titulo, sub)
	local ico = p:CreateTexture(nil, "ARTWORK"); ico:SetWidth(30); ico:SetHeight(30); ico:SetPoint("TOPLEFT", 12, -10)
	ico:SetTexture(icono); ico:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local t = T:Texto(p, 18, "oro", "Fonts\\MORPHEUS.TTF"); t:SetPoint("TOPLEFT", ico, "TOPRIGHT", 8, 2); t:SetText(titulo)
	local s = T:Texto(p, 10, "tenue"); s:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, -1); s:SetText(sub or "")
	return t, s
end

-- ================================================================= página de una fila

local MOSTRAR_HECHIZO = { { "siempre", "Siempre", "Se ve siempre." }, { "encd", "En reutiliz.", "Solo mientras está en reutilización." },
	{ "listo", "Solo lista", "Solo cuando se puede usar." } }
local MOSTRAR_AURA = { { "activo", "Si la tienes", "Se ve mientras la tienes." }, { "siempre", "Siempre", "Siempre, apagada si no la tienes." },
	{ "falta", "Recordatorio", "Se ve en rojo solo cuando NO la tienes (frascos, escudos, sellos...)." } }

Pg.fila = function(p, g)
	local esAura, esObj = A.AURA[g], A.OBJ[g]
	local _, subt = Cabecera(p, A.ICONO_FILA[g], A.NOMBRE_FILA[g])
	local elegido   -- índice en la lista
	local libro = false

	-- ---------------------------------------------------------- columna izquierda: lista
	local function Entrada() return elegido and L:De(g)[elegido] end
	local lista
	local Refrescar
	lista = A.ListaSimple(p, 11, 30, {
		{ "^", function(i) local j = L:Mover(g, i, -1); if j then elegido = j; lista.elegido = j end; Refrescar() end, "Subir" },
		{ "v", function(i) local j = L:Mover(g, i, 1); if j then elegido = j; lista.elegido = j end; Refrescar() end, "Bajar" },
		{ "x", function(i) L:Quitar(g, i); elegido = nil; lista.elegido = nil; Refrescar() end, "Quitar de la fila" },
	})
	lista:SetPoint("TOPLEFT", 10, -50); lista:SetWidth(350)
	lista.textoVacio = "Fila vacía. Añade habilidades abajo o arrástralas desde tu libro de hechizos."
	lista.alElegir = function(i) elegido = i; Refrescar() end
	lista.alEntrar = function(b, d)
		GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
		if d.e.id then GameTooltip:SetHyperlink("spell:" .. d.e.id)
		elseif d.e.item then GameTooltip:SetHyperlink("item:" .. d.e.item)
		else GameTooltip:AddLine(d.texto, 1, 0.82, 0) end
		GameTooltip:AddLine("Clic para ver sus opciones · ^ v para ordenar", 0.6, 0.6, 0.6)
		GameTooltip:Show()
	end
	-- soltar un hechizo u objeto sobre la lista lo añade
	local function Soltar()
		local tipo, a, b = GetCursorInfo()
		local e
		if tipo == "spell" then
			local n = GetSpellName(a, b or "spell")
			if n then e = { name = n } end
		elseif tipo == "item" then
			e = { item = a }
		elseif tipo == "macro" then
			local n = GetMacroSpell(a)
			if n then e = { name = n } end
		end
		if not e then return end
		ClearCursor()
		if e.item and not esObj and not esAura then A:Print("los objetos van en la fila «Objetos y abalorios»."); return end
		if esObj and not e.item then A:Print("en esta fila van objetos: arrastra un objeto de tus bolsas."); return end
		if L:Anadir(g, e) then elegido = #L:De(g); lista.elegido = elegido else A:Print("ya está en la fila.") end
		Refrescar()
	end
	lista:EnableMouse(true)
	lista:SetScript("OnReceiveDrag", Soltar)
	lista:SetScript("OnMouseUp", function() if GetCursorInfo() then Soltar() end end)
	for _, b in ipairs(lista.filas) do
		b:SetScript("OnReceiveDrag", Soltar)
		b:HookScript("OnClick", function() if GetCursorInfo() then Soltar() end end)
	end

	-- añadir
	local caja = Caja(p, 254, esObj and "ID, enlace o nombre del objeto" or "Nombre, ID o Mayús+clic en un hechizo")
	caja:SetPoint("TOPLEFT", lista, "BOTTOMLEFT", 0, -8)
	local add = T:Boton(p, "Añadir", 92, 22, "rojo"); add:SetPoint("LEFT", caja, "RIGHT", 4, 0)
	local function Anadir()
		local txt = caja:GetText()
		local e = esObj and L.LeerObjeto(txt) or (not esObj and txt:find("|Hitem:") and L.LeerObjeto(txt)) or L.LeerHechizo(txt)
		if not e then A:Print("no encuentro «" .. A.Trim(txt) .. "».") return end
		if e.item and not esObj and not esAura then A:Print("los objetos van en la fila «Objetos y abalorios»."); return end
		if L:Anadir(g, e) then caja:SetText(""); caja:ClearFocus(); elegido = #L:De(g); lista.elegido = elegido
		else A:Print("ya está en la fila.") end
		Refrescar()
	end
	add:SetScript("OnClick", Anadir)
	caja:SetScript("OnEnterPressed", Anadir)

	-- sugeridos / libro
	local lSug = T:Texto(p, 11, "oro"); lSug:SetPoint("TOPLEFT", caja, "BOTTOMLEFT", 0, -8)
	local verLibro = Co.Chip(p, "Libro de hechizos", 120, 18); verLibro:SetPoint("LEFT", lSug, "RIGHT", 8, 0)
	verLibro:SetScript("OnClick", function() libro = not libro; Refrescar() end)
	if esObj or esAura then verLibro:Hide() end
	local rejilla = CreateFrame("Frame", nil, p)
	rejilla:SetPoint("TOPLEFT", lSug, "BOTTOMLEFT", 0, -4); rejilla:SetWidth(350); rejilla:SetHeight(84)
	T:Panel(rejilla, "fondo", "bordeSuave", 0.6)
	local POR, FILAS_R, TAM = 12, 3, 26
	local sug, desdeSug = {}, 0
	local celdas = {}
	for i = 1, POR * FILAS_R do
		local c = CreateFrame("Button", nil, rejilla)
		c:SetWidth(TAM); c:SetHeight(TAM)
		c:SetPoint("TOPLEFT", 4 + ((i - 1) % POR) * (TAM + 2), -3 - math.floor((i - 1) / POR) * (TAM + 1))
		c.tex = c:CreateTexture(nil, "ARTWORK"); c.tex:SetAllPoints(); c.tex:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		c:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
		c:SetScript("OnClick", function(s)
			if not s.d then return end
			if L:Anadir(g, A.Copiar(s.d.e)) then elegido = #L:De(g); lista.elegido = elegido end
			Refrescar()
		end)
		c:SetScript("OnEnter", function(s)
			if not s.d then return end
			GameTooltip:SetOwner(s, "ANCHOR_TOP")
			GameTooltip:AddLine(s.d.nombre, 1, 0.82, 0)
			GameTooltip:AddLine("Clic para añadirlo a la fila", 0.7, 0.7, 0.7)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		celdas[i] = c
	end
	local vacioSug = T:Texto(rejilla, 10, "tenue"); vacioSug:SetPoint("CENTER"); vacioSug:SetText("Nada que sugerir: ya tienes todo lo de tu clase.")
	rejilla:EnableMouseWheel(true)
	local function PintarSug()
		for i, c in ipairs(celdas) do
			local d = sug[desdeSug + i]
			c.d = d
			if d then c.tex:SetTexture(d.icono); c:Show() else c:Hide() end
		end
		Mostrar(vacioSug, #sug == 0)
	end
	rejilla:SetScript("OnMouseWheel", function(_, d)
		desdeSug = math.max(0, math.min(math.max(0, (math.ceil(#sug / POR) - FILAS_R) * POR), desdeSug - d * POR)); PintarSug()
	end)

	-- ---------------------------------------------------------- columna derecha: pestañas
	local der = CreateFrame("Frame", nil, p)
	der:SetPoint("TOPLEFT", 375, -50); der:SetPoint("BOTTOMRIGHT", -10, 10)
	local pestanas, chips = {}, {}
	local tab = "entrada"
	local function Panel()
		local x = CreateFrame("Frame", nil, der)
		x:SetPoint("TOPLEFT", 0, -28); x:SetPoint("BOTTOMRIGHT")
		T:Panel(x, "panel2", "bordeSuave", 0.5)
		return x
	end
	local function VerTab(k)
		tab = k
		for c, x in pairs(pestanas) do Mostrar(x, c == k) end
		for c, b in pairs(chips) do b:Marcar(c == k) end
	end
	for i, d in ipairs({ { "entrada", "Habilidad elegida" }, { "fila", "Opciones de la fila" }, { "aspecto", "Textos y colores" } }) do
		local b = Co.Chip(der, d[2], 118, 22)
		b:SetPoint("TOPLEFT", (i - 1) * 121, 0)
		b:SetScript("OnClick", function() VerTab(d[1]) end)
		chips[d[1]] = b
		pestanas[d[1]] = Panel()
	end

	-- pestaña 1: la habilidad elegida
	local cont = CreateFrame("Frame", nil, pestanas.entrada)
	cont:SetPoint("TOPLEFT", 4, -6); cont:SetPoint("BOTTOMRIGHT")
	local nada = T:Texto(pestanas.entrada, 11, "tenue"); nada:SetPoint("TOPLEFT", 10, -12); nada:SetWidth(340)
	nada:SetText("Elige una habilidad de la lista para ver sus opciones: cuándo se muestra, brillo, destello, sonido e icono.")
	local fe = Co.Form(cont, 4, 0, 345)
	local tEntrada = fe:Titulo("Habilidad")
	fe:Propio(function() local e = Entrada(); tEntrada:SetText(e and (L.Nombre(e) or "?") or "Habilidad") end)
	fe:Opciones("Cuándo se muestra", esAura and MOSTRAR_AURA or MOSTRAR_HECHIZO,
		function() local e = Entrada(); return e and (e.mostrar or (esAura and "activo" or "siempre")) end,
		function(v) local e = Entrada(); if e then e.mostrar = v end end, 110)
	fe:Opciones("Brillo", { { "fila", "Como la fila" }, { "si", "Siempre" }, { "no", "Nunca" } },
		function() local e = Entrada(); return e and (e.brillo or "fila") end,
		function(v) local e = Entrada(); if e then e.brillo = v ~= "fila" and v or nil end end, 110)
	if esAura then
		fe:Opciones("En quién", { { "player", "En mí" }, { "target", "Objetivo" }, { "focus", "Foco" } },
			function() local e = Entrada(); return e and (e.unit or (g == "perjuicios" and "target" or "player")) end,
			function(v) local e = Entrada(); if e then e.unit = v end end, 110)
		fe:Casilla("Vale aunque la ponga otro jugador", function() local e = Entrada(); return e and (e.any or g == "procs") end,
			function(v) local e = Entrada(); if e then e.any = v or nil end end, "Sin marcar, solo cuenta si la pusiste tú.")
		fe:Casilla("Es un perjuicio (no un beneficio)", function() local e = Entrada(); return e and (e.harmful or (g == "perjuicios" and e.harmful == nil)) end,
			function(v) local e = Entrada(); if e then e.harmful = v end end)
	else
		fe:Opciones("Destello al quedar lista", { { nil, "General" }, { true, "Sí" }, { false, "No" } },
			function() local e = Entrada(); return e and e.alerta end,
			function(v) local e = Entrada(); if e then e.alerta = v end end, 110)
		fe:Casilla("Sonido al quedar lista", function() local e = Entrada(); return e and e.sonido end,
			function(v) local e = Entrada(); if e then e.sonido = v or nil end end)
	end
	fe:CajaTexto("Icono propio", function() local e = Entrada(); return e and e.icono and tostring(e.icono) or "" end,
		function(v) local e = Entrada(); if e then v = A.Trim(v); e.icono = v ~= "" and v or nil end end, 345,
		"ID de hechizo, i+ID de objeto o nombre de icono (vacío = el suyo)")
	local mov = T:Boton(cont, "Pasar a otra fila", 170, 22)
	local quitar = T:Boton(cont, "Quitar", 90, 22)
	fe:Propio(function() mov:ClearAllPoints(); mov:SetPoint("TOPLEFT", 4, -fe.y - 4) end)
	quitar:SetPoint("LEFT", mov, "RIGHT", 6, 0)
	mov:SetScript("OnClick", function(sb)
		if not elegido then return end
		local menu = { { text = "Pasar a...", isTitle = true, notCheckable = true } }
		for _, x in ipairs(A.FILAS) do
			if x ~= g and not A.OBJ[x] and not esObj then
				menu[#menu + 1] = { text = A.NOMBRE_FILA[x], notCheckable = true, func = function()
					L:CambiarFila(g, elegido, x); elegido = nil; lista.elegido = nil; Refrescar()
				end }
			end
		end
		menu[#menu + 1] = { text = "Cancelar", notCheckable = true }
		if not A.V.menu then A.V.menu = CreateFrame("Frame", "WargamesCDMMenu", UIParent, "UIDropDownMenuTemplate") end
		EasyMenu(menu, A.V.menu, sb, 0, 0, "MENU")
	end)
	if esObj then mov:Hide() end
	quitar:SetScript("OnClick", function() if elegido then L:Quitar(g, elegido); elegido = nil; lista.elegido = nil; Refrescar() end end)
	fe.alCambiar = function() A:Aplicar(); Refrescar() end

	-- pestaña 2: opciones de la fila
	local s = function() return A.db.filas[g] end
	local fondoFila = pestanas.fila
	local fr = Co.Form(fondoFila, 8, 8, 170)
	fr:Casilla("Fila activa", function() return s().activa end, function(v) s().activa = v end)
	fr:Casilla("Tiempo en el icono", function() return s().texto end, function(v) s().texto = v end)
	if not esAura then fr:Casilla("Gris en reutilización", function() return s().desaturar end, function(v) s().desaturar = v end) end
	fr:Casilla(esAura and "Brillo si está activa" or "Brillo si está lista", function() return s().brillo end, function(v) s().brillo = v end)
	if esAura then fr:Casilla("Ver las que no tienes", function() return s().inactivos end, function(v) s().inactivos = v end, "Se ven apagadas cuando no las tienes.") end
	fr:Casilla("Atajo de teclado", function() return s().atajo end, function(v) s().atajo = v end, "Muestra la tecla de la barra de acción donde está la habilidad.")
	fr:Casilla("Barrido de reutilización", function() return s().barrido ~= false end, function(v) s().barrido = v end)
	fr:Casilla("Barrido al revés", function() return s().invertir end, function(v) s().invertir = v end)
	local suelta = function() return not A.db.unido end
	fr:Casilla("Crece hacia arriba", function() return s().crecerArriba end, function(v) s().crecerArriba = v end, "Solo con las filas sueltas.", suelta)
	local fr2 = Co.Form(fondoFila, 190, 26, 160)
	fr2:Deslizador("Transparencia apagados", 0, 1, 0.05, function() return s().alfaInactivo end, function(v) s().alfaInactivo = v end)
	fr2:Deslizador("Transparencia de la fila", 0.1, 1, 0.05, function() return s().alfaFila end, function(v) s().alfaFila = v end)
	fr2:Deslizador("Opacidad del barrido", 0, 1, 0.05, function() return s().alfaBarrido end, function(v) s().alfaBarrido = v end)
	local dsl = {}
	dsl[1] = fr2:Deslizador("Tamaño (suelta)", 12, 96, 1, function() return s().tam end, function(v) s().tam = v end)
	dsl[2] = fr2:Deslizador("Iconos por fila (suelta)", 1, 20, 1, function() return s().porFila end, function(v) s().porFila = v end)
	dsl[3] = fr2:Deslizador("Separación (suelta)", 0, 20, 1, function() return s().sep end, function(v) s().sep = v end)
	fr2:Propio(function() for _, x in ipairs(dsl) do Mostrar(x, not A.db.unido) end end)
	local nota = T:Texto(fondoFila, 10, "tenue"); nota:SetPoint("BOTTOMLEFT", 8, 8); nota:SetWidth(340)
	nota:SetText("Con el bloque unido, el tamaño de los iconos lo marca la distribución y el ancho del bloque.")
	fr.alCambiar = function() A:Aplicar(); fr2:Refrescar() end

	-- pestaña 3: textos y colores del icono
	local POS = { { "TOPLEFT", "Arr-izq" }, { "TOP", "Arriba" }, { "TOPRIGHT", "Arr-der" }, { "LEFT", "Izq" }, { "CENTER", "Centro" },
		{ "RIGHT", "Der" }, { "BOTTOMLEFT", "Abj-izq" }, { "BOTTOM", "Abajo" }, { "BOTTOMRIGHT", "Abj-der" } }
	local fa = Co.Form(pestanas.aspecto, 8, 8, 168)
	fa:Opciones("Tiempo: posición", POS, function() return s().posTexto end, function(v) s().posTexto = v end, 54)
	fa:Deslizador("Tiempo: tamaño", 0.2, 0.8, 0.01, function() return s().escalaTexto end, function(v) s().escalaTexto = v end)
	fa:Deslizador("Tiempo: desplazar X", -30, 30, 1, function() return s().xTexto end, function(v) s().xTexto = v end)
	fa:Deslizador("Tiempo: desplazar Y", -30, 30, 1, function() return s().yTexto end, function(v) s().yTexto = v end)
	fa:Color("Color del tiempo", function() return s().colorTexto end, function(c) s().colorTexto = c end)
	local fa2 = Co.Form(pestanas.aspecto, 190, 8, 168)
	fa2:Opciones("Cargas: posición", POS, function() return s().posCuenta end, function(v) s().posCuenta = v end, 54)
	fa2:Deslizador("Cargas: tamaño", 0.15, 0.7, 0.01, function() return s().escalaCuenta end, function(v) s().escalaCuenta = v end)
	fa2:Color("Color de las cargas", function() return s().colorCuenta end, function(c) s().colorCuenta = c end)
	fa2:Opciones("Atajo: posición", POS, function() return s().posAtajo end, function(v) s().posAtajo = v end, 54)
	fa2:Deslizador("Atajo: tamaño", 0.15, 0.7, 0.01, function() return s().escalaAtajo end, function(v) s().escalaAtajo = v end)
	fa2:Color("Color del atajo", function() return s().colorAtajo end, function(c) s().colorAtajo = c end)
	local copiar = T:Boton(pestanas.aspecto, "Copiar a todas las filas", 170, 22); copiar:SetPoint("BOTTOMLEFT", 8, 8)
	T:Ayuda(copiar, "Copiar a todas las filas", "Pone estos textos y colores en las seis filas.")
	copiar:SetScript("OnClick", function()
		for _, x in ipairs(A.FILAS) do
			if x ~= g then
				for _, k in ipairs({ "posTexto", "escalaTexto", "xTexto", "yTexto", "colorTexto", "posCuenta", "escalaCuenta", "colorCuenta",
					"posAtajo", "escalaAtajo", "colorAtajo" }) do A.db.filas[x][k] = A.Copiar(s()[k]) end
			end
		end
		A:Aplicar(); A:Print("textos y colores copiados a todas las filas.")
	end)
	local todoA = function() A:Aplicar(); fa:Refrescar(); fa2:Refrescar(); fr2:Refrescar() end
	fa.alCambiar, fa2.alCambiar = todoA, todoA
	VerTab("entrada")
	lista.alElegir = function(i) elegido = i; VerTab("entrada"); Refrescar() end

	local rest = T:Boton(p, "Restablecer fila", 130, 22); rest:SetPoint("TOPRIGHT", -10, -14)
	rest:SetScript("OnClick", function()
		StaticPopupDialogs["WARGAMESCDM_RESTABLECER"] = {
			text = "¿Volver la fila «%s» a la lista de tu clase?", button1 = YES, button2 = NO,
			timeout = 0, whileDead = 1, hideOnEscape = 1,
			OnAccept = function() L:Restablecer(g); elegido = nil; lista.elegido = nil; Refrescar() end,
		}
		StaticPopup_Show("WARGAMESCDM_RESTABLECER", A.NOMBRE_FILA[g])
	end)

	Refrescar = function()
		local datos = {}
		for _, e in ipairs(L:De(g)) do
			local marcas = {}
			if not L.Conocido(e, g) then marcas[#marcas + 1] = "|cffff5040no aprendido|r" end
			if e.mostrar == "encd" then marcas[#marcas + 1] = "solo en reutilización"
			elseif e.mostrar == "listo" then marcas[#marcas + 1] = "solo lista"
			elseif e.mostrar == "falta" then marcas[#marcas + 1] = "|cffffa020recordatorio|r"
			elseif e.mostrar == "siempre" and esAura then marcas[#marcas + 1] = "siempre" end
			if e.unit == "target" and g ~= "perjuicios" then marcas[#marcas + 1] = "en el objetivo" end
			if e.unit == "focus" then marcas[#marcas + 1] = "en el foco" end
			if e.sonido then marcas[#marcas + 1] = "sonido" end
			if e.brillo == "si" then marcas[#marcas + 1] = "brillo" end
			if e.consumable then marcas[#marcas + 1] = "en rojo si falta" end
			if e.slot then marcas[#marcas + 1] = "ranura " .. e.slot end
			datos[#datos + 1] = { icono = L.Icono(e), texto = L.Nombre(e) or "?", sub = table.concat(marcas, " · "), e = e }
		end
		if elegido and elegido > #datos then elegido = nil end
		lista.elegido = elegido
		lista:Poner(datos)
		subt:SetText(#datos .. " en la lista · especialización " .. A.Spec() .. (A.db.unido and " · bloque unido" or " · filas sueltas"))
		Mostrar(cont, elegido ~= nil); Mostrar(nada, elegido == nil)
		fe:Refrescar(); fr:Refrescar(); fr2:Refrescar(); fa:Refrescar(); fa2:Refrescar()
		if libro then sug = L:LibroDeHechizos(); lSug:SetText("Libro de hechizos"); verLibro.texto:SetText("Ver sugeridos")
		else sug = L:Sugeridos(g); lSug:SetText("Sugeridos para tu clase"); verLibro.texto:SetText("Libro de hechizos") end
		desdeSug = 0
		PintarSug()
	end
	p.Refrescar = Refrescar
end

-- ================================================================= distribución

local function Diagrama(card, def, ancho, alto)
	card.piezas = card.piezas or {}
	for _, t in ipairs(card.piezas) do t:Hide() end
	local n = 0
	local function Pieza()
		n = n + 1
		local t = card.piezas[n]
		if not t then t = card:CreateTexture(nil, "ARTWORK"); t:SetTexture(T.WHITE); card.piezas[n] = t end
		t:Show()
		return t
	end
	local across = def.across or {}
	local maxA = 1
	for k, a in pairs(across) do if not (def.sides and k == "utilidad") then maxA = math.max(maxA, a) end end
	local sq = math.max(3, math.min(7, math.floor((ancho - 8) / maxA) - 1))
	local orden = def.order or Di.ORDEN_BASE
	local y = 22
	local filas = 0
	for _, g in ipairs(orden) do
		if y + sq > alto - 4 then break end
		if g == "barras" then
			local t = Pieza()
			local w = maxA * (sq + 1)
			t:SetWidth(w); t:SetHeight(3); t:SetPoint("TOP", card, "TOP", 0, -y); t:SetVertexColor(0.3, 0.75, 0.35, 0.9)
			if def.sides then
				for lado = -1, 1, 2 do
					local u = Pieza()
					u:SetWidth(sq); u:SetHeight(sq + 4)
					u:SetPoint("TOP", card, "TOP", lado * (w / 2 + sq), -y + 2); u:SetVertexColor(0.55, 0.45, 0.85, 0.9)
				end
			end
			y = y + 6
		elseif not (def.sides and g == "utilidad") then
			local a = across[g] or 6
			local w = a * (sq + 1) - 1
			local color = A.AURA[g] and { 0.35, 0.65, 1 } or (g == "objetos" and { 0.85, 0.6, 0.25 } or { 0.95, 0.8, 0.3 })
			for i = 1, a do
				local t = Pieza()
				t:SetWidth(sq); t:SetHeight(sq)
				t:SetPoint("TOPLEFT", card, "TOP", -w / 2 + (i - 1) * (sq + 1), -y)
				t:SetVertexColor(color[1], color[2], color[3], 0.85)
			end
			y = y + sq + 2
			filas = filas + 1
		end
	end
end
A.Diagrama = Diagrama

Pg.dist = function(p)
	local _, subt = Cabecera(p, "Interface\\Icons\\INV_Misc_Map_01", "Distribución",
		"Cómo se reparte el bloque. Amarillo = habilidades, naranja = objetos, azul = auras, verde = barras.")
	local POR, FILAS_V, CW, CH = 6, 3, 118, 98
	local cards, desde, claves = {}, 0, {}
	local galeria = CreateFrame("Frame", nil, p)
	galeria:SetPoint("TOPLEFT", 10, -50); galeria:SetWidth(POR * (CW + 4)); galeria:SetHeight(FILAS_V * (CH + 4))
	local Refrescar
	for i = 1, POR * FILAS_V do
		local c = CreateFrame("Button", nil, galeria)
		c:SetWidth(CW); c:SetHeight(CH)
		c:SetPoint("TOPLEFT", ((i - 1) % POR) * (CW + 4), -math.floor((i - 1) / POR) * (CH + 4))
		T:Panel(c, "fondo", "bordeSuave", 0.9)
		local hl = c:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
		c.nombre = T:Texto(c, 10, "texto"); c.nombre:SetPoint("TOP", 0, -5); c.nombre:SetWidth(CW - 6); c.nombre:SetJustifyH("CENTER")
		c:SetScript("OnClick", function(s) if s.clave then A.db.distribucion = s.clave; Di:Limpiar(); A:Aplicar(); Refrescar() end end)
		cards[i] = c
	end
	galeria:EnableMouseWheel(true)
	galeria:SetScript("OnMouseWheel", function(_, d)
		local max = math.max(0, (math.ceil(#claves / POR) - FILAS_V) * POR)
		desde = math.max(0, math.min(max, desde - d * POR)); Refrescar()
	end)
	local pista = T:Texto(p, 9, "tenue"); pista:SetPoint("TOPLEFT", galeria, "BOTTOMLEFT", 0, -2)
	pista:SetText("Rueda del ratón para ver más · las tuyas aparecen al final")

	local f1 = Co.Form(p, 12, 380, 230)
	f1:Casilla("Bloque unido", function() return A.db.unido end, function(v) A.Iconos:Unir(v) end,
		"Unido: todo en un bloque centrado. Sin marcar: cada fila, las barras y el lanzamiento se mueven por separado (se quedan donde estaban).")
	f1:Deslizador("Ancho del bloque", 160, 520, 2, function() return A.db.ancho end, function(v) A.db.ancho = v end)
	f1:Deslizador("Escala", 0.5, 2, 0.05, function() return A.db.escala end, function(v) A.db.escala = v end)
	local f2 = Co.Form(p, 260, 380, 220)
	f2:Deslizador("Iconos extra por fila", 0, 6, 1, function() return A.db.extraFila end, function(v) A.db.extraFila = v; Di:Limpiar() end)
	f2:Deslizador("Separación entre iconos", 0, 12, 1, function() return A.db.sepIconos end, function(v) A.db.sepIconos = v end)
	f2:Deslizador("Separación entre filas", 0, 16, 1, function() return A.db.sepFilas end, function(v) A.db.sepFilas = v end)
	local f3 = Co.Form(p, 500, 380, 230)
	f3:Titulo("Distribuciones propias")
	f3:Boton("Nueva a partir de la elegida", function() A:EditarDistribucion(nil, A.db.distribucion) end, "rojo", 230)
	local editar = f3:Boton("Editar la elegida", function()
		if Di.EsPropia(A.db.distribucion) then A:EditarDistribucion(tonumber(A.db.distribucion:sub(8))) end
	end, nil, 230)
	local borrar = f3:Boton("Borrar la elegida", function()
		if Di.EsPropia(A.db.distribucion) then Di:Borrar(tonumber(A.db.distribucion:sub(8))); A:Aplicar(); Refrescar() end
	end, nil, 230)
	f3:Nota("Las de serie no se tocan: crea una a partir de ella y cámbiala a tu gusto.")
	for _, f in ipairs({ f1, f2 }) do f.alCambiar = function() A:Aplicar() end end

	Refrescar = function()
		claves = Di:Todas()
		for i, c in ipairs(cards) do
			local k = claves[desde + i]
			c.clave = k
			if k then
				local def = Di:Def(k)
				c.nombre:SetText((Di.EsPropia(k) and "|cffd4a017* |r" or "") .. (def.nombre or "?"))
				Diagrama(c, def, CW, CH)
				if k == A.db.distribucion then c:SetBackdropBorderColor(1, 0.82, 0, 1) else c:SetBackdropBorderColor(T:C("bordeSuave")) end
				c:Show()
			else c:Hide() end
		end
		local propia = Di.EsPropia(A.db.distribucion)
		if propia then editar:Enable(); borrar:Enable() else editar:Disable(); borrar:Disable() end
		subt:SetText("En uso: " .. Di:Nombre(A.db.distribucion) .. (A.db.unido and "" or " (con las filas sueltas solo cuenta el orden de cada fila)"))
		f1:Refrescar(); f2:Refrescar()
	end
	p.Refrescar = Refrescar
end

-- ================================================================= skins

Pg.skins = function(p)
	local _, subt = Cabecera(p, "Interface\\Icons\\INV_Misc_Gem_Variety_01", "Skins y aspecto",
		"Elige un skin o crea el tuyo. El color de acento, la letra y el brillo se eligen aparte.")
	local POR, FILAS_V, CW, CH = 5, 2, 142, 92
	local cards, claves, desde = {}, {}, 0
	local muestra = { "Interface\\Icons\\Spell_Holy_HolyBolt", "Interface\\Icons\\Ability_Warrior_Charge",
		"Interface\\Icons\\Spell_Fire_FlameBolt", "Interface\\Icons\\Spell_Nature_Lightning" }
	local Refrescar
	local galeria = CreateFrame("Frame", nil, p)
	galeria:SetPoint("TOPLEFT", 10, -50); galeria:SetWidth(POR * (CW + 4)); galeria:SetHeight(FILAS_V * (CH + 4))
	for i = 1, POR * FILAS_V do
		local c = CreateFrame("Button", nil, galeria)
		c:SetWidth(CW); c:SetHeight(CH)
		c:SetPoint("TOPLEFT", ((i - 1) % POR) * (CW + 4), -math.floor((i - 1) / POR) * (CH + 4))
		T:Panel(c, "fondo", "bordeSuave", 0.9)
		local hl = c:CreateTexture(nil, "HIGHLIGHT"); hl:SetTexture(T.WHITE); hl:SetAllPoints(); hl:SetVertexColor(1, 0.85, 0.4, 0.08)
		c.nombre = T:Texto(c, 12, "oro"); c.nombre:SetPoint("TOP", 0, -6); c.nombre:SetWidth(CW - 8); c.nombre:SetJustifyH("CENTER")
		c.iconos = {}
		for j = 1, 4 do
			local f = A.Iconos.NuevoIcono(c)
			f:SetPoint("TOPLEFT", 12 + (j - 1) * 31, -30)
			f.tex:SetTexture(muestra[j])
			c.iconos[j] = f
		end
		c:SetScript("OnClick", function(sb) if sb.clave then A.db.skin = sb.clave; A:Aplicar(); Refrescar() end end)
		c:SetScript("OnEnter", function(sb)
			local d = sb.clave and S:Def(sb.clave)
			if not d then return end
			GameTooltip:SetOwner(sb, "ANCHOR_TOP"); GameTooltip:AddLine(d.nombre or "?", 1, 0.82, 0)
			if d.desc and d.desc ~= "" then GameTooltip:AddLine(d.desc, 1, 1, 1, true) end
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", function() GameTooltip:Hide() end)
		cards[i] = c
	end
	galeria:EnableMouseWheel(true)
	galeria:SetScript("OnMouseWheel", function(_, d)
		local max = math.max(0, (math.ceil(#claves / POR) - FILAS_V) * POR)
		desde = math.max(0, math.min(max, desde - d * POR)); Refrescar()
	end)
	local yb = 50 + FILAS_V * (CH + 4) + 4
	local nuevo = T:Boton(p, "Nuevo a partir del elegido", 200, 22, "rojo"); nuevo:SetPoint("TOPLEFT", 12, -yb)
	nuevo:SetScript("OnClick", function() A:EditarSkin(nil, A.db.skin) end)
	local editar = T:Boton(p, "Editar el elegido", 150, 22); editar:SetPoint("LEFT", nuevo, "RIGHT", 6, 0)
	editar:SetScript("OnClick", function() if S.EsPropio(A.db.skin) then A:EditarSkin(tonumber(A.db.skin:sub(8))) end end)
	local borrar = T:Boton(p, "Borrar el elegido", 150, 22); borrar:SetPoint("LEFT", editar, "RIGHT", 6, 0)
	borrar:SetScript("OnClick", function()
		if S.EsPropio(A.db.skin) then S:BorrarPropio(tonumber(A.db.skin:sub(8))); A:Aplicar(); Refrescar() end
	end)
	local pista = T:Texto(p, 9, "tenue"); pista:SetPoint("LEFT", borrar, "RIGHT", 8, 0); pista:SetText("Rueda: más skins")
	yb = yb + 32
	local f1 = Co.Form(p, 12, yb, 360)
	f1:Colores("Color de acento (bordes, neón y contornos)", S.ORDEN_COLORES, function() return A.db.acento end, function(v) A.db.acento = v end)
	f1:Color("Color del brillo (cualquier color)", function() return A.db.colorBrillo end, function(c) A.db.colorBrillo = c end)
	f1:Opciones("Brillo", { { "pulso", "Late" }, { "fijo", "Fijo" } }, function() return A.db.estiloBrillo end, function(v) A.db.estiloBrillo = v end, 80)
	f1:Deslizador("Tamaño del brillo", 0.1, 0.8, 0.02, function() return A.db.tamBrillo end, function(v) A.db.tamBrillo = v end)
	f1:Deslizador("Velocidad del latido", 1, 12, 0.5, function() return A.db.velocidadPulso end, function(v) A.db.velocidadPulso = v end)
	local f2 = Co.Form(p, 390, yb, 340)
	-- las del juego y todas las de SharedMedia
	local function Medios(tipo, base, k)
		return function()
			local l, ya, LSM = {}, {}, LibStub and LibStub("LibSharedMedia-3.0", true)
			for _, x in ipairs(base) do l[#l + 1] = { x[1], x[2] }; ya[(x[k]):lower()] = true end
			for _, n in ipairs(LSM and LSM:List(tipo) or {}) do local r = LSM:Fetch(tipo, n); if r and not ya[r:lower()] then ya[r:lower()] = true; l[#l + 1] = { r, n } end end
			return l
		end
	end
	f2:Rueda("Letra de los números", Medios("font", S.FUENTES, 1), function() return A.db.fuente end, function(v) A.db.fuente = v end)
	f2:Deslizador("Tamaño de la letra", 0.7, 1.6, 0.05, function() return A.db.multLetra or 1 end, function(v) A.db.multLetra = v end)
	f2:Opciones("Contorno", { { "OUTLINE", "Fino" }, { "THICKOUTLINE", "Grueso" }, { "NONE", "Sin contorno" } },
		function() return A.db.contorno end, function(v) A.db.contorno = v end, 110)
	f2:Deslizador("Intensidad del neón", 0, 1, 0.05, function() return A.db.alfaNeon end, function(v) A.db.alfaNeon = v end)
	f2:Deslizador("Intensidad de la sombra", 0, 1, 0.05, function() return A.db.alfaSombra end, function(v) A.db.alfaSombra = v end)
	f2:Deslizador("Escala de la ventana", 0.7, 1.4, 0.05, function() return A.db.ventana.escala end,
		function(v) A.db.ventana.escala = v; if A.V.f then A.V.f:SetScale(v) end end)
	f1.alCambiar = function() A:Aplicar(); Refrescar() end
	f2.alCambiar = f1.alCambiar
	Refrescar = function()
		claves = S:Todas()
		for i, c in ipairs(cards) do
			local k = claves[desde + i]
			c.clave = k
			if k then
				local d = S:Def(k)
				c.nombre:SetText((S.EsPropio(k) and "|cffd4a017* |r" or "") .. (d.nombre or "?"))
				for _, f in ipairs(c.iconos) do S:Icono(f, 28, "esenciales", k); f.texto:SetText(""); f.cuenta:SetText(""); f.atajo:SetText(""); f.cd:Hide(); f.tex:SetDesaturated(false) end
				c.iconos[2].tex:SetDesaturated(true); c.iconos[2].texto:SetText("12")
				if k == A.db.skin then c:SetBackdropBorderColor(1, 0.82, 0, 1) else c:SetBackdropBorderColor(T:C("bordeSuave")) end
				c:Show()
			else c:Hide() end
		end
		if S.EsPropio(A.db.skin) then editar:Enable(); borrar:Enable() else editar:Disable(); borrar:Disable() end
		local d = S:Actual()
		subt:SetText("En uso: " .. (d.nombre or "?") .. (S.EsPropio(A.db.skin) and " (tuyo)" or "") .. " · los de serie no se tocan: crea uno a partir de ellos.")
		f1:Refrescar(); f2:Refrescar()
	end
	p.Refrescar = Refrescar
end

-- ================================================================= colores y textos

Pg.colores = function(p)
	Cabecera(p, "Interface\\Icons\\INV_Misc_Gem_Pearl_04", "Colores y textos", "Todos los colores del bloque. Pulsa un cuadro para elegir el color.")
	local c = function() return A.db.colores end
	local function C(f, texto, k, ayuda) f:Color(texto, function() return c()[k] end, function(v) c()[k] = v end, ayuda) end
	local f1 = Co.Form(p, 12, 52, 230)
	f1:Titulo("Iconos")
	C(f1, "Fuera de alcance", "alcance"); C(f1, "Sin maná", "mana"); C(f1, "No se puede usar", "inutil")
	C(f1, "Aura o consumible que falta", "falta"); C(f1, "Frasco o comida a punto de acabarse", "pocoTiempo"); C(f1, "Comiendo", "comiendo")
	f1:Espacio(6)
	f1:Deslizador("Decimales por debajo de (s)", 0, 10, 0.5, function() return A.db.decimales end, function(v) A.db.decimales = v end)
	f1:Deslizador("Aviso del frasco", 0, 1800, 30, function() return A.db.avisoFrasco end, function(v) A.db.avisoFrasco = v end,
		function(v) return math.floor(v / 60) .. " min " .. (v % 60) .. " s" end)
	f1:Deslizador("Aviso de la comida", 0, 1800, 30, function() return A.db.avisoComida end, function(v) A.db.avisoComida = v end,
		function(v) return math.floor(v / 60) .. " min " .. (v % 60) .. " s" end)
	f1:Deslizador("Actualizar cada (s)", 0.05, 0.5, 0.05, function() return A.db.intervalo end, function(v) A.db.intervalo = v end)
	local f2 = Co.Form(p, 260, 52, 230)
	f2:Titulo("Barras")
	C(f2, "Vida (sin color de clase)", "vida"); C(f2, "Maná", "poderMana"); C(f2, "Ira", "poderIra"); C(f2, "Foco", "poderFoco")
	C(f2, "Energía", "poderEnergia"); C(f2, "Poder rúnico", "poderRunico"); C(f2, "Primer punto de combo", "comboInicio")
	C(f2, "Último punto de combo", "comboFin"); C(f2, "Fondo de las barras", "fondoBarra")
	local tex = {}
	for _, t in ipairs(S.TEXTURAS) do tex[#tex + 1] = { t[1], t[2] } end
	f2:Opciones("Textura", tex, function() return A.db.texturaBarra end, function(v) A.db.texturaBarra = v end, 74)
	f2:Deslizador("Opacidad del fondo", 0, 1, 0.05, function() return A.db.alfaFondoBarra end, function(v) A.db.alfaFondoBarra = v end)
	local f3 = Co.Form(p, 500, 52, 230)
	f3:Titulo("Runas, tótems y lanzamiento")
	C(f3, "Runa de sangre", "runaSangre"); C(f3, "Runa profana", "runaProfana"); C(f3, "Runa de escarcha", "runaEscarcha")
	C(f3, "Runa de muerte", "runaMuerte"); C(f3, "Tótem de fuego", "totemFuego"); C(f3, "Tótem de tierra", "totemTierra")
	C(f3, "Tótem de agua", "totemAgua"); C(f3, "Tótem de aire", "totemAire")
	C(f3, "Lanzamiento", "lanzamiento", "Con «Color: Propio» en la página Barras."); C(f3, "Canalización", "canal")
	f3:Espacio(8)
	f3:Boton("Restablecer todos los colores", function()
		A.db.colores = A.Copiar(A.DEFAULTS.colores); A:Aplicar(); p.Refrescar()
	end, nil, 230)
	p.Refrescar = function() f1:Refrescar(); f2:Refrescar(); f3:Refrescar() end
	local todo = function() A:Aplicar() end
	f1.alCambiar, f2.alCambiar, f3.alCambiar = todo, todo, todo
end

-- ================================================================= barras

Pg.barras = function(p)
	Cabecera(p, "Interface\\Icons\\INV_Potion_51", "Barras", "Vida, poder, recurso de clase (combo, runas, tótems) y barra de lanzamiento.")
	local b = function() return A.db.barras end
	local c = function() return A.db.lanzamiento end
	local f1 = Co.Form(p, 12, 52, 230)
	f1:Titulo("Recursos")
	f1:Casilla("Mostrar las barras", function() return b().activo end, function(v) b().activo = v end)
	f1:Casilla("Vida", function() return b().vida end, function(v) b().vida = v end)
	f1:Casilla("Poder (maná, ira, energía...)", function() return b().poder end, function(v) b().poder = v end)
	f1:Casilla("Recurso de clase", function() return b().clase end, function(v) b().clase = v end, "Puntos de combo, runas o tótems.")
	f1:Casilla("Maná del druida en formas", function() return b().manaFormas end, function(v) b().manaFormas = v end)
	f1:Casilla("Vida del color de clase", function() return b().colorClaseVida end, function(v) b().colorClaseVida = v end)
	f1:Casilla("Segundos en runas y tótems", function() return b().textoClase end, function(v) b().textoClase = v end)
	f1:Opciones("Texto de vida", { { "porcentaje", "%" }, { "valor", "Valor" }, { "ambos", "Ambos" }, { "ninguno", "Nada" } },
		function() return b().textoVida end, function(v) b().textoVida = v end, 54)
	f1:Opciones("Texto de poder", { { "porcentaje", "%" }, { "valor", "Valor" }, { "ambos", "Ambos" }, { "ninguno", "Nada" } },
		function() return b().textoPoder end, function(v) b().textoPoder = v end, 54)
	local f2 = Co.Form(p, 260, 74, 210)
	f2:Deslizador("Alto de la vida", 4, 30, 1, function() return b().altoVida end, function(v) b().altoVida = v end)
	f2:Deslizador("Alto del poder", 4, 30, 1, function() return b().altoPoder end, function(v) b().altoPoder = v end)
	f2:Deslizador("Alto del recurso de clase", 3, 20, 1, function() return b().altoClase end, function(v) b().altoClase = v end)
	f2:Deslizador("Tamaño del texto", 7, 16, 1, function() return b().tamTexto end, function(v) b().tamTexto = v end)
	f2:Deslizador("Ancho (bloque separado)", 120, 520, 2, function() return b().ancho end, function(v) b().ancho = v end)
	local f3 = Co.Form(p, 500, 52, 230)
	f3:Titulo("Lanzamiento")
	f3:Casilla("Barra de lanzamiento", function() return c().activo end, function(v) c().activo = v end)
	f3:Casilla("Icono", function() return c().icono end, function(v) c().icono = v end)
	f3:Casilla("Tiempo", function() return c().tiempo end, function(v) c().tiempo = v end)
	f3:Casilla("Guardar su hueco", function() return c().reservar end, function(v) c().reservar = v end, "El bloque no salta al empezar y acabar cada lanzamiento.")
	f3:Casilla("Icono a la derecha", function() return c().invertir end, function(v) c().invertir = v end)
	f3:Casilla("Ocultar la de Blizzard", function() return c().ocultarBlizz end, function(v) c().ocultarBlizz = v
		if not v then A:Print("la barra de Blizzard vuelve al recargar la interfaz (/reload).") end end)
	f3:Opciones("Color", { { "morado", "Propio" }, { "acento", "Acento" } }, function() return c().color end, function(v) c().color = v end, 80)
	f3:Color("Color propio", function() return A.db.colores.lanzamiento end, function(v) A.db.colores.lanzamiento = v end)
	f3:Deslizador("Alto", 10, 32, 1, function() return c().alto end, function(v) c().alto = v end)
	f3:Deslizador("Ancho (bloque separado)", 120, 520, 2, function() return c().ancho end, function(v) c().ancho = v end)
	p.Refrescar = function() f1:Refrescar(); f2:Refrescar(); f3:Refrescar() end
	local todo = function() A:Aplicar(); p.Refrescar() end
	f1.alCambiar, f2.alCambiar, f3.alCambiar = todo, todo, todo
end

-- ================================================================= general

local SONIDOS = {
	{ "Sound\\Interface\\AuctionWindowOpen.wav", "Campana" },
	{ "Sound\\Interface\\RaidWarning.wav", "Aviso de banda" },
	{ "Sound\\Interface\\MapPing.wav", "Ping" },
	{ "Sound\\Spells\\SimonGame_Visual_GameTick.wav", "Tic" },
}

Pg.general = function(p)
	Cabecera(p, "Interface\\Icons\\INV_Misc_Gear_01", "General y alertas")
	local d = function() return A.db end
	local f1 = Co.Form(p, 12, 52, 230)
	f1:Titulo("Cuándo se ve")
	f1:Casilla("Gestor activado", function() return d().activo end, function(v) d().activo = v; if A.V.onoff then A.V.onoff() end end)
	f1:Casilla("Siempre visible con objetivo", function() return d().conObjetivo end, function(v) d().conObjetivo = v end)
	f1:Deslizador("Transparencia fuera de combate", 0, 1, 0.05, function() return d().alfaFuera end, function(v) d().alfaFuera = v end)
	f1:Titulo("Colores del icono")
	f1:Casilla("Rojo si está fuera de alcance", function() return d().colorAlcance end, function(v) d().colorAlcance = v end)
	f1:Casilla("Azul si falta maná", function() return d().colorMana end, function(v) d().colorMana = v end)
	f1:Casilla("Gris si no se puede usar", function() return d().colorUsable end, function(v) d().colorUsable = v end)
	f1:Casilla("Mostrar la reutilización global", function() return d().gcd end, function(v) d().gcd = v end)
	local f2 = Co.Form(p, 260, 52, 230)
	f2:Titulo("Alertas", "Al quedar lista una habilidad que estaba en reutilización.")
	f2:Casilla("Destello", function() return d().alertas.destello end, function(v) d().alertas.destello = v end)
	f2:Casilla("Sonido (en todas)", function() return d().alertas.sonido end, function(v) d().alertas.sonido = v end,
		"Sin marcar, solo suenan las que tengan «Sonido al quedar lista» en sus opciones.")
	f2:Casilla("Solo en combate", function() return d().alertas.soloCombate end, function(v) d().alertas.soloCombate = v end)
	f2:Opciones("Sonido", SONIDOS, function() return d().alertas.sonidoArchivo end,
		function(v) d().alertas.sonidoArchivo = v; PlaySoundFile(v) end, 112)
	local f3 = Co.Form(p, 500, 52, 230)
	f3:Titulo("Tus listas", "Son de este personaje y de su especialización activa (doble talento).")
	f3:Boton("Copiar de la otra especialización", function() A.Listas:CopiarOtraSpec(); A:Print("listas copiadas de la otra especialización.") end, nil, 230)
	f3:Boton("Restablecer todas las filas", function()
		StaticPopupDialogs["WARGAMESCDM_RESTODO"] = {
			text = "¿Volver TODAS las filas a las listas de tu clase?", button1 = YES, button2 = NO,
			timeout = 0, whileDead = 1, hideOnEscape = 1, OnAccept = function() A.Listas:Restablecer() end,
		}
		StaticPopup_Show("WARGAMESCDM_RESTODO")
	end, nil, 230)
	f3:Boton("Posiciones por defecto", function() A.Iconos:Reubicar() end, nil, 230)
	f3:Espacio(6)
	f3:Titulo("Compartir")
	f3:Opciones("Aceptar paquetes de", { { "todos", "Todos" }, { "conocidos", "Conocidos" }, { "nadie", "Nadie" } },
		function() return d().aceptar end, function(v) d().aceptar = v end, 74)
	f3:Nota("Conocidos = amigos, hermandad, grupo y banda. Nada se aplica sin que lo revises.")
	f3:Casilla("Botón en el minimapa", function() return not d().minimapa.oculto end,
		function(v) d().minimapa.oculto = not v; if A.Minimapa then A.Minimapa:Actualizar() end end)
	p.Refrescar = function() f1:Refrescar(); f2:Refrescar(); f3:Refrescar() end
	local todo = function() A:Aplicar(); p.Refrescar() end
	f1.alCambiar, f2.alCambiar, f3.alCambiar = todo, todo, todo
end

-- ================================================================= compartir: partes elegidas

local function SelectorPartes(p, x, y, partes)
	local f = Co.Form(p, x, y, 240)
	for _, k in ipairs(A.Paquetes.PARTES) do
		f:Casilla(A.Paquetes.NOMBRE_PARTE[k], function() return partes[k] end, function(v) partes[k] = v end)
	end
	f.alCambiar = function() end
	return f
end

local function NingunaParte(partes)
	for _, v in pairs(partes) do if v then return false end end
	A:Print("marca al menos una parte.")
	return true
end

Pg.compartir = function(p)
	Cabecera(p, "Interface\\Icons\\INV_Letter_15", "Importar y exportar",
		"Como en WeakAuras: un texto !WCDM:1!... que se copia y se pega. Sirve en Discord, foros o donde quieras.")
	local partes = { listas = true, aspecto = true, distribucion = true, barras = true }
	-- exportar
	local fx = Co.Form(p, 12, 52, 240)
	fx:Titulo("Exportar")
	local sel = SelectorPartes(p, 12, fx.y, partes)
	local nombre = Caja(p, 236, "Nombre (opcional)")
	nombre:SetPoint("TOPLEFT", 12, -(sel.y + 4))
	local gen = T:Boton(p, "Generar texto", 236, 26, "rojo"); gen:SetPoint("TOPLEFT", nombre, "BOTTOMLEFT", 0, -6)
	local marcoX, editX = T:Editor(p)
	marcoX:SetPoint("TOPLEFT", 268, -60); marcoX:SetWidth(468); marcoX:SetHeight(200)
	local infoX = T:Texto(p, 10, "tenue"); infoX:SetPoint("TOPLEFT", marcoX, "BOTTOMLEFT", 2, -4)
	gen:SetScript("OnClick", function()
		if NingunaParte(partes) then return end
		local texto = A.Codec.Codificar(A.Paquetes:Crear(partes, nombre:GetText()))
		editX:SetText(texto)
		editX:SetFocus(); editX:HighlightText()
		infoX:SetText(#texto .. " caracteres · Ctrl+C para copiar")
	end)
	A.V.generarExport = function() gen:Click() end
	-- importar
	local linea = p:CreateTexture(nil, "ARTWORK"); linea:SetTexture(T.WHITE); linea:SetVertexColor(T:C("bordeSuave"))
	linea:SetHeight(1); linea:SetPoint("TOPLEFT", 12, -296); linea:SetPoint("TOPRIGHT", -12, -296)
	local fi = Co.Form(p, 12, 306, 240)
	fi:Titulo("Importar", "Pega el texto (Ctrl+V) y pulsa «Leer». Verás qué trae y elegirás qué partes aplicar.")
	local leer = T:Boton(p, "Leer texto", 236, 26, "rojo"); leer:SetPoint("TOPLEFT", 12, -(fi.y + 4))
	local limpiar = T:Boton(p, "Vaciar", 236, 22); limpiar:SetPoint("TOPLEFT", leer, "BOTTOMLEFT", 0, -4)
	local marcoI, editI = T:Editor(p)
	marcoI:SetPoint("TOPLEFT", 268, -306); marcoI:SetPoint("BOTTOMRIGHT", -12, 26)
	local infoI = T:Texto(p, 10, "tenue"); infoI:SetPoint("TOPLEFT", marcoI, "BOTTOMLEFT", 2, -4)
	marcoI.alCambiar = function() local t = editI:GetText() or ""; infoI:SetText(t ~= "" and (#t .. " caracteres") or "") end
	leer:SetScript("OnClick", function()
		local paquete, err = A.Codec.Decodificar(editI:GetText())
		if not paquete then A:Print("no se pudo importar: " .. err .. "."); infoI:SetText("|cffff5040" .. err .. "|r"); return end
		if not A.Paquetes:Valido(paquete) then A:Print("el texto no trae nada que aplicar."); return end
		A:Revisar(paquete, nil, nil)
	end)
	limpiar:SetScript("OnClick", function() editI:SetText(""); editI:SetFocus() end)
	A.V.focoImportar = function() editI:SetFocus() end
	p.Refrescar = function() sel:Refrescar() end
end

-- ================================================================= enviar y publicar

Pg.enviar = function(p)
	Cabecera(p, "Interface\\Icons\\Spell_Arcane_PortalDalaran", "Enviar y publicar",
		"Modo compartir: quien tenga el addon lo recibe y revisa antes de aplicarlo (como en Wargames Macros).")
	local partes = { listas = true, aspecto = true, distribucion = true, barras = true }
	local fx = Co.Form(p, 12, 52, 240)
	fx:Titulo("Qué compartes")
	local sel = SelectorPartes(p, 12, fx.y, partes)
	local nombre = Caja(p, 236, "Nombre (opcional)")
	nombre:SetPoint("TOPLEFT", 12, -(sel.y + 4))
	local function Paquete()
		if NingunaParte(partes) then return end
		return A.Paquetes:Crear(partes, nombre:GetText())
	end
	local f2 = Co.Form(p, 280, 52, 440)
	f2:Titulo("Enviar a un jugador")
	local para = Caja(p, 230, "Nombre del personaje")
	para:SetPoint("TOPLEFT", 280, -f2.y)
	local env = T:Boton(p, "Enviar", 120, 22, "rojo"); env:SetPoint("LEFT", para, "RIGHT", 6, 0)
	env:SetScript("OnClick", function() local pq = Paquete(); if pq then A.Red:Enviar(pq, "WHISPER", para:GetText()) end end)
	para:SetScript("OnEnterPressed", function(s) s:ClearFocus(); env:Click() end)
	f2.y = f2.y + 30
	f2:Nota("O a todos los que tengan el addon en:")
	f2:Botones({
		{ "Grupo", function() local pq = Paquete(); if pq then A.Red:Enviar(pq, "PARTY") end end },
		{ "Banda", function() local pq = Paquete(); if pq then A.Red:Enviar(pq, "RAID") end end },
		{ "Hermandad", function() local pq = Paquete(); if pq then A.Red:Enviar(pq, "GUILD") end end },
	})
	f2:Espacio(10)
	f2:Titulo("Publicar en el chat", "Escribe [CDM WGM: nombre]. Quien tenga el addon lo ve como enlace y, al pulsarlo, te lo pide.")
	f2:Botones({
		{ "Hermandad", function() local pq = Paquete(); if pq then A.Red:Publicar(pq, "GUILD") end end },
		{ "Grupo", function() local pq = Paquete(); if pq then A.Red:Publicar(pq, "PARTY") end end },
		{ "Banda", function() local pq = Paquete(); if pq then A.Red:Publicar(pq, "RAID") end end },
		{ "Decir", function() local pq = Paquete(); if pq then A.Red:Publicar(pq, "SAY") end end },
	})
	f2:Espacio(10)
	f2:Titulo("¿Quién lo tiene?")
	local quien = f2:Nota("")
	f2:Boton("Buscar en hermandad y grupo", function()
		A.Red:Buscar(false)
		quien:SetText("Buscando...")
		A:Despues(3, function() p.Refrescar() end)
	end, nil, 220)
	p.Refrescar = function()
		sel:Refrescar()
		local n = A.Red:Conocidos()
		quien:SetText(#n > 0 and ("Con el addon: " .. table.concat(n, ", ")) or "Aún no se ha visto a nadie con el addon.")
	end
end

-- ================================================================= perfiles

Pg.perfiles = function(p)
	local Pf = A.Perfiles
	Cabecera(p, "Interface\\Icons\\INV_Misc_Note_02", "Perfiles",
		"Cada personaje usa el suyo: aspecto, filas, sitios y barras. Tus habilidades van por personaje y no cambian.")
	local elegido
	local lista = A.ListaSimple(p, 12, 32)
	lista:SetPoint("TOPLEFT", 12, -60); lista:SetWidth(350)
	local function Refrescar()
		local d = {}
		for _, n in ipairs(Pf:Lista()) do
			local c = Pf:Cuantos(n)
			d[#d + 1] = { n = n, texto = n, icono = "Interface\\Icons\\INV_Misc_Note_0" .. (n == Pf:Actual() and 2 or 1),
				sub = n == Pf:Actual() and "|cff55dd55en uso|r" or c > 0 and (c .. (c == 1 and " personaje" or " personajes")) or "" }
			if n == elegido then lista.elegido = #d end
		end
		if not elegido then lista.elegido = nil end
		lista:Poner(d)
	end
	lista.alElegir = function(_, d) elegido = d.n end
	local function Hacer(ok, e) if not ok and e then A:Print(e .. ".") end; Refrescar() end
	local f1 = Co.Form(p, 12, 60 + 12 * 32 + 20, 350)
	f1:Botones({
		{ "Usar", function() if elegido then Hacer(Pf:Usar(elegido)) end end, "rojo" },
		{ "Borrar", function() if elegido then local ok, e = Pf:Borrar(elegido); if ok then elegido = nil end; Hacer(ok, e) end end },
		{ "De serie", function() Pf:DeSerie(); Refrescar() end },
	})
	local f2 = Co.Form(p, 380, 52, 350)
	f2:Titulo("Perfil nuevo", "Empieza con lo que tienes ahora.")
	local nombre = Caja(p, 220, "Nombre del perfil"); nombre:SetPoint("TOPLEFT", 380, -f2.y)
	local crear = T:Boton(p, "Crear", 120, 22, "rojo"); crear:SetPoint("LEFT", nombre, "RIGHT", 6, 0)
	crear:SetScript("OnClick", function()
		local ok, e = Pf:Crear(nombre:GetText())
		if ok then elegido = Pf:Actual(); nombre:SetText(""); nombre:ClearFocus() end
		Hacer(ok, e)
	end)
	f2.y = f2.y + 40
	f2:Titulo("Compartir", "Exporta el que usas o pega uno (Ctrl+V). Entra como perfil nuevo, sin pisar los tuyos.")
	local marco, edit = T:Editor(p)
	marco:SetPoint("TOPLEFT", 380, -f2.y); marco:SetWidth(350); marco:SetHeight(200)
	local ex = T:Boton(p, "Exportar", 172, 24); ex:SetPoint("TOPLEFT", marco, "BOTTOMLEFT", 0, -6)
	ex:SetScript("OnClick", function() edit:SetText(Pf:Exportar()); edit:SetFocus(); edit:HighlightText() end)
	local im = T:Boton(p, "Importar", 172, 24, "rojo"); im:SetPoint("LEFT", ex, "RIGHT", 6, 0)
	im:SetScript("OnClick", function()
		local n, e = Pf:Importar(edit:GetText())
		if n then edit:SetText(""); edit:ClearFocus(); Pf:Usar(n); elegido = n; A:Print("perfil «" .. n .. "» importado y puesto.") end
		Hacer(n, e)
	end)
	p.Refrescar = Refrescar
end

-- ================================================================= plantillas y recibidos

Pg.plantillas = function(p)
	Cabecera(p, "Interface\\Icons\\INV_Misc_Book_09", "Plantillas y recibidos",
		"Guarda configuraciones para volver a ellas (una para banda, otra para JcJ...). Lo que te envían queda en Recibidos.")
	local partes = { listas = true, aspecto = true, distribucion = true, barras = true }
	local elegida, elegidoR
	local lp = T:Texto(p, 13, "oro", "Fonts\\MORPHEUS.TTF"); lp:SetPoint("TOPLEFT", 12, -52); lp:SetText("Plantillas")
	local lista = A.ListaSimple(p, 9, 30)
	lista:SetPoint("TOPLEFT", 10, -70); lista:SetWidth(350)
	lista.textoVacio = "Aún no tienes plantillas."
	local lr = T:Texto(p, 13, "oro", "Fonts\\MORPHEUS.TTF"); lr:SetPoint("TOPLEFT", 375, -52); lr:SetText("Recibidos")
	local listaR = A.ListaSimple(p, 9, 30)
	listaR:SetPoint("TOPLEFT", 373, -70); listaR:SetWidth(363)
	listaR.textoVacio = "Nadie te ha enviado nada todavía."
	local Refrescar

	local acc = Co.Form(p, 12, 70 + 9 * 30 + 16, 350)
	acc:Botones({
		{ "Aplicar", function() local x = elegida and A.db.plantillas[elegida]; if x then A:Revisar(x, nil, nil, true) end end, "rojo" },
		{ "Exportar", function()
			local x = elegida and A.db.plantillas[elegida]
			if x then A:MostrarTexto("Exportar «" .. (x.nombre or "?") .. "»", A.Codec.Codificar(x)) end
		end },
		{ "Borrar", function() if elegida then A.Paquetes:BorrarPlantilla(elegida); elegida = nil; lista.elegido = nil; Refrescar() end end },
	})
	acc:Espacio(4)
	acc:Nota("Guardar tu configuración actual como plantilla:", "texto")
	local nombre = Caja(p, 220, "Nombre de la plantilla")
	nombre:SetPoint("TOPLEFT", 12, -acc.y)
	local guardar = T:Boton(p, "Guardar", 126, 22, "rojo"); guardar:SetPoint("LEFT", nombre, "RIGHT", 4, 0)
	guardar:SetScript("OnClick", function()
		if A.Trim(nombre:GetText()) == "" then A:Print("ponle un nombre a la plantilla."); return end
		A.Paquetes:GuardarPlantilla(A.Paquetes:Crear(partes, nombre:GetText()))
		nombre:SetText(""); nombre:ClearFocus()
		Refrescar()
	end)

	local accR = Co.Form(p, 375, 70 + 9 * 30 + 16, 350)
	accR:Botones({
		{ "Revisar", function() local x = elegidoR and A.db.recibidos[elegidoR]; if x then A:Revisar(x.paquete, x.de, nil) end end, "rojo" },
		{ "A plantillas", function()
			local x = elegidoR and A.db.recibidos[elegidoR]
			if x then A.Paquetes:GuardarPlantilla(A.Copiar(x.paquete)); A:Print("guardado en tus plantillas."); Refrescar() end
		end },
		{ "Quitar", function() if elegidoR then table.remove(A.db.recibidos, elegidoR); elegidoR = nil; listaR.elegido = nil; Refrescar() end end },
	})

	local function Datos(x)
		local t = {}
		for _, k in ipairs(A.Paquetes.PARTES) do if x[k] then t[#t + 1] = A.Paquetes.NOMBRE_PARTE[k]:match("^(%S+)"):lower() end end
		return t
	end
	local function IconoClase(c)
		return c and ("Interface\\Icons\\" .. (({ WARRIOR = "INV_Sword_27", PALADIN = "Spell_Holy_HolyBolt", HUNTER = "INV_Weapon_Bow_07",
			ROGUE = "INV_ThrowingKnife_04", PRIEST = "Spell_Holy_PowerWordShield", DEATHKNIGHT = "Spell_Deathknight_ClassIcon",
			SHAMAN = "Spell_Nature_BloodLust", MAGE = "Spell_Frost_IceStorm", WARLOCK = "Spell_Shadow_DeathCoil", DRUID = "Ability_Druid_Maul" })[c]
			or "INV_Misc_PocketWatch_01")) or "Interface\\Icons\\INV_Misc_PocketWatch_01"
	end
	lista.alElegir = function(i) elegida = i end
	listaR.alElegir = function(i) elegidoR = i end
	Refrescar = function()
		local d = {}
		for _, x in ipairs(A.db.plantillas) do
			d[#d + 1] = { icono = IconoClase(x.clase), texto = x.nombre or "?",
				sub = A.ColorClase(x.clase) .. (A.NOMBRE_CLASE[x.clase or ""] or "?") .. "|r · " .. table.concat(Datos(x), ", ") }
		end
		lista:Poner(d)
		local r = {}
		for _, x in ipairs(A.db.recibidos) do
			r[#r + 1] = { icono = IconoClase(x.paquete and x.paquete.clase), texto = (x.paquete and x.paquete.nombre or "?"),
				sub = "de " .. (x.de or "?") .. (x.cuando and date(" · %d/%m %H:%M", x.cuando) or "") }
		end
		listaR:Poner(r)
	end
	p.Refrescar = Refrescar
end
