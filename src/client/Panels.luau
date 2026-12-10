-- Panels: las ventanas del juego (libro, mostrador, roles, Archivo, tienda, vestidor, opciones, radio).

local Players = game:GetService("Players")

local UI = require(script.Parent.UI)
local Store = require(script.Parent.Store)
local Guide = require(script.Parent.Guide)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.AnomalyCatalog)
local Config = require(Shared.Config)
local Roles = require(Shared.Roles)
local Uniforms = require(Shared.Uniforms)
local Ranks = require(Shared.Ranks)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local C = UI.C

local Panels = {}
Panels.onPlayIntro = function() end

local screen: ScreenGui
local current: Frame? = nil
local currentName: string? = nil
local onClose: (() -> ())? = nil

local function closeCurrent()
	if current then
		current:Destroy()
		current = nil
	end
	currentName = nil
	if onClose then
		local fn = onClose
		onClose = nil
		fn()
	end
end
Panels.close = closeCurrent

local function open(name: string, title: string, size: UDim2?)
	closeCurrent()
	local panel, content, close = UI.panel(screen, title, size)
	current = panel :: Frame
	currentName = name
	close.MouseButton1Click:Connect(closeCurrent)
	return panel, content
end

function Panels.isOpen(name: string): boolean
	return currentName == name
end

local STATUS = {
	Pendiente = "Por llegar",
	EnCamino = "Llegando",
	EnHotel = "En su cuarto",
	Salio = "Ya salió",
	SeFue = "Se fue",
}

