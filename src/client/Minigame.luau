-- Minigame: mini-juegos de las tareas. Botones grandes para que funcionen bien en celular.
--   Manchas  = toca todas las manchas antes de que se acabe el tiempo (limpiar)
--   Fusibles = repite la secuencia de colores (revisar ruido / reparar)
--   Bandeja  = toca cuando la marca esté en lo verde (entregar pedido sin tirar nada)
--   Cables   = une cada cable con su color (arreglar luces)

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Remotes = require(Shared.Remotes)
local UI = require(script.Parent.UI)

local player = Players.LocalPlayer
local C = UI.C
local rng = Random.new()

local Minigame = {}

local INFO = {
	Manchas = { title = "🧹 Limpiar la habitación", help = "Toca todas las manchas antes de que se acabe el tiempo." },
	Fusibles = { title = "🔧 Caja de fusibles", help = "Mira la secuencia de luces y repítela en el mismo orden." },
	Bandeja = { title = "🧺 Entregar sin tirar nada", help = "Toca ¡AHORA! cuando la marca esté en la zona verde. 3 aciertos." },
	Cables = { title = "💡 Arreglar los cables", help = "Toca un cable de la izquierda y luego el de su mismo color a la derecha." },
}

local COLORS = {
	Color3.fromRGB(220, 60, 60),
	Color3.fromRGB(60, 150, 230),
	Color3.fromRGB(240, 200, 50),
	Color3.fromRGB(70, 200, 100),
}

local current: ScreenGui? = nil

local function finish(token: number, success: boolean)
	if current then
		current:Destroy()
		current = nil
	end
	Remotes.get("MinigameDone"):FireServer(token, success)
end

local function button(text: string, color: Color3, props)
	local b = UI.button(text, color, props)
	b.AutoButtonColor = true
	return b
end

------------------------------------------------------------------

local function manchas(area: Frame, opts, done: (boolean) -> ())
	local total = 5 + math.min(3, math.floor((opts.hour or 1) / 3))
	local left = total
	for i = 1, total do
		local size = rng:NextInteger(56, 80)
		local stain = button("", Color3.fromRGB(110, 80, 40), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(0.1, 0.9), rng:NextNumber(0.15, 0.85)),
			Size = UDim2.fromOffset(size, size),
			Rotation = rng:NextInteger(0, 90),
			Parent = area,
		})
		stain:FindFirstChildOfClass("UICorner").CornerRadius = UDim.new(0.5, 0)
		stain.Activated:Connect(function()
			stain.Active = false
			TweenService:Create(stain, TweenInfo.new(0.2), { BackgroundTransparency = 1, Size = UDim2.fromOffset(size * 1.4, size * 1.4) }):Play()
			task.delay(0.2, function()
				stain:Destroy()
			end)
			left -= 1
			if left <= 0 then
				done(true)
			end
		end)
	end
	return 12 * opts.ease
end

local function fusibles(area: Frame, opts, done: (boolean) -> ())
	local length = 3 + (opts.hour >= 4 and 1 or 0) + (opts.hour >= 6 and 1 or 0)
	local seq = {}
	for i = 1, length do
		seq[i] = rng:NextInteger(1, 4)
	end
	local status = UI.label("Mira...", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0), TextColor3 = C.cream, Parent = area })
	local pads = {}
	for i = 1, 4 do
		local pad = button("", COLORS[i], {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.14 + (i - 1) * 0.24, 0.6),
			Size = UDim2.fromScale(0.2, 0.55),
			BackgroundTransparency = 0.55,
			Active = false,
			Parent = area,
		})
		pads[i] = pad
	end
	local step, listening = 1, false
	local function flash(i: number, t: number)
		pads[i].BackgroundTransparency = 0
		task.wait(t)
		pads[i].BackgroundTransparency = 0.55
	end
	for i, pad in pads do
		pad.Activated:Connect(function()
			if not listening then
				return
			end
			task.spawn(flash, i, 0.15)
			if seq[step] == i then
				step += 1
				status.Text = "Bien: " .. (step - 1) .. " / " .. length
				if step > length then
					listening = false
					done(true)
				end
			else
				listening = false
				status.Text = "❌ Ese no era"
				task.delay(0.6, done, false)
			end
		end)
	end
	task.spawn(function()
		task.wait(0.8)
		for _, i in seq do
			flash(i, 0.5)
			task.wait(0.2)
		end
		status.Text = "¡Tu turno! Repite la secuencia"
		listening = true
	end)
	return 20 * opts.ease + length
