-- AnomalyKinds: CÓMO cambia el hotel en cada tipo de anomalía.
-- Cada función recibe el punto del mapa y devuelve una tabla:
--   targets  = cosas que el jugador debe apuntar para reportarla
--   cleanup  = cómo dejar todo como estaba
--   escalate = (opcional) qué pasa si nadie la arregla a tiempo
--   alive    = true mientras la anomalía existe (los fantasmas revisan esto en sus bucles)

local TweenService = game:GetService("TweenService")
local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local NPC = require(script.Parent.NPC)
local Characters = require(script.Parent.Characters)
local Builder = require(script.Parent.HotelBuilder)
local State = require(script.Parent.State)

local NEON = Color3.fromHex("39FF88")
local rng = Random.new()

local Kinds = {}

------------------------------------------------------------------
-- Ayudantes
------------------------------------------------------------------

local function floatingText(adornee: BasePart, text: string, color: Color3?)
	local bb = Instance.new("BillboardGui")
	bb.Name = "AnomalyText"
	bb.Size = UDim2.fromOffset(160, 40)
	bb.StudsOffset = Vector3.new(0, 2.5, 0)
	bb.MaxDistance = 45
	bb.LightInfluence = 0
	bb.Adornee = adornee
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Font = Enum.Font.Fondamento
	l.TextScaled = true
	l.TextColor3 = color or Color3.fromRGB(230, 230, 255)
	l.TextStrokeTransparency = 0.3
	l.Text = text
	l.Parent = bb
	bb.Parent = adornee
	return bb
end

local function sound(parent: BasePart, id: string, looped: boolean): Sound?
	if id == "" then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = looped
	s.RollOffMaxDistance = 60
	s.Volume = 0.8
	s.Parent = parent
	s:Play()
	return s
end

local function remember(parts: { BasePart }, props: { string })
	local saved = {}
	for _, p in parts do
		local entry = {}
		for _, prop in props do
			entry[prop] = (p :: any)[prop]
		end
		saved[p] = entry
	end
	return function()
		for p, entry in saved do
			if p.Parent then
				for prop, v in entry do
					(p :: any)[prop] = v
				end
			end
		end
	end
end

local function partsOf(inst: Instance): { BasePart }
	local list = {}
	if inst:IsA("BasePart") then
		table.insert(list, inst)
	end
	for _, d in inst:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d)
		end
	end
	return list
end

local function roomGlow(room: string?)
	local r = room and Builder.rooms[room]
	return r and r.glow or nil
end

-- Jugador más cercano en el turno, en el mismo piso y no capturado
local function nearestPlayer(position: Vector3, maxDistance: number)
	local best, bestDist = nil, maxDistance
	for _, player in State.playersInShift() do
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hrp and not player:GetAttribute("Captured") then
			local d = (hrp.Position - position).Magnitude
			if math.abs(hrp.Position.Y - position.Y) < 15 and d < bestDist then
				best, bestDist = player, d
			end
		end
	end
	return best, bestDist
end

-- Bucle de persecución para fantasmas y monstruos que caminan
local function chase(inst, model: Model, onNear: (Player, number) -> ())
	local PathfindingService = game:GetService("PathfindingService")
	local hum = model:FindFirstChildOfClass("Humanoid")
	local root = model.PrimaryPart
	if not hum or not root then
		return
	end
	task.spawn(function()
		local lastPath = 0
		local nextPoint: Vector3? = nil
		while inst.alive and model.Parent do
			local target, dist = nearestPlayer(root.Position, 90)
			if target and target.Character then
				local hrp = target.Character:FindFirstChild("HumanoidRootPart") :: BasePart
				onNear(target, dist)
				if dist < 14 then
					hum:MoveTo(hrp.Position)
				else
					if os.clock() - lastPath > 1 then
						lastPath = os.clock()
						local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false })
						local ok = pcall(function()
							path:ComputeAsync(root.Position, hrp.Position)
						end)
						if ok and path.Status == Enum.PathStatus.Success then
							local wps = path:GetWaypoints()
							nextPoint = (wps[3] or wps[2] or wps[1]).Position
						else
							nextPoint = hrp.Position
						end
					end
					if nextPoint then
						hum:MoveTo(nextPoint)
					end
				end
			end
			task.wait(0.25)
		end
	end)
end

------------------------------------------------------------------
-- 🖼️ OBJETO
------------------------------------------------------------------

