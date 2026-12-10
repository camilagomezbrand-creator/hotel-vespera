-- HotelBuilder: construye el hotel con bloques (placeholders) cuando arranca el juego.
-- Más adelante puedes reemplazar estas piezas por modelos de la Caja de herramientas:
-- lo importante es mantener las ETIQUETAS (CollectionService) y los ATRIBUTOS de cada punto,
-- porque así el juego sabe dónde pueden aparecer anomalías.
--
-- Mapa:
--   Lobby (Y = 0): entrada, mostrador, tablero de llaves, cuarto de cámaras, café, elevador.
--   Piso 1 (Y = 60): pasillo en L con las habitaciones 101 a 111.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Builder = {}

Builder.LOBBY_Y = 0
Builder.FLOOR1_Y = 60

-- Colores de la paleta del GDD
local C = {
	wine = Color3.fromHex("6B1E2E"),
	green = Color3.fromHex("1F3B33"),
	brass = Color3.fromHex("C9A227"),
	cream = Color3.fromHex("EFE3C8"),
	midnight = Color3.fromHex("0E1220"),
	neon = Color3.fromHex("39FF88"),
	red = Color3.fromHex("FF3B3B"),
	wood = Color3.fromRGB(74, 46, 30),
	marble = Color3.fromRGB(190, 178, 156),
	darkWood = Color3.fromRGB(45, 28, 20),
	warmLight = Color3.fromRGB(255, 205, 150),
}
Builder.Colors = C

Builder.rooms = {} -- [número] = { door, front, inside, floor }
Builder.spots = {} -- posiciones importantes con nombre

local root: Folder

------------------------------------------------------------------
-- Ayudantes
------------------------------------------------------------------

local function block(parent: Instance, name: string, size: Vector3, where, color: Color3, material: Enum.Material?)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = if typeof(where) == "Vector3" then CFrame.new(where) else where
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Marca invisible (no estorba al caminar ni al reportar)
local function marker(parent: Instance, name: string, where): Part
	local p = block(parent, name, Vector3.new(1, 1, 1), where, C.neon)
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function tagPoint(inst: Instance, pointType: string, floor: string, attrs: { [string]: any }?)
	CollectionService:AddTag(inst, "AnomalyPoint")
	inst:SetAttribute("PointType", pointType)
	inst:SetAttribute("Floor", floor)
	if attrs then
		for k, v in attrs do
			inst:SetAttribute(k, v)
		end
	end
end

local function model(parent: Instance, name: string): Model
	local m = Instance.new("Model")
	m.Name = name
	m.Parent = parent
	return m
end

-- Pared a lo largo del eje X (z fijo), con huecos para puertas
local function wallX(parent, z, x0, x1, y0, height, color, gaps, thick)
	thick = thick or 1
	gaps = gaps or {}
	table.sort(gaps, function(a, b)
		return a.x < b.x
	end)
	local cursor = x0
	for _, g in gaps do
		local gx0, gx1 = g.x - g.w / 2, g.x + g.w / 2
		if gx0 > cursor then
			block(parent, "Wall", Vector3.new(gx0 - cursor, height, thick), Vector3.new((cursor + gx0) / 2, y0 + height / 2, z), color)
		end
		if g.h < height then
			block(parent, "Wall", Vector3.new(g.w, height - g.h, thick), Vector3.new(g.x, y0 + g.h + (height - g.h) / 2, z), color)
		end
		cursor = gx1
	end
	if x1 > cursor then
		block(parent, "Wall", Vector3.new(x1 - cursor, height, thick), Vector3.new((cursor + x1) / 2, y0 + height / 2, z), color)
	end
end

-- Pared a lo largo del eje Z (x fijo), con huecos para puertas
local function wallZ(parent, x, z0, z1, y0, height, color, gaps, thick)
	thick = thick or 1
	gaps = gaps or {}
	table.sort(gaps, function(a, b)
		return a.z < b.z
	end)
	local cursor = z0
	for _, g in gaps do
		local gz0, gz1 = g.z - g.w / 2, g.z + g.w / 2
		if gz0 > cursor then
			block(parent, "Wall", Vector3.new(thick, height, gz0 - cursor), Vector3.new(x, y0 + height / 2, (cursor + gz0) / 2), color)
		end
		if g.h < height then
			block(parent, "Wall", Vector3.new(thick, height - g.h, g.w), Vector3.new(x, y0 + g.h + (height - g.h) / 2, g.z), color)
		end
		cursor = gz1
	end
	if z1 > cursor then
		block(parent, "Wall", Vector3.new(thick, height, z1 - cursor), Vector3.new(x, y0 + height / 2, (cursor + z1) / 2), color)
	end
end

-- Cartel explicativo con estilo del hotel (papel crema y borde de latón)
local function sign(parent, cf: CFrame, title: string, body: string, w: number?, h: number?)
	w = w or 5
	h = h or 3
	local back = block(parent, "Cartel", Vector3.new(w + 0.3, h + 0.3, 0.15), cf * CFrame.new(0, 0, 0.05), C.brass, Enum.Material.Metal)
	local p = block(parent, "CartelPapel", Vector3.new(w, h, 0.1), cf * CFrame.new(0, 0, -0.05), C.cream)
	back.CanQuery = false
	p.CanQuery = false
	CollectionService:AddTag(p, "HotelSign")
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.LightInfluence = 0.2
	gui.Parent = p
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 0.32)
	t.Position = UDim2.fromScale(0, 0.04)
	t.Font = Enum.Font.Merriweather
	t.TextScaled = true
	t.TextColor3 = C.wine
	t.Text = title
	t.Parent = gui
	local b = Instance.new("TextLabel")
	b.BackgroundTransparency = 1
	b.Size = UDim2.fromScale(0.9, 0.58)
	b.Position = UDim2.fromScale(0.05, 0.38)
	b.Font = Enum.Font.BuilderSans
	b.TextScaled = true
	b.TextWrapped = true
	b.TextColor3 = Color3.fromRGB(40, 30, 25)
	b.Text = body
	b.Parent = gui
	return p
end

