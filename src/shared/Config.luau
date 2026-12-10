-- Config: todos los números del juego en un solo lugar.
-- Si quieres que el juego sea más fácil, más difícil o más largo, cambia los valores aquí.

local Config = {}

-- Modo de prueba: en Roblox Studio las compras son gratis (simuladas) para que puedas probarlo todo.
-- Antes de publicar, pon los IDs reales de pases y productos más abajo.
Config.TestMode = true

-- ⏰ Turno
Config.Shift = {
	HourLengthSeconds = 120, -- cuánto dura cada "hora" del juego en segundos reales (7 horas = 14 min)
	Hours = { "11:00 PM", "12:00 AM", "1:00 AM", "2:00 AM", "3:00 AM", "4:00 AM", "5:00 AM" },
	EndLabel = "6:00 AM",
	LobbyCountdown = 15, -- segundos de espera después de que alguien ficha entrada
	ResultsSeconds = 15, -- cuánto se muestra la pantalla de resultados
}

-- 🏨 Calma del hotel (100 = tranquilo, 0 = el hotel despierta y termina el turno)
Config.Calm = {
	Max = 100,
	UnfixedPenalty = 12, -- por cada anomalía sin arreglar cuando suena la hora
	WrongReportPenalty = 5, -- reportar algo que no es anomalía
	WrongCategoryPenalty = 2,
	FixReward = 4,
	GoodGuestReward = 3,
	BadGuestPenalty = 6,
	AnomalousKeyPenalty = 25, -- darle la llave a un huésped anómalo
	SecondChanceCalm = 50,
}

-- Niveles de enojo del hotel según la Calma (de arriba hacia abajo)
Config.AngerLevels = {
	{ level = 0, name = "Tranquilo", minCalm = 75 },
	{ level = 1, name = "Molesto", minCalm = 50 },
	{ level = 2, name = "Enojado", minCalm = 25 },
	{ level = 3, name = "Furioso", minCalm = 1 },
	{ level = 4, name = "Despierto", minCalm = 0 },
}

-- 🔍 Anomalías
Config.Anomalies = {
	PerHourSolo = { 2, 3 }, -- mínimo y máximo por hora jugando solo
	ExtraPerPlayer = 1, -- +1 por cada compañero
	MaxPerHour = 6,
	FirstHour = 1, -- la primera hora (11 PM) es de reconocimiento: solo 1 fácil
	ReportRange = 80, -- distancia máxima para reportar con la cámara de bolsillo
	ReportCooldown = 2,
	GoldenChance = 1 / 200,
}

-- Probabilidad de cada rareza (pesos)
Config.Rarities = {
	{ id = "Comun", name = "Común", weight = 70, color = Color3.fromRGB(200, 200, 200) },
	{ id = "PocoComun", name = "Poco común", weight = 20, color = Color3.fromRGB(80, 200, 120) },
	{ id = "Rara", name = "Rara", weight = 7, color = Color3.fromRGB(80, 150, 255) },
	{ id = "Epica", name = "Épica", weight = 2.5, color = Color3.fromRGB(190, 90, 255) },
	{ id = "Legendaria", name = "Legendaria", weight = 0.5, color = Color3.fromRGB(255, 190, 40) },
}

-- ☕ Energía y café
Config.Energy = {
	Max = 100,
	DrainPerSecond = 100 / 600, -- de 100 a 0 en unos 10 minutos sin café
	CoffeeRestore = 60,
	DrinkSeconds = 3,
	MachineCooldown = 120,
	LowThreshold = 25,
	WalkSpeed = 16,
	LowEnergyWalkMultiplier = 0.7,
	EmptyEnergyWalkMultiplier = 0.5,
	GhostDrainPerSecond = 3, -- lo que roba un fantasma seguidor si está cerca
}

-- 🛎️ Huéspedes
Config.Guests = {
	ArrivalIntervalSolo = 180, -- un huésped cada 3 minutos jugando solo
	MinArrivalInterval = 60, -- con 4 jugadores, uno por minuto
	FirstArrivalDelay = 20,
	DeskTimeLimit = 60,
	ReservationsPerShift = { 6, 8 },
	VipPerShift = { 1, 2 },
	AnomalousChance = 0.22,
	OrderChancePerHour = 0.35,
	ComplaintChancePerHour = 0.25,
	EarlyCheckoutChancePerHour = 0.3,
	ComplaintIsAnomalyChance = 0.4,
	VipOrderSeconds = 90,
	CleanClueChance = 0.3,
	Items = { "Toallas", "Almohadas", "Café", "Cena", "Galleta" },
}

-- 💰 Sueldo y experiencia
Config.Pay = {
	ShiftComplete = 50,
	PerFix = 10,
	PerGoodGuest = 8,
	PerCorrectReport = 5,
	FailedShiftFactor = 0.4,
	CoopBonusPerPlayer = 0.1,
	CoopBonusMax = 0.3,
	XpShift = 100,
	XpPerCorrectReport = 20,
	XpPerFix = 10,
	VipGoldKeyChance = 0.05,
}

-- 🎵 Sonidos (pon aquí IDs de la Caja de herramientas / Creator Store, por ejemplo "rbxassetid://123456")
-- Si están vacíos, el juego muestra el sonido como texto flotante para que igual se note.
Config.Sounds = {
	Chime = "",
	PhoneRing = "",
	Laugh = "",
	Knocking = "",
	Bell = "",
	LobbyMusic = "",
}

-- 💎 Pases (pago único). Pon el ID de cada pase después de crearlo en el Creator Dashboard.
Config.GamePasses = {
	DoublePay = { id = 0, name = "Sueldo x2", robux = 299, desc = "Doble de propinas en todos los turnos" },
	Cafetera = {
		id = 0,
		name = "Cafetera personal",
		robux = 399,
		desc = "Un termo de café que puedes tomar en cualquier lugar (sigue tardando 3 s)",
	},
	VIP = { id = 0, name = "VIP del hotel", robux = 249, desc = "Gafete dorado y nombre dorado en la radio" },
	LuxuryFlashlight = { id = 0, name = "Linterna de lujo", robux = 149, desc = "Linterna con más alcance" },
}

-- 🛒 Productos (compras que se repiten). Los uniformes tienen su producto en Uniforms.luau
Config.Products = {
	SecondChance = {
		id = 0,
		name = "Segunda oportunidad",
		robux = 39,
		desc = "Si la Calma llega a cero, el hotel se calma una vez (se usa sola en tu próximo turno)",
	},
	GoldKeys100 = { id = 0, name = "100 Llaves doradas", robux = 49, desc = "Moneda premium", keys = 100 },
	GoldKeys550 = { id = 0, name = "550 Llaves doradas", robux = 249, desc = "Moneda premium", keys = 550 },
}

-- Lobby y hotel son dos "lugares" (places) de la misma experiencia.
-- Si dejas los ids en 0, el juego los busca solo por nombre: el lugar que se llame "Hotel" y el que se llame "Lobby".
Config.Places = {
	HotelPlaceId = 97395072071523,
	LobbyPlaceId = 97273154235862,
	GroupSize = 4, -- máximo de jugadores por ascensor (y por hotel)
	GroupCountdown = 15, -- segundos de espera en el ascensor
	FullCountdown = 5, -- si se llena, sale en 5 s
}

return Config
