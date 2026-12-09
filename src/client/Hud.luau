-- Hud: la pantalla durante el juego.
-- Arriba al centro: reloj. Arriba a la izquierda: Calma y Energía. Arriba a la derecha: contador y piso.
-- Abajo a la derecha: REPORTAR, linterna, radio, termo. Abajo a la izquierda: libro / menús del lobby.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local Store = require(script.Parent.Store)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Roles = require(Shared.Roles)

local player = Players.LocalPlayer
local C = UI.C

local Hud = {}
Hud.on = {} -- acciones de los botones (las conecta init.client)

local gui: ScreenGui
local toastHolder: Frame
local refs = {}

local function call(name: string)
	return function()
		local fn = Hud.on[name]
		if fn then
			fn()
		end
	end
end

local function bar(parent: Instance, y: number, icon: string, color: Color3)
	local holder = UI.new("Frame", {
		BackgroundColor3 = C.midnight,
		BackgroundTransparency = 0.2,
		Size = UDim2.new(1, 0, 0, 30),
		Position = UDim2.fromOffset(0, y),
		Parent = parent,
	}, { UI.corner(8), UI.stroke(C.brass, 1.5) })
	UI.label(icon, { Size = UDim2.fromOffset(30, 30), TextColor3 = C.cream, TextSize = 18, Parent = holder })
	local track = UI.new("Frame", {
		BackgroundColor3 = Color3.fromRGB(40, 40, 50),
		Position = UDim2.fromOffset(32, 7),
		Size = UDim2.new(1, -40, 0, 16),
		Parent = holder,
	}, { UI.corner(6) })
	local fill = UI.new("Frame", { BackgroundColor3 = color, Size = UDim2.fromScale(1, 1), Parent = track }, { UI.corner(6) })
	local text = UI.label("", {
		Size = UDim2.fromScale(1, 1),
		TextColor3 = C.white,
		TextSize = 14,
		Font = Enum.Font.BuilderSansBold,
		TextStrokeTransparency = 0.5,
		Parent = track,
	})
	return fill, text
end

