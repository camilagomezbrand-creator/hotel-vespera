-- Nameplate: cartel arriba del avatar con tus turnos, tu racha y tu cargo (para presumir).
-- Lo usan el hotel y el lobby. Lee los atributos del jugador: Shifts, Streak, RankName.

local Players = game:GetService("Players")

local Nameplate = {}

local function text(player: Player): (string, string)
	local shifts = player:GetAttribute("Shifts") or 0
	local streak = player:GetAttribute("Streak") or 0
	local rank = player:GetAttribute("RankName") or "Aprendiz"
	local top = player.DisplayName .. "  ·  " .. rank
	local bottom = "🌙 " .. shifts .. " turnos"
	if streak > 0 then
		bottom ..= "   🔥 Racha " .. streak
	end
	return top, bottom
end

local function build(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = head:FindFirstChild("Gafete") :: BillboardGui?
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "Gafete"
		bb.Size = UDim2.fromOffset(220, 52)
		bb.StudsOffset = Vector3.new(0, 2.6, 0)
		bb.MaxDistance = 60
		bb.Parent = head
		for i, name in { "Top", "Bottom" } do
			local l = Instance.new("TextLabel")
			l.Name = name
			l.BackgroundTransparency = 1
			l.Size = UDim2.new(1, 0, 0.5, 0)
			l.Position = UDim2.fromScale(0, (i - 1) * 0.5)
			l.Font = Enum.Font.BuilderSansBold
			l.TextScaled = true
			l.TextStrokeTransparency = 0.3
			l.TextColor3 = i == 1 and Color3.fromHex("EFE3C8") or Color3.fromHex("C9A227")
			l.Parent = bb
		end
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
	end
	local top, bottom = text(player)
	local b = bb :: BillboardGui
	(b:FindFirstChild("Top") :: TextLabel).Text = top
	local bl = b:FindFirstChild("Bottom") :: TextLabel
	bl.Text = bottom
	local streak = player:GetAttribute("Streak") or 0
	bl.TextColor3 = streak >= 5 and Color3.fromRGB(255, 140, 40) or Color3.fromHex("C9A227")
end

function Nameplate.set(player: Player, shifts: number, streak: number, rankName: string)
	player:SetAttribute("Shifts", shifts)
	player:SetAttribute("Streak", streak)
	player:SetAttribute("RankName", rankName)
	build(player)
end

function Nameplate.start()
	local function onPlayer(player: Player)
		player.CharacterAdded:Connect(function(char)
			char:WaitForChild("Head", 10)
			build(player)
		end)
		if player.Character then
			task.spawn(build, player)
		end
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, p in Players:GetPlayers() do
		onPlayer(p)
	end
end

return Nameplate
