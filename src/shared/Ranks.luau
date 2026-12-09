-- Cargos del hotel. Cada cargo sube la dificultad y el tipo de fantasmas (ghostTier).

local Ranks = {}

Ranks.list = {
	{ id = "Aprendiz", name = "Aprendiz", xp = 0, ghostTier = 1, unlock = "Lobby, Piso 1 y linterna básica" },
	{ id = "Botones", name = "Botones", xp = 1000, ghostTier = 1, unlock = "Chaleco de Botones (Piso 2 próximamente)" },
	{
		id = "Recepcionista",
		name = "Recepcionista",
		xp = 4000,
		ghostTier = 2,
		unlock = "Saco de Recepcionista y fantasmas traviesos",
	},
	{ id = "Conserje", name = "Conserje", xp = 12000, ghostTier = 3, unlock = "Fantasmas que te siguen" },
	{ id = "JefeDeTurno", name = "Jefe de Turno", xp = 30000, ghostTier = 4, unlock = "Monstruos lentos" },
	{ id = "GerenteNocturno", name = "Gerente Nocturno", xp = 70000, ghostTier = 5, unlock = "Oficina propia" },
}

-- Devuelve el índice del cargo, el cargo y el siguiente cargo (o nil) para cierta XP.
function Ranks.forXp(xp: number)
	local index = 1
	for i, rank in Ranks.list do
		if xp >= rank.xp then
			index = i
		end
	end
	return index, Ranks.list[index], Ranks.list[index + 1]
end

function Ranks.byId(id: string)
	for i, rank in Ranks.list do
		if rank.id == id then
			return i, rank
		end
	end
	return nil, nil
end

return Ranks
