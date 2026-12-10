-- Punto de inicio del jugador: arma la pantalla y conecta botones y teclas.
-- Teclas en PC: Q reportar · E usar/arreglar (botones del juego) · F linterna · V radio · Tab libro · C termo

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local Store = require(script.Store)
local Hud = require(script.Hud)
local Report = require(script.Report)
local Cameras = require(script.Cameras)
local Panels = require(script.Panels)
local Results = require(script.Results)
local Intro = require(script.Intro)
local Effects = require(script.Effects)
local Guide = require(script.Guide)
local Minigame = require(script.Minigame)
local Senses = require(script.Senses)

local player = Players.LocalPlayer

-- Sin chat de texto en pantalla grande ni la lista de jugadores encima del HUD
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

Hud.build()
Panels.start()
Cameras.start()
Results.start()
Effects.start()
Guide.start(Hud.gui)
Minigame.start()
Senses.start()

------------------------------------------------------------------
-- Datos del servidor
------------------------------------------------------------------

local introChecked = false
Remotes.get("PlayerData").OnClientEvent:Connect(function(data)
	Store.setData(data)
	if not introChecked then
		introChecked = true
		if not data.seenIntro then
			task.delay(1, Intro.play)
		else
			task.delay(2, askPlayMode)
		end
	end
end)
Remotes.get("State").OnClientEvent:Connect(Store.setSnap)
Remotes.get("PlayIntro").OnClientEvent:Connect(function()
	if not introChecked then
		introChecked = true
		task.delay(1, Intro.play)
	end
end)
Remotes.get("Toast").OnClientEvent:Connect(function(text, kind)
	Hud.toast(text, kind)
	if kind == "chime" then
		Effects.playChime()
	end
end)

------------------------------------------------------------------
-- Acciones
------------------------------------------------------------------

local function toggleFlashlight()
	Remotes.get("SetFlashlight"):FireServer(not player:GetAttribute("FlashlightOn"))
end

Hud.on.report = Report.open
Hud.on.flashlight = toggleFlashlight
Hud.on.radio = Panels.radio
Hud.on.thermos = function()
	Remotes.get("DrinkThermos"):FireServer()
end
Hud.on.book = function()
	if Panels.isOpen("book") then
		Panels.close()
	else
		Panels.book()
	end
end
Hud.on.archive = Panels.archive
Hud.on.shop = function()
	Panels.shop()
end
Hud.on.wardrobe = Panels.wardrobe
Hud.on.options = Panels.options
Panels.onPlayIntro = Intro.play

-- Al entrar: elegir de una vez "Jugar solo" o un rol
local function askPlayMode()
	local snap = Store.snap
	if Intro.isPlaying() or (snap and snap.clockedIn) or Store.phase() == "Results" then
		return
	end
	if not Panels.isOpen("playmode") then
		Panels.playMode()
	end
end

Hud.on.menu = Panels.menu
Intro.onFinished = function()
	task.delay(0.5, askPlayMode)
end
Results.onClosed = function()
	task.delay(0.5, askPlayMode)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local key = input.KeyCode
	if key == Enum.KeyCode.Q then
		Report.open()
	elseif key == Enum.KeyCode.F then
		toggleFlashlight()
	elseif key == Enum.KeyCode.V then
		Panels.radio()
	elseif key == Enum.KeyCode.Tab and Store.inShift() then
		Hud.on.book()
	elseif key == Enum.KeyCode.C and Store.inShift() then
		Hud.on.thermos()
	end
end)

------------------------------------------------------------------
-- Turno de prueba: consejos del gerente por radio en tu primer turno
------------------------------------------------------------------

local TIPS = {
	[1] = "📻 Gerente: Bienvenido. Esta primera hora recorre el lobby y el Piso 1 (elevador a la izquierda). Memoriza cómo se ve todo. F = linterna.",
	[2] = "📻 Gerente: Si algo cambió, pon la mira verde encima y pulsa REPORTAR (Q). Elige bien la categoría.",
	[3] = "📻 Gerente: Lo reportado se arregla manteniendo E junto a la marca ⚠, antes de la campanada. Si no, el hotel se enoja.",
	[4] = "📻 Gerente: ¿Sueño? Toma café ☕ en la máquina del lobby o del piso. Tarda 3 segundos.",
	[5] = "📻 Gerente: En el mostrador toca el timbre 🛎️. Compara con el libro antes de dar una llave. Nunca la de la 113.",
	[6] = "📻 Gerente: Lleva los pedidos desde el carrito de servicio del lobby hasta la puerta de la habitación.",
}

workspace:GetAttributeChangedSignal("HourIndex"):Connect(function()
	local tip = TIPS[workspace:GetAttribute("HourIndex")]
	task.delay(3, function()
		local data = Store.data
		if tip and data and data.shifts == 0 and Store.inShift() then
			Hud.toast(tip, "radio")
		end
	end)
end)

------------------------------------------------------------------
-- La luz baja cuando el hotel se enoja (empieza bien iluminado)
------------------------------------------------------------------

do
	local Lighting = game:GetService("Lighting")
	local TweenService = game:GetService("TweenService")
	local EXPOSURE = { [0] = 0.7, [1] = 0.5, [2] = 0.25, [3] = 0 }
	local AMBIENT = {
		[0] = Color3.fromRGB(120, 110, 108),
		[1] = Color3.fromRGB(100, 90, 92),
		[2] = Color3.fromRGB(85, 70, 78),
		[3] = Color3.fromRGB(70, 50, 60),
	}
	local function apply()
		local anger = math.clamp(workspace:GetAttribute("Anger") or 0, 0, 3)
		TweenService:Create(Lighting, TweenInfo.new(3), { ExposureCompensation = EXPOSURE[anger], Ambient = AMBIENT[anger] }):Play()
	end
	workspace:GetAttributeChangedSignal("Anger"):Connect(apply)
	task.delay(2, apply)
end

print("🏨 Cliente de Hotel Véspera listo")
