-- LobbyBuilder: arma la Plaza Véspera, frente al hotel, donde esperan hasta 30 jugadores.
-- Bloques de prueba (gray-box). Se pueden cambiar por modelos sin tocar el código si mantienes
-- los nombres y tags: "GroupElevator" (atributos Index, Capacity) y "Leaderboard".

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")

local Builder = {}

local C = {
	wine = Color3.fromHex("6B1E2E"),
	green = Color3.fromHex("1F3B33"),
	brass = Color3.fromHex("C9A227"),
	cream = Color3.fromHex("EFE3C8"),
	neon = Color3.fromHex("39FF88"),
	stone = Color3.fromRGB(60, 58, 66),
	warm = Color3.fromRGB(255, 205, 140),
}

local function block(parent, name, size, where, color, material)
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

local function surfaceText(part: BasePart, face: Enum.NormalId, ppS: number)
	local gui = Instance.new("SurfaceGui")
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = ppS
	gui.LightInfluence = 0
	gui.Parent = part
	return gui
end

local function label(parent, text, size, pos, color, font)
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = size
	t.Position = pos
	t.Font = font or Enum.Font.BuilderSansBold
	t.TextScaled = true
	t.TextWrapped = true
	t.TextColor3 = color
	t.Text = text
	t.Parent = parent
	return t
end

local function sign(parent, cf: CFrame, title: string, body: string, w: number, h: number)
	block(parent, "CartelMarco", Vector3.new(w + 0.4, h + 0.4, 0.2), cf * CFrame.new(0, 0, 0.1), C.brass, Enum.Material.Metal)
	local p = block(parent, "Cartel", Vector3.new(w, h, 0.1), cf * CFrame.new(0, 0, -0.05), C.cream)
	local gui = surfaceText(p, Enum.NormalId.Front, 40)
	label(gui, title, UDim2.fromScale(1, 0.28), UDim2.fromScale(0, 0.03), C.wine, Enum.Font.Merriweather)
	label(gui, body, UDim2.fromScale(0.9, 0.64), UDim2.fromScale(0.05, 0.33), Color3.fromRGB(40, 30, 25), Enum.Font.BuilderSans)
	return p
end

local function lamppost(parent, pos: Vector3)
	block(parent, "Poste", Vector3.new(0.6, 12, 0.6), pos + Vector3.new(0, 6, 0), Color3.fromRGB(30, 30, 35), Enum.Material.Metal)
	local bulb = block(parent, "Farol", Vector3.new(1.6, 1.6, 1.6), pos + Vector3.new(0, 12.6, 0), C.warm, Enum.Material.Neon)
	bulb.Shape = Enum.PartType.Ball
	local l = Instance.new("PointLight")
	l.Color = C.warm
	l.Range = 26
	l.Brightness = 2
	l.Shadows = false
	l.Parent = bulb
end

local function tree(parent, pos: Vector3)
	block(parent, "Tronco", Vector3.new(1.4, 7, 1.4), pos + Vector3.new(0, 3.5, 0), Color3.fromRGB(70, 50, 35), Enum.Material.Wood)
	local top = block(parent, "Copa", Vector3.new(8, 8, 8), pos + Vector3.new(0, 10, 0), Color3.fromRGB(30, 60, 40), Enum.Material.Grass)
	top.Shape = Enum.PartType.Ball
end

local function bench(parent, cf: CFrame)
	local seat = Instance.new("Seat")
	seat.Name = "Banca"
	seat.Size = Vector3.new(6, 1, 2)
	seat.CFrame = cf * CFrame.new(0, 1.5, 0)
	seat.Color = Color3.fromRGB(90, 60, 40)
	seat.Material = Enum.Material.Wood
	seat.Anchored = true
	seat.Parent = parent
	block(parent, "Respaldo", Vector3.new(6, 2, 0.4), cf * CFrame.new(0, 2.8, 0.9), Color3.fromRGB(90, 60, 40), Enum.Material.Wood)
end

