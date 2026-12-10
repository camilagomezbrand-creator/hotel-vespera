-- Remotes: los "cables" para que el servidor y los jugadores se manden mensajes.
-- El servidor los crea; los jugadores los esperan.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local NAMES = {
	-- servidor -> jugador
	"State", -- libro de huéspedes, tareas, roles
	"Toast", -- mensajes cortos en pantalla
	"Results", -- pantalla de resultados
	"PlayerData", -- monedas, XP, Archivo, uniformes
	"GuestCard", -- abrir la ficha del huésped en el mostrador
	"CaptureFade", -- la pantalla se oscurece (captura suave)
	"ForceCameras", -- mandar al jugador a mirar cámaras
	"Microsleep", -- parpadeo por falta de energía
	"PlayIntro",
	"OpenRoleSelect",
	"Minigame", -- abrir un mini-juego
	-- jugador -> servidor
	"Report",
	"RespondGuest",
	"SelectRole",
	"EquipUniform",
	"Buy",
	"DrinkThermos",
	"SetFlashlight",
	"SetViewingCameras",
	"SendRadio",
	"SetQuietMode",
	"IntroSeen",
	"MinigameDone",
	"LookedUp", -- miró al techo cuando no debía
	"Watching", -- qué monstruos tiene en pantalla (para el maniquí)
	"LeaveElevator", -- lobby: salir del ascensor de grupo
	"ReturnToLobby", -- hotel: volver al lobby
}

local Remotes = {}
local folder: Folder

if RunService:IsServer() then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	for _, name in NAMES do
		if not folder:FindFirstChild(name) then
			local remote = Instance.new("RemoteEvent")
			remote.Name = name
			remote.Parent = folder
		end
	end
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
end

function Remotes.get(name: string): RemoteEvent
	return folder:WaitForChild(name) :: RemoteEvent
end

return Remotes
