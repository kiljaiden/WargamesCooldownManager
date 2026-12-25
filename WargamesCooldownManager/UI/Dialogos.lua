--[[ Wargames Cooldown Manager - UI/Dialogos.lua
     · Revisar: lo que llega de otro jugador, de un texto importado o de una plantilla se revisa antes de
       aplicarlo: qué trae, de qué clase es y qué partes quieres. Nada se aplica solo.
     · Editor de distribuciones propias (iconos por fila, orden, laterales, repartir) con vista previa.
     · Ventanita para copiar un texto exportado.
     Creado por Don Arequipa - Líder de la Comunidad Wargames. ]]
local _, ns = ...
local A = ns.A
local T, Co, Di = A.Tema, A.Controles, A.Dist

local function Ventanita(nombre, w, h, titulo)
	local f = CreateFrame("Frame", nombre, UIParent)
	f:SetWidth(w); f:SetHeight(h); f:SetPoint("CENTER")
	f:SetFrameStrata("DIALOG"); f:SetToplevel(true); f:SetClampedToScreen(true)
	f:EnableMouse(true); f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	T:Panel(f, "fondo", "borde", 0.98)
	f.titulo = T:Texto(f, 17, "oro", "Fonts\\MORPHEUS.TTF"); f.titulo:SetPoint("TOPLEFT", 14, -12); f.titulo:SetText(titulo)
	local x = T:Boton(f, "X", 22, 22); x:SetPoint("TOPRIGHT", -10, -10); x:SetScript("OnClick", function() f:Hide() end)
	f.cerrar = x
	tinsert(UISpecialFrames, nombre)
	f:Hide()
	return f
end

-- ---------------------------------------------------------------- revisar

local rev
local function CrearRevisar()
	rev = Ventanita("WargamesCDMRevisar", 480, 380, "Revisar configuración")
	rev.nombre = T:Texto(rev, 15, "oro"); rev.nombre:SetPoint("TOPLEFT", 16, -42); rev.nombre:SetWidth(450)
	rev.origen = T:Texto(rev, 11, "tenue"); rev.origen:SetPoint("TOPLEFT", rev.nombre, "BOTTOMLEFT", 0, -4); rev.origen:SetWidth(450)
	rev.desc = T:Texto(rev, 11); rev.desc:SetPoint("TOPLEFT", rev.origen, "BOTTOMLEFT", 0, -10); rev.desc:SetWidth(450)
	rev.desc:SetSpacing(3)
	rev.aviso = T:Texto(rev, 11, "aviso"); rev.aviso:SetWidth(450)
	rev.partes = {}
	rev.casillas = {}
	local ft = T:Texto(rev, 12, "oro"); ft:SetText("Qué quieres aplicar")
	rev.lQue = ft
	for i, k in ipairs(A.Paquetes.PARTES) do
		local c = T:Casilla(rev, 22)
		c.txt = T:Texto(c, 11); c.txt:SetPoint("LEFT", c, "RIGHT", 2, 1); c.txt:SetText(A.Paquetes.NOMBRE_PARTE[k])
		c:SetScript("OnClick", function(s) rev.partes[k] = s:GetChecked() and true or false end)
		rev.casillas[k] = c
	end
	local apl = T:Boton(rev, "Aplicar", 140, 26, "rojo"); apl:SetPoint("BOTTOMLEFT", 14, 14)
	local pla = T:Boton(rev, "Guardar como plantilla", 170, 26); pla:SetPoint("LEFT", apl, "RIGHT", 6, 0)
	local no = T:Boton(rev, "Rechazar", 120, 26); no:SetPoint("LEFT", pla, "RIGHT", 6, 0)
	rev.botonNo = no
	apl:SetScript("OnClick", function()
		local nada = true
		for _, v in pairs(rev.partes) do if v then nada = false end end
		if nada then A:Print("marca al menos una parte."); return end
		local ok, hecho = A.Paquetes:Aplicar(rev.p, rev.partes)
		if ok then
			A:Print("aplicado: " .. table.concat(hecho, ", ") .. ".")
			if rev.de and rev.id then A.Red:Responder(rev.de, rev.id, true) end
			rev.de, rev.id = nil, nil
			rev:Hide()
		end
	end)
	pla:SetScript("OnClick", function()
		A.Paquetes:GuardarPlantilla(A.Copiar(rev.p))
		A:Print("«" .. (rev.p.nombre or "?") .. "» guardado en tus plantillas.")
		if rev.de and rev.id then A.Red:Responder(rev.de, rev.id, true) end
		rev.de, rev.id = nil, nil
		rev:Hide()
		if A.RefrescarVentana then A:RefrescarVentana() end
	end)
	no:SetScript("OnClick", function()
		if rev.de and rev.id then A.Red:Responder(rev.de, rev.id, false) end
		rev.de, rev.id = nil, nil
		rev:Hide()
	end)