-- Ascensor de grupo: piso marcado + marco + cartel con contador
local function elevator(parent, index: number, pos: Vector3, capacity: number, title: string)
	local m = Instance.new("Model")
	m.Name = "Ascensor" .. index
	m.Parent = parent
	-- Marco de latón contra la fachada
	block(m, "MarcoIzq", Vector3.new(1, 12, 1), pos + Vector3.new(-5.5, 6, -4.5), C.brass, Enum.Material.Metal)
	block(m, "MarcoDer", Vector3.new(1, 12, 1), pos + Vector3.new(5.5, 6, -4.5), C.brass, Enum.Material.Metal)
	block(m, "MarcoArriba", Vector3.new(12, 1, 1), pos + Vector3.new(0, 12.5, -4.5), C.brass, Enum.Material.Metal)
	block(m, "Puerta", Vector3.new(10, 11.5, 0.4), pos + Vector3.new(0, 5.9, -5), Color3.fromRGB(150, 120, 50), Enum.Material.Metal)
	-- Zona donde te paras
	local pad = block(m, "Zona", Vector3.new(10, 0.3, 8), pos + Vector3.new(0, 0.2, 0), C.green, Enum.Material.Fabric)
	pad.CanCollide = false
	local edge = block(m, "Borde", Vector3.new(10.4, 0.1, 8.4), pos + Vector3.new(0, 0.06, 0), C.neon, Enum.Material.Neon)
	edge.CanCollide = false
	CollectionService:AddTag(pad, "GroupElevator")
	pad:SetAttribute("Index", index)
	pad:SetAttribute("Capacity", capacity)
	pad:SetAttribute("Title", title)
	-- Cartel con el contador
	local board = block(m, "Contador", Vector3.new(10, 3, 0.3), pos + Vector3.new(0, 15, -4.6), Color3.fromRGB(14, 18, 32))
	local gui = surfaceText(board, Enum.NormalId.Front, 30)
	local t = label(gui, title, UDim2.fromScale(1, 0.5), UDim2.fromScale(0, 0), C.brass, Enum.Font.Merriweather)
	t.Name = "Titulo"
	local s = label(gui, "0/" .. capacity .. " · Párate aquí", UDim2.fromScale(1, 0.48), UDim2.fromScale(0, 0.5), C.neon)
	s.Name = "Estado"
	return pad, s
end