local function lamp(parent, floor: string, pos: Vector3, isPoint: boolean?, bright: boolean?)
	local bulb = block(parent, "Lamp", Vector3.new(1.6, 1.6, 1.6), pos, C.warmLight, Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Color = C.warmLight
	light.Range = bright and 34 or 26
	light.Brightness = bright and 3 or 2.2
	light.Shadows = bright == true -- sombras solo en las lámparas grandes (más liviano en celular)
	light.Parent = bulb
	local cap = block(parent, "LampCap", Vector3.new(2.2, 0.4, 2.2), pos + Vector3.new(0, 0.9, 0), C.brass, Enum.Material.Metal)
	cap.CanQuery = false
	CollectionService:AddTag(bulb, "Lamp")
	if isPoint ~= false then
		tagPoint(bulb, "Lamp", floor)
	end
	return bulb
end

local function painting(parent, floor: string, pos: Vector3, normal: Vector3, color: Color3)
	local m = model(parent, "Painting")
	local cf = CFrame.lookAt(pos, pos + normal)
	local frame = block(m, "Frame", Vector3.new(4.6, 6, 0.3), cf, C.brass, Enum.Material.Metal)
	local canvas = block(m, "Canvas", Vector3.new(3.8, 5.2, 0.1), cf * CFrame.new(0, 0, -0.2), color)
	-- una "cara" simple para que el retrato tenga algo que mirar
	local face = block(m, "Face", Vector3.new(1.6, 1.9, 0.05), cf * CFrame.new(0, 0.6, -0.27), Color3.fromRGB(225, 200, 170))
	face.Shape = Enum.PartType.Cylinder
	face.CFrame = cf * CFrame.new(0, 0.6, -0.27) * CFrame.Angles(0, math.rad(90), 0)
	face.Size = Vector3.new(0.05, 1.8, 1.8)
	m.PrimaryPart = frame
	tagPoint(frame, "Painting", floor)
	return frame, canvas
end

local function plant(parent, floor: string, pos: Vector3)
	local m = model(parent, "Plant")
	local pot = block(m, "Pot", Vector3.new(2, 2, 2), pos + Vector3.new(0, 1, 0), C.brass, Enum.Material.Metal)
	pot.Shape = Enum.PartType.Cylinder
	pot.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0)) * CFrame.Angles(0, 0, math.rad(90))
	local leaves = block(m, "Leaves", Vector3.new(3.4, 3.4, 3.4), pos + Vector3.new(0, 3.4, 0), Color3.fromRGB(40, 110, 55), Enum.Material.Grass)
	leaves.Shape = Enum.PartType.Ball
	m.PrimaryPart = pot
	tagPoint(leaves, "Plant", floor)
	return leaves
end

local function armchair(parent, floor: string, pos: Vector3, facing: Vector3)
	local m = model(parent, "Armchair")
	local cf = CFrame.lookAt(pos, pos + facing)
	local seat = block(m, "Seat", Vector3.new(3.5, 1.6, 3), cf * CFrame.new(0, 1, 0), C.wine, Enum.Material.Fabric)
	block(m, "Back", Vector3.new(3.5, 3, 0.8), cf * CFrame.new(0, 2.5, 1.2), C.wine, Enum.Material.Fabric)
	block(m, "ArmL", Vector3.new(0.6, 2.2, 3), cf * CFrame.new(-1.8, 1.4, 0), C.darkWood, Enum.Material.Wood)
	block(m, "ArmR", Vector3.new(0.6, 2.2, 3), cf * CFrame.new(1.8, 1.4, 0), C.darkWood, Enum.Material.Wood)
	m.PrimaryPart = seat
	tagPoint(seat, "Prop", floor)
	return seat
end

local function cart(parent, floor: string, pos: Vector3, facing: Vector3, isPoint: boolean?)
	local m = model(parent, "Cart")
	local cf = CFrame.lookAt(pos, pos + facing)
	local base = block(m, "Base", Vector3.new(2.5, 2.4, 4), cf * CFrame.new(0, 1.5, 0), C.brass, Enum.Material.Metal)
	block(m, "Towels", Vector3.new(2.2, 1, 3.2), cf * CFrame.new(0, 3.2, 0), Color3.fromRGB(240, 240, 240), Enum.Material.Fabric)
	block(m, "Handle", Vector3.new(2.5, 0.3, 0.3), cf * CFrame.new(0, 3.8, 2.1), C.darkWood)
	m.PrimaryPart = base
	if isPoint ~= false then
		tagPoint(base, "Cart", floor)
	end
	return base
end

local function door(parent, floor: string, number: string, center: Vector3, facing: Vector3)
	local mid = center + Vector3.new(0, 4.5, 0)
	local cf = CFrame.lookAt(mid, mid + facing)
	local d = block(parent, "Door" .. number, Vector3.new(5, 9, 0.4), cf, C.wood, Enum.Material.Wood)
	d:SetAttribute("Room", number)
	CollectionService:AddTag(d, "RoomDoor")
	tagPoint(d, "Door", floor, { Room = number })
	local knob = block(parent, "Knob", Vector3.new(0.4, 0.4, 0.4), cf * CFrame.new(1.8, -0.5, -0.35), C.brass, Enum.Material.Metal)
	knob.CanQuery = false
	-- Placa con el número
	local plate = block(parent, "DoorSign" .. number, Vector3.new(2.4, 1, 0.2), cf * CFrame.new(0, 5.6, -0.4), C.brass, Enum.Material.Metal)
	tagPoint(plate, "DoorSign", floor, { Room = number })
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 50
	gui.Parent = plate
	local t = Instance.new("TextLabel")
	t.Name = "Number"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Merriweather
	t.TextScaled = true
	t.TextColor3 = C.midnight
	t.Text = number
	t.Parent = gui
	-- Luz verde detrás de la puerta (se enciende cuando la puerta es una anomalía)
	local inside = cf * CFrame.new(0, -2, 5)
	local glow = marker(parent, "RoomGlow" .. number, inside)
	local light = Instance.new("PointLight")
	light.Name = "AnomalyGlow"
	light.Color = C.neon
	light.Range = 14
	light.Brightness = 2
	light.Enabled = false
	light.Parent = glow
	d:SetAttribute("GlowPart", glow.Name)

	Builder.rooms[number] = {
		number = number,
		door = d,
		glow = light,
		front = center + facing.Unit * 3.5,
		inside = inside.Position,
		floor = floor,
	}
	return d
end