function Kinds.Tilt(point: BasePart)
	local m = point.Parent :: Model
	local orig = m:GetPivot()
	m:PivotTo(orig * CFrame.Angles(0, 0, math.rad(rng:NextNumber(14, 22) * (rng:NextInteger(0, 1) * 2 - 1))))
	return {
		targets = { m },
		cleanup = function()
			m:PivotTo(orig)
		end,
		escalate = function(stage)
			m:PivotTo(orig * CFrame.Angles(0, 0, math.rad(20 + stage * 15)))
		end,
	}
end

function Kinds.PaintingGlow(point: BasePart)
	local m = point.Parent :: Model
	local canvas = m:FindFirstChild("Canvas") :: BasePart
	local face = m:FindFirstChild("Face") :: BasePart?
	local restore = remember({ canvas, face :: BasePart }, { "Color", "Material" })
	canvas.Color = NEON
	canvas.Material = Enum.Material.Neon
	if face then
		face.Color = Color3.fromRGB(20, 20, 20)
	end
	return { targets = { m }, cleanup = restore }
end

function Kinds.Recolor(point: BasePart)
	local restore = remember({ point }, { "Color", "Material", "Size" })
	point.Color = Color3.fromRGB(220, 30, 40)
	point.Material = Enum.Material.Plastic
	return {
		targets = { point.Parent or point },
		cleanup = restore,
		escalate = function()
			point.Size = point.Size * 1.3
		end,
	}
end

function Kinds.ExtraSuitcase(point: BasePart)
	local m = Instance.new("Model")
	m.Name = "MaletaExtra"
	local body = Instance.new("Part")
	body.Size = Vector3.new(2.6, 2.2, 1)
	body.Color = Color3.fromRGB(110, 60, 35)
	body.Material = Enum.Material.Leather
	body.Anchored = true
	body.CFrame = CFrame.new(point.Position) * CFrame.Angles(0, math.rad(rng:NextInteger(0, 360)), 0)
	body.Parent = m
	local tag = Instance.new("Part")
	tag.Size = Vector3.new(0.6, 0.8, 0.05)
	tag.Color = NEON
	tag.Material = Enum.Material.Neon
	tag.Anchored = true
	tag.CFrame = body.CFrame * CFrame.new(0.8, 0.3, -0.55)
	tag.Parent = m
	m.Parent = Builder.dynamic
	return {
		targets = { m },
		cleanup = function()
			m:Destroy()
		end,
	}
end

function Kinds.Move(point: BasePart)
	local m = point.Parent :: Model
	local orig = m:GetPivot()
	m:PivotTo(orig * CFrame.new(0, 0, -rng:NextNumber(4, 6)) * CFrame.Angles(0, math.rad(rng:NextNumber(-25, 25)), 0))
	return {
		targets = { m },
		cleanup = function()
			m:PivotTo(orig)
		end,
	}
end

function Kinds.ClockWrong(point: BasePart)
	local label = point:FindFirstChild("Time", true) :: TextLabel
	point:SetAttribute("Override", "13:00")
	if label then
		label.Text = "13:00"
	end
	return {
		targets = { point },
		cleanup = function()
			point:SetAttribute("Override", nil)
			if label then
				label.Text = string.match(workspace:GetAttribute("HourLabel") or "11:00", "^[%d:]+") or "11:00"
			end
		end,
	}
end

function Kinds.Vanish(point: BasePart)
	local m = point.Parent :: Instance
	local parts = partsOf(m)
	local restore = remember(parts, { "Transparency", "CanCollide" })
	for _, p in parts do
		p.Transparency = 1
		p.CanCollide = false
	end
	-- La marca en la alfombra (lo que el jugador apunta)
	local mark = Instance.new("Part")
	mark.Name = "Marca"
	mark.Size = Vector3.new(3.6, 0.05, 3.2)
	mark.Color = Color3.fromRGB(30, 20, 15)
	mark.Transparency = 0.4
	mark.Anchored = true
	mark.CanCollide = false
	mark.CFrame = CFrame.new(point.Position.X, point.Position.Y - 0.75, point.Position.Z)
	mark.Parent = Builder.dynamic
	return {
		targets = { m, mark },
		cleanup = function()
			restore()
			mark:Destroy()
		end,
	}
end