end

local function bandeja(area: Frame, opts, done: (boolean) -> ())
	local bar = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0.12),
		Size = UDim2.fromScale(0.9, 0.22),
		BackgroundColor3 = Color3.fromRGB(60, 50, 55),
		Parent = area,
	}, { UI.corner(8) })
	local zoneW = math.clamp(0.2 * opts.ease, 0.15, 0.4)
	local zone = UI.new("Frame", {
		Size = UDim2.fromScale(zoneW, 1),
		BackgroundColor3 = C.neon,
		Parent = bar,
	}, { UI.corner(8) })
	local marker = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.new(0, 10, 1.3, 0),
		Position = UDim2.fromScale(0, 0.5),
		BackgroundColor3 = C.cream,
		Parent = bar,
	})
	local hits, misses = 0, 0
	local status = UI.label("Aciertos: 0 / 3   ·   Fallos: 0 / 3", { Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromScale(0, 0.38), TextColor3 = C.cream, Parent = area })
	local function placeZone()
		zone.Position = UDim2.fromScale(rng:NextNumber(0.05, 0.95 - zoneW), 0)
	end
	placeZone()
	local x, dir, speed = 0, 1, 0.55 + (opts.hour or 1) * 0.05
	local conn = RunService.RenderStepped:Connect(function(dt)
		x += dir * speed * dt
		if x > 1 then
			x, dir = 1, -1
		elseif x < 0 then
			x, dir = 0, 1
		end
		marker.Position = UDim2.fromScale(x, 0.5)
	end)
	area.Destroying:Connect(function()
		conn:Disconnect()
	end)
	local now = button("¡AHORA!", C.wine, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromScale(0.5, 0.98),
		Size = UDim2.fromScale(0.6, 0.35),
		TextSize = 30,
		Parent = area,
	})
	now.Activated:Connect(function()
		local z0 = zone.Position.X.Scale
		if x >= z0 and x <= z0 + zoneW then
			hits += 1
			placeZone()
			speed += 0.12
		else
			misses += 1
		end
		status.Text = "Aciertos: " .. hits .. " / 3   ·   Fallos: " .. misses .. " / 3"
		if hits >= 3 then
			done(true)
		elseif misses >= 3 then
			status.Text = "💥 ¡Se cayó la bandeja!"
			task.delay(0.6, done, false)
		end
	end)
	return 18 * opts.ease
end

local function cables(area: Frame, opts, done: (boolean) -> ())
	local n = (opts.hour or 1) >= 4 and 4 or 3
	local order = {}
	for i = 1, n do
		order[i] = i
	end
	local function shuffled()
		local t = table.clone(order)
		for i = #t, 2, -1 do
			local j = rng:NextInteger(1, i)
			t[i], t[j] = t[j], t[i]
		end
		return t
	end
	local leftOrder, rightOrder = shuffled(), shuffled()
	local selected: TextButton? = nil
	local selectedColor = 0
	local matched = 0
	local h = 1 / n
	for row, ci in leftOrder do
		local b = button("🔌", COLORS[ci], {
			Position = UDim2.fromScale(0.04, (row - 1) * h + 0.03),
			Size = UDim2.new(0.3, 0, h, -10),
			Parent = area,
		})
		b.Activated:Connect(function()
			if b:GetAttribute("Done") then
				return
			end
			if selected then
				(selected :: TextButton).Text = "🔌"
			end
			selected, selectedColor = b, ci
			b.Text = "👉"
		end)
	end
	for row, ci in rightOrder do
		local b = button("💡", COLORS[ci], {
			Position = UDim2.fromScale(0.66, (row - 1) * h + 0.03),
			Size = UDim2.new(0.3, 0, h, -10),
			Parent = area,
		})
		b.Activated:Connect(function()
			if not selected or b:GetAttribute("Done") then
				return
			end
			if selectedColor == ci then
				local s = selected :: TextButton
				s.Text, b.Text = "✅", "✅"
				s:SetAttribute("Done", true)
				b:SetAttribute("Done", true)
				-- Línea entre los dos
				UI.new("Frame", {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0.34, 0, 0, 0) + UDim2.fromScale(0, s.Position.Y.Scale + h / 2 - 0.015),
					Size = UDim2.new(0.32, 0, 0, 6),
					BackgroundColor3 = COLORS[ci],
					BorderSizePixel = 0,
					Parent = area,
				})
				matched += 1
				selected = nil
				if matched >= n then
					done(true)
				end
			else
				b.BackgroundColor3 = Color3.new(1, 1, 1)
				task.delay(0.2, function()
					b.BackgroundColor3 = COLORS[ci]
				end)
			end
		end)
	end
	return 15 * opts.ease