function Builder.build()
	local map = Instance.new("Folder")
	map.Name = "Plaza"
	map.Parent = workspace

	-- Noche
	Lighting.ClockTime = 0.5
	Lighting.Brightness = 1.5
	Lighting.Ambient = Color3.fromRGB(70, 65, 80)
	Lighting.OutdoorAmbient = Color3.fromRGB(70, 70, 95)
	Lighting.ExposureCompensation = 0.3
	Lighting.FogColor = Color3.fromRGB(20, 18, 30)
	Lighting.FogStart = 120
	Lighting.FogEnd = 320

	-- Piso de la plaza y calle
	block(map, "Plaza", Vector3.new(220, 2, 180), Vector3.new(0, -1, 20), C.stone, Enum.Material.Cobblestone)
	block(map, "Calle", Vector3.new(220, 2, 30), Vector3.new(0, -1.1, 125), Color3.fromRGB(35, 35, 40), Enum.Material.Asphalt)
	block(map, "Pasto", Vector3.new(400, 1, 400), Vector3.new(0, -2.2, 0), Color3.fromRGB(30, 50, 35), Enum.Material.Grass)

	-- Fachada del Hotel Véspera
	block(map, "Fachada", Vector3.new(140, 60, 6), Vector3.new(0, 30, -48), C.wine, Enum.Material.Brick)
	block(map, "Cornisa", Vector3.new(144, 2, 8), Vector3.new(0, 60, -48), C.brass, Enum.Material.Metal)
	for x = -60, 60, 15 do
		for y = 22, 52, 12 do
			local w = block(map, "Ventana", Vector3.new(5, 7, 0.3), Vector3.new(x, y, -44.8), Color3.fromRGB(255, 210, 140), Enum.Material.Neon)
			w.Transparency = (x + y) % 3 == 0 and 0.75 or 0.1
		end
	end
	local signPart = block(map, "Letrero", Vector3.new(60, 8, 1), Vector3.new(0, 66, -46), Color3.fromRGB(14, 18, 32))
	local gui = surfaceText(signPart, Enum.NormalId.Front, 12)
	label(gui, "HOTEL VÉSPERA", UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), C.neon, Enum.Font.Merriweather)
	local glow = Instance.new("PointLight")
	glow.Color = C.neon
	glow.Range = 40
	glow.Brightness = 1.5
	glow.Parent = signPart

	-- Ascensores de grupo (hasta 4) y uno para jugar solo
	local elevators = {}
	local xs = { -42, -14, 14, 42 }
	for i, x in xs do
		table.insert(elevators, { elevator(map, i, Vector3.new(x, 0, -38), 4, "🛗 Ascensor " .. i .. " · Grupo") })
	end
	table.insert(elevators, { elevator(map, 5, Vector3.new(64, 0, -38), 1, "🧍 Turno solo") })

	-- Carteles de ayuda
	sign(map, CFrame.lookAt(Vector3.new(-30, 5, -10), Vector3.new(-30, 5, 40)), "🌙 Cómo empezar", "Párate en un ascensor con tus amigos (hasta 4). Cuando termina la cuenta, viajan juntos al hotel. ¿Solo? Usa el ascensor de la derecha.", 12, 7)
	sign(map, CFrame.lookAt(Vector3.new(30, 5, -10), Vector3.new(30, 5, 40)), "🔥 Racha", "Cada turno que terminas suma a tu racha. Si pierdes un turno, vuelve a 0. ¡Presúmela arriba de tu avatar!", 12, 7)

	-- Tablero de los mejores
	local lb = block(map, "TableroRecords", Vector3.new(16, 20, 1), CFrame.lookAt(Vector3.new(-80, 11, 10), Vector3.new(0, 11, 10)), Color3.fromRGB(14, 18, 32))
	block(map, "TableroMarco", Vector3.new(16.6, 20.6, 0.6), CFrame.lookAt(Vector3.new(-80.4, 11, 10), Vector3.new(0, 11, 10)), C.brass, Enum.Material.Metal)
	CollectionService:AddTag(lb, "Leaderboard")

	-- Fuente, faroles, bancas y árboles
	local fountain = block(map, "Fuente", Vector3.new(14, 2, 14), Vector3.new(0, 1, 30), Color3.fromRGB(120, 115, 125), Enum.Material.Marble)
	fountain.Shape = Enum.PartType.Cylinder
	fountain.CFrame = CFrame.new(0, 1, 30) * CFrame.Angles(0, 0, math.rad(90))
	local water = block(map, "Agua", Vector3.new(0.4, 12, 12), CFrame.new(0, 1.9, 30) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 120, 160), Enum.Material.Glass)
	water.Shape = Enum.PartType.Cylinder
	water.Transparency = 0.3
	water.CanCollide = false
	for _, p in { Vector3.new(-50, 0, 0), Vector3.new(50, 0, 0), Vector3.new(-50, 0, 60), Vector3.new(50, 0, 60), Vector3.new(-20, 0, -20), Vector3.new(20, 0, -20), Vector3.new(0, 0, 90) } do
		lamppost(map, p)
	end
	for _, p in { Vector3.new(-90, 0, 60), Vector3.new(90, 0, 60), Vector3.new(-95, 0, -20), Vector3.new(95, 0, -20), Vector3.new(-70, 0, 95), Vector3.new(70, 0, 95) } do
		tree(map, p)
	end
	bench(map, CFrame.new(-15, 0, 45) * CFrame.Angles(0, math.rad(180), 0))
	bench(map, CFrame.new(15, 0, 45) * CFrame.Angles(0, math.rad(180), 0))
	bench(map, CFrame.new(-15, 0, 15))
	bench(map, CFrame.new(15, 0, 15))

	-- Aparición
	local spawn = Instance.new("SpawnLocation")
	spawn.Size = Vector3.new(12, 1, 12)
	spawn.CFrame = CFrame.new(0, 0.5, 70)
	spawn.Anchored = true
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = map

	-- Paredes invisibles en el borde
	for _, w in { { Vector3.new(2, 40, 200), Vector3.new(-111, 20, 20) }, { Vector3.new(2, 40, 200), Vector3.new(111, 20, 20) }, { Vector3.new(224, 40, 2), Vector3.new(0, 20, 141) } } do
		local wall = block(map, "Limite", w[1], w[2], Color3.new(), Enum.Material.SmoothPlastic)
		wall.Transparency = 1
	end

	return elevators
end

return Builder
