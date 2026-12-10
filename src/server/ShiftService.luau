-- ShiftService: el turno de noche de principio a fin.
-- Lobby -> fichar entrada -> cuenta regresiva -> 7 horas (11 PM a 6 AM) -> resultados -> lobby.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Ranks = require(Shared.Ranks)
local Roles = require(Shared.Roles)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)

local State = require(script.Parent.State)
local Builder = require(script.Parent.HotelBuilder)
local DataService = require(script.Parent.DataService)
local Monetization = require(script.Parent.MonetizationService)
local AnomalyService = require(script.Parent.AnomalyService)
local GuestService = require(script.Parent.GuestService)
local PlayerService = require(script.Parent.PlayerService)

local ShiftService = {}

local rng = Random.new()
local S = Config.Shift
local aborted = false

------------------------------------------------------------------
-- Reseñas graciosas
------------------------------------------------------------------

local REVIEWS = {
	[1] = {
		"El cuadro me miró toda la noche. Nadie hizo nada. 1 estrella.",
		"Pedí toallas. Llegó una niebla verde. 1 estrella.",
		"El elevador me llevó a un piso que no existe. No vuelvo.",
	},
	[2] = {
		"Tuve que esperar mucho en recepción. El sofá tenía un huésped sin cara.",
		"Ruidos raros toda la noche. Al menos el café estaba rico.",
	},
	[3] = {
		"Hotel bonito, pero el reloj marcaba las 13:00. 3 estrellas.",
		"Buen servicio. Mi maleta tenía una maleta extra al lado. Raro.",
	},
	[4] = {
		"Excelente servicio. El cuadro me guiñó un ojo. 4 estrellas.",
		"El recepcionista sabía mi nombre antes de que lo dijera. ¡Qué atención!",
	},
	[5] = {
		"¡Perfecto! Ni una sola cosa fuera de lugar... creo. 5 estrellas.",
		"El mejor turno de noche que he visto. Volveré (si el hotel me deja).",
		"Me trajeron la cena en tiempo récord. El hotel ronroneaba.",
	},
}