end

local GAMES = { Manchas = manchas, Fusibles = fusibles, Bandeja = bandeja, Cables = cables }

------------------------------------------------------------------

function Minigame.open(token: number, kind: string, opts)
	if current then
		current:Destroy()
	end
	opts = opts or {}
	opts.ease = opts.ease or 1
	opts.hour = opts.hour or 1
	local info = INFO[kind]
	local fn = GAMES[kind]
	if not info or not fn then
		Remotes.get("MinigameDone"):FireServer(token, true)
		return
	end
	local screen = UI.new("ScreenGui", { Name = "Minigame", ResetOnSpawn = false, DisplayOrder = 15, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	current = screen
	local frame = UI.new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.52),
		Size = UDim2.fromScale(0.92, 0.78),
		BackgroundColor3 = C.midnight,
		BackgroundTransparency = 0.05,
		Parent = screen,
	}, { UI.corner(14), UI.stroke(C.brass, 3), UI.new("UISizeConstraint", { MaxSize = Vector2.new(680, 460) }) })
	UI.label(info.title, { Position = UDim2.fromOffset(14, 6), Size = UDim2.new(1, -120, 0, 34), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cream, Font = Enum.Font.BuilderSansBold, TextSize = 24, Parent = frame })
	UI.label(info.help, { Position = UDim2.fromOffset(14, 40), Size = UDim2.new(1, -28, 0, 24), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = C.cream, TextSize = 16, TextWrapped = true, Parent = frame })
	local quit = button("Salir", C.wine, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(90, 40), Parent = frame })
	local timeBar = UI.new("Frame", { Position = UDim2.fromOffset(14, 70), Size = UDim2.new(1, -28, 0, 8), BackgroundColor3 = C.neon, BorderSizePixel = 0, Parent = frame })
	local area = UI.new("Frame", { Position = UDim2.fromOffset(14, 86), Size = UDim2.new(1, -28, 1, -100), BackgroundTransparency = 1, Parent = frame }) :: Frame

	local ended = false
	local function done(success: boolean)
		if ended then
			return
		end
		ended = true
		if success then
			UI.label("✅ ¡Listo!", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 0.3), TextColor3 = C.neon, TextSize = 46, Font = Enum.Font.BuilderSansBold, Parent = frame })
			task.delay(0.5, finish, token, true)
		else
			finish(token, false)
		end
	end
	quit.Activated:Connect(function()
		done(false)
	end)
	local seconds = fn(area, opts, done)
	timeBar.Size = UDim2.new(1, -28, 0, 8)
	TweenService:Create(timeBar, TweenInfo.new(seconds, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 8) }):Play()
	task.delay(seconds, function()
		done(false)
	end)
	-- Si te atrapan o termina el turno, se cierra
	local conn
	conn = player:GetAttributeChangedSignal("Captured"):Connect(function()
		conn:Disconnect()
		done(false)
	end)
	screen.Destroying:Connect(function()
		conn:Disconnect()
	end)
end

function Minigame.start()
	Remotes.get("Minigame").OnClientEvent:Connect(Minigame.open)
end

return Minigame
