-- Roles del turno. Jugando solo tienes "Todos" (todas las ventajas).
-- Cada rol arregla 2 veces más rápido sus categorías favoritas.

local Roles = {}

Roles.order = { "Recepcion", "Seguridad", "Mantenimiento", "Limpieza" }

Roles.list = {
	Recepcion = {
		name = "Recepción",
		icon = "🛎️",
		desc = "Check-in, check-out y libro de huéspedes con fotos.",
		best = { Huesped = true },
		seesPhotos = true,
		fastTasks = { checkin = true },
		color = Color3.fromRGB(107, 30, 46),
	},
	Seguridad = {
		name = "Seguridad",
		icon = "🔦",
		desc = "Cámaras, rondas, fantasmas y monstruos. Linterna más potente.",
		best = { Intruso = true, Luz = true },
		strongFlashlight = true,
		color = Color3.fromRGB(30, 40, 70),
	},
	Mantenimiento = {
		name = "Mantenimiento",
		icon = "🔧",
		desc = "Arregla 2 veces más rápido lo que suena raro o el edificio que cambia.",
		best = { Espacio = true, Sonido = true },
		fastTasks = { complaint = true },
		color = Color3.fromRGB(60, 80, 60),
	},
	Limpieza = {
		name = "Limpieza",
		icon = "🧺",
		desc = "Limpia habitaciones, lleva pedidos y encuentra pistas escondidas.",
		best = { Objeto = true },
		fastTasks = { clean = true, order = true },
		findsClues = true,
		color = Color3.fromRGB(70, 110, 120),
	},
	Todos = {
		name = "Todos los roles",
		icon = "⭐",
		desc = "Juegas solo: llevas el cinturón con las herramientas de los 4 roles.",
		best = { Huesped = true, Intruso = true, Luz = true, Espacio = true, Sonido = true, Objeto = true },
		fastTasks = { checkin = true, complaint = true, clean = true, order = true },
		seesPhotos = true,
		strongFlashlight = true,
		findsClues = true,
		color = Color3.fromRGB(201, 162, 39),
	},
}

function Roles.get(id: string?)
	return Roles.list[id or "Todos"] or Roles.list.Todos
end

-- Multiplicador de VELOCIDAD para arreglar (2 = el doble de rápido)
function Roles.fixSpeed(roleId: string?, category: string?): number
	local role = Roles.get(roleId)
	if category and role.best[category] then
		return 2
	end
	return 1
end

function Roles.taskSpeed(roleId: string?, taskKind: string?): number
	local role = Roles.get(roleId)
	if taskKind and role.fastTasks and role.fastTasks[taskKind] then
		return 2
	end
	return 1
end

return Roles
