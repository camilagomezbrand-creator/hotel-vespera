-- NPC: personajes de bloques para huéspedes, fantasmas y monstruos (placeholders).
-- Luego puedes cambiarlos por modelos de la Caja de herramientas que tengan Humanoid.

local PathfindingService = game:GetService("PathfindingService")
local Characters = require(script.Parent.Characters)

local NPC = {}

export type Options = {
	name: string?,
	shirt: Color3?,
	skin: Color3?,
	pants: Color3?,
	transparency: number?,
	faceless: boolean?,
	static: boolean?,
	speed: number?,
	height: number?, -- escala (1 = normal)
	label: string?,
	labelColor: Color3?,
	glow: Color3?,
	parent: Instance?,
	cframe: CFrame,
	model: string?, -- nombre del personaje 3D en ServerStorage/Personajes (si existe)
}

local function part(parent, name, size, color, transparency)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.Transparency = transparency or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = a
end

function NPC.create(opts: Options): Model
	local s = opts.height or 1
	local t = opts.transparency or 0
	local m = Instance.new("Model")
	m.Name = opts.name or "NPC"

	local root = part(m, "HumanoidRootPart", Vector3.new(2, 2, 1) * s, Color3.new(1, 1, 1), 1)
	local cf = opts.cframe
	root.CFrame = cf
	local torso: BasePart, head: BasePart

	local visual = Characters.visual(opts.model)
	if visual then
		-- Personaje 3D importado: se pega entero a la raíz invisible
		if s ~= 1 then
			pcall(function()
				visual:ScaleTo(s)
			end)
		end
		Characters.place(visual, cf, cf.Position.Y - 3 * s)
		for _, d in visual:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = false
				d.CanCollide = false
				d.CanQuery = true
				d.Massless = true
				d.Transparency = math.max(d.Transparency, t)
				weld(root, d)
			end
		end
		visual.Name = "Cuerpo"
		visual.Parent = m
		head = (visual:FindFirstChild("Head", true) :: BasePart?) or root
		torso = (visual:FindFirstChild("UpperTorso", true) :: BasePart?) or head
	else
		torso = part(m, "Torso", Vector3.new(2, 2, 1) * s, opts.shirt or Color3.fromRGB(90, 90, 110), t)
		local legs = part(m, "Legs", Vector3.new(1.8, 2, 0.9) * s, opts.pants or Color3.fromRGB(40, 40, 50), t)
		head = part(m, "Head", Vector3.new(1.2, 1.2, 1.2) * s, opts.skin or Color3.fromRGB(230, 190, 150), t)
		local armL = part(m, "ArmL", Vector3.new(0.6, 1.9, 0.6) * s, opts.shirt or Color3.fromRGB(90, 90, 110), t)
		local armR = part(m, "ArmR", Vector3.new(0.6, 1.9, 0.6) * s, opts.shirt or Color3.fromRGB(90, 90, 110), t)

		torso.CFrame = cf
		legs.CFrame = cf * CFrame.new(0, -2 * s, 0)
		head.CFrame = cf * CFrame.new(0, 1.65 * s, 0)
		armL.CFrame = cf * CFrame.new(-1.3 * s, 0, 0)
		armR.CFrame = cf * CFrame.new(1.3 * s, 0, 0)

		if not opts.faceless then
			local eyes = part(m, "Eyes", Vector3.new(0.7, 0.15, 0.05) * s, Color3.fromRGB(20, 20, 20), t)
			eyes.CFrame = head.CFrame * CFrame.new(0, 0.15 * s, -0.6 * s)
			weld(head, eyes)
			eyes.CanCollide = false
			eyes.Massless = true
		end

		for _, p in { torso, legs, head, armL, armR } do
			weld(root, p)
			p.CanCollide = false
			p.Massless = true
		end
	end

	if opts.glow then
		local light = Instance.new("PointLight")
		light.Color = opts.glow
		light.Range = 10
		light.Brightness = 1.5
		light.Parent = torso
	end

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2 * s
	hum.WalkSpeed = opts.speed or 10
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	hum.BreakJointsOnDeath = false
	hum.Parent = m

	m.PrimaryPart = root

	if opts.label then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(180, 36)
		bb.StudsOffset = Vector3.new(0, 3 * s, 0)
		bb.MaxDistance = 40
		bb.AlwaysOnTop = false
		bb.Parent = head
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.Size = UDim2.fromScale(1, 1)
		l.Font = Enum.Font.GothamBold
		l.TextScaled = true
		l.TextColor3 = opts.labelColor or Color3.new(1, 1, 1)
		l.TextStrokeTransparency = 0.4
		l.Text = opts.label
		l.Parent = bb
	end

	if opts.static then
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
	end

	m.Parent = opts.parent or workspace
	if not opts.static then
		pcall(function()
			root:SetNetworkOwner(nil) -- el servidor controla al NPC
		end)
	end
	return m
end

-- Camina hasta un punto usando pathfinding. Devuelve true si llegó.
function NPC.walkTo(m: Model, target: Vector3, maxSeconds: number?): boolean
	local hum = m:FindFirstChildOfClass("Humanoid")
	local root = m.PrimaryPart
	if not hum or not root or not m.Parent then
		return false
	end
	local deadline = os.clock() + (maxSeconds or 30)
	local path = PathfindingService:CreatePath({ AgentRadius = 1.5, AgentHeight = 5, AgentCanJump = false })
	local ok = pcall(function()
		path:ComputeAsync(root.Position, target)
	end)
	local waypoints
	if ok and path.Status == Enum.PathStatus.Success then
		waypoints = path:GetWaypoints()
	else
		waypoints = { { Position = target } }
	end
	for _, wp in waypoints do
		if not m.Parent or os.clock() > deadline then
			return false
		end
		hum:MoveTo(wp.Position)
		local arrived = false
		local conn = hum.MoveToFinished:Connect(function()
			arrived = true
		end)
		local t0 = os.clock()
		while not arrived and m.Parent and os.clock() - t0 < 6 do
			task.wait(0.1)
		end
		conn:Disconnect()
	end
	return m.Parent ~= nil
end

-- Mueve al NPC de golpe a otro lugar (por ejemplo, al salir del elevador)
function NPC.teleport(m: Model, position: Vector3)
	if m.PrimaryPart then
		m:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
	end
end

-- Desvanece y borra al NPC
function NPC.fadeOut(m: Model, seconds: number?)
	local TweenService = game:GetService("TweenService")
	local info = TweenInfo.new(seconds or 1.5)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" then
			TweenService:Create(d, info, { Transparency = 1 }):Play()
		end
	end
	task.delay(seconds or 1.5, function()
		m:Destroy()
	end)
end

return NPC
