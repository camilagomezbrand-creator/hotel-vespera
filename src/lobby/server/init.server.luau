-- Servidor del LOBBY (Plaza Véspera): hasta 30 jugadores esperan aquí,
-- forman grupos de hasta 4 en los ascensores y viajan juntos a un hotel propio.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Ranks = require(Shared.Ranks)
local Nameplate = require(Shared.Nameplate)
local Places = require(Shared.Places)

local Builder = require(script.LobbyBuilder)
local elevators = Builder.build()

Nameplate.start()

------------------------------------------------------------------
-- Datos (solo lectura: el hotel es el que guarda)
------------------------------------------------------------------

local store, streakBoard
pcall(function()
	store = DataStoreService:GetDataStore("HotelVespera_v1")
	streakBoard = DataStoreService:GetOrderedDataStore("HotelVespera_BestStreak")
end)

local function loadInfo(player: Player)
	local data
	if store then
		local ok, result = pcall(function()
			return store:GetAsync("u_" .. player.UserId)
		end)
		if ok and type(result) == "table" then
			data = result
		end
	end
	data = data or {}
	local _, rank = Ranks.forXp(data.xp or 0)
	Nameplate.set(player, data.shifts or 0, data.streak or 0, rank.name)
	player:SetAttribute("BestStreak", data.bestStreak or 0)
	player:SetAttribute("Coins", data.coins or 0)
end

Players.PlayerAdded:Connect(function(player)
	loadInfo(player)
	-- El hotel puede tardar unos segundos en guardar después de un turno
	task.delay(8, function()
		if player.Parent then
			loadInfo(player)
		end
	end)
end)
for _, p in Players:GetPlayers() do
	task.spawn(loadInfo, p)
end

------------------------------------------------------------------
-- Ascensores de grupo
------------------------------------------------------------------

local groups = {} -- [pad] = { members = {Player}, endsAt = number?, departing = bool }

local function inside(pad: BasePart, pos: Vector3): boolean
	local rel = pad.CFrame:PointToObjectSpace(pos)
	return math.abs(rel.X) <= pad.Size.X / 2 and math.abs(rel.Z) <= pad.Size.Z / 2 and rel.Y > -1 and rel.Y < 9
end

