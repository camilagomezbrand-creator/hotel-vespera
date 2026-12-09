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

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

print("🏨 Hotel Véspera listo. ¡Buen turno!")
