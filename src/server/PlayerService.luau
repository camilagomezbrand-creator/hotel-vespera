-- PlayerService: todo lo del jugador fuera de las anomalías:
-- energía y café, linterna, uniformes, elevador, cuarto de cámaras, radio y captura suave.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)

local State = require(script.Parent.State)
local Builder = require(script.Parent.HotelBuilder)
local DataService = require(script.Parent.DataService)
local Characters = require(script.Parent.Characters)
local Monetization = require(script.Parent.MonetizationService)
local AnomalyService = require(script.Parent.AnomalyService)

local PlayerService = {}
local E = Config.Energy

local lastRadio: { [Player]: number } = {}

local function uniformOf(player: Player)
	local data = DataService.get(player)
	return Uniforms.get(data and data.equipped or "Hotel")
end

------------------------------------------------------------------
-- Uniforme (chaleco de color encima del avatar, placeholder)
------------------------------------------------------------------

function PlayerService.applyUniform(player: Player)
	local char = player.Character
	if not char then
		return
	end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	if not torso or not torso:IsA("BasePart") then
		return
	end
	local uniform = uniformOf(player)

	-- Personaje 3D del uniforme (si Cami lo importó en ServerStorage/Personajes)
	if char:GetAttribute("UniformId") == uniform.id then
		return
	end
	local body = Characters.playerModel(Characters.uniformModels[uniform.id])
	if body then
		local ok = pcall(function()
			local rootPart = char:FindFirstChild("HumanoidRootPart") :: BasePart?
			for _, n in { "Animate", "Health" } do
				local sc = char:FindFirstChild(n)
				if sc and not body:FindFirstChild(n) then
					sc:Clone().Parent = body
				end
			end
			body.Name = player.Name
			body:SetAttribute("UniformId", uniform.id)
			body:PivotTo(rootPart and rootPart.CFrame or char:GetPivot())
			player.Character = body
			body.Parent = workspace
			char:Destroy()
		end)
		if ok then
			return
		end
		body:Destroy()
	elseif char:GetAttribute("UniformId") then
		-- Llevaba un uniforme 3D y el nuevo no tiene modelo: vuelve al avatar normal
		player:LoadCharacter()
		return
	end

	local old = char:FindFirstChild("UniformVest")
	if old then
		old:Destroy()
	end
	local vest = Instance.new("Part")
	vest.Name = "UniformVest"
	vest.Size = torso.Size + Vector3.new(0.15, -0.1, 0.15)
	vest.Color = uniform.color
	vest.Material = Enum.Material.Fabric
	vest.CanCollide = false
	vest.CanQuery = false
	vest.CanTouch = false
	vest.Massless = true
	vest.CFrame = torso.CFrame
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = torso
	weld.Part1 = vest
	weld.Parent = vest
	local badge = Instance.new("Part")
	badge.Name = "Gafete"
	badge.Size = Vector3.new(0.5, 0.3, 0.05)
	badge.Color = player:GetAttribute("VIP") and Color3.fromRGB(255, 215, 0) or Color3.fromHex("C9A227")
	badge.Material = Enum.Material.Metal
	badge.CanCollide = false
	badge.CanQuery = false
	badge.Massless = true
	badge.CFrame = vest.CFrame * CFrame.new(0.45, 0.35, -vest.Size.Z / 2 - 0.03)
	local w2 = Instance.new("WeldConstraint")
	w2.Part0 = vest
	w2.Part1 = badge
	w2.Parent = badge
	badge.Parent = vest
	vest.Parent = char
end

------------------------------------------------------------------
-- Linterna
------------------------------------------------------------------

local function updateFlashlight(player: Player)
	local char = player.Character
	local head = char and char:FindFirstChild("Head")
	if not head then
		return
	end
	local light = head:FindFirstChild("Linterna") :: SpotLight?
	if not light then
		light = Instance.new("SpotLight")
		light.Name = "Linterna"
		light.Angle = 65
		light.Brightness = 8
		light.Face = Enum.NormalId.Front
		light.Shadows = true
		light.Color = Color3.fromRGB(255, 245, 220)
		light.Parent = head
	end
	local range = 50
	if State.role(player).strongFlashlight then
		range += 10
	end
	if Monetization.owns(player, "LuxuryFlashlight") then
		range += 10
	end
	light.Range = range
	light.Enabled = player:GetAttribute("FlashlightOn") == true
end

------------------------------------------------------------------
-- Velocidad al caminar
------------------------------------------------------------------