local function setPlayerState(player: Player, pad: BasePart?, g)
	if pad and g then
		player:SetAttribute("ElevatorTitle", pad:GetAttribute("Title"))
		player:SetAttribute("ElevatorCount", #g.members)
		player:SetAttribute("ElevatorCapacity", pad:GetAttribute("Capacity"))
		player:SetAttribute("ElevatorEndsAt", g.endsAt)
	else
		player:SetAttribute("ElevatorTitle", nil)
		player:SetAttribute("ElevatorCount", nil)
		player:SetAttribute("ElevatorCapacity", nil)
		player:SetAttribute("ElevatorEndsAt", nil)
	end
end

local function toast(player: Player, text: string, kind: string?)
	Remotes.get("Toast"):FireClient(player, text, kind or "info")
end

local function depart(pad: BasePart, g)
	g.departing = true
	local members = table.clone(g.members)
	local hotelId = Places.find("Hotel")
	if RunService:IsStudio() or not hotelId then
		for _, p in members do
			toast(p, RunService:IsStudio() and "🛗 En Studio no se puede viajar entre lugares. Publica el juego para probar el lobby." or "🛗 No encontré el lugar \"Hotel\". Revisa que exista en la experiencia.", "warn")
		end
		task.wait(3)
		g.departing = false
		g.endsAt = nil
		return
	end
	for _, p in members do
		toast(p, "🛗 ¡Subiendo al hotel! Buen turno.", "good")
	end
	local ok, err = pcall(function()
		local options = Instance.new("TeleportOptions")
		options.ShouldReserveServer = true
		TeleportService:TeleportAsync(hotelId, members, options)
	end)
	if not ok then
		warn("[Lobby] Error al viajar:", err)
		for _, p in members do
			toast(p, "😕 El ascensor se trabó. Intentemos otra vez.", "warn")
		end
	end
	task.wait(6)
	g.departing = false
	g.endsAt = nil
end

local leaving: { [Player]: number } = {}

Remotes.get("LeaveElevator").OnServerEvent:Connect(function(player)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if hrp then
		leaving[player] = os.clock()
		char:PivotTo(CFrame.new(hrp.Position + Vector3.new(0, 0, 14)) * hrp.CFrame.Rotation)
	end
end)

task.spawn(function()
	while true do
		task.wait(0.4)
		local now = workspace:GetServerTimeNow()
		for _, entry in elevators do
			local pad, status = entry[1], entry[2]
			local g = groups[pad] or { members = {} }
			groups[pad] = g
			if g.departing then
				continue
			end
			local cap = pad:GetAttribute("Capacity") or Config.Places.GroupSize
			local before = {}
			for _, p in g.members do
				before[p] = true
			end
			-- Quién está parado en la zona (respeta el orden de llegada)
			local still = {}
			for _, p in g.members do
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if p.Parent and hrp and inside(pad, hrp.Position) then
					table.insert(still, p)
				else
					setPlayerState(p, nil)
				end
			end
			for _, p in Players:GetPlayers() do
				local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not table.find(still, p) and hrp and inside(pad, hrp.Position) then
					if #still < cap then
						table.insert(still, p)
					elseif not before[p] and (not leaving[p] or os.clock() - leaving[p] > 2) then
						leaving[p] = os.clock()
						toast(p, "Este ascensor está lleno. Prueba otro.", "warn")
					end
				end
			end
			g.members = still

			if #still == 0 then
				g.endsAt = nil
				status.Text = "0/" .. cap .. " · Párate aquí"
			else
				local wait = Config.Places.GroupCountdown
				if cap == 1 then
					wait = 3
				end
				g.endsAt = g.endsAt or (now + wait)
				if #still >= cap then
					g.endsAt = math.min(g.endsAt, now + Config.Places.FullCountdown)
				end
				local secs = math.max(0, math.ceil(g.endsAt - now))
				status.Text = #still .. "/" .. cap .. " · Sale en " .. secs .. " s"
				for _, p in still do
					setPlayerState(p, pad, g)
				end
				if now >= g.endsAt then
					status.Text = "🛗 ¡Subiendo!"
					task.spawn(depart, pad, g)
				end
			end
		end
	end
end)

------------------------------------------------------------------
-- Tablero de récords (mejor racha)
------------------------------------------------------------------

local CollectionService = game:GetService("CollectionService")

local function refreshBoard()
	local board = CollectionService:GetTagged("Leaderboard")[1]
	if not board then
		return
	end
	local gui = board:FindFirstChild("Records") :: SurfaceGui?
	if not gui then
		local g = Instance.new("SurfaceGui")
		g.Name = "Records"
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 25
		g.LightInfluence = 0
		g.Parent = board
		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 4)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = g
		gui = g
	end
	local g = gui :: SurfaceGui
	for _, c in g:GetChildren() do
		if c:IsA("TextLabel") then
			c:Destroy()
		end
	end
	local function row(text: string, order: number, color: Color3, h: number)
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.new(1, 0, 0, h)
		t.Font = Enum.Font.BuilderSansBold
		t.TextScaled = true
		t.TextColor3 = color
		t.Text = text
		t.LayoutOrder = order
		t.Parent = g
	end
	row("🔥 Mejores rachas", 0, Color3.fromHex("C9A227"), 60)
	if not streakBoard then
		row("(Activa el acceso a API para ver récords)", 1, Color3.fromHex("EFE3C8"), 30)
		return
	end
	local ok, pages = pcall(function()
		return streakBoard:GetSortedAsync(false, 10)
	end)
	if not ok then
		row("(Sin récords todavía)", 1, Color3.fromHex("EFE3C8"), 30)
		return
	end
	for i, entry in pages:GetCurrentPage() do
		local name = "Jugador"
		pcall(function()
			name = Players:GetNameFromUserIdAsync(tonumber(string.sub(entry.key, 3)) or 0)
		end)
		row(i .. ". " .. name .. "  —  " .. entry.value .. " turnos", i, i <= 3 and Color3.fromHex("39FF88") or Color3.fromHex("EFE3C8"), 40)
	end
end

task.spawn(function()
	while true do
		pcall(refreshBoard)
		task.wait(90)
	end
end)

print("🌙 Lobby de Hotel Véspera listo")
