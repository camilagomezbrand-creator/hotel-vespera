-- Report: la cámara de bolsillo. Apunta con la mira del centro, pulsa REPORTAR (Q)
-- y elige la categoría de la anomalía.

local Players = game:GetService("Players")

local UI = require(script.Parent.UI)
local Store = require(script.Parent.Store)
local Cameras = require(script.Parent.Cameras)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.AnomalyCatalog)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local Report = {}

local picker: Frame? = nil
local highlight: Highlight? = nil

local function close()
	if picker then
		picker.Parent:Destroy()
		picker = nil
	end
	if highlight then
		highlight:Destroy()
		highlight = nil
	end
end

-- Lo que hay en el centro de la pantalla
local function aim(): (Instance?, Vector3?)
	local size = camera.ViewportSize
	local ray = camera:ViewportPointToRay(size.X / 2, size.Y / 2)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character :: Instance }
	local result = workspace:Raycast(ray.Origin, ray.Direction * 250, params)
	if result then
		return result.Instance, result.Position
	end
	return nil, nil
end

local function highlightTarget(hit: Instance)
	local adornee = hit
	local parent = hit.Parent
	if parent and parent:IsA("Model") then
		adornee = parent
	end
	highlight = UI.new("Highlight", {
		Adornee = adornee,
		FillColor = UI.C.neon,
		FillTransparency = 0.7,
		OutlineColor = UI.C.neon,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Parent = adornee,
	}) :: Highlight
end

function Report.open()
	if picker or not Store.inShift() then
		return
	end
	local hit = aim()
	if not hit then
		require(script.Parent.Hud).toast("📸 No apuntaste a nada. Pon la mira verde encima de lo raro.", "warn")
		return
	end
	highlightTarget(hit)

	local screen = UI.new("ScreenGui", { Name = "ReportPicker", ResetOnSpawn = false, DisplayOrder = 10, Parent = player:WaitForChild("PlayerGui") })
	local frame = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -20),
		Size = UDim2.fromOffset(560, 210),
		BackgroundColor3 = UI.C.cream,
		Parent = screen,
	}, { UI.corner(14), UI.stroke(UI.C.brass, 3), UI.padding(10) }) :: Frame
	picker = frame
	UI.label("📸 ¿Qué tipo de anomalía es?", { Font = Enum.Font.Merriweather, TextSize = 22, TextColor3 = UI.C.wine, Size = UDim2.new(1, 0, 0, 30), Parent = frame })
	local grid = UI.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36), Parent = frame }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.25, -8, 0.5, -8), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
	})
	for i, cat in Catalog.categories do
		local b = UI.button(cat.icon .. "\n" .. cat.name, UI.C.wine, { LayoutOrder = i, TextSize = 18, Parent = grid })
		b.MouseButton1Click:Connect(function()
			Remotes.get("Report"):FireServer(hit, cat.id, Cameras.active)
			close()
		end)
	end
	local cancel = UI.button("Cancelar", UI.C.midnight, { LayoutOrder = 99, TextSize = 18, Parent = grid })
	cancel.MouseButton1Click:Connect(close)
end

Report.close = close

return Report
