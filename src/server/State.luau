-- State: el estado compartido del turno (Calma, hora, jugadores, roles, estadísticas).
-- Los demás sistemas leen y cambian el estado desde aquí.
-- Los valores simples se guardan como ATRIBUTOS de workspace para que la pantalla (HUD) los vea:
--   Phase, Calm, Anger, AngerName, HourIndex, HourLabel, HourEndsAt, CountdownEndsAt, QuietMode, ReportedThisHour

local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Roles = require(Shared.Roles)

local State = {}

State.phase = "Lobby" -- Lobby, Countdown, Shift, Results
State.hourIndex = 0
State.calm = Config.Calm.Max
State.anger = 0
State.roster = {} :: { [Player]: boolean } -- jugadores en el turno
State.roles = {} :: { [Player]: string }
State.ghostTier = 1
State.stats = {}
State.perPlayer = {} :: { [Player]: any }
State.dirty = true
State.shiftId = 0

-- Funciones que asigna ShiftService (para evitar dependencias en círculo)
State.onCalmZero = function() end
State.onAngerChanged = function(_old: number, _new: number) end
State.capture = function(_player: Player, _defId: string?) end

function State.setAttr(name: string, value: any)
	workspace:SetAttribute(name, value)
end

function State.setPhase(phase: string)
	State.phase = phase
	State.setAttr("Phase", phase)
	State.dirty = true
end

function State.resetStats()
	State.stats = {
		spawned = 0,
		fixed = 0,
		expired = 0,
		correctReports = 0,
		wrongReports = 0,
		guestsGood = 0,
		guestsBad = 0,
		vipFailed = 0,
		vipPerfect = 0,
		anomalousKeys = 0,
	}
	State.perPlayer = {}
end

function State.player(player: Player)
	local p = State.perPlayer[player]
	if not p then
		p = { correct = 0, wrong = 0, fixes = 0, guests = 0, newCards = {}, golden = {} }
		State.perPlayer[player] = p
	end
	return p
end

function State.inShift(player: Player): boolean
	return State.phase == "Shift" and State.roster[player] == true
end

function State.playersInShift(): { Player }
	local list = {}
	for player in State.roster do
		if player.Parent == Players then
			table.insert(list, player)
		end
	end
	return list
end

function State.count(): number
	return math.max(1, #State.playersInShift())
end

function State.roleOf(player: Player): string
	if State.count() <= 1 then
		return "Todos" -- jugando solo siempre tienes todos los roles
	end
	return State.roles[player] or "Todos"
end

function State.role(player: Player)
	return Roles.get(State.roleOf(player))
end

-- Mensajes en pantalla
function State.toast(player: Player, text: string, kind: string?)
	Remotes.get("Toast"):FireClient(player, text, kind or "info")
end

function State.toastShift(text: string, kind: string?)
	for _, player in State.playersInShift() do
		State.toast(player, text, kind)
	end
end

function State.toastAll(text: string, kind: string?)
	Remotes.get("Toast"):FireAllClients(text, kind or "info")
end

-- Calma del hotel
local function angerFor(calm: number)
	for _, level in Config.AngerLevels do
		if calm >= level.minCalm then
			return level
		end
	end
	return Config.AngerLevels[#Config.AngerLevels]
end

function State.setCalm(value: number)
	local old = State.anger
	State.calm = math.clamp(value, 0, Config.Calm.Max)
	local level = angerFor(State.calm)
	if State.calm <= 0 then
		level = Config.AngerLevels[#Config.AngerLevels]
	end
	State.anger = level.level
	State.setAttr("Calm", State.calm)
	State.setAttr("Anger", level.level)
	State.setAttr("AngerName", level.name)
	if level.level ~= old then
		State.onAngerChanged(old, level.level)
	end
	if State.calm <= 0 and State.phase == "Shift" then
		State.onCalmZero()
	end
end

function State.addCalm(delta: number)
	if State.phase ~= "Shift" then
		return
	end
	State.setCalm(State.calm + delta)
end

return State