-- Una "foto" simple del huésped: cabeza y camisa con sus colores
local function photo(parent: Instance, shirt: Color3?, skin: Color3?, size: number)
	local frame = UI.new("Frame", { Size = UDim2.fromOffset(size, size), BackgroundColor3 = Color3.fromRGB(60, 55, 50), Parent = parent }, { UI.corner(6), UI.stroke(C.brass, 1) })
	if shirt and skin then
		UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.12), Size = UDim2.fromScale(0.4, 0.38), BackgroundColor3 = skin, Parent = frame }, { UI.corner(20) })
		UI.new("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.fromScale(0.8, 0.45), BackgroundColor3 = shirt, Parent = frame }, { UI.corner(6) })
	else
		UI.label("Sin foto", { Size = UDim2.fromScale(1, 1), TextColor3 = C.cream, TextSize = 12, Parent = frame })
	end
	return frame
end

local function bookRows(parent: Instance, book)
	UI.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = parent })
	for i, r in book do
		local row = UI.new("Frame", { LayoutOrder = i, Size = UDim2.new(1, -10, 0, 52), BackgroundColor3 = Color3.fromRGB(250, 244, 230), Parent = parent }, { UI.corner(6) })
		photo(row, r.shirt, r.skin, 48).Position = UDim2.fromOffset(2, 2)
		UI.label((r.vip and "★ " or "") .. r.room .. "  ·  " .. r.name, {
			Position = UDim2.fromOffset(58, 2),
			Size = UDim2.new(1, -60, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			Font = Enum.Font.BuilderSansBold,
			TextColor3 = r.vip and Color3.fromRGB(150, 110, 10) or C.ink,
			Parent = row,
		})
		UI.label((STATUS[r.status] or r.status) .. (r.vipTitle and ("  ·  VIP: " .. r.vipTitle) or ""), {
			Position = UDim2.fromOffset(58, 26),
			Size = UDim2.new(1, -60, 0, 22),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextSize = 15,
			Parent = row,
		})
	end
end

------------------------------------------------------------------
-- 📖 Libro de huéspedes
------------------------------------------------------------------

function Panels.book(book)
	book = book or (Store.snap and Store.snap.book) or {}
	local _, content = open("book", "📖 Libro de huéspedes", UDim2.fromScale(0.6, 0.8))
	if #book == 0 then
		UI.label("El libro se llena al empezar el turno.", { Parent = content })
		return
	end
	if not Roles.get(Store.myRole()).seesPhotos then
		UI.label("Solo Recepción ve las fotos de los huéspedes.", { TextSize = 15, LayoutOrder = 0, Parent = content })
	end
	bookRows(content, book)
end

------------------------------------------------------------------
-- 🛎️ Mostrador: atender a un huésped
------------------------------------------------------------------

function Panels.guest(card)
	if card.kind == "book" then
		Panels.book(card.book)
		return
	end
	local panel, content = open("guest", "🛎️ Mostrador", UDim2.fromScale(0.8, 0.8))
	local responded = false
	onClose = function()
		if not responded then
			Remotes.get("RespondGuest"):FireServer(card.id, "close")
		end
	end

	local left = UI.new("Frame", { Size = UDim2.new(0.45, 0, 0, 380), BackgroundTransparency = 1, Parent = content }, { UI.list(8) })
	photo(left, card.shirt, card.skin, 120)
	UI.label((card.vip and "★ VIP  " or "") .. card.name, { Font = Enum.Font.Merriweather, TextSize = 26, TextColor3 = card.vip and Color3.fromRGB(150, 110, 10) or C.wine, Size = UDim2.new(1, 0, 0, 34), Parent = left })
	if card.kind == "checkout" then
		UI.label("Viene a entregar la llave de la " .. card.room .. ".", { Parent = left })
	else
		UI.label("Dice que tiene reserva en la habitación " .. card.room .. ".", { Size = UDim2.new(1, 0, 0, 48), Parent = left })
		UI.label("Revisa el libro: ¿está el nombre? ¿coincide la habitación y la foto?", { TextSize = 15, Size = UDim2.new(1, 0, 0, 40), Parent = left })
	end
	local timer = UI.label("", { TextColor3 = C.red, Font = Enum.Font.BuilderSansBold, Parent = left })
	task.spawn(function()
		while timer.Parent do
			if card.deadline then
				timer.Text = "⏰ " .. math.max(0, math.ceil(card.deadline - workspace:GetServerTimeNow())) .. " s"
			end
			task.wait(0.5)
		end
	end)

	local buttons = UI.new("Frame", { Size = UDim2.new(1, 0, 0, 64), BackgroundTransparency = 1, Parent = left }, { UI.list(10, true) })
	local function respond(action)
		responded = true
		Remotes.get("RespondGuest"):FireServer(card.id, action)
		closeCurrent()
	end
	if card.kind == "checkout" then
		UI.button("🔑 Recibir llave", C.green, { Size = UDim2.fromOffset(200, 60), Parent = buttons }).MouseButton1Click:Connect(function()
			respond("checkout")
		end)
	else
		UI.button("🔑 Entregar llave", C.green, { Size = UDim2.fromOffset(180, 60), Parent = buttons }).MouseButton1Click:Connect(function()
			respond("key")
		end)
		UI.button("🚫 Negar entrada", C.wine, { Size = UDim2.fromOffset(180, 60), Parent = buttons }).MouseButton1Click:Connect(function()
			respond("deny")
		end)
	end

	local right = UI.new("ScrollingFrame", {
		Position = UDim2.fromScale(0.48, 0),
		Size = UDim2.new(0.52, 0, 0, 420),
		BackgroundTransparency = 1,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 6,
		Parent = panel,
	})
	right.Position = UDim2.new(0.48, 0, 0, 56)
	bookRows(right, card.book or {})
end

------------------------------------------------------------------
-- ¿Cómo quieres jugar? (aparece al entrar y después de cada turno)
------------------------------------------------------------------

function Panels.playMode()
	local _, content = open("playmode", "🌙 ¿Cómo quieres jugar esta noche?", UDim2.fromScale(0.9, 0.9))
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })

	local solo = UI.button("🧍  JUGAR SOLO\n(haces todos los roles)", C.green, {
		LayoutOrder = 1,
		Size = UDim2.new(1, -20, 0, 80),
		TextSize = 22,
		Parent = content,
	})
	solo.MouseButton1Click:Connect(function()
		Remotes.get("SelectRole"):FireServer("Todos")
		closeCurrent()
	end)

	UI.label("👥 O juega en equipo: elige tu rol", {
		LayoutOrder = 2,
		Font = Enum.Font.Merriweather,
		TextSize = 20,
		TextColor3 = C.wine,
		Size = UDim2.new(1, 0, 0, 30),
		Parent = content,
	})
	local grid = UI.new("Frame", { LayoutOrder = 3, Size = UDim2.new(1, -20, 0, 300), BackgroundTransparency = 1, Parent = content }, {
		UI.new("UIGridLayout", { CellSize = UDim2.new(0.5, -6, 0, 140), CellPadding = UDim2.fromOffset(10, 10) }),
	})
	for _, id in Roles.order do
		local role = Roles.list[id]
		local card = UI.new("TextButton", { Text = "", BackgroundColor3 = role.color, AutoButtonColor = true, Parent = grid }, { UI.corner(12), UI.stroke(C.brass, 2), UI.padding(8) })
		UI.label(role.icon .. " " .. role.name, { TextColor3 = C.cream, Font = Enum.Font.Merriweather, TextSize = 22, Size = UDim2.new(1, 0, 0, 30), Parent = card })
		UI.label(role.desc, { Position = UDim2.fromOffset(0, 34), TextColor3 = C.cream, TextSize = 15, Size = UDim2.new(1, 0, 1, -34), TextYAlignment = Enum.TextYAlignment.Top, Parent = card })
		card.MouseButton1Click:Connect(function()
			Remotes.get("SelectRole"):FireServer(id)
			closeCurrent()
		end)
	end
	UI.label("Si eres el único en el servidor, igual tendrás todos los roles. Puedes cambiar de rol en el tablero 📋 Fichar entrada.", {
		LayoutOrder = 4,
		TextSize = 14,
		Size = UDim2.new(1, -20, 0, 40),
		Parent = content,
	})
	UI.button("🛗 Volver al lobby", C.wine, { LayoutOrder = 5, Size = UDim2.fromOffset(240, 50), Parent = content }).MouseButton1Click:Connect(function()
		Remotes.get("ReturnToLobby"):FireServer()
	end)