local function prompt(parent: Instance, action: string, object: string, hold: number?, distance: number?)
	local p = Instance.new("ProximityPrompt")
	p.ActionText = action
	p.ObjectText = object
	p.HoldDuration = hold or 0
	p.MaxActivationDistance = distance or 9
	p.RequiresLineOfSight = false
	p.Parent = parent
	return p
end

------------------------------------------------------------------
-- Iluminación y exterior
------------------------------------------------------------------

local function buildLighting()
	Lighting.ClockTime = 0
	-- Hotel bien iluminado al empezar (se pone más oscuro y raro cuando el hotel se enoja)
	Lighting.Brightness = 2.2
	Lighting.Ambient = Color3.fromRGB(120, 110, 108)
	Lighting.OutdoorAmbient = Color3.fromRGB(95, 95, 110)
	Lighting.ExposureCompensation = 0.7
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.FogColor = C.midnight
	Lighting.FogStart = 160
	Lighting.FogEnd = 420
	local cc = Instance.new("ColorCorrectionEffect")
	cc.Name = "Calido"
	cc.Brightness = 0.04
	cc.Saturation = 0.1
	cc.TintColor = Color3.fromRGB(255, 244, 230)
	cc.Parent = Lighting
	if not Lighting:FindFirstChild("HotelColor") then
		local cc = Instance.new("ColorCorrectionEffect")
		cc.Name = "HotelColor"
		cc.Contrast = 0.1
		cc.Saturation = -0.05
		cc.TintColor = Color3.fromRGB(255, 245, 235)
		cc.Parent = Lighting
	end
end

local function buildExterior(parent)
	local g = block(parent, "Ground", Vector3.new(400, 1, 400), Vector3.new(0, -1.5, 60), Color3.fromRGB(25, 25, 30), Enum.Material.Asphalt)
	g.CanQuery = false
	block(parent, "Sidewalk", Vector3.new(80, 1, 22), Vector3.new(0, -0.5, 41), Color3.fromRGB(70, 70, 75), Enum.Material.Concrete)
	-- Letrero de neón
	local signPart = block(parent, "NeonSign", Vector3.new(30, 5, 0.6), Vector3.new(0, 24, 31), C.midnight, Enum.Material.Metal)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 30
	gui.LightInfluence = 0
	gui.Brightness = 3
	gui.Parent = signPart
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.Font = Enum.Font.Fondamento
	t.TextScaled = true
	t.TextColor3 = C.neon
	t.Text = "HOTEL VÉSPERA"
	t.Parent = gui
	local light = Instance.new("PointLight")
	light.Color = C.neon
	light.Range = 30
	light.Brightness = 2
	light.Parent = signPart
	-- Lluvia ligera (partículas) frente a la entrada
	local rainBox = marker(parent, "Rain", Vector3.new(0, 40, 45))
	rainBox.Size = Vector3.new(80, 1, 30)
	local rain = Instance.new("ParticleEmitter")
	rain.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	rain.Color = ColorSequence.new(Color3.fromRGB(170, 190, 220))
	rain.Size = NumberSequence.new(0.08)
	rain.Lifetime = NumberRange.new(1.2)
	rain.Speed = NumberRange.new(35)
	rain.Rate = 250
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Transparency = NumberSequence.new(0.4)
	rain.Parent = rainBox
	Builder.spots.Entrance = Vector3.new(0, 0, 46)
end

------------------------------------------------------------------
-- LOBBY
------------------------------------------------------------------

-- Llave de paso (truco contra la criatura de las tuberías)
local function valve(parent, pos: Vector3, facing: Vector3)
	local pipe = block(parent, "Tubo", Vector3.new(0.6, 6, 0.6), pos + Vector3.new(0, 1, 0), Color3.fromRGB(70, 75, 80), Enum.Material.Metal)
	pipe.CanCollide = false
	local wheel = Instance.new("Part")
	wheel.Name = "LlaveDePaso"
	wheel.Shape = Enum.PartType.Cylinder
	wheel.Size = Vector3.new(0.3, 1.8, 1.8)
	wheel.Color = Color3.fromRGB(190, 35, 35)
	wheel.Material = Enum.Material.Metal
	wheel.Anchored = true
	wheel.CFrame = CFrame.lookAt(pos, pos + facing) * CFrame.Angles(0, math.rad(90), 0)
	wheel.Parent = parent
	CollectionService:AddTag(wheel, "Valve")
	local p = Instance.new("ProximityPrompt")
	p.ActionText = "Cerrar llave de paso"
	p.ObjectText = "Tuberías"
	p.HoldDuration = 2
	p.MaxActivationDistance = 8
	p.RequiresLineOfSight = false
	p.Parent = wheel
	return wheel
end

-- Etiqueta flotante de cada zona de trabajo: se ve de lejos y dice qué se hace ahí
local function station(parent, pos: Vector3, icon: string, title: string, action: string, color: Color3?)
	local anchor = block(parent, "Estacion_" .. title, Vector3.new(0.2, 0.2, 0.2), pos, C.neon)
	anchor.Transparency = 1
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "Estacion"
	bb.Size = UDim2.fromOffset(190, 74)
	bb.MaxDistance = 75
	bb.LightInfluence = 0
	bb.Parent = anchor
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = color or C.midnight
	f.BackgroundTransparency = 0.15
	f.Parent = bb
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = f
	local stroke = Instance.new("UIStroke")
	stroke.Color = C.brass
	stroke.Thickness = 2
	stroke.Parent = f
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.new(1, -10, 0.58, 0)
	t.Position = UDim2.fromOffset(5, 2)
	t.Font = Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.TextColor3 = Color3.fromHex("EFE3C8")
	t.Text = icon .. " " .. title
	t.Parent = f
	local a = Instance.new("TextLabel")
	a.BackgroundTransparency = 1
	a.Size = UDim2.new(1, -10, 0.38, 0)
	a.Position = UDim2.fromScale(0, 0.6) + UDim2.fromOffset(5, 0)
	a.Font = Enum.Font.BuilderSans
	a.TextScaled = true
	a.TextColor3 = C.neon
	a.Text = action
	a.Parent = f
	CollectionService:AddTag(anchor, "StationLabel")
	return anchor
end

