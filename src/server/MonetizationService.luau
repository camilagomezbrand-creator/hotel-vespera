-- MonetizationService: pases (gamepasses), productos y uniformes de pago.
-- En Studio con Config.TestMode = true, las compras se simulan gratis para que puedas probar.
-- Para publicar: crea los pases/productos en el Creator Dashboard y copia sus IDs en
-- Config.luau (GamePasses y Products) y Uniforms.luau (productId).

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Uniforms = require(Shared.Uniforms)
local Remotes = require(Shared.Remotes)
local DataService = require(script.Parent.DataService)

local Monetization = {}

local function toast(player: Player, text: string, kind: string?)
	Remotes.get("Toast"):FireClient(player, text, kind or "info")
end

local function simulated(): boolean
	return Config.TestMode and RunService:IsStudio()
end

function Monetization.owns(player: Player, passKey: string): boolean
	local s = DataService.session(player)
	return s ~= nil and s.passes[passKey] == true
end

local function grantPass(player: Player, passKey: string)
	local s = DataService.session(player)
	if s then
		s.passes[passKey] = true
	end
	DataService.push(player)
	local pass = Config.GamePasses[passKey]
	toast(player, "¡Ya tienes " .. (pass and pass.name or passKey) .. "!", "good")
	if passKey == "VIP" and player.Character then
		player:SetAttribute("VIP", true)
	end
end

-- Entrega un producto (se llama una vez por compra)
local function grantProduct(player: Player, productKey: string)
	if productKey == "SecondChance" then
		DataService.update(player, function(d)
			d.secondChances += 1
		end)
		toast(player, "Tienes una Segunda oportunidad guardada para tu próximo turno.", "good")
	elseif productKey == "GoldKeys100" or productKey == "GoldKeys550" then
		local amount = Config.Products[productKey].keys
		DataService.update(player, function(d)
			d.goldKeys += amount
		end)
		toast(player, "+" .. amount .. " Llaves doradas", "good")
	elseif string.sub(productKey, 1, 8) == "Uniform_" then
		local id = string.sub(productKey, 9)
		DataService.update(player, function(d)
			d.uniforms[id] = true
		end)
		toast(player, "Nuevo uniforme: " .. Uniforms.get(id).name, "good")
	end
end

-- Lista de productos por ID real (para ProcessReceipt)
local productById: { [number]: string } = {}
for key, product in Config.Products do
	if product.id ~= 0 then
		productById[product.id] = key
	end
end
for _, uniform in Uniforms.list do
	if uniform.source.kind == "shop" and uniform.source.productId ~= 0 then
		productById[uniform.source.productId] = "Uniform_" .. uniform.id
	end
end

local function loadPasses(player: Player)
	for key, pass in Config.GamePasses do
		if pass.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
			end)
			if ok and owns then
				local s = DataService.session(player)
				if s then
					s.passes[key] = true
				end
			end
		end
	end
	if Monetization.owns(player, "VIP") then
		player:SetAttribute("VIP", true)
	end
end

-- El jugador pidió comprar algo desde la tienda
local function onBuy(player: Player, kind: string, key: string, currency: string?)
	if typeof(kind) ~= "string" or typeof(key) ~= "string" then
		return
	end
	if workspace:GetAttribute("Phase") == "Shift" then
		toast(player, "La tienda solo abre en el lobby, entre turnos.", "warn")
		return
	end

	if kind == "pass" then
		local pass = Config.GamePasses[key]
		if not pass then
			return
		end
		if Monetization.owns(player, key) then
			toast(player, "Ya tienes este pase.", "info")
			return
		end
		if pass.id == 0 then
			if simulated() then
				grantPass(player, key)
				toast(player, "(Prueba) Compra simulada en Studio.", "info")
			else
				toast(player, "Este pase todavía no está configurado.", "warn")
			end
			return
		end
		MarketplaceService:PromptGamePassPurchase(player, pass.id)
	elseif kind == "product" then
		local product = Config.Products[key]
		if not product then
			return
		end
		if product.id == 0 then
			if simulated() then
				grantProduct(player, key)
				toast(player, "(Prueba) Compra simulada en Studio.", "info")
			else
				toast(player, "Este producto todavía no está configurado.", "warn")
			end
			return
		end
		MarketplaceService:PromptProductPurchase(player, product.id)
	elseif kind == "uniform" then
		local uniform = Uniforms.get(key)
		if uniform.id ~= key or uniform.source.kind ~= "shop" then
			return
		end
		local data = DataService.get(player)
		if not data or data.uniforms[key] then
			return
		end
		if currency == "keys" then
			if data.goldKeys >= uniform.source.goldKeys then
				DataService.update(player, function(d)
					d.goldKeys -= uniform.source.goldKeys
					d.uniforms[key] = true
				end)
				toast(player, "Nuevo uniforme: " .. uniform.name, "good")
			else
				toast(player, "Te faltan Llaves doradas. Se ganan con misiones y al atender VIPs.", "warn")
			end
			return
		end
		if uniform.source.productId == 0 then
			if simulated() then
				grantProduct(player, "Uniform_" .. key)
				toast(player, "(Prueba) Compra simulada en Studio.", "info")
			else
				toast(player, "Este uniforme todavía no está configurado.", "warn")
			end
			return
		end
		MarketplaceService:PromptProductPurchase(player, uniform.source.productId)
	end
end

function Monetization.start()
	Players.PlayerAdded:Connect(function(player)
		-- espera a que DataService cargue
		task.defer(loadPasses, player)
	end)

	Remotes.get("Buy").OnServerEvent:Connect(onBuy)

	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		if not purchased then
			return
		end
		for key, pass in Config.GamePasses do
			if pass.id == passId then
				grantPass(player, key)
			end
		end
	end)

	MarketplaceService.ProcessReceipt = function(receipt)
		local player = Players:GetPlayerByUserId(receipt.PlayerId)
		if not player then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local data = DataService.get(player)
		if not data then
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		local id = receipt.PurchaseId
		if data.receipts[id] then
			return Enum.ProductPurchaseDecision.PurchaseGranted
		end
		local key = productById[receipt.ProductId]
		if not key then
			warn("[Tienda] Producto desconocido:", receipt.ProductId)
			return Enum.ProductPurchaseDecision.NotProcessedYet
		end
		grantProduct(player, key)
		data.receipts[id] = true
		-- guardar solo las últimas compras para que no crezca demasiado
		local count = 0
		for _ in data.receipts do
			count += 1
		end
		if count > 50 then
			data.receipts = { [id] = true }
		end
		DataService.save(player)
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
end

return Monetization
