--[[ Wargames Cooldown Manager - Data/Procs.lua
     Procs de clase y comunes, abalorios con proc (con su reutilización interna), ranuras y consumibles.
     Todo se compara por NOMBRE localizado del beneficio: vale para cualquier rango e idioma. ]]
local _, ns = ...
local A = ns.A
A.Datos = A.Datos or {}
local C = A.Datos
C.ClassProcs = {
    DEATHKNIGHT = {
        51124, -- Maquina de matar
        59052, -- Niebla helada (Escarcha)
        66803, -- Desolacion
        53365, -- Fuerza profana (runa del Cruzado caido)
        50421, -- Olor a sangre
    },
    DRUID = {
        48517, -- Eclipse (solar)
        48518, -- Eclipse (lunar)
        16870, -- Lanzamiento libre (Augurio de claridad)
        16886, -- Gracia de la Naturaleza
        69369, -- Presteza del depredador
        48391, -- Frenesi de lechucico
    },
    HUNTER = {
        56453, -- Bloquear y cargar
        53220, -- Disparo firme mejorado
        35099, -- Matanza rapida
        34503, -- Exponer debilidad
        64420, -- Entrenamiento de francotirador
    },
    MAGE = {
        48108, -- Buena racha
        44401, -- Tromba de misiles
        57761, -- Bola de Fuego! (Congelacion cerebral)
        74396, -- Dedos de Escarcha
        54741, -- Iniciador de fuego
        64343, -- Impacto
        12536, -- Lanzamiento libre
    },
    PALADIN = {
        59578, -- El arte de la guerra
        54149, -- Infusion de Luz
        31834, -- Gracia de la Luz
        53672, -- Infusion de Luz (rango 1)
        54153, -- Sentencias de los puros
    },
    PRIEST = {
        33151, -- Oleada de Luz
        63734, -- Serendipia
        59888, -- Tiempo prestado
        63725, -- Concentracion sagrada
        15258, -- Tejido de las Sombras
    },
    ROGUE = {
        58427, -- Sobrematar
        31665, -- Maestro de la sutileza
        51662, -- Hambre de sangre
    },
    SHAMAN = {
        53817, -- Arma de voragine
        16246, -- Lanzamiento libre (Enfoque elemental)
        53390, -- Maremotos
        30823, -- Ira del chaman
    },
    WARLOCK = {
        17941, -- Trance de las Sombras
        34936, -- Latigazo
        47383, -- Nucleo de magma
        71165, -- Nucleo de magma (rango 3)
        63167, -- Aniquilacion
        47283, -- Diablillo potenciado
        54277, -- Explosion de humo
        64371, -- Erradicacion
        63244, -- Piroclasma
    },
    WARRIOR = {
        52437, -- Muerte subita
        60503, -- Sabor a sangre
        50227, -- Espada y tabla
        46916, -- Embate! (Oleada de sangre)
        12964, -- Ira desatada
    },
}

C.CommonProcs = {
    2825,  -- Ansia de sangre
    32182, -- Heroismo
    59620, -- Rabiar (encantamiento de arma)
    59626, -- Magia negra (encantamiento de arma)
    55637, -- Tejido de luz (bordado de sastreria)
    55775, -- Guardia de espada (bordado de sastreria)
    55767, -- Resplandor oscuro (bordado de sastreria)
    54758, -- Aceleradores de hipervelocidad
    28093, -- Mangosta
    64440, -- Resguardo de hojas
    10060, -- Infusion de poder
    49016, -- Histeria
    57933, -- Secretos del oficio
    54646, -- Enfocar magia
}