function Kinds.DoorOpen(point: BasePart)
	local orig = point.CFrame
	local glow = roomGlow(point:GetAttribute("Room"))
	local open = function(angle)
		point.CFrame = orig * CFrame.new(2.5, 0, 0) * CFrame.Angles(0, math.rad(angle), 0) * CFrame.new(-2.5, 0, 0)
	end
	open(35)
	point.CanCollide = false
	if glow then
		glow.Enabled = true
	end
	return {
		targets = { point },
		cleanup = function()
			point.CFrame = orig
			point.CanCollide = true
			if glow then
				glow.Enabled = false
			end
		end,
		escalate = function()
			open(85)
		end,
	}
end

------------------------------------------------------------------
-- 💡 LUZ
------------------------------------------------------------------

local function lightOf(point: BasePart): PointLight?
	return point:FindFirstChildOfClass("PointLight")
end

function Kinds.LightOff(point: BasePart)
	local light = lightOf(point)
	local restore = remember({ point }, { "Color", "Material" })
	if light then
		light.Enabled = false
	end
	point.Material = Enum.Material.Glass
	point.Color = Color3.fromRGB(40, 40, 40)
	return {
		targets = { point },
		cleanup = function()
			restore()
			if light then
				light.Enabled = true
			end
		end,
	}
end

function Kinds.LightGreen(point: BasePart)
	local light = lightOf(point)
	local oldColor = light and light.Color
	local restore = remember({ point }, { "Color" })
	if light then
		light.Color = NEON
	end
	point.Color = NEON
	return {
		targets = { point },
		cleanup = function()
			restore()
			if light and oldColor then
				light.Color = oldColor
			end
		end,
	}
end

function Kinds.Flicker(point: BasePart)
	local light = lightOf(point)
	local inst
	inst = {
		targets = { point },
		cleanup = function()
			if light then
				light.Enabled = true
			end
		end,
	}
	task.spawn(function()
		while inst.alive ~= false and point.Parent do
			if light then
				light.Enabled = not light.Enabled
			end
			task.wait(rng:NextNumber(0.05, 0.4))
		end
		if light then
			light.Enabled = true
		end
	end)
	return inst
end

------------------------------------------------------------------
-- 🔊 SONIDO
------------------------------------------------------------------

local function soundAnomaly(point: BasePart, text: string, soundId: string, shake: boolean)
	local bb = floatingText(point, text)
	local s = sound(point, soundId, true)
	local orig = point.CFrame
	local inst
	inst = {
		targets = { point },
		cleanup = function()
			bb:Destroy()
			if s then
				s:Destroy()
			end
			point.CFrame = orig
		end,
	}
	task.spawn(function()
		local t = 0
		while inst.alive ~= false and point.Parent do
			t += 1
			bb.Enabled = t % 4 ~= 0
			if shake then
				point.CFrame = orig * CFrame.new(rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(-0.05, 0.05))
			end
			task.wait(0.25)
		end
	end)
	return inst
end

function Kinds.PhoneRing(point: BasePart)
	return soundAnomaly(point, "¡RIIING!", Config.Sounds.PhoneRing, true)
end

function Kinds.VentLaugh(point: BasePart)
	return soundAnomaly(point, "je je je...", Config.Sounds.Laugh, false)
end

function Kinds.RoomNoise(point: BasePart)
	local inst = soundAnomaly(point, "¡TOC TOC TOC!", Config.Sounds.Knocking, true)
	local glow = roomGlow(point:GetAttribute("Room"))
	if glow then
		glow.Enabled = true
	end
	local base = inst.cleanup
	inst.cleanup = function()
		base()
		if glow then
			glow.Enabled = false
		end
	end
	return inst
end

------------------------------------------------------------------
-- 🚪 ESPACIO
------------------------------------------------------------------

function Kinds.NumberSwap(point: BasePart)
	local label = point:FindFirstChild("Number", true) :: TextLabel
	local orig = label.Text
	local new = string.reverse(orig)
	if new == orig then
		new = "113"
	end
	label.Text = new
	return {
		targets = { point },
		cleanup = function()
			label.Text = orig
		end,
	}
end

