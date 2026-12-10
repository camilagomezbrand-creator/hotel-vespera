-- Catálogo de anomalías: cada ficha del Archivo.
-- Para agregar una anomalía nueva: copia una entrada, cambia el id y el texto, y elige un "kind"
-- (la forma en que cambia el hotel, programada en server/AnomalyKinds.luau).
--
-- Campos:
--   category  : Objeto, Huesped, Luz, Sonido, Espacio, Intruso
--   rarity    : Comun, PocoComun, Rara, Epica, Legendaria (decide qué tan seguido sale)
--   point     : tipo de "punto de anomalía" del mapa donde puede aparecer
--   kind      : efecto (ver AnomalyKinds)
--   fix       : texto del botón para arreglarla (nil = basta con reportarla)
--   fixTime   : segundos que hay que mantener el botón
--   tier      : nivel de fantasmas necesario (sube con el cargo más alto del equipo)
--   chaser    : true si persigue (se quita en Modo tranquilo)
--   flashlight: true si hay que tener la linterna encendida para arreglarla
--   special   : "anger" / "complaint" / "desk" = no sale al azar, la crea otro sistema

local Catalog = {}

Catalog.categories = {
	{ id = "Objeto", name = "Objeto", icon = "🖼️" },
	{ id = "Huesped", name = "Huésped", icon = "🧍" },
	{ id = "Luz", name = "Luz", icon = "💡" },
	{ id = "Sonido", name = "Sonido", icon = "🔊" },
	{ id = "Espacio", name = "Espacio", icon = "🚪" },
	{ id = "Intruso", name = "Intruso", icon = "👻" },
}