end

Panels.roles = Panels.playMode

------------------------------------------------------------------
-- ☰ Menú del lobby (todo en un solo lugar)
------------------------------------------------------------------

function Panels.menu()
	local data = Store.data or {}
	local _, content = open("menu", "☰ Menú", UDim2.fromScale(0.6, 0.8))
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
	UI.label("💰 " .. (data.coins or 0) .. "   🔑 " .. (data.goldKeys or 0) .. "   ·   " .. (data.rankName or "Aprendiz"), {
		LayoutOrder = 0,
		Font = Enum.Font.BuilderSansBold,
		Parent = content,
	})
	local items = {
		{ "🌙 Empezar turno / cambiar rol", Panels.playMode },
		{ "📁 Archivo de anomalías", Panels.archive },
		{ "🛒 Tienda", function()
			Panels.shop()
		end },
		{ "👔 Vestidor", Panels.wardrobe },
		{ "⚙️ Opciones", Panels.options },
		{ "🛗 Volver al lobby", function()
			Remotes.get("ReturnToLobby"):FireServer()
		end },
	}
	for i, item in items do
		UI.button(item[1], i == 1 and C.green or C.wine, { LayoutOrder = i, Size = UDim2.new(1, -20, 0, 58), TextSize = 20, Parent = content }).MouseButton1Click:Connect(item[2])
	end
end

------------------------------------------------------------------
-- 📁 Archivo de anomalías
------------------------------------------------------------------

local rarityById = {}
for _, r in Config.Rarities do
	rarityById[r.id] = r
end