local function buildLobby(parent)
	local F = "Lobby"
	local Y = Builder.LOBBY_Y
	local H = 20

	block(parent, "Floor", Vector3.new(80, 1, 60), Vector3.new(0, Y - 0.5, 0), C.marble, Enum.Material.Marble)
	block(parent, "Carpet", Vector3.new(12, 0.1, 40), Vector3.new(0, Y + 0.05, 10), C.wine, Enum.Material.Fabric).CanQuery = false
	block(parent, "Ceiling", Vector3.new(80, 1, 60), Vector3.new(0, Y + H + 0.5, 0), C.darkWood, Enum.Material.Wood)

	wallX(parent, -30, -40, 40, Y, H, C.green)
	wallX(parent, 30, -40, 40, Y, H, C.green, { { x = 0, w = 10, h = 12 } })
	wallZ(parent, -40, -30, 30, Y, H, C.green, { { z = -5, w = 6, h = 10 } })
	wallZ(parent, 40, -30, 30, Y, H, C.green)

	-- Cuarto de cámaras (detrás de recepción, a la derecha)
	wallZ(parent, 20, -30, -14, Y, H, C.green, { { z = -20, w = 6, h = 10 } })
	wallX(parent, -14, 20, 40, Y, H, C.green)
	local camDesk = block(parent, "CameraDesk", Vector3.new(10, 3.5, 3), Vector3.new(32, Y + 1.75, -27), C.darkWood, Enum.Material.Wood)
	for i = 0, 2 do
		local screen = block(parent, "Monitor", Vector3.new(2.6, 2, 0.3), Vector3.new(28.5 + i * 3.2, Y + 5, -27.8), Color3.fromRGB(20, 40, 30), Enum.Material.Neon)
		screen.CanQuery = false
	end
	CollectionService:AddTag(camDesk, "CameraDesk")
	prompt(camDesk, "Ver cámaras", "Cuarto de cámaras", 0, 10)
	sign(parent, CFrame.lookAt(Vector3.new(19.4, Y + 7, -24), Vector3.new(10, Y + 7, -24)), "📹 Cámaras", "Cambia de cámara con las flechas. También puedes REPORTAR desde aquí.", 5, 3)

	-- Mostrador
	block(parent, "Desk", Vector3.new(24, 4, 3), Vector3.new(0, Y + 2, -10), C.wine, Enum.Material.Wood)
	block(parent, "DeskTop", Vector3.new(24.6, 0.4, 3.6), Vector3.new(0, Y + 4.2, -10), C.cream, Enum.Material.Marble)
	local bell = block(parent, "DeskBell", Vector3.new(0.9, 0.5, 0.9), Vector3.new(0, Y + 4.65, -9.6), C.brass, Enum.Material.Metal)
	bell.Shape = Enum.PartType.Cylinder
	bell.CFrame = CFrame.new(Vector3.new(0, Y + 4.65, -9.6)) * CFrame.Angles(0, 0, math.rad(90))
	CollectionService:AddTag(bell, "DeskBell")
	prompt(bell, "Atender huésped", "Timbre", 0, 10)
	local book = block(parent, "GuestBook", Vector3.new(2, 0.3, 1.4), Vector3.new(5, Y + 4.55, -10), C.wine, Enum.Material.Fabric)
	CollectionService:AddTag(book, "GuestBookProp")
	prompt(book, "Ver libro", "Libro de huéspedes", 0, 10)
	local phone = block(parent, "Phone", Vector3.new(1.2, 0.6, 0.8), Vector3.new(-6, Y + 4.7, -10), C.midnight)
	tagPoint(phone, "Phone", F)
	sign(parent, CFrame.lookAt(Vector3.new(8, Y + 3, -8.45), Vector3.new(8, Y + 3, 0)), "🛎️ Mostrador", "Toca el timbre para atender al siguiente huésped. Revisa el libro antes de dar una llave.", 4.5, 2.6)
	lamp(parent, F, Vector3.new(-10, Y + 5.6, -10))

	-- Tablero de llaves y reloj
	block(parent, "KeyBoard", Vector3.new(10, 6, 0.5), Vector3.new(0, Y + 8, -29.5), C.darkWood, Enum.Material.Wood)
	for row = 0, 2 do
		for col = 0, 4 do
			local key = block(parent, "Key", Vector3.new(0.4, 0.9, 0.2), Vector3.new(-3.6 + col * 1.8, Y + 9.6 - row * 1.6, -29.15), C.brass, Enum.Material.Metal)
			key.CanQuery = false
		end
	end
	sign(parent, CFrame.lookAt(Vector3.new(0, Y + 4, -29.3), Vector3.new(0, Y + 4, 0)), "🔑 Llaves", "Cada llave abre una habitación. Nunca entregues la llave de la 113.", 4.5, 2)
	local clock = block(parent, "Clock", Vector3.new(5, 2.4, 0.3), Vector3.new(0, Y + 14, -29.45), C.midnight, Enum.Material.Metal)
	CollectionService:AddTag(clock, "ShiftClock")
	tagPoint(clock, "Clock", F)
	local cg = Instance.new("SurfaceGui")
	cg.Face = Enum.NormalId.Back
	cg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	cg.PixelsPerStud = 50
	cg.LightInfluence = 0
	cg.Parent = clock
	local ct = Instance.new("TextLabel")
	ct.Name = "Time"
	ct.BackgroundTransparency = 1
	ct.Size = UDim2.fromScale(1, 1)
	ct.Font = Enum.Font.Code
	ct.TextScaled = true
	ct.TextColor3 = C.red
	ct.Text = "11:00"
	ct.Parent = cg

	-- Café
	local coffee = block(parent, "CoffeeMachine", Vector3.new(3, 6, 2.5), Vector3.new(-34, Y + 3, -28), Color3.fromRGB(30, 30, 35), Enum.Material.Metal)
	local cl = Instance.new("PointLight")
	cl.Color = C.warmLight
	cl.Range = 8
	cl.Parent = coffee
	CollectionService:AddTag(coffee, "CoffeeMachine")
	sign(parent, CFrame.lookAt(Vector3.new(-29, Y + 4, -29.4), Vector3.new(-29, Y + 4, 0)), "☕ Café", "+60% de energía. Tarda 3 segundos. No bebas con fantasmas cerca.", 4, 2.4)
	valve(parent, Vector3.new(-39.3, Y + 3.5, -22), Vector3.new(1, 0, 0))
	sign(parent, CFrame.lookAt(Vector3.new(-39.4, Y + 7.5, -22), Vector3.new(0, Y + 7.5, -22)), "🔧 Llave de paso", "Si sale la criatura de las tuberías, ciérrala.", 3.4, 2)

	-- Carrito de servicio (pedidos)
	local service = cart(parent, F, Vector3.new(-30, Y, -16), Vector3.new(1, 0, 0), false)
	service.Name = "ServiceCart"
	CollectionService:AddTag(service, "ServiceCart")
	sign(parent, CFrame.lookAt(Vector3.new(-39.4, Y + 5, -14), Vector3.new(0, Y + 5, -14)), "🧺 Carrito de servicio", "Toma toallas, almohadas, café o cena para los pedidos de las habitaciones.", 4.5, 2.6)

	-- Elevador
	local eCf = CFrame.lookAt(Vector3.new(-39.6, Y + 5, -5), Vector3.new(0, Y + 5, -5))
	local elev = block(parent, "ElevatorDoor", Vector3.new(6, 10, 0.4), eCf, C.brass, Enum.Material.Metal)
	CollectionService:AddTag(elev, "ElevatorDoor")
	tagPoint(elev, "Elevator", F)
	elev:SetAttribute("ArrivePos", Vector3.new(-5, Builder.FLOOR1_Y + 3, 0))
	elev:SetAttribute("Destination", "Piso 1")
	prompt(elev, "Subir al Piso 1", "Elevador", 0, 9)
	sign(parent, CFrame.lookAt(Vector3.new(-39.4, Y + 6, 1.5), Vector3.new(0, Y + 6, 1.5)), "🛗 Elevador", "Piso 1: habitaciones 101 a 111. Si el elevador llega solo... no subas.", 4, 2.4)
	Builder.spots.LobbyElevatorFront = Vector3.new(-35, Y, -5)

	-- Etiquetas de las zonas de trabajo (todo a la vista)
	station(parent, Vector3.new(0, Y + 9, -10), "🛎️", "Recepción", "Toca el timbre · revisa el libro", C.wine)
	station(parent, Vector3.new(32, Y + 9, -24), "📹", "Cámaras", "Vigila y reporta desde aquí")
	station(parent, Vector3.new(-34, Y + 8.5, -27), "☕", "Café", "Mantén E 3 s · +energía")
	station(parent, Vector3.new(-30, Y + 8, -16), "🧺", "Carrito de servicio", "Toma el pedido aquí", C.green)
	station(parent, Vector3.new(-37, Y + 11.5, -5), "🛗", "Elevador", "Sube al Piso 1")
	station(parent, Vector3.new(-38, Y + 10.5, -22), "🔧", "Llave de paso", "Contra la criatura de tuberías")
	station(parent, Vector3.new(37, Y + 10.5, 10), "📋", "Fichar entrada", "Elige rol y empieza", C.green)

	-- Mapa del lobby para quien recién entra
	block(parent, "PosteMapa", Vector3.new(0.5, 4, 0.5), Vector3.new(-12, Y + 2, 12.4), C.brass, Enum.Material.Metal)
	sign(parent, CFrame.lookAt(Vector3.new(-12, Y + 5.6, 12), Vector3.new(-12, Y + 5.6, 40)), "🗺️ Tu lobby", "Frente: 🛎️ Recepción. Izquierda: ☕ Café, 🧺 Carrito y 🛗 Elevador. Derecha: 📋 Fichar y 📹 Cámaras. ¡Sigue la línea verde!", 6, 3.6)

	-- Fichar entrada y reglas
	local clockIn = block(parent, "ClockIn", Vector3.new(0.5, 5, 4), Vector3.new(39.5, Y + 4.5, 10), C.brass, Enum.Material.Metal)
	CollectionService:AddTag(clockIn, "ClockIn")
	prompt(clockIn, "Fichar entrada", "Empezar turno", 0, 10)
	sign(parent, CFrame.lookAt(Vector3.new(39.4, Y + 8.5, 10), Vector3.new(0, Y + 8.5, 10)), "📋 Fichar entrada", "Ficha aquí para empezar tu turno de 11 PM a 6 AM.", 4, 2)
	sign(
		parent,
		CFrame.lookAt(Vector3.new(39.4, Y + 7, 20), Vector3.new(0, Y + 7, 20)),
		"Reglas del turno",
		"1. A las 11 PM memoriza cómo es el hotel.\n2. Si algo cambió, apúntalo y pulsa REPORTAR (Q).\n3. Arregla lo reportado antes de la siguiente campanada.\n4. Revisa el libro antes de dar una llave.\n5. Si el hotel tiembla... arregla rápido.",
		7,
		6
	)

	-- Sofá y muebles
	local sofa = model(parent, "Sofa")
	local sCf = CFrame.lookAt(Vector3.new(-24, Y, 12), Vector3.new(0, Y, 12))
	local seat = block(sofa, "Seat", Vector3.new(8, 1.6, 3), sCf * CFrame.new(0, 1, 0), C.wine, Enum.Material.Fabric)
	block(sofa, "Back", Vector3.new(8, 3.2, 1), sCf * CFrame.new(0, 2.4, 1.4), C.wine, Enum.Material.Fabric)
	sofa.PrimaryPart = seat
	tagPoint(seat, "Sofa", F)
	seat:SetAttribute("SitCFrame", sCf * CFrame.new(0, 0, 0))
	armchair(parent, F, Vector3.new(-30, Y, 0), Vector3.new(1, 0, 0))
	armchair(parent, F, Vector3.new(26, Y, 22), Vector3.new(-1, 0, 0))

	-- Cuadros
	local introFrame = painting(parent, F, Vector3.new(-15, Y + 10, -29.45), Vector3.new(0, 0, 1), Color3.fromRGB(60, 40, 70))
	CollectionService:AddTag(introFrame, "IntroPainting")
	painting(parent, F, Vector3.new(15, Y + 10, -29.45), Vector3.new(0, 0, 1), Color3.fromRGB(40, 60, 70))
	painting(parent, F, Vector3.new(-39.45, Y + 10, 18), Vector3.new(1, 0, 0), Color3.fromRGB(80, 50, 40))
	painting(parent, F, Vector3.new(39.45, Y + 10, -4), Vector3.new(-1, 0, 0), Color3.fromRGB(50, 70, 50))

	-- Plantas
	plant(parent, F, Vector3.new(-37, Y, 27))
	plant(parent, F, Vector3.new(37, Y, 27))
	plant(parent, F, Vector3.new(-12, Y, -27))
	plant(parent, F, Vector3.new(12, Y, -27))

	-- Lámparas
	for _, pos in { Vector3.new(-20, 18.5, -15), Vector3.new(-20, 18.5, 15), Vector3.new(20, 18.5, 15), Vector3.new(0, 18.5, 3), Vector3.new(30, 18.5, -22) } do
		lamp(parent, F, pos + Vector3.new(0, Y, 0), true, true)
	end
	-- Luz cálida extra sobre la recepción (no son puntos de anomalía)
	for _, pos in { Vector3.new(-8, 17, -14), Vector3.new(8, 17, -14), Vector3.new(0, 17, -22), Vector3.new(-25, 17, -24), Vector3.new(25, 17, 0), Vector3.new(0, 17, 22) } do
		lamp(parent, F, pos + Vector3.new(0, Y, 0), false, true)
	end

	-- Ducto, espejo y lugares para anomalías
	local vent = block(parent, "Vent", Vector3.new(3, 0.2, 3), Vector3.new(10, Y + 19.9, 5), Color3.fromRGB(60, 60, 60), Enum.Material.DiamondPlate)
	tagPoint(vent, "Vent", F)
	local mirror = block(parent, "Mirror", Vector3.new(4, 7, 0.2), CFrame.lookAt(Vector3.new(-39.4, Y + 5, -20), Vector3.new(0, Y + 5, -20)), Color3.fromRGB(200, 215, 220), Enum.Material.Glass)
	mirror.Reflectance = 0.5
	tagPoint(mirror, "Mirror", F)
	tagPoint(marker(parent, "ExtraSpot", Vector3.new(10, Y + 1.25, 8)), "ExtraSpot", F)
	tagPoint(marker(parent, "ExtraSpot", Vector3.new(-10, Y + 1.25, 22)), "ExtraSpot", F)
	tagPoint(marker(parent, "GhostArea", Vector3.new(-18, Y + 3, -2)), "GhostArea", F)

	-- Cámaras de seguridad
	local cams = {
		{ Vector3.new(36, 17, 26), Vector3.new(0, 2, -8), "Lobby: entrada" },
		{ Vector3.new(-36, 17, -26), Vector3.new(8, 2, 10), "Lobby: mostrador" },
	}
	for i, c in cams do
		local cam = marker(parent, "CCTV", CFrame.lookAt(c[1] + Vector3.new(0, Y, 0), c[2] + Vector3.new(0, Y, 0)))
		CollectionService:AddTag(cam, "CCTV")
		cam:SetAttribute("Order", i)
		cam:SetAttribute("Label", c[3])
	end

	-- Puntos de cámara para la intro
	local intro = {
		{ Vector3.new(0, 10, 85), Vector3.new(0, 22, 31) }, -- taxi y letrero
		{ Vector3.new(0, 6, 40), Vector3.new(0, 4, 0) }, -- puertas giratorias
		{ Vector3.new(0, 7, 2), Vector3.new(0, 4, -10) }, -- el mostrador y el gerente
		{ Vector3.new(-9, 10, -18), Vector3.new(-15, 10, -29.5) }, -- el cuadro
	}
	for i, c in intro do
		local p = marker(parent, "IntroCam", CFrame.lookAt(c[1], c[2]))
		CollectionService:AddTag(p, "IntroCam")
		p:SetAttribute("Order", i)
	end

	-- Spawn
	local spawn = Instance.new("SpawnLocation")
	spawn.Anchored = true
	spawn.Size = Vector3.new(8, 0.4, 8)
	spawn.Position = Vector3.new(0, Y + 0.2, 18)
	spawn.Color = C.wine
	spawn.Material = Enum.Material.Fabric
	spawn.Duration = 0
	spawn.Neutral = true
	spawn.CanQuery = false
	spawn.Parent = parent

	Builder.spots.QueueFront = Vector3.new(0, Y, -6)
	Builder.spots.Reception = Vector3.new(0, Y + 3, -14)
	Builder.spots.LobbyCenter = Vector3.new(0, Y + 3, 10)