function Hud.toast(text: string, kind: string?)
	if not toastHolder or text == "" then
		return
	end
	local color = UI.ToastColors[kind or "info"] or UI.ToastColors.info
	local t = UI.new("Frame", {
		BackgroundColor3 = color,
		BackgroundTransparency = 0.1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		LayoutOrder = -math.floor(os.clock() * 100),
		Parent = toastHolder,
	}, { UI.corner(8), UI.padding(6) })
	local l = UI.label(text, {
		TextColor3 = C.white,
		TextSize = 18,
		Font = Enum.Font.BuilderSansBold,
		AutomaticSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, 0, 0, 0),
		Parent = t,
	})
	-- máximo 4 mensajes a la vez
	local frames = {}
	for _, child in toastHolder:GetChildren() do
		if child:IsA("Frame") then
			table.insert(frames, child)
		end
	end
	table.sort(frames, function(a, b)
		return a.LayoutOrder < b.LayoutOrder
	end)
	for i = 5, #frames do
		frames[i]:Destroy()
	end
	task.delay(kind == "bad" and 6 or 4.5, function()
		if t.Parent then
			TweenService:Create(t, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
			TweenService:Create(l, TweenInfo.new(0.5), { TextTransparency = 1 }):Play()
			task.wait(0.5)
			t:Destroy()
		end
	end)
end

function Hud.build()
	gui = UI.new("ScreenGui", {
		Name = "HotelHUD",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	}) :: ScreenGui
	Hud.gui = gui

	-- ⏰ Reloj
	local clock = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 6),
		Size = UDim2.fromOffset(220, 70),
		BackgroundColor3 = C.cream,
		Parent = gui,
	}, { UI.corner(12), UI.stroke(C.brass, 3) })
	refs.hour = UI.label("LOBBY", {
		Font = Enum.Font.Merriweather,
		TextSize = 30,
		TextColor3 = C.wine,
		Size = UDim2.new(1, 0, 0, 40),
		Parent = clock,
	})
	refs.sub = UI.label("", { TextSize = 16, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 0, 24), Parent = clock })

	-- Mensajes
	toastHolder = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 84),
		Size = UDim2.new(0.5, 0, 0, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { UI.list(6), UI.new("UISizeConstraint", { MaxSize = Vector2.new(520, 300) }) }) :: Frame

	-- Calma y energía
	local bars = UI.new("Frame", {
		Position = UDim2.fromOffset(10, 8),
		Size = UDim2.fromOffset(250, 110),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	refs.calmFill, refs.calmText = bar(bars, 0, "🏨", C.neon)
	refs.energyFill, refs.energyText = bar(bars, 36, "☕", Color3.fromRGB(200, 140, 70))
	refs.role = UI.label("", {
		Position = UDim2.fromOffset(0, 72),
		Size = UDim2.new(1, 0, 0, 24),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = C.cream,
		TextStrokeTransparency = 0.5,
		Font = Enum.Font.BuilderSansBold,
		Parent = bars,
	})

	-- Contador, piso y lo que llevas
	local right = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 8),
		Size = UDim2.fromOffset(230, 90),
		BackgroundColor3 = C.midnight,
		BackgroundTransparency = 0.25,
		Parent = gui,
	}, { UI.corner(10), UI.stroke(C.brass, 1.5), UI.padding(6), UI.list(2) })
	refs.counter = UI.label("", { TextColor3 = C.cream, Font = Enum.Font.BuilderSansBold, Parent = right })
	refs.floor = UI.label("", { TextColor3 = C.cream, Parent = right })
	refs.carry = UI.label("", { TextColor3 = C.neon, Parent = right })

	-- Tareas de huéspedes
	refs.tasks = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -10, 0, 106),
		Size = UDim2.fromOffset(260, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = C.cream,
		BackgroundTransparency = 0.05,
		Visible = false,
		Parent = gui,
	}, { UI.corner(10), UI.stroke(C.brass, 2), UI.padding(8), UI.list(4) })

	-- Mira del centro (cámara de bolsillo)
	refs.crosshair = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(10, 10),
		BackgroundColor3 = C.neon,
		BackgroundTransparency = 0.2,
		Visible = false,
		Parent = gui,
	}, { UI.corner(5), UI.stroke(C.midnight, 1) })

	-- Aviso del mostrador / cuenta regresiva
	refs.banner = UI.new("TextLabel", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -150),
		Size = UDim2.fromOffset(360, 40),
		BackgroundColor3 = C.wine,
		TextColor3 = C.cream,
		Font = Enum.Font.BuilderSansBold,
		TextSize = 20,
		Visible = false,
		Parent = gui,
	}, { UI.corner(10), UI.stroke(C.brass, 2) })

	-- Botones abajo a la derecha
	local br = UI.new("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -12, 1, -12),
		Size = UDim2.fromOffset(300, 220),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	refs.report = UI.button("📸\nREPORTAR\n(Q)", C.neon, {
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(130, 130),
		TextColor3 = C.midnight,
		TextSize = 22,
		Parent = br,
	})
	refs.report.MouseButton1Click:Connect(call("report"))
	refs.flash = UI.button("🔦 F", C.midnight, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -140, 1, 0), Size = UDim2.fromOffset(72, 62), Parent = br })
	refs.flash.MouseButton1Click:Connect(call("flashlight"))
	refs.radio = UI.button("📻 V", C.midnight, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -140, 1, -68), Size = UDim2.fromOffset(72, 62), Parent = br })
	refs.radio.MouseButton1Click:Connect(call("radio"))
	refs.thermos = UI.button("☕ C", C.wine, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -220, 1, 0), Size = UDim2.fromOffset(72, 62), Visible = false, Parent = br })
	refs.thermos.MouseButton1Click:Connect(call("thermos"))

	-- Botones abajo a la izquierda (libro en turno, menús en el lobby)
	local bl = UI.new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 12, 1, -160),
		Size = UDim2.fromOffset(150, 300),
		BackgroundTransparency = 1,
		Parent = gui,
	}, { UI.list(8) })
	local function side(text, action)
		local b = UI.button(text, C.wine, { Size = UDim2.fromOffset(150, 56), TextSize = 18, Parent = bl })
		b.MouseButton1Click:Connect(call(action))
		return b
	end
	refs.bookBtn = side("📖 Libro (Tab)", "book")
	refs.archiveBtn = side("📁 Archivo", "archive")
	refs.shopBtn = side("🛒 Tienda", "shop")
	refs.wardrobeBtn = side("👔 Vestidor", "wardrobe")
	refs.optionsBtn = side("⚙️ Opciones", "options")

	-- Actualizar cada frame (barato: solo textos)
	RunService.RenderStepped:Connect(Hud.refresh)
	Store.SnapChanged:Connect(Hud.refreshTasks)
	Store.DataChanged:Connect(function()
		refs.thermos.Visible = Store.ownsPass("Cafetera") and Store.inShift()
	end)
