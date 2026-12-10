-- Minigames: el servidor abre un mini-juego en la pantalla del jugador y espera el resultado.
-- Tipos: "Manchas" (limpiar), "Fusibles" (reparar ruido), "Bandeja" (entregar pedido), "Cables" (arreglar luces)

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local Roles = require(Shared.Roles)
local State = require(script.Parent.State)

local Minigames = {}

-- Tiempo mínimo creíble para ganar cada juego (para evitar trampas)
local MIN_SECONDS = { Manchas = 2, Fusibles = 2.5, Bandeja = 1.5, Cables = 2 }

local pending: { [Player]: any } = {}
local nextToken = 0

-- taskKind se usa para el bonus de rol (más tiempo si es tu especialidad)
function Minigames.start(player: Player, kind: string, anchor: BasePart, taskKind: string?, onSuccess: () -> ())
	local p = pending[player]
	if p and os.clock() - p.started < 45 then
		return
	end
	nextToken += 1
	local token = nextToken
	pending[player] = { token = token, kind = kind, started = os.clock(), anchor = anchor, onSuccess = onSuccess }
	local role = State.roleOf(player)
	local ease = math.max(Roles.taskSpeed(role, taskKind), Roles.fixSpeed(role, taskKind))
	Remotes.get("Minigame"):FireClient(player, token, kind, { ease = ease, hour = State.hourIndex or 1 })
end

function Minigames.init()
	Remotes.get("MinigameDone").OnServerEvent:Connect(function(player, token, success)
		local p = pending[player]
		if not p or p.token ~= token then
			return
		end
		pending[player] = nil
		if success ~= true then
			State.toast(player, "😅 Casi. Inténtalo otra vez (E).", "warn")
			return
		end
		if os.clock() - p.started < (MIN_SECONDS[p.kind] or 1) then
			return
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not hrp or not p.anchor.Parent or (hrp.Position - p.anchor.Position).Magnitude > 25 then
			State.toast(player, "Te alejaste demasiado. Vuelve e inténtalo otra vez.", "warn")
			return
		end
		if not State.inShift(player) or player:GetAttribute("Captured") then
			return
		end
		p.onSuccess()
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player)
		pending[player] = nil
	end)
end

return Minigames