function Panels.archive()
	local data = Store.data or { archive = {} }
	local found = 0
	for _ in data.archive do
		found += 1
	end
	local _, content = open("archive", "📁 Archivo de anomalías  (" .. found .. "/" .. #Catalog.list .. ")")
	UI.new("UIGridLayout", { CellSize = UDim2.fromOffset(190, 150), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
	for i, def in Catalog.list do
		local entry = data.archive[def.id]
		local rarity = rarityById[def.rarity] or Config.Rarities[1]
		local cat = Catalog.category(def.category)
		local card = UI.new("Frame", {
			LayoutOrder = i,
			BackgroundColor3 = entry and Color3.fromRGB(250, 244, 230) or Color3.fromRGB(70, 65, 60),
			Parent = content,
		}, { UI.corner(10), UI.stroke(entry and entry.golden and Color3.fromRGB(255, 215, 0) or rarity.color, entry and entry.golden and 4 or 2), UI.padding(8), UI.list(2) })
		if entry then
			UI.label(cat.icon .. " " .. def.name .. (entry.golden and " ✨" or ""), { Font = Enum.Font.BuilderSansBold, TextSize = 16, Size = UDim2.new(1, 0, 0, 40), Parent = card })
			UI.label(rarity.name .. " · visto " .. entry.count .. " vez/veces", { TextSize = 13, TextColor3 = rarity.color:Lerp(C.ink, 0.4), Parent = card })
			UI.label(def.text, { TextSize = 13, Size = UDim2.new(1, 0, 0, 60), Parent = card })
		else
			UI.label("?", { TextSize = 48, TextColor3 = C.cream, Size = UDim2.new(1, 0, 0, 70), Parent = card })
			UI.label(cat.icon .. " " .. cat.name .. " · " .. rarity.name, { TextSize = 14, TextColor3 = C.cream, Parent = card })
		end
	end
end

------------------------------------------------------------------
-- 🛒 Tienda (solo en el lobby)
------------------------------------------------------------------

local function shopRow(parent: Instance, title: string, desc: string, owned: boolean, buttons: { { text: string, color: Color3?, fn: () -> () } })
	local row = UI.new("Frame", { Size = UDim2.new(1, -10, 0, 86), BackgroundColor3 = Color3.fromRGB(250, 244, 230), Parent = parent }, { UI.corner(8), UI.stroke(C.brass, 1) })
	UI.label(title, { Position = UDim2.fromOffset(10, 4), Size = UDim2.new(0.6, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSansBold, TextColor3 = C.wine, Parent = row })
	UI.label(desc, { Position = UDim2.fromOffset(10, 32), Size = UDim2.new(0.6, 0, 0, 48), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Parent = row })
	local holder = UI.new("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.38, 0, 0, 60), BackgroundTransparency = 1, Parent = row }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 8) }),
	})
	if owned then
		UI.label("✔ Tuyo", { Size = UDim2.fromOffset(120, 60), Font = Enum.Font.BuilderSansBold, TextColor3 = C.green, Parent = holder })
		return
	end
	for _, b in buttons do
		UI.button(b.text, b.color or C.green, { Size = UDim2.fromOffset(120, 56), TextSize = 17, Parent = holder }).MouseButton1Click:Connect(b.fn)
	end
end

local lastShopTab = "pases"

function Panels.shop(tab: string?)
	tab = tab or "pases"
	lastShopTab = tab
	local data = Store.data or {}
	local panel, content = open("shop", "🛒 Tienda del hotel")
	local tabs = UI.new("Frame", { Position = UDim2.fromOffset(250, 8), Size = UDim2.new(1, -330, 0, 40), BackgroundTransparency = 1, Parent = panel }, {
		UI.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 6) }),
	})
	for _, t in { { "pases", "Pases" }, { "uniformes", "Uniformes" }, { "productos", "Productos" } } do
		UI.button(t[2], t[1] == tab and C.brass or C.wine, { Size = UDim2.fromOffset(110, 40), TextSize = 16, Parent = tabs }).MouseButton1Click:Connect(function()
			Panels.shop(t[1])
		end)
	end
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), Parent = content })
	UI.label("💰 Propinas: " .. (data.coins or 0) .. "    🔑 Llaves doradas: " .. (data.goldKeys or 0), { Font = Enum.Font.BuilderSansBold, Parent = content })

	if tab == "pases" then
		for key, pass in Config.GamePasses do
			shopRow(content, pass.name, pass.desc, Store.ownsPass(key), {
				{ text = "R$ " .. pass.robux, fn = function()
					Remotes.get("Buy"):FireServer("pass", key)
				end },
			})
		end
	elseif tab == "uniformes" then
		UI.label("Cada uniforme mejora UNA cosa. Ninguno encuentra anomalías por ti.", { TextSize = 15, Parent = content })
		for _, u in Uniforms.list do
			local owned = data.uniforms and data.uniforms[u.id] == true
			if u.source.kind == "shop" then
				shopRow(content, u.name, u.ability, owned, {
					{ text = "R$ " .. u.source.robux, fn = function()
						Remotes.get("Buy"):FireServer("uniform", u.id, "robux")
					end },
					{ text = "🔑 " .. u.source.goldKeys, color = C.brass, fn = function()
						Remotes.get("Buy"):FireServer("uniform", u.id, "keys")
					end },
				})
			elseif u.source.kind == "rank" then
				local _, rank = Ranks.byId(u.source.rank)
				shopRow(content, u.name, u.ability .. "  (gratis al llegar a " .. (rank and rank.name or u.source.rank) .. ")", owned, {})
			end
		end
	else
		for key, product in Config.Products do
			shopRow(content, product.name, product.desc, false, {
				{ text = "R$ " .. product.robux, fn = function()
					Remotes.get("Buy"):FireServer("product", key)
				end },
			})
		end
		UI.label("Segundas oportunidades guardadas: " .. (data.secondChances or 0), { TextSize = 15, Parent = content })
	end
