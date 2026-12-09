-- Uniformes con habilidades. Solo se equipa uno a la vez y cada uno mejora UNA cosa (10% a 25%).
-- source.kind:
--   "free"  = todos lo tienen
--   "rank"  = se gana al llegar a un cargo
--   "shop"  = se compra con Robux (producto) o con Llaves doradas
-- mods posibles: walkSpeed, fixSpeed, energyDrain, coffeeBonus, tipBonus, flashlightRange, ghostDelay, teamXp

local Uniforms = {}

Uniforms.list = {
	{
		id = "Hotel",
		name = "Uniforme del hotel",
		ability = "Sin habilidad. Chaleco vino con botones de latón.",
		color = Color3.fromRGB(107, 30, 46),
		mods = {},
		source = { kind = "free" },
	},
	{
		id = "Botones",
		name = "Chaleco de Botones",
		ability = "Caminas 10% más rápido",
		color = Color3.fromRGB(150, 35, 40),
		mods = { walkSpeed = 0.10 },
		source = { kind = "rank", rank = "Botones" },
	},
	{
		id = "Recepcionista",
		name = "Saco de Recepcionista",
		ability = "Atiendes en el mostrador 25% más rápido",
		color = Color3.fromRGB(31, 59, 51),
		mods = { deskSpeed = 0.25 },
		source = { kind = "rank", rank = "Recepcionista" },
	},
	{
		id = "Conserje",
		name = "Overol de Conserje",
		ability = "Arreglas anomalías 25% más rápido",
		color = Color3.fromRGB(70, 90, 110),
		mods = { fixSpeed = 0.25 },
		source = { kind = "shop", robux = 299, goldKeys = 600, productId = 0 },
	},
	{
		id = "Seguridad",
		name = "Uniforme de Seguridad Nocturna",
		ability = "Tu linterna espanta fantasmas 1 segundo antes",
		color = Color3.fromRGB(25, 30, 50),
		mods = { ghostShine = 1 },
		source = { kind = "shop", robux = 349, goldKeys = 700, productId = 0 },
	},
	{
		id = "Spa",
		name = "Bata del Spa",
		ability = "Tu energía baja 20% más lento",
		color = Color3.fromRGB(235, 235, 240),
		mods = { energyDrain = -0.20 },
		source = { kind = "shop", robux = 249, goldKeys = 500, productId = 0 },
	},
	{
		id = "Chef",
		name = "Filipina de Chef",
		ability = "Cada café te recupera 25% más energía",
		color = Color3.fromRGB(245, 240, 225),
		mods = { coffeeBonus = 0.25 },
		source = { kind = "shop", robux = 199, goldKeys = 400, productId = 0 },
	},
	{
		id = "Gala",
		name = "Traje de Gala",
		ability = "+10% de propinas al final del turno",
		color = Color3.fromRGB(15, 15, 20),
		mods = { tipBonus = 0.10 },
		source = { kind = "shop", robux = 399, goldKeys = 800, productId = 0 },
	},
	{
		id = "Disenador",
		name = "Colección de diseñador (tu marca)",
		ability = "Habilidad de equipo: +5% de XP para todos los jugadores del turno",
		color = Color3.fromRGB(201, 162, 39),
		mods = { teamXp = 0.05 },
		source = { kind = "shop", robux = 449, goldKeys = 900, productId = 0 },
	},
}

function Uniforms.get(id: string?)
	for _, uniform in Uniforms.list do
		if uniform.id == id then
			return uniform
		end
	end
	return Uniforms.list[1]
end

function Uniforms.mod(id: string?, key: string): number
	local uniform = Uniforms.get(id)
	return uniform.mods[key] or 0
end

return Uniforms
