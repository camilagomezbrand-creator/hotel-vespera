-- GuestService: huéspedes que llegan al mostrador, libro de huéspedes, pedidos, quejas,
-- limpieza, VIP y huéspedes anómalos.

local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Names = require(Shared.Names)
local Remotes = require(Shared.Remotes)
local Uniforms = require(Shared.Uniforms)

local State = require(script.Parent.State)
local NPC = require(script.Parent.NPC)
local Characters = require(script.Parent.Characters)
local Minigames = require(script.Parent.Minigames)
local Builder = require(script.Parent.HotelBuilder)
local AnomalyService = require(script.Parent.AnomalyService)
local DataService = require(script.Parent.DataService)

local GuestService = {}

local rng = Random.new()
local G = Config.Guests

local SHIRTS = {
	Color3.fromRGB(200, 60, 60),
	Color3.fromRGB(60, 120, 200),
	Color3.fromRGB(240, 200, 60),
	Color3.fromRGB(80, 170, 90),
	Color3.fromRGB(150, 80, 180),
	Color3.fromRGB(240, 140, 60),
	Color3.fromRGB(230, 230, 230),
	Color3.fromRGB(40, 40, 40),
}
local SKINS = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(230, 185, 140),
	Color3.fromRGB(190, 135, 90),
	Color3.fromRGB(130, 85, 55),
	Color3.fromRGB(90, 60, 40),
}

local book = {} -- reservas de la noche
local queue = {} -- huéspedes en el mostrador
local tasks = {} -- pedidos, quejas, limpieza
local occupied: { [string]: any } = {} -- habitación -> reserva
local running = false
local nextId = 0
local shiftToken = 0

local function newId()
	nextId += 1
	return nextId
end