end

------------------------------------------------------------------
-- 👔 Vestidor
------------------------------------------------------------------

function Panels.wardrobe()
	local data = Store.data or { uniforms = {}, equipped = "Hotel" }
	local _, content = open("wardrobe", "👔 Vestidor")
	UI.new("UIListLayout", { Padding = UDim.new(0, 6), Parent = content })
	for _, u in Uniforms.list do
		local owned = data.uniforms[u.id] == true
		local row = UI.new("Frame", { Size = UDim2.new(1, -10, 0, 70), BackgroundColor3 = Color3.fromRGB(250, 244, 230), Parent = content }, { UI.corner(8) })
		UI.new("Frame", { Position = UDim2.fromOffset(8, 10), Size = UDim2.fromOffset(50, 50), BackgroundColor3 = u.color, Parent = row }, { UI.corner(8), UI.stroke(C.brass, 2) })
		UI.label(u.name, { Position = UDim2.fromOffset(70, 4), Size = UDim2.new(0.6, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.BuilderSansBold, Parent = row })
		UI.label(u.ability, { Position = UDim2.fromOffset(70, 32), Size = UDim2.new(0.6, 0, 0, 30), TextXAlignment = Enum.TextXAlignment.Left, TextSize = 15, Parent = row })
		if data.equipped == u.id then
			UI.label("✔ Puesto", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(120, 40), TextColor3 = C.green, Font = Enum.Font.BuilderSansBold, Parent = row })
		elseif owned then
			UI.button("Ponérmelo", C.green, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(130, 50), TextSize = 17, Parent = row }).MouseButton1Click:Connect(function()
				Remotes.get("EquipUniform"):FireServer(u.id)
				task.delay(0.4, Panels.wardrobe)
			end)
		else
			UI.label("🔒 En la tienda / por cargo", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(200, 40), TextSize = 14, Parent = row })
		end
	end