end

local function floorName(): string
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp and hrp.Position.Y > 50 then
		return "Piso 1"
	end
	return "Lobby"
end

function Hud.refresh()
	local phase = Store.phase()
	local now = workspace:GetServerTimeNow()
	local inShift = Store.inShift()

	-- Reloj
	if phase == "Shift" or phase == "Results" then
		refs.hour.Text = workspace:GetAttribute("HourLabel") or ""
		local endsAt = workspace:GetAttribute("HourEndsAt")
		refs.sub.Text = endsAt and ("Campanada en " .. UI.formatTime(endsAt - now)) or ""
	else
		refs.hour.Text = "LOBBY"
		local cd = workspace:GetAttribute("CountdownEndsAt")
		refs.sub.Text = cd and ("El turno empieza en " .. math.ceil(cd - now) .. " s") or "Ficha entrada 📋 para empezar"
	end

	-- Calma
	local calm = workspace:GetAttribute("Calm") or 100
	refs.calmFill.Size = UDim2.fromScale(calm / 100, 1)
	refs.calmFill.BackgroundColor3 = C.red:Lerp(C.neon, calm / 100)
	refs.calmText.Text = "Calma: " .. (workspace:GetAttribute("AngerName") or "Tranquilo")

	-- Energía
	local energy = player:GetAttribute("Energy") or 100
	refs.energyFill.Size = UDim2.fromScale(energy / 100, 1)
	refs.energyText.Text = "Energía " .. math.floor(energy) .. "%"

	-- Derecha
	refs.counter.Text = "🔍 Reportadas esta hora: " .. (workspace:GetAttribute("ReportedThisHour") or 0)
	refs.floor.Text = "📍 " .. floorName()
	local carrying = player:GetAttribute("Carrying")
	refs.carry.Text = carrying and ("🧺 Llevas: " .. carrying) or ""
	local role = Roles.get(Store.myRole())
	refs.role.Text = inShift and (role.icon .. " " .. role.name) or ""

	-- Botones según la fase
	refs.report.Visible = inShift
	refs.crosshair.Visible = inShift
	refs.flash.BackgroundColor3 = player:GetAttribute("FlashlightOn") and C.brass or C.midnight
	refs.thermos.Visible = inShift and Store.ownsPass("Cafetera")
	refs.bookBtn.Visible = inShift
	refs.archiveBtn.Visible = not inShift
	refs.shopBtn.Visible = not inShift
	refs.wardrobeBtn.Visible = not inShift
	refs.optionsBtn.Visible = not inShift

	-- Aviso del mostrador
	local snap = Store.snap
	if inShift and snap and snap.deskWaiting and snap.deskDeadline then
		refs.banner.Visible = true
		refs.banner.Text = "🛎️ Huésped esperando: " .. math.max(0, math.ceil(snap.deskDeadline - now)) .. " s"
	elseif player:GetAttribute("Captured") then
		refs.banner.Visible = true
		refs.banner.Text = "😴 Atrapado: ayuda con las cámaras hasta la campanada"
	else
		refs.banner.Visible = false
	end

	-- Tiempo de las tareas
	for _, row in refs.tasks:GetChildren() do
		local deadline = row:GetAttribute("Deadline")
		if row:IsA("TextLabel") and deadline then
			row.Text = row:GetAttribute("Base") .. "  (" .. math.max(0, math.ceil(deadline - now)) .. " s)"
		end
	end
end

function Hud.refreshTasks()
	local snap = Store.snap
	for _, child in refs.tasks:GetChildren() do
		if child:IsA("TextLabel") then
			child:Destroy()
		end
	end
	if not snap or not Store.inShift() or #snap.tasks == 0 then
		refs.tasks.Visible = false
		return
	end
	refs.tasks.Visible = true
	UI.label("🧾 Tareas del hotel", { Font = Enum.Font.Merriweather, TextColor3 = C.wine, Parent = refs.tasks })
	for _, t in snap.tasks do
		local row = UI.label(t.text, {
			TextSize = 16,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutomaticSize = Enum.AutomaticSize.Y,
			Size = UDim2.new(1, 0, 0, 0),
			TextColor3 = t.vip and Color3.fromRGB(150, 110, 10) or C.ink,
			Parent = refs.tasks,
		})
		row:SetAttribute("Base", t.text)
		if t.deadline then
			row:SetAttribute("Deadline", t.deadline)
		end
	end
end

return Hud