end

------------------------------------------------------------------
-- PISO 1
------------------------------------------------------------------

local function buildFloor1(parent)
	local F = "Piso1"
	local Y = Builder.FLOOR1_Y
	local H = 12
	local G = { w = 6, h = 10 }
	local function gx(x)
		return { x = x, w = G.w, h = G.h }
	end
	local function gz(z)
		return { z = z, w = G.w, h = G.h }
	end

	block(parent, "Floor", Vector3.new(126, 1, 94), Vector3.new(52, Y - 0.5, 26), C.darkWood, Enum.Material.Wood)
	block(parent, "Ceiling", Vector3.new(126, 1, 94), Vector3.new(52, Y + H + 0.5, 26), Color3.fromRGB(40, 35, 30))
	-- Alfombra del pasillo
	block(parent, "Carpet", Vector3.new(110, 0.1, 12), Vector3.new(45, Y + 0.05, 0), C.wine, Enum.Material.Fabric).CanQuery = false
	block(parent, "Carpet", Vector3.new(12, 0.1, 64), Vector3.new(94, Y + 0.05, 38), C.wine, Enum.Material.Fabric).CanQuery = false

	-- Paredes del pasillo
	wallX(parent, -6, -10, 100, Y, H, C.green, { gx(15), gx(35), gx(55), gx(75) })
	wallX(parent, 6, -10, 88, Y, H, C.green, { gx(25), gx(45), gx(65), gx(81) })
	wallZ(parent, -10, -6, 6, Y, H, C.green, { gz(0) })
	wallZ(parent, 88, 6, 70, Y, H, C.green, { gz(30), gz(50) })
	wallZ(parent, 100, -6, 70, Y, H, C.green, { gz(40) })
	wallX(parent, 70, 88, 100, Y, H, C.green)

	-- Habitaciones del lado norte (101, 103, 105, 107)
	wallX(parent, -18, 5, 85, Y, H, C.cream)
	for _, x in { 5, 25, 45, 65, 85 } do
		wallZ(parent, x, -18, -6, Y, H, C.cream)
	end
	for i, x in { 15, 35, 55, 75 } do
		local n = tostring(99 + i * 2)
		door(parent, F, n, Vector3.new(x, Y, -6), Vector3.new(0, 0, 1))
		block(parent, "Bed", Vector3.new(6, 2, 8), Vector3.new(x + 4, Y + 1, -13), Color3.fromRGB(230, 225, 215), Enum.Material.Fabric)
	end
	-- Lado sur (102, 104, 106, 108)
	wallX(parent, 18, 15, 88, Y, H, C.cream)
	for _, x in { 15, 35, 55, 75 } do
		wallZ(parent, x, 6, 18, Y, H, C.cream)
	end
	for i, x in { 25, 45, 65, 81 } do
		local n = tostring(100 + i * 2)
		door(parent, F, n, Vector3.new(x, Y, 6), Vector3.new(0, 0, -1))
		block(parent, "Bed", Vector3.new(6, 2, 8), Vector3.new(x - 3, Y + 1, 13), Color3.fromRGB(230, 225, 215), Enum.Material.Fabric)
	end
	-- 109 y 110 (pared oeste del segundo pasillo)
	for i, z in { 30, 50 } do
		local z0, z1 = z - 6, z + 6
		wallX(parent, z0, 76, 88, Y, H, C.cream)
		wallX(parent, z1, 76, 88, Y, H, C.cream)
		wallZ(parent, 76, z0, z1, Y, H, C.cream)
		door(parent, F, tostring(108 + i), Vector3.new(88, Y, z), Vector3.new(1, 0, 0))
		block(parent, "Bed", Vector3.new(8, 2, 6), Vector3.new(81, Y + 1, z), Color3.fromRGB(230, 225, 215), Enum.Material.Fabric)
	end
	-- 111 (pared este)
	wallX(parent, 34, 100, 112, Y, H, C.cream)
	wallX(parent, 46, 100, 112, Y, H, C.cream)
	wallZ(parent, 112, 34, 46, Y, H, C.cream)
	door(parent, F, "111", Vector3.new(100, Y, 40), Vector3.new(-1, 0, 0))
	block(parent, "Bed", Vector3.new(8, 2, 6), Vector3.new(107, Y + 1, 40), Color3.fromRGB(230, 225, 215), Enum.Material.Fabric)

	-- Elevador del piso 1
	local eCf = CFrame.lookAt(Vector3.new(-9.6, Y + 5, 0), Vector3.new(0, Y + 5, 0))
	local elev = block(parent, "ElevatorDoor", Vector3.new(6, 10, 0.4), eCf, C.brass, Enum.Material.Metal)
	CollectionService:AddTag(elev, "ElevatorDoor")
	tagPoint(elev, "Elevator", F)
	elev:SetAttribute("ArrivePos", Vector3.new(-34, Builder.LOBBY_Y + 3, -5))
	elev:SetAttribute("Destination", "Lobby")
	prompt(elev, "Bajar al Lobby", "Elevador", 0, 9)
	Builder.spots.Floor1ElevatorFront = Vector3.new(-6, Y, 0)

	-- Café del piso
	local coffee = block(parent, "CoffeeMachine", Vector3.new(3, 6, 2), Vector3.new(-4, Y + 3, -4.9), Color3.fromRGB(30, 30, 35), Enum.Material.Metal)
	CollectionService:AddTag(coffee, "CoffeeMachine")
	sign(parent, CFrame.lookAt(Vector3.new(1, Y + 5, -5.4), Vector3.new(1, Y + 5, 0)), "☕ Café", "+60% de energía. Tarda 3 segundos.", 3, 2)
	-- Caja de fusibles (decoración por ahora)
	block(parent, "FuseBox", Vector3.new(0.4, 3, 2), Vector3.new(-9.3, Y + 5, 3.5), Color3.fromRGB(90, 90, 95), Enum.Material.DiamondPlate)
	sign(parent, CFrame.lookAt(Vector3.new(-9.4, Y + 8.5, 3.5), Vector3.new(0, Y + 8.5, 3.5)), "⚡ Fusibles", "Si se va la luz, ven aquí. Mantenimiento lo arregla más rápido.", 3.4, 2)

	valve(parent, Vector3.new(-9.1, Y + 2.5, 7), Vector3.new(1, 0, 0))
	-- Carrito de servicio del piso (para no bajar al lobby por cada pedido)
	local service = cart(parent, F, Vector3.new(-1, Y, 3.8), Vector3.new(1, 0, 0), false)
	service.Name = "ServiceCart"
	CollectionService:AddTag(service, "ServiceCart")
	station(parent, Vector3.new(-6, Y + 10.5, 0), "🛗", "Elevador", "Baja al Lobby")
	station(parent, Vector3.new(-4, Y + 8, -4), "☕", "Café", "Mantén E 3 s · +energía")
	station(parent, Vector3.new(-1, Y + 6.5, 4), "🧺", "Carrito de servicio", "Pedidos del piso", C.green)
	station(parent, Vector3.new(-9, Y + 9.5, 5), "⚡", "Fusibles y llave", "Mantenimiento")
	-- Carritos de limpieza
	cart(parent, F, Vector3.new(20, Y, 3.5), Vector3.new(1, 0, 0))
	cart(parent, F, Vector3.new(97, Y, 24), Vector3.new(0, 0, 1))
	sign(parent, CFrame.lookAt(Vector3.new(10, Y + 5, 5.4), Vector3.new(10, Y + 5, 0)), "🧺 Limpieza", "Limpia las habitaciones que dejan los huéspedes. A veces dejan algo más.", 4, 2.4)

	-- Cuadros
	for _, x in { 25, 45, 65 } do
		painting(parent, F, Vector3.new(x, Y + 6, -5.45), Vector3.new(0, 0, 1), Color3.fromRGB(50 + x, 40, 60))
	end
	for _, x in { 35, 72 } do
		painting(parent, F, Vector3.new(x, Y + 6, 5.45), Vector3.new(0, 0, -1), Color3.fromRGB(40, 50 + x, 60))
	end
	painting(parent, F, Vector3.new(99.45, Y + 6, 15), Vector3.new(-1, 0, 0), Color3.fromRGB(90, 60, 40))
	painting(parent, F, Vector3.new(99.45, Y + 6, 55), Vector3.new(-1, 0, 0), Color3.fromRGB(60, 40, 90))
	painting(parent, F, Vector3.new(88.55, Y + 6, 40), Vector3.new(1, 0, 0), Color3.fromRGB(40, 80, 60))
	painting(parent, F, Vector3.new(88.55, Y + 6, 62), Vector3.new(1, 0, 0), Color3.fromRGB(80, 40, 40))

	-- Lámparas del pasillo
	for x = 0, 84, 12 do
		lamp(parent, F, Vector3.new(x, Y + 10.6, 0), nil, true)
	end
	-- Una luz en cada habitación
	for _, bed in parent:GetChildren() do
		if bed.Name == "Bed" and bed:IsA("BasePart") and bed.Position.Y > Builder.FLOOR1_Y - 5 then
			lamp(parent, F, bed.Position + Vector3.new(0, 9, 0), false)
		end
	end
	for z = 15, 63, 12 do
		lamp(parent, F, Vector3.new(94, Y + 10.6, z), nil, true)
	end

	-- Plantas, mesa con teléfono, sillón
	plant(parent, F, Vector3.new(-7.5, Y, 4))
	plant(parent, F, Vector3.new(98, Y, 67))
	plant(parent, F, Vector3.new(90, Y, 67))
	block(parent, "HallTable", Vector3.new(2, 3, 4), Vector3.new(98.5, Y + 1.5, 10), C.darkWood, Enum.Material.Wood)
	local phone = block(parent, "Phone", Vector3.new(1.2, 0.6, 0.8), Vector3.new(98.5, Y + 3.3, 10), C.midnight)
	tagPoint(phone, "Phone", F)
	armchair(parent, F, Vector3.new(97.5, Y, 31), Vector3.new(-1, 0, 0))

	-- Ductos y espejo
	for _, pos in { Vector3.new(50, Y + 11.9, 0), Vector3.new(94, Y + 11.9, 45) } do
		local vent = block(parent, "Vent", Vector3.new(3, 0.2, 3), pos, Color3.fromRGB(60, 60, 60), Enum.Material.DiamondPlate)
		tagPoint(vent, "Vent", F)
	end
	local mirror = block(parent, "Mirror", Vector3.new(6, 8, 0.2), CFrame.lookAt(Vector3.new(94, Y + 5, 69.4), Vector3.new(94, Y + 5, 0)), Color3.fromRGB(200, 215, 220), Enum.Material.Glass)
	mirror.Reflectance = 0.5
	tagPoint(mirror, "Mirror", F)

	-- Lugares en la pared donde puede aparecer una puerta que no existe
	tagPoint(marker(parent, "WallSlot", CFrame.lookAt(Vector3.new(55, Y, 5.4), Vector3.new(55, Y, 0))), "WallSlot", F, { Number = "112" })
	tagPoint(marker(parent, "WallSlot", CFrame.lookAt(Vector3.new(0, Y, -5.4), Vector3.new(0, Y, 0))), "WallSlot", F, { Number = "113" })
	tagPoint(marker(parent, "WallSlot", CFrame.lookAt(Vector3.new(99.4, Y, 62), Vector3.new(90, Y, 62))), "WallSlot", F, { Number = "113" })

	-- Lugares para huéspedes raros y fantasmas
	for _, info in { { Vector3.new(15, Y, -3.5), "101" }, { Vector3.new(45, Y, 3.5), "104" }, { Vector3.new(75, Y, -3.5), "107" }, { Vector3.new(91, Y, 50), "110" } } do
		tagPoint(marker(parent, "GuestSpot", info[1] + Vector3.new(0, 3, 0)), "GuestSpot", F, { Room = info[2] })
	end
	for _, pos in { Vector3.new(40, Y + 3, 0), Vector3.new(70, Y + 3, 0), Vector3.new(94, Y + 3, 40) } do
		tagPoint(marker(parent, "GhostArea", pos), "GhostArea", F)
	end
	for _, pos in { Vector3.new(8, Y + 1.25, -3.5), Vector3.new(60, Y + 1.25, 3.5), Vector3.new(94, Y + 1.25, 60) } do
		tagPoint(marker(parent, "ExtraSpot", pos), "ExtraSpot", F)
	end

	-- Cámaras
	local cams = {
		{ Vector3.new(-8, Y + 10, -4), Vector3.new(60, Y + 2, 0), "Piso 1: pasillo A" },
		{ Vector3.new(98, Y + 10, -4), Vector3.new(20, Y + 2, 2), "Piso 1: esquina" },
		{ Vector3.new(94, Y + 10, 68), Vector3.new(94, Y + 2, 10), "Piso 1: pasillo B" },
	}
	for i, c in cams do
		local cam = marker(parent, "CCTV", CFrame.lookAt(c[1], c[2]))
		CollectionService:AddTag(cam, "CCTV")
		cam:SetAttribute("Order", 10 + i)
		cam:SetAttribute("Label", c[3])
	end