local function walkSpeedFor(player: Player): number
	if player:GetAttribute("Captured") or player:GetAttribute("Drinking") or player:GetAttribute("ViewingCameras") then
		return 0
	end
	local speed = E.WalkSpeed * (1 + Uniforms.mod(uniformOf(player).id, "walkSpeed"))
	if State.inShift(player) then
		local energy = player:GetAttribute("Energy") or E.Max
		if energy <= 0 then
			speed *= E.EmptyEnergyWalkMultiplier
		elseif energy < E.LowThreshold then
			speed *= E.LowEnergyWalkMultiplier
		end
	end
	return speed
end

------------------------------------------------------------------
-- Café
------------------------------------------------------------------

local function restoreEnergy(player: Player)
	local bonus = Uniforms.mod(uniformOf(player).id, "coffeeBonus")
	local e = player:GetAttribute("Energy") or 0
	player:SetAttribute("Energy", math.min(E.Max, e + E.CoffeeRestore * (1 + bonus)))
end

local function setupCoffee()
	for _, machine in CollectionService:GetTagged("CoffeeMachine") do
		local p = Instance.new("ProximityPrompt")
		p.ActionText = "Tomar café"
		p.ObjectText = "Máquina de café"
		p.HoldDuration = E.DrinkSeconds
		p.MaxActivationDistance = 8
		p.RequiresLineOfSight = false
		p.Parent = machine
		machine:SetAttribute("ReadyAt", 0)
		p.Triggered:Connect(function(player)
			local now = workspace:GetServerTimeNow()
			local readyAt = machine:GetAttribute("ReadyAt") or 0
			if State.phase == "Shift" and now < readyAt then
				State.toast(player, "☕ La máquina se está recargando: " .. math.ceil(readyAt - now) .. " s", "warn")
				return
			end
			restoreEnergy(player)
			State.toast(player, "☕ ¡Café! Energía recuperada.", "good")
			if State.phase == "Shift" then
				machine:SetAttribute("ReadyAt", now + E.MachineCooldown)
			end
		end)
		-- Texto con el tiempo de recarga
		task.spawn(function()
			while machine.Parent do
				local left = (machine:GetAttribute("ReadyAt") or 0) - workspace:GetServerTimeNow()
				p.ObjectText = if left > 0 then "Recargando: " .. math.ceil(left) .. " s" else "Máquina de café (lista)"
				task.wait(1)
			end
		end)
	end
end

local function onThermos(player: Player)
	if not Monetization.owns(player, "Cafetera") then
		State.toast(player, "El termo es del pase Cafetera personal (en la tienda del lobby).", "info")
		return
	end
	if player:GetAttribute("Drinking") or player:GetAttribute("Captured") then
		return
	end
	player:SetAttribute("Drinking", true)
	State.toast(player, "☕ Tomando del termo... (3 s)", "info")
	task.delay(E.DrinkSeconds, function()
		if player.Parent then
			player:SetAttribute("Drinking", nil)
			restoreEnergy(player)
		end
	end)
end

------------------------------------------------------------------
-- Captura suave (sin jumpscare)
------------------------------------------------------------------

local function capture(player: Player, defId: string?)
	if player:GetAttribute("Captured") or not State.inShift(player) then
		return
	end
	player:SetAttribute("Captured", true)
	player:SetAttribute("FlashlightOn", false)
	Remotes.get("CaptureFade"):FireClient(player)
	if defId then
		AnomalyService.collect(player, defId)
	end
	for _, other in State.playersInShift() do
		if other ~= player then
			State.toast(other, "📻 Atraparon a " .. player.DisplayName .. ". Despertará en recepción.", "radio")
		end
	end
	task.delay(2.2, function()
		local char = player.Character
		if char and player.Parent then
			char:PivotTo(CFrame.new(Builder.spots.Reception))
			player:SetAttribute("Energy", math.max(player:GetAttribute("Energy") or 0, 60)) -- con un café en la mano
			Remotes.get("ForceCameras"):FireClient(player, true)
		end
	end)
end

function PlayerService.releaseCaptured()
	for _, player in Players:GetPlayers() do
		if player:GetAttribute("Captured") then
			player:SetAttribute("Captured", nil)
			Remotes.get("ForceCameras"):FireClient(player, false)
			State.toast(player, "🔔 Nueva hora: ¡vuelves al trabajo!", "info")
		end
	end
end

------------------------------------------------------------------
-- Elevador y cámaras
------------------------------------------------------------------

local function setupElevators()
	for _, door in CollectionService:GetTagged("ElevatorDoor") do
		local p = door:FindFirstChildOfClass("ProximityPrompt")
		if not p then
			continue
		end
		p.Triggered:Connect(function(player)
			local char = player.Character
			if not char or player:GetAttribute("Captured") then
				return
			end
			if door:GetAttribute("Haunted") and State.inShift(player) then
				State.toast(player, "😶 Subiste al elevador con la Dama adentro...", "bad")
				capture(player, "dama_elevador")
				return
			end
			local arrive = door:GetAttribute("ArrivePos")
			if typeof(arrive) == "Vector3" then
				char:PivotTo(CFrame.new(arrive))
				State.toast(player, "🛗 " .. (door:GetAttribute("Destination") or ""), "info")
			end
		end)
	end
	for _, desk in CollectionService:GetTagged("CameraDesk") do
		local p = desk:FindFirstChildOfClass("ProximityPrompt")
		if p then
			p.Triggered:Connect(function(player)
				Remotes.get("ForceCameras"):FireClient(player, "open")
			end)
		end
	end
