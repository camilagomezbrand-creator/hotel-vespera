-- Intro: la historia de 45-60 segundos antes del primer turno (se puede saltar).
-- Usa la cámara dentro del mismo mapa, sin video, así pesa poco y se traduce fácil.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local C = UI.C

local Intro = {}
Intro.onFinished = function() end

local playing = false
function Intro.isPlaying(): boolean
	return playing
end

local STEPS = {
	{ cam = nil, seconds = 6, text = "📩 Una carta del Hotel Véspera:\n\n“Se busca recepcionista de noche. Buen sueldo.\nNingún requisito, salvo no dormirse.”" },
	{ cam = 1, seconds = 6, text = "Una noche de lluvia, el taxi te deja frente al letrero de neón." },
	{ cam = 2, seconds = 5, text = "Las puertas giratorias se mueven solas..." },
	{ cam = 3, seconds = 8, text = "El gerente de día, muy apurado, te da las llaves, el libro y un manual:\n“Atiende a los huéspedes. Y si algo cambia... repórtalo y arréglalo antes de la campanada.”" },
	{ cam = 4, seconds = 5, text = "El gerente se va. Y el cuadro del lobby... ahora te está mirando.", painting = true },
	{ cam = nil, seconds = 4, title = true },
}

local function waitOrSkip(seconds: number, skip: () -> boolean)
	local t0 = os.clock()
	while os.clock() - t0 < seconds do
		if skip() then
			return
		end
		task.wait(0.05)
	end
end

function Intro.play()
	if playing then
		return
	end
	playing = true
	local skipped = false
	local function isSkipped()
		return skipped
	end

	local cams = CollectionService:GetTagged("IntroCam")
	table.sort(cams, function(a, b)
		return (a:GetAttribute("Order") or 0) < (b:GetAttribute("Order") or 0)
	end)

	local screen = UI.new("ScreenGui", { Name = "Intro", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 50, Parent = player:WaitForChild("PlayerGui") })
	local black = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), Parent = screen })
	-- franjas de cine
	UI.new("Frame", { Size = UDim2.new(1, 0, 0.1, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = screen })
	UI.new("Frame", { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0.1, 0), BackgroundColor3 = Color3.new(0, 0, 0), Parent = screen })
	local card = UI.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 0.88, 0),
		Size = UDim2.new(0.7, 0, 0, 130),
		BackgroundColor3 = C.cream,
		TextColor3 = C.ink,
		Font = Enum.Font.Merriweather,
		TextSize = 22,
		TextWrapped = true,
		Text = "",
		Parent = screen,
	}, { UI.corner(10), UI.stroke(C.brass, 3), UI.padding(12), UI.new("UISizeConstraint", { MaxSize = Vector2.new(900, 200) }) })
	local title = UI.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0.9, 0, 0, 120),
		Font = Enum.Font.Fondamento,
		TextSize = 64,
		TextColor3 = C.neon,
		TextStrokeTransparency = 0.6,
		Visible = false,
		Parent = screen,
	})
	local subtitle = UI.label("11:00 PM", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.56), Font = Enum.Font.Code, TextSize = 40, TextColor3 = C.red, Visible = false, Parent = screen })
	local skip = UI.button("Saltar ⏭", C.midnight, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(140, 50), Parent = screen })
	skip.MouseButton1Click:Connect(function()
		skipped = true
	end)

	camera.CameraType = Enum.CameraType.Scriptable
	local paintingRestore = nil

	for _, step in STEPS do
		if skipped then
			break
		end
		if step.title then
			card.Visible = false
			black.BackgroundTransparency = 0
			title.Text = "NIGHT SHIFT: HOTEL VESPERA"
			title.Visible = true
			subtitle.Visible = true
		else
			card.Text = step.text
			card.Visible = true
			local cam = step.cam and cams[step.cam]
			if cam then
				black.BackgroundTransparency = 1
				camera.CFrame = cam.CFrame * CFrame.new(0, 0, 6)
				TweenService:Create(camera, TweenInfo.new(step.seconds, Enum.EasingStyle.Sine), { CFrame = cam.CFrame }):Play()
			else
				black.BackgroundTransparency = 0
			end
			if step.painting then
				local frame = CollectionService:GetTagged("IntroPainting")[1]
				local canvas = frame and frame.Parent and frame.Parent:FindFirstChild("Canvas") :: BasePart?
				if canvas then
					local old = canvas.Color
					paintingRestore = function()
						canvas.Color = old
						canvas.Material = Enum.Material.SmoothPlastic
					end
					task.delay(1.5, function()
						canvas.Color = C.neon
						canvas.Material = Enum.Material.Neon
					end)
				end
			end
		end
		waitOrSkip(step.seconds, isSkipped)
	end

	if paintingRestore then
		task.delay(2, paintingRestore)
	end
	camera.CameraType = Enum.CameraType.Custom
	screen:Destroy()
	playing = false
	Remotes.get("IntroSeen"):FireServer()
	Intro.onFinished()
end

return Intro