local function pickReviews(stars: number)
	local list = {}
	local pool = table.clone(REVIEWS[stars])
	for _ = 1, math.min(2, #pool) do
		local i = rng:NextInteger(1, #pool)
		table.insert(list, { stars = stars, text = table.remove(pool, i) })
	end
	-- una reseña de una estrella vecina para variar
	local other = math.clamp(stars + (rng:NextInteger(0, 1) * 2 - 1), 1, 5)
	local pool2 = REVIEWS[other]
	table.insert(list, { stars = other, text = pool2[rng:NextInteger(1, #pool2)] })
	return list
end

------------------------------------------------------------------
-- Reloj del lobby y sincronización
------------------------------------------------------------------

local function updateWallClock(label: string)
	for _, clock in CollectionService:GetTagged("ShiftClock") do
		if not clock:GetAttribute("Override") then
			local t = clock:FindFirstChild("Time", true) :: TextLabel?
			if t then
				t.Text = string.match(label, "^[%d:]+") or label
			end
		end
	end
end

local function syncLoop()
	while true do
		task.wait(0.5)
		if State.dirty then
			State.dirty = false
			local roster = {}
			for player in State.roster do
				if player.Parent then
					table.insert(roster, { name = player.DisplayName, role = State.roleOf(player) })
				end
			end
			for _, player in Players:GetPlayers() do
				local snap = GuestService.snapshotFor(player)
				snap.roster = roster
				snap.myRole = State.roleOf(player)
				snap.inShift = State.inShift(player)
				snap.clockedIn = State.roster[player] == true
				Remotes.get("State"):FireClient(player, snap)
			end
		end
	end
end

------------------------------------------------------------------
-- Hotel enojado
------------------------------------------------------------------

local function onAngerChanged(old: number, new: number)
	if State.phase ~= "Shift" or new <= old then
		return
	end
	local name = workspace:GetAttribute("AngerName")
	if new == 1 then
		State.toastShift("💡 El hotel está MOLESTO: las luces parpadean. Algo está pendiente.", "warn")
	elseif new == 2 then
		State.toastShift("🌋 El hotel está ENOJADO: ¡temblores! Arregla anomalías para calmarlo.", "bad")
	elseif new == 3 then
		State.toastShift("😡 ¡El hotel está FURIOSO! Algo salió de las tuberías...", "bad")
		if workspace:GetAttribute("QuietMode") then
			AnomalyService.spawnRandom()
		elseif not AnomalyService.hasActive("criatura_tuberias") then
			AnomalyService.spawnById("criatura_tuberias")
		end
	end
	print("[Turno] Enojo del hotel:", name)
end

local function onCalmZero()
	-- ¿Alguien guardó una Segunda oportunidad?
	if not State.secondChanceUsed then
		for _, player in State.playersInShift() do
			local data = DataService.get(player)
			if data and data.secondChances > 0 then
				State.secondChanceUsed = true
				DataService.update(player, function(d)
					d.secondChances -= 1
				end)
				State.toastShift("🍀 " .. player.DisplayName .. " usó una Segunda oportunidad. El hotel se calma.", "good")
				task.defer(State.setCalm, Config.Calm.SecondChanceCalm)
				return
			end
		end
	end
	aborted = true
end

------------------------------------------------------------------
-- Resultados
------------------------------------------------------------------

local function computeStars(success: boolean): number
	local st = State.stats
	local guestTotal = st.guestsGood + st.guestsBad
	local guestRatio = if guestTotal > 0 then st.guestsGood / guestTotal else 1
	local anomalyRatio = if st.spawned > 0 then math.clamp(st.fixed / st.spawned, 0, 1) else 1
	local calmRatio = State.calm / Config.Calm.Max
	local score = 0.4 * guestRatio + 0.4 * anomalyRatio + 0.2 * calmRatio
	local stars = math.clamp(math.floor(1 + score * 4 + 0.5), 1, 5)
	if st.vipFailed > 0 then
		stars = math.max(1, stars - 1)
	end
	if not success then
		stars = math.min(stars, 2)
	end
	return stars
end

local function endShift(success: boolean)
	State.setPhase("Results")
	GuestService.stopShift()
	AnomalyService.clearAll()
	PlayerService.releaseCaptured()

	local stars = computeStars(success)
	local reviews = pickReviews(stars)
	local starMult = 1 + (stars - 1) * 0.125 -- de x1 a x1.5
	local players = State.playersInShift()
	local coop = math.min(Config.Pay.CoopBonusMax, (#players - 1) * Config.Pay.CoopBonusPerPlayer)
	local teamXp = 0
	for _, player in players do
		local data = DataService.get(player)
		if data then
			teamXp = math.max(teamXp, Uniforms.mod(data.equipped, "teamXp"))
		end
	end

	local st = State.stats
	for _, player in players do
		local data = DataService.get(player)
		if not data then
			continue
		end
		local me = State.player(player)
		local base = Config.Pay.ShiftComplete + st.fixed * Config.Pay.PerFix + st.guestsGood * Config.Pay.PerGoodGuest + me.correct * Config.Pay.PerCorrectReport
		local mult = starMult * (1 + coop) * (1 + Uniforms.mod(data.equipped, "tipBonus"))
		if Monetization.owns(player, "DoublePay") then
			mult *= 2
		end
		if not success then
			mult *= Config.Pay.FailedShiftFactor
		end
		local pay = math.floor(base * mult)
		local xp = Config.Pay.XpShift + me.correct * Config.Pay.XpPerCorrectReport + me.fixes * Config.Pay.XpPerFix
		xp = math.floor(xp * (1 + teamXp) * (success and 1 or 0.5))

		local oldRank = Ranks.forXp(data.xp)
		DataService.update(player, function(d)
			d.coins += pay
			d.xp += xp
			d.shifts += 1
			if success then
				d.streak += 1
				d.bestStreak = math.max(d.bestStreak, d.streak)
			else
				d.streak = 0 -- perdiste: la racha vuelve a 0
			end
			d.bestStars = math.max(d.bestStars, stars)
		end)
		local newRankIndex, newRank = Ranks.forXp(data.xp)
		DataService.save(player)
		task.spawn(DataService.saveRecords, player)

		local total = me.correct + me.wrong
		Remotes.get("Results"):FireClient(player, {
			success = success,
			streak = data.streak,
			bestStreak = data.bestStreak,
			stars = stars,
			reviews = reviews,
			pay = pay,
			xp = xp,
			multipliers = {
				stars = starMult,
				coop = coop,
				doublePay = Monetization.owns(player, "DoublePay"),
			},
			correct = me.correct,
			wrong = me.wrong,
			fixes = me.fixes,
			accuracy = if total > 0 then math.floor(me.correct / total * 100) else 100,
			team = {
				spawned = st.spawned,
				fixed = st.fixed,
				guestsGood = st.guestsGood,
				guestsBad = st.guestsBad,
			},
			newCards = me.newCards,
			golden = me.golden,
			rankUp = if newRankIndex > oldRank then newRank.name else nil,
		})
	end

	task.wait(S.ResultsSeconds)
	State.roster = {}
	State.roles = {}
	State.setPhase("Lobby")
	State.setAttr("HourLabel", "Lobby")
	State.setAttr("HourEndsAt", nil)
	State.setCalm(Config.Calm.Max)
	updateWallClock("11:00")
	-- regresar a todos al lobby
	for _, player in players do
		if player.Character then
			player.Character:PivotTo(CFrame.new(Builder.spots.LobbyCenter))
		end
	end
end

------------------------------------------------------------------
-- El turno
------------------------------------------------------------------

local function anomaliesThisHour(hourIndex: number): number
	if hourIndex == 1 then
		return Config.Anomalies.FirstHour
	end
	local A = Config.Anomalies
	local n = rng:NextInteger(A.PerHourSolo[1], A.PerHourSolo[2]) + (State.count() - 1) * A.ExtraPerPlayer
	return math.min(n, A.MaxPerHour)
end

local function runShift()
	State.shiftId += 1
	local myShift = State.shiftId
	aborted = false
	State.resetStats()
	State.secondChanceUsed = false

	-- quién juega y con qué rol
	for player in State.roster do
		if player.Parent ~= Players then
			State.roster[player] = nil
		end
	end
	if next(State.roster) == nil then
		State.setPhase("Lobby")
		return
	end
	local tier = 1
	for player in State.roster do
		local data = DataService.get(player)
		local _, rank = Ranks.forXp(data and data.xp or 0)
		tier = math.max(tier, rank.ghostTier)
		if not State.roles[player] then
			-- asignar un rol libre
			local taken = {}
			for _, r in State.roles do
				taken[r] = true
			end
			for _, r in Roles.order do
				if not taken[r] then
					State.roles[player] = r
					break
				end
			end
		end
		player:SetAttribute("Energy", Config.Energy.Max)
		State.player(player)
	end
	State.ghostTier = tier

	State.setPhase("Shift")
	State.setCalm(Config.Calm.Max)
	GuestService.startShift()
	State.toastShift("🌙 Empieza el turno. Primero memoriza cómo se ve el hotel.", "info")

	for hourIndex = 1, #S.Hours do
		if aborted or State.shiftId ~= myShift then
			break
		end
		State.hourIndex = hourIndex
		local label = S.Hours[hourIndex]
		local endsAt = workspace:GetServerTimeNow() + S.HourLengthSeconds
		State.setAttr("HourIndex", hourIndex)
		State.setAttr("HourLabel", label)
		State.setAttr("HourEndsAt", endsAt)
		State.setAttr("ReportedThisHour", 0)
		updateWallClock(label)
		State.dirty = true

		if hourIndex > 1 then
			State.toastShift("🔔 ¡DONG! Son las " .. label, "chime")
			AnomalyService.onHourChime()
			PlayerService.releaseCaptured()
		end
		GuestService.onHour(hourIndex)

		-- Programar las anomalías de esta hora repartidas en el tiempo
		local count = anomaliesThisHour(hourIndex)
		for _ = 1, count do
			local delay = rng:NextNumber(4, S.HourLengthSeconds * 0.6)
			task.delay(delay, function()
				if State.phase == "Shift" and State.shiftId == myShift and State.hourIndex == hourIndex then
					AnomalyService.spawnRandom(hourIndex == 1)
				end
			end)
		end

		while workspace:GetServerTimeNow() < endsAt and not aborted and State.phase == "Shift" do
			task.wait(0.5)
			if #State.playersInShift() == 0 then
				aborted = true
			end
		end
	end

	if State.shiftId ~= myShift then
		return
	end
	if aborted then
		if #State.playersInShift() > 0 then
			State.toastShift("💀 El hotel DESPERTÓ y se tragó el turno. Cobras solo una parte.", "bad")
			task.wait(3)
		end
		endShift(false)
	else
		AnomalyService.onHourChime()
		State.setAttr("HourLabel", S.EndLabel)
		updateWallClock("6:00")
		State.toastShift("☀️ ¡Son las 6 AM! Sale el sol. TURNO COMPLETO.", "good")
		task.wait(2)
		endShift(true)
	end
end

------------------------------------------------------------------
-- Fichar entrada
------------------------------------------------------------------

local function startCountdown()
	State.setPhase("Countdown")
	local endsAt = workspace:GetServerTimeNow() + S.LobbyCountdown
	State.setAttr("CountdownEndsAt", endsAt)
	task.spawn(function()
		while workspace:GetServerTimeNow() < endsAt do
			task.wait(0.5)
		end
		State.setAttr("CountdownEndsAt", nil)
		runShift()
	end)
end

-- Unirse al turno con un rol ("Todos" = jugar solo)
local function clockIn(player: Player, roleId: string)
	if State.phase == "Results" then
		State.toast(player, "Espera a que termine la pantalla de resultados.", "info")
		return
	end
	State.roles[player] = roleId
	if State.roster[player] then
		State.toast(player, Roles.list[roleId].icon .. " Tu rol: " .. Roles.list[roleId].name, "good")
		State.dirty = true
		return
	end
	State.roster[player] = true
	if State.phase == "Shift" then
		State.player(player)
		player:SetAttribute("Energy", Config.Energy.Max)
		State.toast(player, "Te uniste al turno en curso. ¡Suerte!", "good")
	else
		State.toastAll("📋 " .. player.DisplayName .. " fichó entrada como " .. Roles.list[roleId].name .. ". El turno empieza pronto.", "info")
	end
	State.dirty = true
	if State.phase == "Lobby" then
		startCountdown()
	end
end

function ShiftService.start()
	State.onAngerChanged = onAngerChanged
	State.onCalmZero = onCalmZero
	State.setPhase("Lobby")
	State.setCalm(Config.Calm.Max)
	State.setAttr("HourLabel", "Lobby")
	State.setAttr("QuietMode", false)

	for _, board in CollectionService:GetTagged("ClockIn") do
		local p = board:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Triggered:Connect(function(player)
				Remotes.get("OpenRoleSelect"):FireClient(player)
			end)
		end
	end

	Remotes.get("SelectRole").OnServerEvent:Connect(function(player, roleId)
		if typeof(roleId) ~= "string" or not Roles.list[roleId] then
			return
		end
		clockIn(player, roleId)
	end)

	Remotes.get("SetQuietMode").OnServerEvent:Connect(function(player, on)
		if State.phase == "Shift" then
			State.toast(player, "El Modo tranquilo se cambia en el lobby.", "info")
			return
		end
		State.setAttr("QuietMode", on == true)
		State.toastAll(on and "🌙 Modo tranquilo ACTIVADO: sin monstruos que persiguen." or "Modo tranquilo desactivado.", "info")
	end)

	Remotes.get("IntroSeen").OnServerEvent:Connect(function(player)
		DataService.update(player, function(d)
			d.seenIntro = true
		end)
	end)

	Players.PlayerRemoving:Connect(function(player)
		State.roster[player] = nil
		State.roles[player] = nil
		State.perPlayer[player] = nil
		State.dirty = true
	end)

	task.spawn(syncLoop)
end

return ShiftService
