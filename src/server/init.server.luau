-- Punto de inicio del servidor: construye el hotel y arranca todos los sistemas.

local Players = game:GetService("Players")

local Builder = require(script.HotelBuilder)
Builder.build()

local DataService = require(script.DataService)
local Monetization = require(script.MonetizationService)
local AnomalyService = require(script.AnomalyService)
local GuestService = require(script.GuestService)
local PlayerService = require(script.PlayerService)
local ShiftService = require(script.ShiftService)
local Remotes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Remotes)

DataService.start()
Monetization.start()
AnomalyService.start()
GuestService.start()
PlayerService.start()
ShiftService.start()

local function onPlayerAdded(player: Player)
	DataService.load(player)
	Monetization.loadPasses(player)
	DataService.push(player)
	local data = DataService.get(player)
	if data and not data.seenIntro then
		Remotes.get("PlayIntro"):FireClient(player)
	end
end

-- Volver al lobby (Plaza Véspera)
local Places = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Places)
local returning: { [Player]: boolean } = {}
Remotes.get("ReturnToLobby").OnServerEvent:Connect(function(player)
	if returning[player] then
		return
	end
	local lobbyId = Places.find("Lobby")
	if game:GetService("RunService"):IsStudio() or not lobbyId then
		Remotes.get("Toast"):FireClient(player, "🛗 El lobby solo funciona con el juego publicado.", "warn")
		return
	end
	returning[player] = true
	DataService.save(player)
	local ok = pcall(function()
		game:GetService("TeleportService"):TeleportAsync(lobbyId, { player })
	end)
	if not ok then
		Remotes.get("Toast"):FireClient(player, "😕 No se pudo volver al lobby. Intenta otra vez.", "warn")
	end
	task.delay(10, function()
		returning[player] = nil
	end)
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

print("🏨 Hotel Véspera listo. ¡Buen turno!")