end

------------------------------------------------------------------
-- ⚙️ Opciones
------------------------------------------------------------------

function Panels.options()
	local data = Store.data or {}
	local _, content = open("options", "⚙️ Opciones", UDim2.fromScale(0.6, 0.75))
	UI.new("UIListLayout", { Padding = UDim.new(0, 10), Parent = content })
	UI.label("Cargo: " .. (data.rankName or "Aprendiz") .. "   ·   XP: " .. (data.xp or 0) .. (data.nextRankXp and (" / " .. data.nextRankXp .. " para " .. data.nextRankName) or ""), { Font = Enum.Font.BuilderSansBold, Parent = content })
	local quiet = workspace:GetAttribute("QuietMode") == true
	UI.button(quiet and "🌙 Modo tranquilo: SÍ" or "🌙 Modo tranquilo: NO", quiet and C.green or C.wine, { Size = UDim2.fromOffset(300, 56), Parent = content }).MouseButton1Click:Connect(function()
		Remotes.get("SetQuietMode"):FireServer(not quiet)
		task.delay(0.3, Panels.options)
	end)
	UI.label("Modo tranquilo quita los monstruos que persiguen (para jugadores más chicos).", { TextSize = 15, Size = UDim2.new(1, 0, 0, 40), Parent = content })
	UI.button(Guide.enabled and "🎯 Guía de objetivos: SÍ" or "🎯 Guía de objetivos: NO", Guide.enabled and C.green or C.wine, { Size = UDim2.fromOffset(300, 56), Parent = content }).MouseButton1Click:Connect(function()
		Guide.enabled = not Guide.enabled
		task.delay(0.1, Panels.options)
	end)
	UI.button("🎬 Ver la intro otra vez", C.wine, { Size = UDim2.fromOffset(300, 56), Parent = content }).MouseButton1Click:Connect(function()
		closeCurrent()
		Panels.onPlayIntro()
	end)
	UI.label("Controles en PC:  Q reportar · E usar/arreglar · F linterna · V radio · Tab libro · C termo", { TextSize = 15, Size = UDim2.new(1, 0, 0, 40), Parent = content })
end

------------------------------------------------------------------
-- 📻 Radio
------------------------------------------------------------------

function Panels.radio()
	local _, content = open("radio", "📻 Radio", UDim2.fromScale(0.5, 0.7))
	UI.new("UIListLayout", { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = content })
	for i, text in { "🔍 Anomalía en mi piso", "🆘 Necesito ayuda", "✅ Todo limpio aquí", "🛎️ Voy al mostrador", "☕ Necesito café" } do
		UI.button(text, C.midnight, { Size = UDim2.new(1, -20, 0, 56), Parent = content }).MouseButton1Click:Connect(function()
			Remotes.get("SendRadio"):FireServer(i)
			closeCurrent()
		end)
	end
end

function Panels.start()
	screen = UI.new("ScreenGui", { Name = "HotelPanels", ResetOnSpawn = false, DisplayOrder = 8, Parent = player:WaitForChild("PlayerGui") }) :: ScreenGui
	Remotes.get("GuestCard").OnClientEvent:Connect(Panels.guest)
	Remotes.get("OpenRoleSelect").OnClientEvent:Connect(function()
		Panels.roles()
	end)
	-- refrescar la tienda/vestidor si cambian los datos mientras están abiertos
	Store.DataChanged:Connect(function()
		if currentName == "shop" then
			Panels.shop(lastShopTab)
		elseif currentName == "wardrobe" then
			Panels.wardrobe()
		end
	end)
	-- cerrar la tienda si empieza el turno
	workspace:GetAttributeChangedSignal("Phase"):Connect(function()
		if workspace:GetAttribute("Phase") == "Shift" and (currentName == "shop" or currentName == "wardrobe" or currentName == "options") then
			closeCurrent()
		end
	end)
end

return Panels