Catalog.list = {
	-- 🖼️ OBJETO
	{
		id = "cuadro_torcido",
		name = "Cuadro torcido",
		category = "Objeto",
		rarity = "Comun",
		point = "Painting",
		kind = "Tilt",
		fix = "Enderezar el cuadro",
		fixTime = 2,
		tier = 1,
		text = "Nadie lo tocó. Nadie admite haberlo tocado.",
	},
	{
		id = "retrato_verde",
		name = "El retrato que brilla",
		category = "Objeto",
		rarity = "PocoComun",
		point = "Painting",
		kind = "PaintingGlow",
		fix = "Cubrir el cuadro",
		fixTime = 3,
		tier = 1,
		text = "Brilla con una luz verde que no viene de ningún lado.",
	},
	{
		id = "planta_roja",
		name = "Planta de plástico rojo",
		category = "Objeto",
		rarity = "Comun",
		point = "Plant",
		kind = "Recolor",
		fix = "Cambiar la planta",
		fixTime = 3,
		tier = 1,
		text = "Ayer era un helecho. Hoy es de plástico y está tibia.",
	},
	{
		id = "maleta_extra",
		name = "Maleta de más",
		category = "Objeto",
		rarity = "Comun",
		point = "ExtraSpot",
		kind = "ExtraSuitcase",
		fix = "Llevar a objetos perdidos",
		fixTime = 3,
		tier = 1,
		text = "Nadie la trajo. Tiene una etiqueta: 'Hab. 113'.",
	},
	{
		id = "carrito_movido",
		name = "El carrito que camina",
		category = "Objeto",
		rarity = "Comun",
		point = "Cart",
		kind = "Move",
		fix = "Regresar el carrito",
		fixTime = 3,
		tier = 1,
		text = "Los carritos no tienen motor. Este sí tiene ganas.",
	},
	{
		id = "reloj_13",
		name = "Las 13 en punto",
		category = "Objeto",
		rarity = "PocoComun",
		point = "Clock",
		kind = "ClockWrong",
		fix = "Ajustar el reloj",
		fixTime = 3,
		tier = 1,
		text = "El reloj del lobby marca una hora que no existe.",
	},
	{
		id = "sillon_desaparecido",
		name = "El sillón que no está",
		category = "Objeto",
		rarity = "Comun",
		point = "Prop",
		kind = "Vanish",
		fix = "Traer el mueble de vuelta",
		fixTime = 3,
		tier = 1,
		text = "Queda la marca en la alfombra. El mueble, no.",
	},
	{
		id = "puerta_abierta",
		name = "Puerta entreabierta",
		category = "Objeto",
		rarity = "Comun",
		point = "Door",
		kind = "DoorOpen",
		fix = "Cerrar la puerta",
		fixTime = 2,
		tier = 1,
		text = "Sale una luz verde. Mejor no mirar adentro.",
	},
	-- 💡 LUZ
	{
		id = "lampara_apagada",
		name = "Lámpara apagada",
		category = "Luz",
		rarity = "Comun",
		point = "Lamp",
		kind = "LightOff",
		fix = "Encender la lámpara",
		fixTime = 2,
		tier = 1,
		text = "Se apaga justo cuando la miras.",
	},
	{
		id = "luz_verde",
		name = "Luz de anomalía",
		category = "Luz",
		rarity = "PocoComun",
		point = "Lamp",
		kind = "LightGreen",
		fix = "Cambiar el foco",
		fixTime = 3,
		tier = 1,
		text = "Verde neón. Ningún foco del hotel es de ese color.",
	},
	{
		id = "lampara_parpadea",
		name = "La lámpara nerviosa",
		category = "Luz",
		rarity = "Comun",
		point = "Lamp",
		kind = "Flicker",
		fix = "Ajustar el foco",
		fixTime = 2,
		tier = 1,
		text = "Parpadea en código Morse. Dice 'HOLA'.",
	},
	-- 🔊 SONIDO
	{
		id = "telefono_suena",
		name = "Teléfono desconectado",
		category = "Sonido",
		rarity = "PocoComun",
		point = "Phone",
		kind = "PhoneRing",
		fix = "Colgar el teléfono",
		fixTime = 2,
		tier = 1,
		text = "Suena aunque el cable está cortado. Quien llama respira.",
	},
	{
		id = "risa_ducto",
		name = "Risa en el ducto",
		category = "Sonido",
		rarity = "PocoComun",
		point = "Vent",
		kind = "VentLaugh",
		fix = "Cerrar la rejilla",
		fixTime = 3,
		tier = 1,
		text = "Una risita bajita en el aire acondicionado.",
	},
	{
		id = "ruido_habitacion",
		name = "Ruido en la habitación",
		category = "Sonido",
		rarity = "PocoComun",
		point = "Door",
		kind = "RoomNoise",
		fix = "Calmar la habitación",
		fixTime = 3,
		tier = 1,
		special = "complaint",
		text = "El huésped se quejó de golpes. La habitación de al lado está vacía.",
	},
	-- 🚪 ESPACIO
	{
		id = "numero_cambiado",
		name = "Número equivocado",
		category = "Espacio",
		rarity = "PocoComun",
		point = "DoorSign",
		kind = "NumberSwap",
		fix = "Cambiar la placa",
		fixTime = 3,
		tier = 1,
		text = "La puerta jura que siempre fue esa habitación.",
	},
	{
		id = "puerta_113",
		name = "La habitación 113",
		category = "Espacio",
		rarity = "Rara",
		point = "WallSlot",
		kind = "ExtraDoor",
		fix = "Tapiar la puerta",
		fixTime = 5,
		tier = 1,
		text = "El hotel no tiene habitación 113. Nunca entregues su llave.",
	},
	-- 🧍 HUÉSPED
	{
		id = "huesped_sofa",
		name = "El huésped sin cara",
		category = "Huesped",
		rarity = "Comun",
		point = "Sofa",
		kind = "SofaGuest",
		tier = 1,
		text = "Lleva horas sentado en el sofá del lobby. No está en el libro.",
	},
	{
		id = "huesped_pasillo",
		name = "Alguien en la puerta",
		category = "Huesped",
		rarity = "PocoComun",
		point = "GuestSpot",
		kind = "RoomGuest",
		tier = 1,
		text = "Espera frente a una habitación vacía. Dice que es su cuarto.",
	},
	{
		id = "huesped_sin_reserva",
		name = "Huésped sin reserva",
		category = "Huesped",
		rarity = "PocoComun",
		point = "Desk",
		kind = "None",
		tier = 1,
		special = "desk",
		text = "Llegó al mostrador con una reserva que nadie hizo.",
	},
	{
		id = "vip_falso",
		name = "El VIP que no es VIP",
		category = "Huesped",
		rarity = "Rara",
		point = "Desk",
		kind = "None",
		tier = 1,
		special = "desk",
		text = "Tarjeta dorada, sonrisa perfecta. No proyecta sombra.",
	},
	-- 👻 INTRUSOS (fantasmas y monstruos, suben con el cargo)
	{
		id = "huesped_transparente",
		name = "Huésped transparente",
		category = "Intruso",
		rarity = "PocoComun",
		point = "GuestSpot",
		kind = "TransparentGuest",
		tier = 1,
		text = "Fantasma tímido. Si lo reportas, se desvanece apenado.",
	},
	{
		id = "sombra_espejo",
		name = "Silueta en el espejo",
		category = "Intruso",
		rarity = "Rara",
		point = "Mirror",
		kind = "MirrorGhost",
		tier = 1,
		text = "En el espejo hay alguien detrás de ti. Detrás de ti no hay nadie.",
	},
	{
		id = "dama_elevador",
		name = "La Dama del Elevador",
		category = "Intruso",
		rarity = "Epica",
		point = "Elevator",
		kind = "ElevatorLady",
		tier = 2,
		text = "El elevador llegó solo. Ella espera adentro. No subas.",
	},
	{
		id = "fantasma_travieso",
		name = "Fantasma travieso",
		category = "Intruso",
		rarity = "Rara",
		point = "GhostArea",
		kind = "MischievousGhost",
		fix = "Alumbrarlo con la linterna",
		fixTime = 3,
		flashlight = true,
		tier = 2,
		text = "Apaga lámparas y roba linternas. Truco: dale una galleta 🍪 del carrito de servicio o alúmbralo con la linterna.",
	},
	{
		id = "fantasma_seguidor",
		name = "El que te sigue",
		category = "Intruso",
		rarity = "Epica",
		point = "GhostArea",
		kind = "FollowerGhost",
		fix = "Alumbrarlo con la linterna",
		fixTime = 3,
		flashlight = true,
		chaser = true,
		tier = 3,
		text = "Te sigue despacio y te roba energía. Truco: quédate quieto bajo una lámpara encendida y te pierde.",
	},
	{
		id = "ojos_techo",
		name = "No mires arriba",
		category = "Intruso",
		rarity = "Rara",
		point = "GhostArea",
		kind = "CeilingEyes",
		tier = 2,
		text = "Unos ojos en el techo. Si los miras, te quitan energía. Truco: repórtalos apuntando a su sombra en el piso.",
	},
	{
		id = "maniqui_sastre",
		name = "El maniquí del sastre",
		category = "Intruso",
		rarity = "Epica",
		point = "GhostArea",
		kind = "SlowMonster",
		chaser = true,
		tier = 4,
		text = "Solo se mueve cuando nadie lo mira. Truco: no le quites los ojos de encima y repórtalo.",
	},
	{
		id = "criatura_tuberias",
		name = "La criatura de las tuberías",
		category = "Intruso",
		rarity = "Epica",
		point = "GhostArea",
		kind = "SlowMonster",
		chaser = true,
		tier = 1,
		special = "anger",
		text = "Aparece cuando el hotel está Furioso. Truco: cierra la llave de paso 🔧 (lobby o Piso 1) o repórtala.",
	},
}

local byId = {}
for _, def in Catalog.list do
	byId[def.id] = def
end

function Catalog.get(id: string)
	return byId[id]
end

function Catalog.category(id: string)
	for _, c in Catalog.categories do
		if c.id == id then
			return c
		end
	end
	return Catalog.categories[1]
end

return Catalog
