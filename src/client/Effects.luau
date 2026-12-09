-- Effects: lo que se siente en pantalla:
--   hotel molesto/enojado/furioso (luces que parpadean, temblores),
--   poca energía (pantalla borrosa y microsueños),
--   captura suave (la pantalla se oscurece y despiertas en recepción; SIN jumpscare),
--   y velocidad de los botones de mantener según tu rol y uniforme.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local Store = require(script.Parent.Store)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Roles = require(Shared.Roles)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local Effects = {}

local overlay: ScreenGui
local black: Frame
local message: TextLabel
local blur: BlurEffect
local tired: ColorCorrectionEffect

local function fade(to: number, seconds: number)
	TweenService:Create(black, TweenInfo.new(seconds), { BackgroundTransparency = to }):Play()
end

------------------------------------------------------------------
-- Captura suave
------------------------------------------------------------------

local function captureFade()
	message.Text = "Todo se oscurece... suena la campana del hotel."
	message.TextTransparency = 1
	fade(0, 2)
	TweenService:Create(message, TweenInfo.new(1.5), { TextTransparency = 0 }):Play()
	task.wait(3)
	message.Text = "☕ Despiertas en recepción con un café en la mano.\nAyuda a tu equipo con las cámaras hasta la siguiente hora."
	task.wait(3)
	fade(1, 1.5)
	TweenService:Create(message, TweenInfo.new(1.5), { TextTransparency = 1 }):Play()
end

local function microsleep()
	fade(0, 0.15)
	task.wait(0.7)
	fade(1, 0.3)
end

------------------------------------------------------------------
-- Hotel enojado
------------------------------------------------------------------

local function nearbyLamps(): { BasePart }
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local list = {}
	if not hrp then
		return list
	end
	for _, lamp in CollectionService:GetTagged("Lamp") do
		if (lamp.Position - hrp.Position).Magnitude < 70 then
			table.insert(list, lamp)
		end
	end
	return list
end

local function angerLoop()
	while true do
		local anger = workspace:GetAttribute("Anger") or 0
		local inShift = Store.inShift()
		if inShift and anger >= 1 then
			-- luces que parpadean (solo en tu pantalla)
			local lamps = nearbyLamps()
			for _ = 1, math.min(#lamps, anger + 1) do
				local lamp = lamps[math.random(1, #lamps)]
				local light = lamp:FindFirstChildOfClass("PointLight")
				if light and not light:GetAttribute("Flickering") then
					light:SetAttribute("Flickering", true)
					local b = light.Brightness
					task.spawn(function()
						for _ = 1, math.random(2, 5) do
							light.Brightness = b * 0.05
							task.wait(math.random() * 0.12 + 0.03)
							light.Brightness = b
							task.wait(math.random() * 0.15 + 0.05)
						end
						light:SetAttribute("Flickering", nil)
					end)
				end
			end
		end
		if inShift and anger >= 2 and math.random() < (anger >= 3 and 0.35 or 0.15) then
			-- temblor
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				local strength = anger >= 3 and 0.9 or 0.4
				local t0 = os.clock()
				while os.clock() - t0 < 1.2 do
					hum.CameraOffset = Vector3.new((math.random() - 0.5) * strength, (math.random() - 0.5) * strength, 0)
					task.wait(0.03)
				end
				hum.CameraOffset = Vector3.zero
			end
		end
		task.wait(math.random() * 1.5 + 0.8)
	end
end

------------------------------------------------------------------
-- Velocidad de los botones de mantener (rol + uniforme)
------------------------------------------------------------------

local function adjustPrompt(prompt: ProximityPrompt)
	local base = prompt:GetAttribute("BaseHold")
	if typeof(base) ~= "number" then
		return
	end
	local role = Store.myRole()
	local equipped = Store.data and Store.data.equipped or "Hotel"
	local speed = 1
	local category = prompt:GetAttribute("Category")
	local taskKind = prompt:GetAttribute("TaskKind")
	local hold = base
	if prompt:GetAttribute("Fix") then
		speed = Roles.fixSpeed(role, category) * (1 + Uniforms.mod(equipped, "fixSpeed"))
		if category == "Intruso" then
			hold = math.max(0.5, base - Uniforms.mod(equipped, "ghostShine"))
		end
	elseif taskKind then
		speed = Roles.taskSpeed(role, taskKind)
	end
	prompt.HoldDuration = hold / speed
end

------------------------------------------------------------------

function Effects.start()
	overlay = UI.new("ScreenGui", { Name = "Effects", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	black = UI.new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, Active = false, Parent = overlay }) :: Frame
	message = UI.label("", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0.8, 0, 0, 120),
		TextColor3 = UI.C.cream,
		Font = Enum.Font.Merriweather,
		TextSize = 28,
		TextTransparency = 1,
		Parent = overlay,
	}) :: TextLabel
	blur = UI.new("BlurEffect", { Name = "EnergyBlur", Size = 0, Parent = Lighting }) :: BlurEffect
	tired = UI.new("ColorCorrectionEffect", { Name = "EnergyTint", Saturation = 0, Parent = Lighting }) :: ColorCorrectionEffect

	Remotes.get("CaptureFade").OnClientEvent:Connect(function()
		task.spawn(captureFade)
	end)
	Remotes.get("Microsleep").OnClientEvent:Connect(function()
		task.spawn(microsleep)
	end)

	-- Energía baja = borroso y sin color
	player:GetAttributeChangedSignal("Energy"):Connect(function()
		local e = player:GetAttribute("Energy") or 100
		local low = Config.Energy.LowThreshold
		if e < low and Store.inShift() then
			local k = 1 - e / low
			blur.Size = k * 8
			tired.Saturation = -0.6 * k
		else
			blur.Size = 0
			tired.Saturation = 0
		end
	end)

	ProximityPromptService.PromptShown:Connect(adjustPrompt)

	-- Campanada y música del lobby (si pusiste IDs en Config.Sounds)
	local music: Sound? = nil
	if Config.Sounds.LobbyMusic ~= "" then
		music = UI.new("Sound", { SoundId = Config.Sounds.LobbyMusic, Looped = true, Volume = 0.4, Parent = SoundService }) :: Sound
	end
	local function updateMusic()
		if music then
			if Store.phase() ~= "Shift" then
				music:Play()
			else
				music:Stop()
			end
		end
	end
	workspace:GetAttributeChangedSignal("Phase"):Connect(updateMusic)
	updateMusic()

	task.spawn(angerLoop)
end

function Effects.playChime()
	if Config.Sounds.Chime ~= "" then
		local s = UI.new("Sound", { SoundId = Config.Sounds.Chime, Volume = 0.8, Parent = SoundService }) :: Sound
		s:Play()
		s.Ended:Connect(function()
			s:Destroy()
		end)
	end
end

return Effects