end

-- de = quien lo envía (nil si es un texto o una plantilla), id = para contestarle
function A:Revisar(p, de, id, esPlantilla)
	if not rev then CrearRevisar() end
	if rev:IsShown() and rev.de and rev.id and (rev.de ~= de or rev.id ~= id) then
		-- había otro pendiente: queda en Recibidos
		rev.de, rev.id = nil, nil
	end
	rev.p, rev.de, rev.id = p, de, id
	rev.titulo:SetText(esPlantilla and "Aplicar plantilla" or (de and "Te comparten una configuración" or "Importar configuración"))
	rev.nombre:SetText(p.nombre or "Sin nombre")
	local origen = {}
	if de then origen[#origen + 1] = "Enviado por " .. de end
	if p.autor and p.autor ~= de then origen[#origen + 1] = "creado por " .. p.autor end
	if p.clase then origen[#origen + 1] = A.ColorClase(p.clase) .. (A.NOMBRE_CLASE[p.clase] or p.clase) .. "|r" end
	if p.fecha then origen[#origen + 1] = date("%d/%m/%Y", p.fecha) end
	if p.version then origen[#origen + 1] = "versión " .. p.version end
	rev.origen:SetText(table.concat(origen, " · "))
	rev.desc:SetText(table.concat(A.Paquetes:Describir(p), "\n"))
	local aviso = ""
	if p.listas and p.clase and p.clase ~= A.Clase() then
		aviso = "Las habilidades son de " .. (A.NOMBRE_CLASE[p.clase] or p.clase) .. " y tú eres " .. (A.NOMBRE_CLASE[A.Clase()] or "?") ..
			": reemplazarían tus listas y las que no conozcas no se verán. Puedes desmarcarlas y quedarte con el resto."
	elseif p.listas then
		aviso = "Las habilidades reemplazan las listas de tu especialización actual (" .. A.Spec() .. ")."
	end
	rev.aviso:SetText(aviso)
	rev.aviso:ClearAllPoints(); rev.aviso:SetPoint("TOPLEFT", rev.desc, "BOTTOMLEFT", 0, -10)
	rev.lQue:ClearAllPoints(); rev.lQue:SetPoint("TOPLEFT", rev.aviso, "BOTTOMLEFT", 0, aviso ~= "" and -12 or 0)
	local tiene = A.Paquetes:Tiene(p)
	local y = 0
	for _, k in ipairs(A.Paquetes.PARTES) do
		local c = rev.casillas[k]
		if tiene[k] then
			rev.partes[k] = not (k == "listas" and p.clase and p.clase ~= A.Clase())
			c:SetChecked(rev.partes[k])
			c:ClearAllPoints(); c:SetPoint("TOPLEFT", rev.lQue, "BOTTOMLEFT", -3, -4 - y)
			y = y + 22
			c:Show()
		else
			rev.partes[k] = false
			c:Hide()
		end
	end
	rev.botonNo.texto:SetText(de and "Rechazar" or "Cerrar")
	rev:Show()
	rev:Raise()
end

-- ---------------------------------------------------------------- texto exportado

local caja
function A:MostrarTexto(titulo, texto)
	if not caja then
		caja = Ventanita("WargamesCDMTexto", 520, 300, "")
		local marco, edit = T:Editor(caja)
		marco:SetPoint("TOPLEFT", 14, -42); marco:SetPoint("BOTTOMRIGHT", -14, 40)
		caja.edit = edit
		local info = T:Texto(caja, 10, "tenue"); info:SetPoint("BOTTOMLEFT", 16, 16)
		caja.info = info
		local sel = T:Boton(caja, "Seleccionar todo", 140, 24, "rojo"); sel:SetPoint("BOTTOMRIGHT", -14, 10)
		sel:SetScript("OnClick", function() edit:SetFocus(); edit:HighlightText() end)
	end
	caja.titulo:SetText(titulo)
	caja.edit:SetText(texto)
	caja.info:SetText(#texto .. " caracteres · Ctrl+C para copiar")
	caja:Show()
	caja.edit:SetFocus(); caja.edit:HighlightText()
end

function A:AbrirImportar()
	A:Abrir("compartir")
	if A.V.focoImportar then A.V.focoImportar() end
end

function A:AbrirExportar()
	A:Abrir("compartir")
	if A.V.generarExport then A.V.generarExport() end
end

-- ---------------------------------------------------------------- editor de distribuciones

local ed, datos, indiceEd
local NOMBRE_ORDEN = { barras = "Barras (recursos y lanzamiento)" }

local function PintarEditor()
	if not ed then return end
	ed.form:Refrescar()
	for i, b in ipairs(ed.orden) do
		local g = datos.order[i]
		if g then b.txt:SetText(i .. ". " .. (NOMBRE_ORDEN[g] or A.NOMBRE_FILA[g])); b:Show() else b:Hide() end
	end
	A.Diagrama(ed.vista, datos, 200, 170)
end

local function CrearEditor()
	ed = Ventanita("WargamesCDMEditorDist", 560, 470, "Distribución propia")
	local lN = T:Texto(ed, 11); lN:SetPoint("TOPLEFT", 16, -42); lN:SetText("Nombre")
	ed.nombre = T:Caja(ed, 220, 22); ed.nombre:SetPoint("TOPLEFT", lN, "BOTTOMLEFT", -2, -3); ed.nombre:SetMaxLetters(30)
	local f = Co.Form(ed, 16, 96, 250)
	for _, g in ipairs(A.FILAS) do
		f:Deslizador("Iconos por fila: " .. A.NOMBRE_FILA[g], 1, 16, 1, function() return datos and datos.across[g] end,
			function(v) if datos then datos.across[g] = v end end)
	end
	f:Casilla("Utilidad a los lados de las barras", function() return datos and datos.sides end, function(v) datos.sides = v end)
	f:Casilla("Repartir a lo ancho", function() return datos and datos.justify end, function(v) datos.justify = v end)
	f.alCambiar = function() A.Diagrama(ed.vista, datos, 200, 170) end
	ed.form = f
	-- orden
	local lO = T:Texto(ed, 12, "oro"); lO:SetPoint("TOPLEFT", 290, -42); lO:SetText("Orden de arriba abajo")
	ed.orden = {}
	for i = 1, 7 do
		local b = CreateFrame("Frame", nil, ed)
		b:SetWidth(250); b:SetHeight(22); b:SetPoint("TOPLEFT", 290, -60 - (i - 1) * 24)
		T:Panel(b, "panel2", "bordeSuave", 0.8)
		b.txt = T:Texto(b, 11); b.txt:SetPoint("LEFT", 6, 0)
		local up = Co.Chip(b, "^", 22, 18); up:SetPoint("RIGHT", -28, 0)
		local dn = Co.Chip(b, "v", 22, 18); dn:SetPoint("RIGHT", -3, 0)
		up:SetScript("OnClick", function() if i > 1 then datos.order[i], datos.order[i - 1] = datos.order[i - 1], datos.order[i]; PintarEditor() end end)
		dn:SetScript("OnClick", function() if datos.order[i + 1] then datos.order[i], datos.order[i + 1] = datos.order[i + 1], datos.order[i]; PintarEditor() end end)
		ed.orden[i] = b
	end
	local lV = T:Texto(ed, 12, "oro"); lV:SetPoint("TOPLEFT", 290, -238); lV:SetText("Vista previa")
	ed.vista = CreateFrame("Frame", nil, ed)
	ed.vista:SetWidth(200); ed.vista:SetHeight(170); ed.vista:SetPoint("TOPLEFT", 290, -256)
	T:Panel(ed.vista, "fondo", "bordeSuave", 0.9)
	local ok = T:Boton(ed, "Guardar y usar", 150, 26, "rojo"); ok:SetPoint("BOTTOMRIGHT", -14, 14)
	local cancel = T:Boton(ed, "Cancelar", 100, 26); cancel:SetPoint("RIGHT", ok, "LEFT", -6, 0)
	cancel:SetScript("OnClick", function() ed:Hide() end)
	ok:SetScript("OnClick", function()
		local n = A.Trim(ed.nombre:GetText())
		if n == "" then A:Print("ponle un nombre a la distribución."); return end
		datos.nombre = n
		A.db.distribucion = Di:Guardar(indiceEd, datos)
		A:Aplicar()
		ed:Hide()
		if A.RefrescarVentana then A:RefrescarVentana() end
	end)
end

-- indice = distribución propia a editar (nil = nueva); base = clave de la que copiar
function A:EditarDistribucion(indice, base)
	if not ed then CrearEditor() end
	indiceEd = indice
	datos = Di:CopiaEditable(indice and ("propia:" .. indice) or base)
	ed.nombre:SetText(indice and (datos.nombre or "") or ((datos.nombre or "Nueva") .. " (mía)"))
	ed.titulo:SetText(indice and "Editar distribución" or "Nueva distribución")
	ed:Show()
	PintarEditor()
end

-- ---------------------------------------------------------------- editor de skins

local sed, skin, indiceSkin
local function VistaSkin()
	if not sed then return end
	local clave = "__vista"
	A.Skins.LISTA[clave] = skin
	for i, f in ipairs(sed.iconos) do
		A.Skins:Icono(f, i == 1 and 48 or 36, "esenciales", clave)
		f.texto:SetText(i == 2 and "8" or ""); f.cuenta:SetText(""); f.atajo:SetText(""); f.cd:Hide()
		f.tex:SetDesaturated(i == 2)
	end
	A.Skins.LISTA[clave] = nil
	sed.form:Refrescar()
end

local function CrearEditorSkin()
	sed = Ventanita("WargamesCDMEditorSkin", 560, 560, "Skin propio")
	local f = Co.Form(sed, 16, 42, 300)
	f:CajaTexto("Nombre", function() return skin and skin.nombre end, function(v) skin.nombre = A.Trim(v):sub(1, 30) end, 260)
	f:CajaTexto("Descripción", function() return skin and skin.desc end, function(v) skin.desc = A.Trim(v):sub(1, 120) end, 300)
	f:Opciones("Borde", { { "pixel", "Fino" }, { "doble", "Doble" }, { "blizz", "Clásico" }, { "ninguno", "Sin borde" } },
		function() return skin and skin.borde end, function(v) skin.borde = v end, 72)
	f:Deslizador("Grosor del borde", 1, 6, 1, function() return skin and skin.grosor end, function(v) skin.grosor = v end)
	f:Opciones("Color del borde", { { "negro", "Negro" }, { "acento", "Acento" }, { "clase", "Clase" }, { "propio", "Propio" } },
		function() return skin and (type(skin.colorBorde) == "table" and "propio" or skin.colorBorde) end,
		function(v) if v == "propio" then if type(skin.colorBorde) ~= "table" then skin.colorBorde = { 0.62, 0.46, 0.22 } end else skin.colorBorde = v end end, 72)
	f:Color("Color propio del borde", function() return skin and type(skin.colorBorde) == "table" and skin.colorBorde or { 0.62, 0.46, 0.22 } end,
		function(c) skin.colorBorde = c end)
	f:Deslizador("Opacidad del fondo", 0, 1, 0.05, function() return skin and skin.fondo end, function(v) skin.fondo = v end)
	f:Deslizador("Recorte del icono", 0, 0.25, 0.01, function() return skin and skin.zoom end, function(v) skin.zoom = v end)
	f:Casilla("Brillo de cristal", function() return skin and skin.cristal end, function(v) skin.cristal = v end)
	f:Casilla("Sombra", function() return skin and skin.sombra end, function(v) skin.sombra = v end)
	f:Casilla("Sombra profunda", function() return skin and skin.sombraFuerte end, function(v) skin.sombraFuerte = v end)
	f:Casilla("Halo de neón (color de acento)", function() return skin and skin.neon end, function(v) skin.neon = v end)
	f:Opciones("Barras", { { "cristal", "Cristal" }, { "plano", "Planas" }, { "dividido", "Divididas" } },
		function() return skin and skin.barras end, function(v) skin.barras = v end, 72)
	f.alCambiar = VistaSkin
	sed.form = f
	local lV = T:Texto(sed, 12, "oro"); lV:SetPoint("TOPLEFT", 350, -46); lV:SetText("Vista previa")
	local vista = CreateFrame("Frame", nil, sed)
	vista:SetWidth(190); vista:SetHeight(150); vista:SetPoint("TOPLEFT", 350, -64)
	T:Panel(vista, "fondo", "bordeSuave", 0.9)
	sed.iconos = {}
	local tex = { "Interface\\Icons\\Spell_Holy_HolyBolt", "Interface\\Icons\\Ability_Warrior_Charge", "Interface\\Icons\\Spell_Fire_FlameBolt" }
	for i = 1, 3 do
		local ic = A.Iconos.NuevoIcono(vista)
		ic.tex:SetTexture(tex[i])
		if i == 1 then ic:SetPoint("TOP", 0, -16) else ic:SetPoint("TOP", (i == 2 and -24 or 24), -82) end
		sed.iconos[i] = ic
	end
	local ok = T:Boton(sed, "Guardar y usar", 150, 26, "rojo"); ok:SetPoint("BOTTOMRIGHT", -14, 14)
	local cancel = T:Boton(sed, "Cancelar", 100, 26); cancel:SetPoint("RIGHT", ok, "LEFT", -6, 0)
	cancel:SetScript("OnClick", function() sed:Hide() end)
	ok:SetScript("OnClick", function()
		if A.Trim(skin.nombre or "") == "" then A:Print("ponle un nombre al skin."); return end
		A.db.skin = A.Skins:GuardarPropio(indiceSkin, skin)
		A:Aplicar()
		sed:Hide()
		if A.RefrescarVentana then A:RefrescarVentana() end
	end)
end

-- indice = skin propio a editar (nil = nuevo); base = clave de la que copiar
function A:EditarSkin(indice, base)
	if not sed then CrearEditorSkin() end
	indiceSkin = indice
	skin = A.Skins:Copia(indice and ("propio:" .. indice) or base)
	if not indice then skin.nombre = (skin.nombre or "Skin") .. " (mío)" end
	sed.titulo:SetText(indice and "Editar skin" or "Nuevo skin")
	sed:Show()
	VistaSkin()
end
