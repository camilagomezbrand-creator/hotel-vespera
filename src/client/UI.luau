-- UI: ayudantes para crear la interfaz con el estilo del hotel
-- (tarjetas color crema, bordes de latón, botones grandes para celular).

local UI = {}

UI.C = {
	wine = Color3.fromHex("6B1E2E"),
	green = Color3.fromHex("1F3B33"),
	brass = Color3.fromHex("C9A227"),
	cream = Color3.fromHex("EFE3C8"),
	midnight = Color3.fromHex("0E1220"),
	neon = Color3.fromHex("39FF88"),
	red = Color3.fromHex("FF3B3B"),
	ink = Color3.fromRGB(40, 30, 25),
	white = Color3.new(1, 1, 1),
}

UI.ToastColors = {
	good = Color3.fromRGB(60, 150, 90),
	bad = Color3.fromRGB(170, 40, 45),
	warn = Color3.fromRGB(200, 140, 30),
	info = Color3.fromRGB(40, 45, 60),
	radio = Color3.fromRGB(40, 80, 130),
	vip = Color3.fromHex("C9A227"),
	chime = Color3.fromHex("6B1E2E"),
}

function UI.new(className: string, props: { [string]: any }?, children: { Instance }?)
	local obj = Instance.new(className)
	local parent = nil
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(obj :: any)[k] = v
		end
	end
	for _, child in children or {} do
		child.Parent = obj
	end
	if parent then
		obj.Parent = parent
	end
	return obj
end

function UI.corner(radius: number?)
	return UI.new("UICorner", { CornerRadius = UDim.new(0, radius or 10) })
end

function UI.stroke(color: Color3?, thickness: number?)
	return UI.new("UIStroke", { Color = color or UI.C.brass, Thickness = thickness or 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function UI.padding(px: number)
	local u = UDim.new(0, px)
	return UI.new("UIPadding", { PaddingTop = u, PaddingBottom = u, PaddingLeft = u, PaddingRight = u })
end

function UI.list(padding: number?, horizontal: boolean?)
	return UI.new("UIListLayout", {
		Padding = UDim.new(0, padding or 6),
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
	})
end

function UI.label(text: string, props: { [string]: any }?)
	local l = UI.new("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		Font = Enum.Font.BuilderSans,
		TextColor3 = UI.C.ink,
		TextSize = 18,
		TextWrapped = true,
		Size = UDim2.new(1, 0, 0, 24),
	})
	for k, v in props or {} do
		(l :: any)[k] = v
	end
	return l
end

function UI.button(text: string, color: Color3?, props: { [string]: any }?)
	local b = UI.new("TextButton", {
		Text = text,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 20,
		TextColor3 = UI.C.cream,
		BackgroundColor3 = color or UI.C.wine,
		AutoButtonColor = true,
		Size = UDim2.fromOffset(160, 60),
	}, { UI.corner(10), UI.stroke(UI.C.brass, 2) })
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	return b
end

-- Panel centrado con título y botón de cerrar. Devuelve (panel, contenido, botónCerrar)
function UI.panel(parent: Instance, title: string, size: UDim2?)
	local panel = UI.new("Frame", {
		Name = "Panel",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size or UDim2.new(0.8, 0, 0.8, 0),
		BackgroundColor3 = UI.C.cream,
		Parent = parent,
	}, {
		UI.corner(14),
		UI.stroke(UI.C.brass, 3),
		UI.new("UISizeConstraint", { MaxSize = Vector2.new(900, 640) }),
	})
	UI.label(title, {
		Font = Enum.Font.Merriweather,
		TextSize = 28,
		TextColor3 = UI.C.wine,
		Size = UDim2.new(1, -80, 0, 44),
		Position = UDim2.fromOffset(16, 6),
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = panel,
	})
	local close = UI.button("✕", UI.C.wine, {
		Size = UDim2.fromOffset(60, 44),
		Position = UDim2.new(1, -68, 0, 6),
		Parent = panel,
	})
	local content = UI.new("ScrollingFrame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 56),
		Size = UDim2.new(1, -24, 1, -66),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollBarThickness = 8,
		ScrollBarImageColor3 = UI.C.brass,
		Parent = panel,
	})
	return panel, content, close
end

function UI.formatTime(seconds: number): string
	seconds = math.max(0, math.floor(seconds))
	return string.format("%d:%02d", seconds // 60, seconds % 60)
end

return UI