function Kinds.ExtraDoor(point: BasePart)
	local number = point:GetAttribute("Number") or "113"
	local m = Instance.new("Model")
	m.Name = "PuertaQueNoExiste"
	local cf = point.CFrame * CFrame.new(0, 4.5, 0.1)
	local door = Instance.new("Part")
	door.Size = Vector3.new(5, 9, 0.4)
	door.CFrame = cf
	door.Color = Color3.fromRGB(55, 30, 25)
	door.Material = Enum.Material.Wood
	door.Anchored = true
	door.Parent = m
	local plate = Instance.new("Part")
	plate.Size = Vector3.new(2.4, 1, 0.2)
	plate.CFrame = cf * CFrame.new(0, 5.6, -0.3)
	plate.Color = Color3.fromHex("C9A227")
	plate.Material = Enum.Material.Metal
	plate.Anchored = true
	plate.Parent = m
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.Parent = plate
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.TextScaled = true
	t.Font = Enum.Font.Merriweather
	t.Text = number
	t.Parent = gui
	local under = Instance.new("Part")
	under.Size = Vector3.new(4.6, 0.1, 0.6)
	under.CFrame = cf * CFrame.new(0, -4.45, -0.3)
	under.Color = NEON
	under.Material = Enum.Material.Neon
	under.Anchored = true
	under.CanCollide = false
	under.Parent = m
	local light = Instance.new("PointLight")
	light.Color = NEON
	light.Range = 10
	light.Parent = under
	m.Parent = Builder.dynamic
	return {
		targets = { m },
		cleanup = function()
			m:Destroy()
		end,
		escalate = function()
			door.CFrame = cf * CFrame.new(2.5, 0, 0) * CFrame.Angles(0, math.rad(40), 0) * CFrame.new(-2.5, 0, 0)
		end,
	}
end

------------------------------------------------------------------
-- 🧍 HUÉSPED
------------------------------------------------------------------