local function look()
	return { shirt = SHIRTS[rng:NextInteger(1, #SHIRTS)], skin = SKINS[rng:NextInteger(1, #SKINS)] }
end

local function guestGood(player: Player?, text: string)
	State.stats.guestsGood += 1
	State.addCalm(Config.Calm.GoodGuestReward)
	if player then
		State.player(player).guests += 1
		State.toast(player, text, "good")
	end
	State.dirty = true
end

local function guestBad(text: string)
	State.stats.guestsBad += 1
	State.addCalm(-Config.Calm.BadGuestPenalty)
	State.toastShift(text, "bad")
	State.dirty = true
end

------------------------------------------------------------------
-- Libro de huéspedes
------------------------------------------------------------------

local function generateBook()
	book = {}
	local rooms = {}
	for number in Builder.rooms do
		table.insert(rooms, number)
	end
	-- mezclar
	for i = #rooms, 2, -1 do
		local j = rng:NextInteger(1, i)
		rooms[i], rooms[j] = rooms[j], rooms[i]
	end
	local count = math.min(#rooms, rng:NextInteger(G.ReservationsPerShift[1], G.ReservationsPerShift[2]))
	local vips = rng:NextInteger(G.VipPerShift[1], G.VipPerShift[2])
	local used = {}
	for i = 1, count do
		local name
		repeat
			name = Names.random(rng)
		until not used[name]
		used[name] = true
		local l = look()
		table.insert(book, {
			id = newId(),
			name = name,
			room = rooms[i],
			vip = i <= vips,
			vipTitle = i <= vips and Names.vipTitles[rng:NextInteger(1, #Names.vipTitles)] or nil,
			shirt = l.shirt,
			skin = l.skin,
			status = "Pendiente", -- Pendiente, EnCamino, EnHotel, Salio, SeFue
		})
	end
	table.sort(book, function(a, b)
		return a.room < b.room
	end)
end

local function bookFor(player: Player)
	local seesPhotos = State.role(player).seesPhotos == true
	local list = {}
	for _, r in book do
		table.insert(list, {
			name = r.name,
			room = r.room,
			vip = r.vip,
			vipTitle = r.vipTitle,
			status = r.status,
			shirt = seesPhotos and r.shirt or nil,
			skin = seesPhotos and r.skin or nil,
		})
	end
	return list
end

function GuestService.snapshotFor(player: Player)
	local taskList = {}
	for _, t in tasks do
		table.insert(taskList, { text = t.text, kind = t.kind, room = t.room, deadline = t.deadline, vip = t.vip, item = t.item })
	end
	local front = queue[1]
	return {
		book = bookFor(player),
		tasks = taskList,
		deskWaiting = front ~= nil and front.atDesk == true,
		deskDeadline = front and front.deadline or nil,
		queueSize = #queue,
	}
end

------------------------------------------------------------------
-- Tareas en las puertas
------------------------------------------------------------------

local function removeTask(t)
	if t.prompt then
		t.prompt:Destroy()
	end
	local room = Builder.rooms[t.room]
	if room then
		room.door:SetAttribute("TaskBusy", nil)
	end
	local i = table.find(tasks, t)
	if i then
		table.remove(tasks, i)
	end
	State.dirty = true
end

local function addTask(t)
	local room = Builder.rooms[t.room]
	if not room then
		return
	end
	t.id = newId()
	table.insert(tasks, t)
	room.door:SetAttribute("TaskBusy", true) -- para que no aparezca una anomalía de puerta encima

	local p = Instance.new("ProximityPrompt")
	p.ObjectText = "Habitación " .. t.room
	p.MaxActivationDistance = 9
	p.RequiresLineOfSight = false
	p:SetAttribute("TaskKind", t.kind)
	if t.kind == "order" then
		p.ActionText = "Entregar " .. t.item
		p.HoldDuration = 0.5
	elseif t.kind == "complaint" then
		p.ActionText = "Revisar el ruido"
		p.HoldDuration = 0.3
	elseif t.kind == "clean" then
		p.ActionText = "Limpiar habitación"
		p.HoldDuration = 0.3
	end
	p:SetAttribute("BaseHold", p.HoldDuration)
	p.Parent = room.door
	t.prompt = p

	p.Triggered:Connect(function(player)
		if not State.inShift(player) or player:GetAttribute("Captured") then
			return
		end
		if not table.find(tasks, t) then
			return
		end
		if t.kind == "order" and player:GetAttribute("Carrying") ~= t.item then
			State.toast(player, "Necesitas llevar " .. t.item .. ". Búscalo en el carrito de servicio 🧺 (lobby o Piso 1).", "warn")
			return
		end
		local game_ = t.kind == "order" and "Bandeja" or t.kind == "complaint" and "Fusibles" or "Manchas"
		Minigames.start(player, game_, room.door, t.kind, function()
		if not table.find(tasks, t) then
			return
		end
		if t.kind == "order" then
			if player:GetAttribute("Carrying") ~= t.item then
				return
			end
			player:SetAttribute("Carrying", nil)
			removeTask(t)
			if t.vip then
				State.stats.vipPerfect += 1
				State.addCalm(3)
				guestGood(player, "⭐ ¡El VIP quedó encantado! Propina grande.")
				if rng:NextNumber() < Config.Pay.VipGoldKeyChance then
					for _, p2 in State.playersInShift() do
						DataService.update(p2, function(d)
							d.goldKeys += 5
						end)
						State.toast(p2, "🔑 El VIP dejó 5 Llaves doradas para el equipo", "good")
					end
				end
			else
				guestGood(player, "🧺 Pedido entregado en la " .. t.room .. ". ¡Propina!")
			end
		elseif t.kind == "complaint" then
			removeTask(t)
			if rng:NextNumber() < G.ComplaintIsAnomalyChance then
				local record = AnomalyService.spawnById("ruido_habitacion", Builder.rooms[t.room].door)
				if record then
					State.toast(player, "😨 ¡Sí había algo en la " .. t.room .. "! Repórtalo como Sonido.", "warn")
				end
				guestGood(nil, "")
			else
				guestGood(player, "🔧 Falsa alarma en la " .. t.room .. ". El huésped se calmó.")
			end
		elseif t.kind == "clean" then
			removeTask(t)
			guestGood(player, "✨ Habitación " .. t.room .. " limpia.")
			if State.role(player).findsClues and rng:NextNumber() < G.CleanClueChance then
				local near = AnomalyService.nearestUnreported(Builder.rooms[t.room].door.Position)
				if near then
					State.toast(player, "📝 Una nota escondida: 'algo cambió en el " .. Builder.floorName(Builder.floorOf(near.point.Position)) .. "... busca: " .. near.def.category .. "'", "radio")
				else
					State.toast(player, "📝 Una nota vieja bajo la cama: 'El hotel recuerda a todos sus huéspedes.'", "radio")
				end
			end
		end
		end)
	end)
	State.dirty = true
	return t
end

local function deadlineNextChime()
	return workspace:GetAttribute("HourEndsAt") or workspace:GetServerTimeNow() + Config.Shift.HourLengthSeconds
end

------------------------------------------------------------------
-- Mostrador
------------------------------------------------------------------

local function queuePosition(i: number): Vector3
	return Builder.spots.QueueFront + Vector3.new(0, 0, (i - 1) * 4)
end

local function advanceQueue()
	for i, guest in queue do
		if guest.npc and guest.npc.Parent then
			task.spawn(function()
				NPC.walkTo(guest.npc, queuePosition(i), 20)
				if i == 1 and queue[1] == guest and not guest.atDesk and running then
					guest.atDesk = true
					guest.deadline = workspace:GetServerTimeNow() + G.DeskTimeLimit
					State.toastShift("🛎️ " .. (guest.vip and "¡Un VIP " or "Un huésped ") .. "espera en el mostrador", guest.vip and "vip" or "info")
					State.dirty = true
				end
			end)
		end
	end
end

local function leave(guest, how: string)
	local i = table.find(queue, guest)
	if i then
		table.remove(queue, i)
	end
	local npc = guest.npc
	if npc and npc.Parent then
		task.spawn(function()
			if how == "fade" then
				NPC.fadeOut(npc, 2)
			elseif how == "room" and guest.room and Builder.rooms[guest.room] then
				NPC.walkTo(npc, Builder.spots.LobbyElevatorFront, 25)
				if npc.Parent then
					NPC.teleport(npc, Builder.spots.Floor1ElevatorFront)
					NPC.walkTo(npc, Builder.rooms[guest.room].front, 30)
				end
				if npc.Parent then
					NPC.fadeOut(npc, 1)
				end
			else
				NPC.walkTo(npc, Builder.spots.Entrance, 25)
				if npc.Parent then
					npc:Destroy()
				end
			end
		end)
	end
	advanceQueue()
	State.dirty = true
end

local function spawnGuest(guest, fromElevator: boolean?)
	local start = fromElevator and Builder.spots.LobbyElevatorFront or Builder.spots.Entrance
	local model = guest.anomalous and "N08_Anomalo" or Characters.pick(guest.vip and Characters.vips or Characters.guests)
	guest.npc = NPC.create({
		name = "Huesped",
		model = model,
		shirt = guest.shirt,
		skin = guest.skin,
		label = (guest.vip and "★ " or "") .. guest.name,
		labelColor = guest.vip and Color3.fromHex("C9A227") or nil,
		cframe = CFrame.new(start + Vector3.new(0, 3, 0)),
		speed = 12,
		parent = Builder.dynamic,
	})
	guest.npc:SetAttribute("GuestId", guest.id)
	table.insert(queue, guest)
	advanceQueue()
end

local function arrival()
	local pending = {}
	for _, r in book do
		if r.status == "Pendiente" then
			table.insert(pending, r)
		end
	end
	local anomalous = rng:NextNumber() < G.AnomalousChance or #pending == 0
	if #pending == 0 and rng:NextNumber() < 0.5 then
		return -- noche tranquila
	end
	local guest
	if anomalous then
		local l = look()
		local variant = rng:NextInteger(1, 4)
		guest = { id = newId(), kind = "checkin", anomalous = true, anomalyId = "huesped_sin_reserva", shirt = l.shirt, skin = l.skin }
		if variant == 1 then
			guest.name = Names.random(rng)
			guest.room = if #book > 0 then book[rng:NextInteger(1, #book)].room else "105"
		elseif variant == 2 then
			guest.name = Names.weird[rng:NextInteger(1, #Names.weird)]
			guest.room = "113"
		elseif variant == 3 and #pending > 0 then
			-- Impostor: mismo nombre que una reserva, pero otra "foto" (lo nota Recepción)
			local r = pending[rng:NextInteger(1, #pending)]
			guest.name = r.name
			guest.room = r.room
			guest.vip = r.vip
			repeat
				guest.shirt = SHIRTS[rng:NextInteger(1, #SHIRTS)]
			until guest.shirt ~= r.shirt
		else
			guest.name = Names.random(rng)
			guest.room = "113"
			guest.vip = true
			guest.anomalyId = "vip_falso"
		end
		guest.skin = Color3.fromRGB(225, 225, 230) -- un poco pálidos...
	else
		local r = pending[rng:NextInteger(1, #pending)]
		r.status = "EnCamino"
		guest = { id = newId(), kind = "checkin", reservation = r, name = r.name, room = r.room, vip = r.vip, shirt = r.shirt, skin = r.skin }
	end
	spawnGuest(guest)
end

local function cardFor(player: Player, guest)
	local seesPhotos = State.role(player).seesPhotos == true
	local data = DataService.get(player)
	local fast = (data and Uniforms.mod(data.equipped, "deskSpeed") or 0) > 0
	return {
		id = guest.id,
		kind = guest.kind,
		name = guest.name,
		room = guest.room,
		vip = guest.vip,
		shirt = seesPhotos and guest.shirt or nil,
		skin = seesPhotos and guest.skin or nil,
		deadline = guest.deadline,
		book = bookFor(player),
		showArrival = fast,
	}
end

local function onBell(player: Player)
	if not State.inShift(player) or player:GetAttribute("Captured") then
		State.toast(player, "El mostrador abre durante el turno. Ficha entrada primero.", "info")
		return
	end
	local guest = queue[1]
	if not guest or not guest.atDesk then
		State.toast(player, "🛎️ No hay nadie esperando en el mostrador.", "info")
		return
	end
	if guest.servingBy and guest.servingBy ~= player and guest.servingBy.Parent then
		State.toast(player, guest.servingBy.DisplayName .. " ya está atendiendo a este huésped.", "info")
		return
	end
	guest.servingBy = player
	Remotes.get("GuestCard"):FireClient(player, cardFor(player, guest))
end

local function onRespond(player: Player, guestId: number, action: string)
	local guest = queue[1]
	if not guest or guest.id ~= guestId or not State.inShift(player) then
		return
	end
	if action == "close" then
		if guest.servingBy == player then
			guest.servingBy = nil
		end
		return
	end
	if guest.servingBy ~= player then
		return
	end

	if guest.kind == "checkout" then
		if action ~= "checkout" then
			return
		end
		guest.reservation.status = "Salio"
		occupied[guest.room] = nil
		guestGood(player, "👋 " .. guest.name .. " entregó la llave. ¡Buen viaje!")
		addTask({ kind = "clean", room = guest.room, text = "Limpiar la " .. guest.room, deadline = nil })
		leave(guest, "exit")
		return
	end

	if action == "key" then
		if guest.anomalous then
			State.stats.anomalousKeys += 1
			State.stats.guestsBad += 1
			State.addCalm(-Config.Calm.AnomalousKeyPenalty)
			State.toastShift("😱 " .. player.DisplayName .. " le dio la llave a " .. guest.name .. ". ¡El hotel tiembla!", "bad")
			AnomalyService.spawnRandom()
			leave(guest, "fade")
		else
			local r = guest.reservation
			r.status = "EnHotel"
			occupied[r.room] = r
			guestGood(player, "🔑 Check-in de " .. guest.name .. " en la " .. r.room .. ". ¡Propina!")
			if r.vip then
				addTask({
					kind = "order",
					item = "Cena",
					vip = true,
					room = r.room,
					text = "⭐ VIP " .. r.name .. ": cena a la " .. r.room,
					deadline = workspace:GetServerTimeNow() + G.VipOrderSeconds,
				})
				State.toastShift("⭐ El VIP pide cena a la habitación " .. r.room .. " en " .. G.VipOrderSeconds .. " s", "vip")
			end
			leave(guest, "room")
		end
	elseif action == "deny" then
		if guest.anomalous then
			State.player(player).correct += 1
			AnomalyService.collect(player, guest.anomalyId)
			guestGood(player, "🚫 Bien visto: " .. guest.name .. " no debía entrar.")
			leave(guest, "fade")
		else
			guest.reservation.status = "SeFue"
			leave(guest, "exit")
			guestBad("😠 " .. guest.name .. " sí tenía reserva y se fue molesto.")
		end
	end
end

------------------------------------------------------------------
-- Ciclo del turno
------------------------------------------------------------------

local function checkDeadlines()
	local now = workspace:GetServerTimeNow()
	local front = queue[1]
	if front and front.atDesk and front.deadline and now > front.deadline then
		if front.reservation then
			front.reservation.status = front.kind == "checkout" and "Salio" or "SeFue"
		end
		if front.kind == "checkout" then
			occupied[front.room] = nil
			addTask({ kind = "clean", room = front.room, text = "Limpiar la " .. front.room })
		end
		leave(front, front.anomalous and "fade" or "exit")
		if front.anomalous then
			State.toastShift("👀 El huésped raro se cansó de esperar y se desvaneció...", "info")
		else
			guestBad("⏰ " .. front.name .. " se cansó de esperar en el mostrador.")
		end
	end
	for i = #tasks, 1, -1 do
		local t = tasks[i]
		if t.deadline and now > t.deadline then
			removeTask(t)
			if t.vip then
				State.stats.vipFailed += 1
			end
			guestBad("⏰ No se cumplió: " .. t.text)
		end
	end
end

function GuestService.startShift()
	shiftToken += 1
	local token = shiftToken
	running = true
	queue = {}
	tasks = {}
	occupied = {}
	generateBook()
	State.dirty = true
	task.spawn(function()
		task.wait(G.FirstArrivalDelay)
		while running and token == shiftToken do
			if State.hourIndex < #Config.Shift.Hours then -- a las 5 AM ya no llega gente nueva
				arrival()
			end
			local interval = math.max(G.MinArrivalInterval, G.ArrivalIntervalSolo / State.count())
			local t0 = os.clock()
			while running and token == shiftToken and os.clock() - t0 < interval do
				task.wait(1)
			end
		end
	end)
	task.spawn(function()
		while running and token == shiftToken do
			checkDeadlines()
			task.wait(1)
		end
	end)
end

-- Se llama al empezar cada hora (2 = 12 AM ... 7 = 5 AM)
function GuestService.onHour(hourIndex: number)
	local rooms = {}
	for room in occupied do
		table.insert(rooms, room)
	end
	if hourIndex >= 2 and hourIndex < #Config.Shift.Hours then
		for _, room in rooms do
			local busyRoom = false
			for _, t in tasks do
				if t.room == room then
					busyRoom = true
				end
			end
			if not busyRoom then
				local roll = rng:NextNumber()
				if roll < G.OrderChancePerHour then
					local item = G.Items[rng:NextInteger(1, #G.Items)]
					addTask({ kind = "order", item = item, room = room, text = "Llevar " .. item .. " a la " .. room, deadline = deadlineNextChime() })
				elseif roll < G.OrderChancePerHour + G.ComplaintChancePerHour then
					addTask({ kind = "complaint", room = room, text = "Queja: ruido en la " .. room, deadline = deadlineNextChime() })
				end
			end
		end
		-- Salida anticipada: una habitación queda para limpiar
		if hourIndex >= 3 and #rooms > 0 and rng:NextNumber() < G.EarlyCheckoutChancePerHour then
			local room = rooms[rng:NextInteger(1, #rooms)]
			local busyRoom = false
			for _, t in tasks do
				if t.room == room then
					busyRoom = true
				end
			end
			if not busyRoom then
				occupied[room].status = "Salio"
				occupied[room] = nil
				addTask({ kind = "clean", room = room, text = "Limpiar la " .. room .. " (salida anticipada)" })
			end
		end
	elseif hourIndex == #Config.Shift.Hours then
		-- 5 AM: check-out en el mostrador
		State.toastShift("🌅 Son las 5 AM: los huéspedes bajan a hacer check-out.", "info")
		local delay = 0
		for _, room in rooms do
			local r = occupied[room]
			delay += 8
			task.delay(delay, function()
				if running and occupied[room] == r then
					spawnGuest({ id = newId(), kind = "checkout", reservation = r, name = r.name, room = r.room, vip = r.vip, shirt = r.shirt, skin = r.skin }, true)
				end
			end)
		end
	end
end

function GuestService.stopShift()
	running = false
	for _, guest in queue do
		if guest.npc then
			guest.npc:Destroy()
		end
	end
	queue = {}
	for i = #tasks, 1, -1 do
		removeTask(tasks[i])
	end
	-- Lo que quedó pendiente al final cuenta como mal atendido
	for _, r in book do
		if r.status == "EnCamino" then
			r.status = "SeFue"
		end
	end
	State.dirty = true
end

function GuestService.start()
	for _, bell in CollectionService:GetTagged("DeskBell") do
		local p = bell:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p:SetAttribute("TaskKind", "checkin")
			p.Triggered:Connect(onBell)
		end
	end
	for _, bookPart in CollectionService:GetTagged("GuestBookProp") do
		local p = bookPart:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Triggered:Connect(function(player)
				Remotes.get("GuestCard"):FireClient(player, { kind = "book", book = bookFor(player) })
			end)
		end
	end
	-- Carrito de servicio: tomar cosas para los pedidos
	for _, cartPart in CollectionService:GetTagged("ServiceCart") do
		for _, item in G.Items do
			local p = Instance.new("ProximityPrompt")
			p.ActionText = "Tomar " .. item
			p.ObjectText = "Carrito de servicio"
			p.MaxActivationDistance = 8
			p.RequiresLineOfSight = false
			p.Parent = cartPart
			p.Triggered:Connect(function(player)
				player:SetAttribute("Carrying", item)
				State.toast(player, "Llevas: " .. item .. ". Entrégalo en la puerta de la habitación.", "info")
			end)
		end
	end
	Remotes.get("RespondGuest").OnServerEvent:Connect(function(player, guestId, action)
		if typeof(guestId) == "number" and typeof(action) == "string" then
			onRespond(player, guestId, action)
		end
	end)
end

return GuestService
