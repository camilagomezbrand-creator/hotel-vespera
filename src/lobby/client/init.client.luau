-- Pantalla del LOBBY: tus datos, ayuda y el estado del ascensor (con botón para salir).

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local TweenService = game:GetService("TweenService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer

local C = {
	wine = Color3.fromHex("6B1E2E"),
	brass = Color3.fromHex("C9A227"),
	cream = Color3.fromHex("EFE3C8"),
	midnight = Color3.fromHex("0E1220"),
	neon = Color3.fromHex("39FF88"),
}

pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local gui = Instance.new("ScreenGui")
gui.Name = "Lobby"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function frame(props)
	local f = Instance.new("Frame")
	f.BackgroundColor3 = C.midnight
	f.BackgroundTransparency = 0.15
	for k, v in props do
		(f :: any)[k] = v
	end
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.brass
	stroke.Thickness = 2
	stroke.Parent = f
	f.Parent = gui
	return f
end

local function text(parent, t, props)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.BuilderSansBold
	l.TextColor3 = C.cream
	l.TextScaled = true
	l.TextWrapped = true
	l.Text = t
	for k, v in props do
		(l :: any)[k] = v
	end
	l.Parent = parent
	return l
end

-- Tus datos (arriba a la izquierda)
local stats = frame({ Position = UDim2.fromOffset(10, 60), Size = UDim2.fromOffset(230, 70) })
local statsText = text(stats, "", { Size = UDim2.new(1, -16, 1, -10), Position = UDim2.fromOffset(8, 5), TextXAlignment = Enum.TextXAlignment.Left })

local function refreshStats()
	statsText.Text = string.format(
		"%s\n🌙 %d turnos · 🔥 racha %d (récord %d)",
		player:GetAttribute("RankName") or "Aprendiz",
		player:GetAttribute("Shifts") or 0,
		player:GetAttribute("Streak") or 0,
		player:GetAttribute("BestStreak") or 0
	)
end
for _, a in { "RankName", "Shifts", "Streak", "BestStreak" } do
	player:GetAttributeChangedSignal(a):Connect(refreshStats)
end
refreshStats()

-- Ayuda (arriba al centro)
local help = frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 60), Size = UDim2.new(0.6, 0, 0, 50) })
local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MaxSize = Vector2.new(560, 60)
sizeLimit.Parent = help
local helpText = text(help, "🛗 Párate en un ascensor con tus amigos (hasta 4) para empezar el turno.", { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), TextColor3 = C.neon })

-- Estado del ascensor (abajo al centro) con botón Salir
local elev = frame({ AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -20), Size = UDim2.fromOffset(360, 110), Visible = false })
local elevText = text(elev, "", { Size = UDim2.new(1, -16, 0, 56), Position = UDim2.fromOffset(8, 4) })
local leave = Instance.new("TextButton")
leave.Text = "Salir del ascensor"
leave.Font = Enum.Font.BuilderSansBold
leave.TextSize = 20
leave.TextColor3 = C.cream
leave.BackgroundColor3 = C.wine
leave.AnchorPoint = Vector2.new(0.5, 1)
leave.Position = UDim2.new(0.5, 0, 1, -8)
leave.Size = UDim2.fromOffset(220, 40)
local lc = Instance.new("UICorner")
lc.Parent = leave
leave.Parent = elev
leave.Activated:Connect(function()
	Remotes.get("LeaveElevator"):FireServer()
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		local title = player:GetAttribute("ElevatorTitle")
		if title then
			local endsAt = player:GetAttribute("ElevatorEndsAt") or 0
			local secs = math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
			elevText.Text = title .. "\n👥 " .. (player:GetAttribute("ElevatorCount") or 1) .. "/" .. (player:GetAttribute("ElevatorCapacity") or 4) .. " · Sale en " .. secs .. " s"
			elev.Visible = true
			help.Visible = false
		else
			elev.Visible = false
			help.Visible = true
		end
	end
end)

-- Mensajes cortos
local toastHolder = Instance.new("Frame")
toastHolder.BackgroundTransparency = 1
toastHolder.AnchorPoint = Vector2.new(0.5, 0)
toastHolder.Position = UDim2.new(0.5, 0, 0, 120)
toastHolder.Size = UDim2.new(0.6, 0, 0, 200)
toastHolder.Parent = gui
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.Parent = toastHolder

Remotes.get("Toast").OnClientEvent:Connect(function(msg, kind)
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, 0, 0, 44)
	f.BackgroundColor3 = kind == "warn" and Color3.fromRGB(160, 110, 20) or kind == "good" and Color3.fromRGB(60, 150, 90) or C.midnight
	local corner = Instance.new("UICorner")
	corner.Parent = f
	text(f, msg, { Size = UDim2.new(1, -12, 1, -6), Position = UDim2.fromOffset(6, 3) })
	f.Parent = toastHolder
	task.delay(5, function()
		TweenService:Create(f, TweenInfo.new(0.4), { BackgroundTransparency = 1 }):Play()
		task.wait(0.4)
		f:Destroy()
	end)
end)

print("🌙 Cliente del lobby listo")