end

------------------------------------------------------------------

function Builder.build()
	local existing = workspace:FindFirstChild("Hotel")
	if existing then
		existing:Destroy()
	end
	root = Instance.new("Folder")
	root.Name = "Hotel"
	root.Parent = workspace

	local exterior = Instance.new("Folder")
	exterior.Name = "Exterior"
	exterior.Parent = root
	local lobby = Instance.new("Folder")
	lobby.Name = "Lobby"
	lobby.Parent = root
	local floor1 = Instance.new("Folder")
	floor1.Name = "Piso1"
	floor1.Parent = root
	local dynamic = Instance.new("Folder")
	dynamic.Name = "Dynamic" -- aquí aparecen huéspedes, fantasmas y objetos de anomalías
	dynamic.Parent = root
	Builder.dynamic = dynamic

	buildLighting()
	buildExterior(exterior)
	buildLobby(lobby)
	buildFloor1(floor1)

	-- Quitar la placa base por defecto si existe
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate:Destroy()
	end
	return root
end

function Builder.floorOf(position: Vector3): string
	if position.Y > Builder.FLOOR1_Y - 10 then
		return "Piso1"
	end
	return "Lobby"
end

function Builder.floorName(floor: string): string
	if floor == "Piso1" then
		return "Piso 1"
	end
	return "Lobby"
end

return Builder
