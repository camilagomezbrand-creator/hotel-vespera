-- AnomalyService: hace aparecer anomalías, recibe los reportes y controla el reloj límite.

local CollectionService = game:GetService("CollectionService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Catalog = require(Shared.AnomalyCatalog)
local Roles = require(Shared.Roles)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)

local State = require(script.Parent.State)
local Kinds = require(script.Parent.AnomalyKinds)
local Builder = require(script.Parent.HotelBuilder)
local DataService = require(script.Parent.DataService)
local Minigames = require(script.Parent.Minigames)

local AnomalyService = {}

local rng = Random.new()
local active = {} -- lista de anomalías vivas
local busy: { [Instance]: any } = {} -- punto -> anomalía
local lastReport: { [Player]: number } = {}
local nextUid = 0

local rarityWeight = {}
for _, r in Config.Rarities do
	rarityWeight[r.id] = r.weight
end

------------------------------------------------------------------

local function pointsFor(def): { BasePart }
	local list = {}
	for _, p in CollectionService:GetTagged("AnomalyPoint") do
		if p:GetAttribute("PointType") == def.point and not busy[p] and not p:GetAttribute("TaskBusy") then
			table.insert(list, p)
		end
	end
	return list
end

local function partFor(target: Instance): BasePart?
	if target:IsA("BasePart") then
		return target
	elseif target:IsA("Model") then
		return target.PrimaryPart or target:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local function remove(record)
	record.inst.alive = false
	pcall(record.inst.cleanup)
	if record.prompt then
		record.prompt:Destroy()
	end
	if record.marker then
		record.marker:Destroy()
	end
	busy[record.point] = nil
	local i = table.find(active, record)
	if i then
		table.remove(active, i)
	end
end