end

------------------------------------------------------------------
-- Radio con frases rápidas (sin chat de texto)
------------------------------------------------------------------

local RADIO = {
	"🔍 Anomalía en el %s",
	"🆘 Necesito ayuda en el %s",
	"✅ Todo limpio en el %s",
	"🛎️ Voy al mostrador",
	"☕ Necesito café",
}

local function onRadio(player: Player, index: number)
	if typeof(index) ~= "number" or not RADIO[index] then
		return
	end
	if lastRadio[player] and os.clock() - lastRadio[player] < 2 then
		return
	end
	lastRadio[player] = os.clock()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local floor = Builder.floorName(Builder.floorOf(hrp and hrp.Position or Vector3.zero))
	local text = string.format(RADIO[index], floor)
	local prefix = player:GetAttribute("VIP") and "📻 ★ " or "📻 "
	State.toastAll(prefix .. player.DisplayName .. ": " .. text, "radio")
end

------------------------------------------------------------------

local function onCharacter(player: Player, char: Model)
	player:SetAttribute("FlashlightOn", false)
	player:SetAttribute("Carrying", nil)
	player:SetAttribute("Drinking", nil)
	player:SetAttribute("ViewingCameras", nil)
	if player:GetAttribute("Energy") == nil then
		player:SetAttribute("Energy", E.Max)
	end
	char:WaitForChild("HumanoidRootPart", 10)
	task.wait(0.5)
	PlayerService.applyUniform(player)
	updateFlashlight(player)
end

function PlayerService.start()
	State.capture = capture
	setupCoffee()
	setupElevators()

	local function onPlayer(player: Player)
		player:SetAttribute("Energy", E.Max)
		player.CharacterAdded:Connect(function(char)
			onCharacter(player, char)
		end)
		if player.Character then
			task.spawn(onCharacter, player, player.Character)
		end
		player:GetAttributeChangedSignal("FlashlightOn"):Connect(function()
			updateFlashlight(player)
		end)
	end
	Players.PlayerAdded:Connect(onPlayer)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayer, player)
	end

	Remotes.get("SetFlashlight").OnServerEvent:Connect(function(player, on)
		if player:GetAttribute("Captured") then
			return
		end
		player:SetAttribute("FlashlightOn", on == true)
	end)
	Remotes.get("DrinkThermos").OnServerEvent:Connect(onThermos)
	Remotes.get("SetViewingCameras").OnServerEvent:Connect(function(player, on)
		player:SetAttribute("ViewingCameras", if on == true then true else nil)
	end)
	Remotes.get("SendRadio").OnServerEvent:Connect(onRadio)
	Remotes.get("EquipUniform").OnServerEvent:Connect(function(player, id)
		if typeof(id) ~= "string" then
			return
		end
		if State.inShift(player) then
			State.toast(player, "Cámbiate de uniforme en el lobby, entre turnos.", "warn")
			return
		end
		local data = DataService.get(player)
		if data and data.uniforms[id] then
			DataService.update(player, function(d)
				d.equipped = id
			end)
			PlayerService.applyUniform(player)
			State.toast(player, "👔 Ahora usas: " .. Uniforms.get(id).name, "good")
		end
	end)

	-- Bucle de energía, velocidad y microsueños
	task.spawn(function()
		local dt = 0.25
		while true do
			task.wait(dt)
			for _, player in Players:GetPlayers() do
				local char = player.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				if not hum then
					continue
				end
				local energy = player:GetAttribute("Energy") or E.Max
				if State.inShift(player) then
					if not player:GetAttribute("Captured") then
						local drain = E.DrainPerSecond * (1 + Uniforms.mod(uniformOf(player).id, "energyDrain"))
						energy = math.max(0, energy - drain * dt)
						player:SetAttribute("Energy", energy)
						-- Microsueño: un parpadeo de 1 segundo cuando tienes poca energía
						if energy < E.LowThreshold and math.random() < dt / (energy <= 0 and 8 or 18) then
							Remotes.get("Microsleep"):FireClient(player)
						end
					end
				elseif energy < E.Max then
					player:SetAttribute("Energy", E.Max)
				end
				hum.WalkSpeed = walkSpeedFor(player)
			end
		end
	end)
end

return PlayerService
