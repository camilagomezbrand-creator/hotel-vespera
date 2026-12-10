-- Guide: te dice en todo momento qué hacer, con una tarjeta arriba y una línea verde que te lleva al lugar.
-- Se apaga en ⚙️ Opciones si ya no la necesitas.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local UI = require(script.Parent.UI)
local Store = require(script.Parent.Store)

local player = Players.LocalPlayer
local C = UI.C

local Guide = {}
Guide.enabled = true

local card: Frame
local cardText: TextLabel
local pin: BillboardGui
local pinText: TextLabel
local beam: Beam
local fromAtt: Attachment
local toAtt: Attachment
local anchor: Part

local visitedFloor1 = false

local function hrp(): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function posOf(inst: Instance): Vector3?
	if inst:IsA("BasePart") then
		return inst.Position
	elseif inst:IsA("Model") then
		return inst:GetPivot().Position
	end
	return nil
end

local function onFloor1(pos: Vector3): boolean
	return pos.Y > 40
end

local function firstTagged(tag: string, floor1: boolean?): BasePart?
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsA("BasePart") and (floor1 == nil or onFloor1(p.Position) == floor1) then
			return p
		end
	end
	return nil
end

local function nearestTagged(tag: string): BasePart?
	local me = hrp()
	local best, bestD = nil, math.huge
	for _, p in CollectionService:GetTagged(tag) do
		if p:IsA("BasePart") and me then
			local d = (p.Position - me.Position).Magnitude + (math.abs(p.Position.Y - me.Position.Y) > 20 and 200 or 0)
			if d < bestD then
				best, bestD = p, d
			end
		end
	end
	return best
end

local function doorOf(room: string): BasePart?
	for _, d in CollectionService:GetTagged("RoomDoor") do
		if d:GetAttribute("Room") == room then
			return d
		end
	end
	return nil
end

-- La ⚠ más cercana (anomalías reportadas que falta arreglar)
local function nearestFix(): Instance?
	local me = hrp()
	local hotel = workspace:FindFirstChild("Hotel")
	if not me or not hotel then
		return nil
	end
	local best, bestD = nil, math.huge
	for _, gui in hotel:GetDescendants() do
		if gui:IsA("BillboardGui") and gui.Name == "FixMarker" and gui.Adornee then
			local p = posOf(gui.Adornee)
			local d = p and (p - me.Position).Magnitude or math.huge
			if d < bestD then
				best, bestD = gui.Adornee, d
			end
		end
	end
	return best
end

local function teamHasRole(roleId: string): boolean
	local snap = Store.snap
	if not snap or not snap.roster then
		return false
	end
	for _, r in snap.roster do
		if r.role == roleId then
			return true
		end
	end
	return false
end

-- Decide el objetivo actual: (texto, lugar)
local function objective(): (string?, Instance?)
	local phase = Store.phase()
	local snap = Store.snap
	local now = workspace:GetServerTimeNow()
	if phase == "Results" then
		return nil, nil
	end
	if not snap or not snap.clockedIn then
		return "Elige cómo jugar: toca ☰ Menú > Empezar turno (o ve al tablero 📋 de la pared derecha)", firstTagged("ClockIn")
	end
	if phase ~= "Shift" then
		local cd = workspace:GetAttribute("CountdownEndsAt")
		local secs = cd and math.max(0, math.ceil(cd - now)) or 0
		return "¡Listo! El turno empieza en " .. secs .. " s. Mientras, mira bien el lobby.", nil
	end

	if player:GetAttribute("Captured") then
		return "😴 Te atraparon: cambia de cámara con ◀ ▶ y reporta lo raro desde aquí.", nil
	end

	local me = hrp()
	local role = Store.myRole()
	local hour = workspace:GetAttribute("HourIndex") or 1
	if me and onFloor1(me.Position) then
		visitedFloor1 = true
	end

	-- 1) Sueño
	local energy = player:GetAttribute("Energy") or 100
	if energy < 30 then
		return "☕ Tienes sueño: toma café en la máquina (mantén E 3 segundos).", nearestTagged("CoffeeMachine")
	end

	-- 2) Lo que llevas en la mano
	local carrying = player:GetAttribute("Carrying")
	if carrying == "Galleta" then
		local ghost = workspace:FindFirstChild("FantasmaTravieso", true)
		return "🍪 Llévale la galleta al fantasma travieso y pulsa E.", ghost
	end
	if carrying and snap.tasks then
		for _, t in snap.tasks do
			if t.kind == "order" and (t.item == carrying or string.find(t.text, carrying, 1, true)) then
				return "🧺 Lleva " .. carrying .. " a la puerta de la " .. t.room .. " y pulsa E.", doorOf(t.room)
			end
		end
	end

	-- 3) Anomalías reportadas sin arreglar
	local fix = nearestFix()
	if fix then
		return "🔧 Arregla lo reportado antes de la campanada: ve a la ⚠ y mantén E.", fix
	end

	-- 4) Mostrador
	local deskIsMine = role == "Todos" or role == "Recepcion" or not teamHasRole("Recepcion")
	if snap.deskWaiting and deskIsMine then
		return "🛎️ Un huésped espera: ve al mostrador y toca el timbre (E). Compara con el libro.", firstTagged("DeskBell")
	end

	-- 5) Tareas de huéspedes según tu rol
	if snap.tasks then
		for _, t in snap.tasks do
			local mine = role == "Todos"
				or (role == "Limpieza" and (t.kind == "clean" or t.kind == "order"))
				or (role == "Mantenimiento" and t.kind == "complaint")
				or (role == "Recepcion" and t.vip)
				or (not teamHasRole("Limpieza") and t.kind ~= "complaint")
				or (not teamHasRole("Mantenimiento") and t.kind == "complaint")
			if mine then
				if t.kind == "order" then
					local item = t.item or "el pedido"
					return "🧺 " .. t.text .. ": primero toma " .. item .. " en el carrito de servicio 🧺 (hay uno en el lobby y otro en el Piso 1).", nearestTagged("ServiceCart")
				elseif t.kind == "clean" then
					return "🧹 " .. t.text .. ": ve a la puerta y mantén E.", doorOf(t.room)
				elseif t.kind == "complaint" then
					return "🔧 " .. t.text .. ": ve a revisar (mantén E en la puerta).", doorOf(t.room)
				end
			end
		end
	end

	-- 6) Primera hora: memorizar
	if hour == 1 then
		if not visitedFloor1 then
			return "👀 Memoriza cómo se ve el lobby. Luego sube al Piso 1 por el elevador 🛗.", firstTagged("ElevatorDoor", false)
		end
		return "👀 Recorre el pasillo del Piso 1 y memoriza cuadros, puertas y lámparas.", nil
	end

	-- 7) Lo normal según el rol
	if role == "Seguridad" then
		return "🔦 Patrulla con la linterna (F) o vigila desde el cuarto de cámaras. Si algo cambió: REPORTAR.", nil
	elseif role == "Recepcion" then
		return "🛎️ Quédate cerca del mostrador y revisa el libro (📖). Busca huéspedes raros.", firstTagged("DeskBell")
	end
	return "🔍 Busca lo que cambió. Pon la mira verde encima y pulsa REPORTAR (Q).", nil
