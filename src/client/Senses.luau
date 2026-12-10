-- Senses: le cuenta al servidor qué monstruos estás mirando (el maniquí se congela)
-- y si miraste al techo cuando hay ojos arriba ("No mires arriba").

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local Senses = {}

local function visible(cam: Camera, target: Vector3, ignore: { Instance }): boolean
	local origin = cam.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(origin, target - origin, params)
	return hit == nil
end

function Senses.start()
	task.spawn(function()
		while true do
			task.wait(0.3)
			local cam = workspace.CurrentCamera
			local char = player.Character
			if cam and char then
				local look = cam.CFrame.LookVector
				local camPos = cam.CFrame.Position

				-- Monstruos que tienes en pantalla
				local watching = {}
				for _, m in CollectionService:GetTagged("Watchable") do
					if m:IsA("Model") then
						local pos = m:GetPivot().Position
						local to = pos - camPos
						if to.Magnitude < 90 and look:Dot(to.Unit) > 0.55 and visible(cam, pos, { char, m }) then
							table.insert(watching, m)
						end
					end
				end
				if #watching > 0 then
					Remotes.get("Watching"):FireServer(watching)
				end

				-- ¿Miraste arriba?
				if look.Y > 0.5 then
					for _, p in CollectionService:GetTagged("DontLookUp") do
						if p:IsA("BasePart") then
							local flat = Vector3.new(p.Position.X - camPos.X, 0, p.Position.Z - camPos.Z)
							if p.Position.Y > camPos.Y and flat.Magnitude < 16 then
								Remotes.get("LookedUp"):FireServer(p)
								break
							end
						end
					end
				end
			end
		end
	end)
end

return Senses
