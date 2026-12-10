-- Instalador: al empezar el juego, pone cada parte en su lugar.
-- Así todo el juego cabe en UN archivo que se inserta en ServerScriptService
-- (funciona aunque la experiencia tenga edición en equipo).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")
local Players = game:GetService("Players")

local pack = script.Parent

-- Código compartido
local shared = pack:FindFirstChild("Shared")
if shared then
	local old = ReplicatedStorage:FindFirstChild("Shared")
	if old and old ~= shared then
		old:Destroy()
	end
	shared.Parent = ReplicatedStorage
end

-- Personajes 3D (si los hay en el paquete y no en ServerStorage)
local chars = pack:FindFirstChild("Personajes")
if chars then
	local existing = ServerStorage:FindFirstChild("Personajes")
	if existing and #existing:GetChildren() > 0 then
		chars:Destroy()
	else
		if existing then
			existing:Destroy()
		end
		chars.Parent = ServerStorage
	end
end

-- Pantalla del jugador
local client = pack:FindFirstChild("Client")
if client then
	local sps = StarterPlayer:FindFirstChildOfClass("StarterPlayerScripts")
	local old = sps and sps:FindFirstChild("Client")
	if old and old ~= client then
		old:Destroy()
	end
	if sps then
		client.Parent = sps
		-- Por si alguien entró antes que el instalador
		for _, p in Players:GetPlayers() do
			local ps = p:FindFirstChildOfClass("PlayerScripts")
			if ps and not ps:FindFirstChild("Client") then
				client:Clone().Parent = ps
			end
		end
	end
end