-- Abalorios y anillos con proc. Datos de 3.3.5a (los mismos que usan los accesorios de cooldowns de este cliente).
local P = {}
local function Add(items, buffs, icd)
    if type(items) ~= "table" then items = { items } end
    if type(buffs) ~= "table" then buffs = { buffs } end
    for _, item in ipairs(items) do
        local e = P[item]
        if not e then e = { buffs = {}, icd = icd }; P[item] = e end
        for _, b in ipairs(buffs) do e.buffs[#e.buffs + 1] = b end
    end
end

-- Ciudadela de la Corona de Hielo
Add(50362, { 71484, 71485, 71486, 71487, 71491, 71492 }, 105) -- Voluntad del Libramorte
Add(50363, { 71556, 71557, 71558, 71559, 71560, 71561 }, 105) -- Voluntad del Libramorte (heroico)
Add(50353, 71601, 45)   -- Objeto extrano desprendido
Add(50348, 71644, 45)   -- Objeto extrano desprendido (heroico)
Add(50360, 71605, 90)   -- Filacteria del Exanime innominado
Add(50365, 71636, 90)   -- Filacteria del Exanime innominado (heroico)
Add(50342, 71401, 45)   -- Calavera con colmillos susurrante
Add(50343, 71541, 45)   -- Calavera con colmillos susurrante (heroico)
Add(50198, 71403, 45)   -- Escorpion con agujas incrustadas
Add(50359, 71610, 45)   -- Abaco de Althor
Add(50366, 71641, 45)   -- Abaco de Althor (heroico)
Add(50352, 71633, 30)   -- Moneda de lengua de cadaver
Add(50349, 71639, 30)   -- Moneda de lengua de cadaver (heroico)
Add(50358, 71584, 45)   -- Polvo lunar purificado
Add(50340, 71570, 0)    -- Catalejo de Muradin (se acumula)
Add(50345, 71572, 0)    -- Catalejo de Muradin (heroico)
Add(50355, 71396, 0)    -- Ficha de guerra de Herkuml (se acumula)
Add({ 50398, 50397 }, 72416, 60) -- anillos de reputacion del Veredicto Cinereo
Add({ 50402, 50401 }, 72412, 60)
Add({ 50399, 50400 }, 72418, 60)
Add({ 50404, 50403 }, 72414, 60)
-- Sagrario Rubi
Add(54569, 75458, 45)   -- Escama Crepuscular afilada
Add(54590, 75456, 45)   -- Escama Crepuscular afilada (heroico)
Add(54572, 75466, 45)   -- Escama Crepuscular carbonizada
Add(54588, 75473, 45)   -- Escama Crepuscular carbonizada (heroico)
-- Prueba del Cruzado
Add({ 47303, 47115 }, { 67703, 67708 }, 45) -- Eleccion / Veredicto de la muerte
Add({ 47464, 47131 }, { 67772, 67773 }, 45) -- Eleccion / Veredicto de la muerte (heroico)
Add(47213, 67669, 45)   -- Runa abisal
Add(47214, 67671, 45)   -- Estandarte de victoria
-- Ulduar
Add(45518, 64713, 45)   -- Fulgor de los cielos
Add(45609, 64772, 45)   -- Estela de cometa
Add(46038, 65024, 45)   -- Materia oscura
Add(45522, 64790, 45)   -- Sangre del dios antiguo
Add(45931, 65019, 45)   -- Piedra runica de Mjolnir
Add(45490, 64741, 45)   -- Suplica de Pandora
Add(45286, 65014, 45)   -- Infusor de pirita
Add(45929, 65003, 45)   -- Recuerdo de Sif
Add(45507, 64765, 45)   -- El corazon del general
Add(46017, 64411, 45)   -- Val'anyr
Add(45866, 65004, 45)   -- Piedra de enfoque elemental
-- Naxxramas, Sagrario Obsidiana, Ojo de la Eternidad y mazmorras
Add({ 44914, 40684, 49074 }, 60065, 45) -- Espejo de la verdad y equivalentes
Add({ 44912, 40682, 49706 }, 60064, 45) -- Reloj de sol de los exiliados y equivalentes
Add({ 40685, 49078 }, 60062, 45)        -- Huevo de esencia mortal
Add(40373, 60488, 15)   -- Extracto de poder necromantico
Add(40371, 60443, 45)   -- Insignia de bandido
Add(42990, 60203, 45)   -- Carta de la Luna Negra: Muerte
Add(40255, 60494, 45)   -- Maldicion agonizante
Add(39229, 60492, 45)   -- Abrazo de la arana
Add(40258, 60530, 45)   -- Talisman de premeditacion
Add(40256, 60437, 45)   -- Peaje sombrio
Add(40382, 60538, 45)   -- Alma de los muertos
Add(40432, 60486, 0)    -- Ilustracion del Alma de dragon (se acumula)
Add(40431, 60314, 0)    -- Furia de los cinco vuelos (se acumula)
Add(37835, 49623, 45)   -- Campana de Je'Tze
Add(43573, 58904, 45)   -- Lagrimas de angustia amarga
Add(37220, 60218, 45)   -- Esencia de gasa
Add(37660, 60479, 45)   -- Ascua de forja
Add(37390, 60302, 45)   -- Piedra de afilar de meteorito
Add(37264, 60483, 45)   -- Pendulo de corrientes teluricas
Add(37657, 60520, 45)   -- Chispa de vida
Add(37064, 60307, 45)   -- Vestigio de Haldor
Add(38675, 52424, 45)   -- Sello de la Hermandad oscura
Add(38674, 52419, 30)   -- Amuleto del cosechador de almas
Add(38358, 51353, 10)   -- Revitalizador arcano
Add(38359, 51348, 10)   -- Reductor de repeticiones goblin
Add({ 45131, 45219 }, 63250, 45)        -- Furia del justador
Add({ 44253, 44254, 44255, 42987 }, { 60229, 60233, 60234, 60235 }, 45) -- Carta de la Luna Negra: Grandeza

C.ItemProcs = P

-- Ranuras de equipo que se pueden vigilar. always = se muestra aunque el objeto no tenga uso ni proc conocido.
C.ItemSlots = {
    { slot = 13, always = true }, -- abalorio 1
    { slot = 14, always = true }, -- abalorio 2
    { slot = 10 },                -- manos (aceleradores, cohetes)
    { slot = 6 },                 -- cintura (granada de fragmentacion)
    { slot = 15 },                -- espalda (paracaidas)
    { slot = 8 },                 -- pies (propulsores de nitro)
    { slot = 11 },                -- anillo 1
    { slot = 12 },                -- anillo 2
    { slot = 16 },                -- mano principal
}
C.ItemSlotDefaults = { 13, 14, 10, 6, 11, 12 }

-- Consumibles sugeridos en la fila de objetos (solo aparecen si los llevas encima o estan en reutilizacion)
C.ItemSuggestions = {
    40211, -- Pocion de velocidad
    40212, -- Pocion de magia salvaje
    40093, -- Pocion indestructible
    33447, -- Pocion de sanacion runica
    33448, -- Pocion de mana runica
    41119, -- Bomba de saronita
    42641, -- Carga de zapador termico global
    36892, -- Piedra de salud (vil)
    5512,  -- Piedra de salud
}