function Kinds.SofaGuest(point: BasePart)
	local npc = NPC.create({
		name = "HuespedSinCara",
		model = "N08_Anomalo",
		faceless = true,
		skin = Color3.fromRGB(235, 230, 225),
		shirt = Color3.fromRGB(60, 60, 70),
		static = true,
		cframe = point.CFrame * CFrame.new(0, 2.2, -2.6),
		parent = Builder.dynamic,
	})
	return {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
end

function Kinds.RoomGuest(point: BasePart)
	local npc = NPC.create({
		name = "HuespedPasillo",
		model = Characters.pick(Characters.guests),
		shirt = Color3.fromRGB(rng:NextInteger(40, 200), rng:NextInteger(40, 200), rng:NextInteger(40, 200)),
		static = true,
		cframe = point.CFrame,
		parent = Builder.dynamic,
	})
	return {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
end

------------------------------------------------------------------
-- 👻 INTRUSOS
------------------------------------------------------------------

function Kinds.TransparentGuest(point: BasePart)
	local npc = NPC.create({
		name = "HuespedTransparente",
		model = "E03_Huesped000",
		shirt = Color3.fromRGB(170, 200, 255),
		skin = Color3.fromRGB(200, 220, 255),
		transparency = 0.6,
		glow = Color3.fromRGB(150, 190, 255),
		static = true,
		cframe = point.CFrame,
		parent = Builder.dynamic,
	})
	return {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
end

function Kinds.MirrorGhost(point: BasePart)
	local npc = NPC.create({
		name = "Silueta",
		model = "G01_Timido",
		shirt = Color3.fromRGB(10, 10, 12),
		skin = Color3.fromRGB(10, 10, 12),
		pants = Color3.fromRGB(10, 10, 12),
		faceless = true,
		transparency = 0.25,
		static = true,
		cframe = point.CFrame * CFrame.new(0, -1, -0.8),
		parent = Builder.dynamic,
	})
	return {
		targets = { point, npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
end

function Kinds.ElevatorLady(point: BasePart)
	local npc = NPC.create({
		name = "DamaDelElevador",
		model = "E02_DamaElevador",
		shirt = Color3.fromRGB(120, 120, 130),
		pants = Color3.fromRGB(120, 120, 130),
		skin = Color3.fromRGB(220, 220, 225),
		transparency = 0.15,
		static = true,
		cframe = point.CFrame * CFrame.new(0, -2, -2.2),
		parent = Builder.dynamic,
	})
	point:SetAttribute("Haunted", true)
	return {
		targets = { point, npc },
		cleanup = function()
			point:SetAttribute("Haunted", nil)
			NPC.fadeOut(npc, 1)
		end,
	}
end

function Kinds.MischievousGhost(point: BasePart)
	local center = point.Position
	local npc = NPC.create({
		name = "FantasmaTravieso",
		model = "G02_Travieso",
		shirt = Color3.fromRGB(240, 240, 255),
		skin = Color3.fromRGB(240, 240, 255),
		pants = Color3.fromRGB(240, 240, 255),
		transparency = 0.45,
		glow = Color3.fromRGB(200, 220, 255),
		static = true,
		height = 0.8,
		cframe = CFrame.new(center),
		parent = Builder.dynamic,
	})
	local inst
	inst = {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
	task.spawn(function()
		while inst.alive ~= false and npc.Parent do
			task.wait(rng:NextNumber(5, 9))
			if inst.alive == false or not npc.Parent then
				break
			end
			-- Flota a otro lugar cercano
			local goal = center + Vector3.new(rng:NextNumber(-10, 10), rng:NextNumber(0, 1.5), rng:NextNumber(-3, 3))
			local cf = CFrame.new(goal)
			for _, p in npc:GetDescendants() do
				if p:IsA("BasePart") then
					local offset = npc:GetPivot():ToObjectSpace(p.CFrame)
					TweenService:Create(p, TweenInfo.new(2, Enum.EasingStyle.Sine), { CFrame = cf * offset }):Play()
				end
			end
			-- Apaga un momento la lámpara más cercana
			local best, bestD = nil, 25
			for _, l in CollectionService:GetTagged("Lamp") do
				local d = (l.Position - goal).Magnitude
				if d < bestD then
					best, bestD = l, d
				end
			end
			local light = best and best:FindFirstChildOfClass("PointLight")
			if light and light.Enabled then
				light.Enabled = false
				task.delay(2, function()
					light.Enabled = true
				end)
			end
			-- Roba linternas cercanas
			local player, dist = nearestPlayer(goal, 8)
			if player and dist < 8 and player:GetAttribute("FlashlightOn") then
				player:SetAttribute("FlashlightOn", false)
				State.toast(player, "👻 ¡El fantasma te apagó la linterna! Préndela otra vez (F).", "warn")
			end
		end
	end)
	return inst
end

function Kinds.FollowerGhost(point: BasePart)
	local npc = NPC.create({
		name = "ElQueTeSigue",
		model = "G03_Seguidor",
		shirt = Color3.fromRGB(180, 200, 230),
		skin = Color3.fromRGB(180, 200, 230),
		pants = Color3.fromRGB(180, 200, 230),
		transparency = 0.4,
		glow = Color3.fromRGB(160, 200, 255),
		speed = 7,
		cframe = point.CFrame,
		parent = Builder.dynamic,
	})
	local inst
	inst = {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
	inst.alive = true
	chase(inst, npc, function(player, dist)
		if dist < 6 then
			local e = player:GetAttribute("Energy") or 100
			player:SetAttribute("Energy", math.max(0, e - Config.Energy.GhostDrainPerSecond * 0.25))
		end
	end)
	return inst
end

function Kinds.SlowMonster(point: BasePart, def)
	local isPipes = def.id == "criatura_tuberias"
	local npc = NPC.create({
		name = isPipes and "CriaturaTuberias" or "ManiquiSastre",
		model = isPipes and "M01_Tuberias" or "M02_Maniqui",
		shirt = isPipes and Color3.fromRGB(40, 70, 45) or Color3.fromRGB(225, 210, 185),
		skin = isPipes and Color3.fromRGB(30, 50, 35) or Color3.fromRGB(225, 210, 185),
		pants = isPipes and Color3.fromRGB(30, 50, 35) or Color3.fromRGB(200, 185, 160),
		faceless = true,
		height = 1.25,
		speed = 9,
		glow = isPipes and NEON or nil,
		cframe = point.CFrame + Vector3.new(0, 1, 0),
		parent = Builder.dynamic,
	})
	local inst
	inst = {
		targets = { npc },
		cleanup = function()
			NPC.fadeOut(npc, 1)
		end,
	}
	inst.alive = true
	chase(inst, npc, function(player, dist)
		if dist < 4 then
			State.capture(player, def.id)
		end
	end)
	return inst
end

-- Para anomalías que solo existen en el mostrador (huéspedes anómalos)
function Kinds.None(point: BasePart)
	return { targets = { point }, cleanup = function() end }
end

return Kinds