end

------------------------------------------------------------------

local targetPos: Vector3? = nil

local function setTarget(target: Instance?)
	local me = hrp()
	local tp = target and posOf(target)
	if target and tp and me then
		-- Si está en otro piso, primero al elevador de tu piso
		if math.abs(tp.Y - me.Position.Y) > 20 then
			local elev = firstTagged("ElevatorDoor", onFloor1(me.Position))
			if elev then
				target, tp = elev, elev.Position
			end
		end
		pin.Adornee = target :: any
		pin.Enabled = true
		pinText.Text = "📍 " .. math.floor(((tp :: Vector3) - me.Position).Magnitude) .. " m"
		targetPos = tp
		beam.Enabled = true
	else
		pin.Enabled = false
		beam.Enabled = false
		targetPos = nil
	end
end

function Guide.start(parent: ScreenGui)
	card = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 82),
		Size = UDim2.new(0.6, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.midnight,
		BackgroundTransparency = 0.15,
		Visible = false,
		Parent = parent,
	}, { UI.corner(10), UI.stroke(C.neon, 2), UI.padding(8), UI.new("UISizeConstraint", { MaxSize = Vector2.new(560, 200) }) }) :: Frame
	cardText = UI.label("", {
		TextColor3 = C.cream,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 18,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = card,
	}) :: TextLabel

	pin = UI.new("BillboardGui", {
		Name = "GuidePin",
		Size = UDim2.fromOffset(110, 40),
		StudsOffset = Vector3.new(0, 4, 0),
		AlwaysOnTop = true,
		Enabled = false,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: BillboardGui
	pinText = UI.label("📍", {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = C.neon,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 22,
		TextStrokeTransparency = 0.2,
		Parent = pin,
	}) :: TextLabel

	-- Línea verde del jugador al objetivo (solo la ves tú)
	anchor = UI.new("Part", {
		Name = "GuideAnchor",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Transparency = 1,
		Size = Vector3.new(0.2, 0.2, 0.2),
		Parent = workspace.CurrentCamera,
	}) :: Part
	toAtt = UI.new("Attachment", { Parent = anchor }) :: Attachment
	local fromPart = anchor:Clone()
	fromPart.Name = "GuideFromAnchor"
	fromPart.Parent = workspace.CurrentCamera
	fromAtt = UI.new("Attachment", { Parent = fromPart }) :: Attachment
	RunService.RenderStepped:Connect(function()
		local me = hrp()
		if targetPos and me then
			fromPart.Position = me.Position - Vector3.new(0, 2.5, 0)
			anchor.Position = targetPos
		end
	end)
	beam = UI.new("Beam", {
		Attachment0 = fromAtt,
		Attachment1 = toAtt,
		Color = ColorSequence.new(C.neon),
		Transparency = NumberSequence.new(0.35, 0.8),
		Width0 = 0.35,
		Width1 = 0.35,
		FaceCamera = true,
		LightEmission = 1,
		Segments = 1,
		Enabled = false,
		Parent = anchor,
	}) :: Beam

	task.spawn(function()
		while true do
			task.wait(0.3)
			local text, target = nil, nil
			if Guide.enabled then
				local ok, t, g = pcall(objective)
				if ok then
					text, target = t, g
				end
			end
			if text then
				card.Visible = true
				cardText.Text = "🎯 " .. text
			else
				card.Visible = false
			end
			setTarget(target)
		end
	end)

	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		if workspace:GetAttribute("Phase") == "Shift" then
			visitedFloor1 = false
		end
	end)
end

return Guide
