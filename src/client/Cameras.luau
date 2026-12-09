-- Cameras: el cuarto de cámaras. También se usa cuando un monstruo te atrapa:
-- despiertas en recepción y ayudas mirando las cámaras hasta la siguiente hora.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Cameras = {}
Cameras.active = false
Cameras.forced = false

local gui: ScreenGui? = nil
local index = 1
local list = {}
local label: TextLabel
local tint: ColorCorrectionEffect? = nil

local function sorted()
	local cams = CollectionService:GetTagged("CCTV")
	table.sort(cams, function(a, b)
		return (a:GetAttribute("Order") or 0) < (b:GetAttribute("Order") or 0)
	end)
	return cams
end

local function show()
	if #list == 0 then
		return
	end
	index = ((index - 1) % #list) + 1
	local cam = list[index]
	camera.CameraType = Enum.CameraType.Scriptable
	camera.CFrame = cam.CFrame
	label.Text = "● REC   CÁM " .. index .. "/" .. #list .. " — " .. (cam:GetAttribute("Label") or "")
end

function Cameras.open(forced: boolean?)
	Cameras.forced = forced == true or Cameras.forced
	if Cameras.active then
		if gui then
			(gui:FindFirstChild("Exit") :: GuiObject).Visible = not Cameras.forced
		end
		return
	end
	list = sorted()
	if #list == 0 then
		return
	end
	Cameras.active = true
	Remotes.get("SetViewingCameras"):FireServer(true)

	gui = UI.new("ScreenGui", { Name = "Cameras", ResetOnSpawn = false, DisplayOrder = 5, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	label = UI.label("", {
		Position = UDim2.new(0, 16, 1, -60),
		Size = UDim2.new(0.6, 0, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = UI.C.red,
		Font = Enum.Font.Code,
		TextSize = 22,
		Parent = gui,
	})
	local prev = UI.button("◀", UI.C.midnight, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.fromOffset(64, 64), Parent = gui })
	local nextB = UI.button("▶", UI.C.midnight, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(64, 64), Parent = gui })
	local exit = UI.button("Salir de cámaras", UI.C.wine, {
		Name = "Exit",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -90),
		Size = UDim2.fromOffset(200, 56),
		Visible = not Cameras.forced,
		Parent = gui,
	})
	prev.MouseButton1Click:Connect(function()
		index -= 1
		show()
	end)
	nextB.MouseButton1Click:Connect(function()
		index += 1
		show()
	end)
	exit.MouseButton1Click:Connect(function()
		Cameras.close()
	end)

	tint = UI.new("ColorCorrectionEffect", { Name = "CCTVTint", Saturation = -0.6, TintColor = Color3.fromRGB(190, 255, 210), Contrast = 0.2, Parent = Lighting }) :: ColorCorrectionEffect
	show()
end

function Cameras.close(force: boolean?)
	if Cameras.forced and not force then
		return
	end
	Cameras.forced = false
	if not Cameras.active then
		return
	end
	Cameras.active = false
	Remotes.get("SetViewingCameras"):FireServer(false)
	if gui then
		gui:Destroy()
		gui = nil
	end
	if tint then
		tint:Destroy()
		tint = nil
	end
	camera.CameraType = Enum.CameraType.Custom
end

function Cameras.start()
	Remotes.get("ForceCameras").OnClientEvent:Connect(function(mode)
		if mode == "open" then
			Cameras.open(false)
		elseif mode == true then
			Cameras.open(true)
		else
			Cameras.close(true)
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not Cameras.active then
			return
		end
		if input.KeyCode == Enum.KeyCode.Left then
			index -= 1
			show()
		elseif input.KeyCode == Enum.KeyCode.Right then
			index += 1
			show()
		end
	end)
	-- Si termina el turno, salir de las cámaras
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		if workspace:GetAttribute("Phase") ~= "Shift" then
			Cameras.close(true)
		end
	end)
end

return Cameras
