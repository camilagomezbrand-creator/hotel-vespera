-- DataService: guarda el progreso de cada jugador (monedas, XP, Archivo, uniformes).
-- Para que guarde en Studio: Archivo > Configuración del juego > Seguridad >
-- "Habilitar acceso de Studio a los servicios de API".
-- Si no está activado, el juego funciona igual pero no guarda entre partidas.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Ranks = require(Shared.Ranks)
local Nameplate = require(Shared.Nameplate)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)

local DataService = {}

local STORE_NAME = "HotelVespera_v1"
local AUTOSAVE_SECONDS = 120

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[Datos] No se pudo abrir el DataStore (¿acceso a API apagado en Studio?):", result)
	end
end

local function defaults()
	return {
		coins = 0, -- propinas (moneda del juego)
		goldKeys = 0, -- llaves doradas (moneda premium)
		xp = 0,
		shifts = 0,
		streak = 0, -- turnos seguidos sin perder
		bestStreak = 0,
		bestStars = 0,
		archive = {}, -- [idAnomalía] = { count = n, golden = bool }
		uniforms = { Hotel = true },
		equipped = "Hotel",
		secondChances = 0,
		seenIntro = false,
		receipts = {}, -- compras ya procesadas (para no entregar dos veces)
	}
end

local profiles: { [Player]: any } = {}
local session: { [Player]: { passes: { [string]: boolean } } } = {}

local function reconcile(data)
	local base = defaults()
	for k, v in base do
		if data[k] == nil then
			data[k] = v
		end
	end
	return data
end

local function key(player: Player)
	return "u_" .. player.UserId
end

function DataService.load(player: Player)
	local data
	if store then
		local ok, result = pcall(function()
			return store:GetAsync(key(player))
		end)
		if ok and type(result) == "table" then
			data = result
		elseif not ok then
			warn("[Datos] Error al cargar", player.Name, result)
		end
	end
	profiles[player] = reconcile(data or defaults())
	session[player] = { passes = {} }
	DataService.unlockRankUniforms(player)
	return profiles[player]
end

function DataService.save(player: Player)
	local data = profiles[player]
	if not data or not store then
		return
	end
	local ok, err = pcall(function()
		store:SetAsync(key(player), data)
	end)
	if not ok then
		warn("[Datos] Error al guardar", player.Name, err)
	end
end

-- Récord de racha para el tablero del lobby
function DataService.saveRecords(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	pcall(function()
		DataStoreService:GetOrderedDataStore("HotelVespera_BestStreak"):SetAsync(key(player), data.bestStreak or 0)
	end)
end

function DataService.get(player: Player)
	return profiles[player]
end

function DataService.session(player: Player)
	return session[player]
end

-- Cambia los datos y avisa al jugador
function DataService.update(player: Player, fn: (any) -> ())
	local data = profiles[player]
	if not data then
		return
	end
	fn(data)
	DataService.unlockRankUniforms(player)
	DataService.push(player)
end

function DataService.unlockRankUniforms(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	local rankIndex = Ranks.forXp(data.xp)
	for _, uniform in Uniforms.list do
		if uniform.source.kind == "rank" then
			local needIndex = Ranks.byId(uniform.source.rank)
			if needIndex and rankIndex >= needIndex then
				data.uniforms[uniform.id] = true
			end
		end
	end
end

function DataService.addArchive(player: Player, anomalyId: string, golden: boolean): boolean
	local data = profiles[player]
	if not data then
		return false
	end
	local entry = data.archive[anomalyId]
	local isNew = entry == nil
	if not entry then
		entry = { count = 0, golden = false }
		data.archive[anomalyId] = entry
	end
	entry.count += 1
	if golden then
		entry.golden = true
	end
	return isNew
end

function DataService.push(player: Player)
	local data = profiles[player]
	if not data then
		return
	end
	local rankIndex, rank, nextRank = Ranks.forXp(data.xp)
	Nameplate.set(player, data.shifts, data.streak, rank.name)
	Remotes.get("PlayerData"):FireClient(player, {
		coins = data.coins,
		goldKeys = data.goldKeys,
		xp = data.xp,
		shifts = data.shifts,
		streak = data.streak,
		bestStreak = data.bestStreak,
		bestStars = data.bestStars,
		archive = data.archive,
		uniforms = data.uniforms,
		equipped = data.equipped,
		secondChances = data.secondChances,
		seenIntro = data.seenIntro,
		rankIndex = rankIndex,
		rankName = rank.name,
		nextRankName = nextRank and nextRank.name or nil,
		nextRankXp = nextRank and nextRank.xp or nil,
		rankXp = rank.xp,
		passes = session[player] and session[player].passes or {},
	})
end

function DataService.start()
	Nameplate.start()
	Players.PlayerRemoving:Connect(function(player)
		DataService.save(player)
		profiles[player] = nil
		session[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			DataService.save(player)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for _, player in Players:GetPlayers() do
				DataService.save(player)
			end
		end
	end)
end

return DataService