function AnomalyService.spawn(def, point: BasePart?)
	if point and busy[point] then
		return nil
	end
	point = point or (function()
		local options = pointsFor(def)
		if #options == 0 then
			return nil
		end
		return options[rng:NextInteger(1, #options)]
	end)()
	if not point then
		return nil
	end
	local kind = Kinds[def.kind]
	if not kind then
		warn("[Anomalías] Tipo desconocido:", def.kind)
		return nil
	end
	local ok, inst = pcall(kind, point, def)
	if not ok then
		warn("[Anomalías] Error creando", def.id, inst)
		return nil
	end
	inst.alive = true
	nextUid += 1
	local record = {
		uid = nextUid,
		def = def,
		point = point,
		inst = inst,
		reported = false,
		stage = 0,
		hour = State.hourIndex,
	}
	busy[point] = record
	table.insert(active, record)
	State.stats.spawned += 1
	-- Los intrusos llegan con un aviso por radio y su truco
	if def.category == "Intruso" and def.id ~= "dama_elevador" then
		State.toastShift("📻 Gerente: algo entró al hotel... " .. def.name .. ". " .. (def.text or ""), "radio")
	end
	return record
end

-- Elige una anomalía al azar según rareza, cargo del equipo y Modo tranquilo
function AnomalyService.spawnRandom(onlyEasy: boolean?)
	local options, total = {}, 0
	for _, def in Catalog.list do
		local allowed = def.special == nil
			and def.tier <= State.ghostTier
			and not (def.chaser and workspace:GetAttribute("QuietMode"))
			and not (onlyEasy and def.rarity ~= "Comun")
			and #pointsFor(def) > 0
		if allowed then
			local w = rarityWeight[def.rarity] or 1
			table.insert(options, { def = def, w = w })
			total += w
		end
	end
	if total <= 0 then
		return nil
	end
	local roll = rng:NextNumber(0, total)
	for _, o in options do
		roll -= o.w
		if roll <= 0 then
			return AnomalyService.spawn(o.def)
		end
	end
	return AnomalyService.spawn(options[#options].def)
end

function AnomalyService.spawnById(id: string, point: BasePart?)
	local def = Catalog.get(id)
	if def then
		return AnomalyService.spawn(def, point)
	end
	return nil
end

function AnomalyService.hasActive(id: string): boolean
	for _, r in active do
		if r.def.id == id then
			return true
		end
	end
	return false
end

function AnomalyService.activeCount(): number
	return #active
end

-- La anomalía sin reportar más cercana (para las pistas de Limpieza)
function AnomalyService.nearestUnreported(position: Vector3)
	local best, bestD = nil, math.huge
	for _, r in active do
		if not r.reported then
			local d = (r.point.Position - position).Magnitude
			if d < bestD then
				best, bestD = r, d
			end
		end
	end
	return best
end

function AnomalyService.clearAll()
	for i = #active, 1, -1 do
		remove(active[i])
	end
end

------------------------------------------------------------------
-- Guardar ficha en el Archivo (también la usan los huéspedes anómalos y las capturas)
------------------------------------------------------------------

function AnomalyService.collect(player: Player, defId: string)
	local def = Catalog.get(defId)
	if not def then
		return
	end
	local golden = rng:NextNumber() < Config.Anomalies.GoldenChance
	local isNew = DataService.addArchive(player, defId, golden)
	local stats = State.player(player)
	if isNew then
		table.insert(stats.newCards, defId)
	end
	if golden then
		table.insert(stats.golden, defId)
	end
	DataService.push(player)
	local extra = ""
	if golden then
		extra = "  ✨ ¡VARIANTE DORADA!"
	elseif isNew then
		extra = "  📁 ¡Ficha nueva!"
	end
	State.toast(player, "✅ " .. def.name .. extra, "good")
end

------------------------------------------------------------------
-- Arreglar
------------------------------------------------------------------

local function resolve(record, player: Player?, viaFix: boolean)
	remove(record)
	State.stats.fixed += 1
	State.addCalm(Config.Calm.FixReward)
	if player then
		State.player(player).fixes += 1
		if viaFix then
			State.toast(player, "🔧 Arreglado: " .. record.def.name .. " (+Calma)", "good")
		end
	end
	State.dirty = true
end

-- Un monstruo espantado con su truco: cuenta para el Archivo y calma el hotel
function AnomalyService.banish(inst, player: Player?, text: string?)
	for _, record in active do
		if record.inst == inst then
			if player then
				AnomalyService.collect(player, record.def.id)
				if text then
					State.toast(player, text, "good")
				end
			end
			resolve(record, player, false)
			return true
		end
	end
	return false
end

local function addFixPrompt(record)
	local def = record.def
	local target = partFor(record.inst.targets[1])
	if not target then
		resolve(record, nil, false)
		return
	end
	local p = Instance.new("ProximityPrompt")
	p.ActionText = def.fix
	p.ObjectText = "Anomalía reportada"
	p.HoldDuration = def.fixTime or 2
	p.MaxActivationDistance = 10
	p.RequiresLineOfSight = false
	p:SetAttribute("BaseHold", def.fixTime or 2)
	p:SetAttribute("Category", def.category)
	p:SetAttribute("Fix", true)
	p.Parent = target
	record.prompt = p
	p.Triggered:Connect(function(player)
		if not State.inShift(player) or player:GetAttribute("Captured") then
			return
		end
		if def.flashlight and not player:GetAttribute("FlashlightOn") then
			State.toast(player, "🔦 Enciende la linterna (F) y vuelve a intentarlo.", "warn")
			return
		end
		if def.category == "Luz" then
			-- Las luces se arreglan conectando cables
			Minigames.start(player, "Cables", target, def.category, function()
				if table.find(active, record) then
					resolve(record, player, true)
				end
			end)
			return
		end
		resolve(record, player, true)
	end)

	-- Señal verde para que el equipo sepa qué falta arreglar
	local bb = Instance.new("BillboardGui")
	bb.Name = "FixMarker"
	CollectionService:AddTag(bb, "FixMarker")
	bb.Size = UDim2.fromOffset(46, 46)
	bb.StudsOffset = Vector3.new(0, 3.5, 0)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 120
	bb.Adornee = target
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.Text = "⚠"
	l.TextScaled = true
	l.TextColor3 = Color3.fromHex("39FF88")
	l.TextStrokeTransparency = 0.2
	l.Parent = bb
	bb.Parent = target
	record.marker = bb
end

------------------------------------------------------------------
-- Reportar
------------------------------------------------------------------

local function findRecord(hit: Instance)
	for _, r in active do
		for _, t in r.inst.targets do
			if hit == t or hit:IsDescendantOf(t) then
				return r
			end
		end
	end
	return nil
end

local function onReport(player: Player, hit: Instance?, category: string, fromCameras: boolean)
	if not State.inShift(player) then
		return
	end
	if typeof(category) ~= "string" then
		return
	end
	local now = os.clock()
	if lastReport[player] and now - lastReport[player] < Config.Anomalies.ReportCooldown then
		return
	end
	lastReport[player] = now

	local stats = State.player(player)
	local record = (typeof(hit) == "Instance" and hit ~= nil) and findRecord(hit :: Instance) or nil

	-- Distancia (con la cámara de bolsillo) o desde el cuarto de cámaras
	if record and not fromCameras then
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local part = partFor(record.inst.targets[1])
		if hrp and part and (hrp.Position - part.Position).Magnitude > Config.Anomalies.ReportRange then
			State.toast(player, "Estás muy lejos para la cámara de bolsillo. Acércate.", "warn")
			return
		end
	elseif fromCameras and not player:GetAttribute("ViewingCameras") then
		return
	end

	if not record then
		stats.wrong += 1
		State.stats.wrongReports += 1
		State.addCalm(-Config.Calm.WrongReportPenalty)
		State.toast(player, "❌ Eso parece normal... al hotel no le gustó (-" .. Config.Calm.WrongReportPenalty .. " Calma)", "bad")
		return
	end
	if record.reported then
		State.toast(player, "Esa anomalía ya está reportada. ¡Arréglala!", "info")
		return
	end
	if category ~= record.def.category then
		State.addCalm(-Config.Calm.WrongCategoryPenalty)
		State.toast(player, "🤔 Es una anomalía, pero de otra categoría. Prueba otra.", "warn")
		return
	end

	record.reported = true
	stats.correct += 1
	State.stats.correctReports += 1
	workspace:SetAttribute("ReportedThisHour", (workspace:GetAttribute("ReportedThisHour") or 0) + 1)
	AnomalyService.collect(player, record.def.id)

	for _, other in State.playersInShift() do
		if other ~= player then
			State.toast(other, "📻 " .. player.DisplayName .. " reportó: " .. record.def.name .. " (" .. Builder.floorName(Builder.floorOf(record.point.Position)) .. ")", "radio")
		end
	end

	if record.def.fix then
		addFixPrompt(record)
	else
		resolve(record, player, false)
	end
	State.dirty = true
end

------------------------------------------------------------------
-- Campanada: lo que nadie arregló enoja al hotel
------------------------------------------------------------------

function AnomalyService.onHourChime()
	local pending = 0
	for _, r in active do
		if r.hour < State.hourIndex then
			pending += 1
			r.stage += 1
			State.stats.expired += 1
			if r.inst.escalate then
				pcall(r.inst.escalate, r.stage)
			end
		end
	end
	if pending > 0 then
		State.toastShift("🔔 " .. pending .. " anomalía(s) sin arreglar. ¡El hotel se enoja!", "bad")
		State.addCalm(-Config.Calm.UnfixedPenalty * pending)
	end
end

-- Velocidad de arreglo para un jugador (rol + uniforme). El cliente la usa para el botón de mantener.
function AnomalyService.fixSpeedFor(player: Player, category: string?): number
	local data = DataService.get(player)
	local uniformBonus = data and Uniforms.mod(data.equipped, "fixSpeed") or 0
	return Roles.fixSpeed(State.roleOf(player), category) * (1 + uniformBonus)
end

function AnomalyService.start()
	Kinds.banish = AnomalyService.banish
	Minigames.init()

	-- Llave de paso: espanta a la criatura de las tuberías
	for _, wheel in CollectionService:GetTagged("Valve") do
		local p = wheel:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Triggered:Connect(function(player)
				if not State.inShift(player) then
					return
				end
				local any = false
				for inst in Kinds.pipeMonsters do
					any = true
					AnomalyService.banish(inst, player, "🔧 ¡Cerraste la llave! La criatura se fue por las tuberías.")
				end
				if not any then
					State.toast(player, "Las tuberías están tranquilas por ahora.", "info")
				end
			end)
		end
	end

	-- 👁️ Miró al techo cuando no debía
	local lastLook: { [Player]: number } = {}
	Remotes.get("LookedUp").OnServerEvent:Connect(function(player, part)
		if typeof(part) ~= "Instance" or not CollectionService:HasTag(part, "DontLookUp") or not State.inShift(player) then
			return
		end
		if lastLook[player] and os.clock() - lastLook[player] < 3 then
			return
		end
		lastLook[player] = os.clock()
		local e = player:GetAttribute("Energy") or 100
		player:SetAttribute("Energy", math.max(0, e - 15))
		State.toast(player, "👁️ ¡No mires arriba! Te quitó energía. Repórtalo apuntando a su sombra en el piso.", "bad")
	end)

	-- Qué monstruos tiene cada jugador en pantalla (el maniquí se congela si lo miran)
	Remotes.get("Watching").OnServerEvent:Connect(function(player, list)
		if typeof(list) ~= "table" then
			return
		end
		local now = os.clock()
		for i, m in list do
			if i > 6 then
				break
			end
			if typeof(m) == "Instance" and CollectionService:HasTag(m, "Watchable") then
				Kinds.watchers[m] = Kinds.watchers[m] or {}
				Kinds.watchers[m][player] = now
			end
		end
	end)
	Remotes.get("Report").OnServerEvent:Connect(function(player, hit, category, fromCameras)
		onReport(player, hit, category, fromCameras == true)
	end)
end

return AnomalyService
