-- Results: la pantalla al final del turno (sello, estrellas, reseñas, sueldo y fichas nuevas).

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local UI = require(script.Parent.UI)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Catalog = require(Shared.AnomalyCatalog)
local Remotes = require(Shared.Remotes)

local player = Players.LocalPlayer
local C = UI.C

local Results = {}

local function stars(n: number): string
	return string.rep("★", n) .. string.rep("☆", 5 - n)
end

Results.onClosed = nil :: (() -> ())?

function Results.show(r)
	local screen = UI.new("ScreenGui", { Name = "Results", ResetOnSpawn = false, DisplayOrder = 20, Parent = player:WaitForChild("PlayerGui") })
	local panel, content, close = UI.panel(screen, r.success and "Resultados del turno" or "El hotel despertó...", UDim2.fromScale(0.75, 0.85))
	screen.Destroying:Connect(function()
		if Results.onClosed then
			task.defer(Results.onClosed)
		end
	end)
	close.MouseButton1Click:Connect(function()
		screen:Destroy()
	end)

	-- Sello
	local stamp = UI.label(r.success and "TURNO COMPLETO" or "TURNO PERDIDO", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -90, 0, 60),
		Size = UDim2.fromOffset(260, 60),
		Rotation = -12,
		Font = Enum.Font.Merriweather,
		TextSize = 30,
		TextColor3 = r.success and C.green or C.red,
		Parent = panel,
	})
	UI.stroke(r.success and C.green or C.red, 3).Parent = stamp
	stamp.Size = UDim2.fromOffset(500, 120)
	TweenService:Create(stamp, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Size = UDim2.fromOffset(260, 60) }):Play()

	UI.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = content })
	local order = 0
	local function line(text, props)
		order += 1
		local l = UI.label(text, props)
		l.LayoutOrder = order
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.AutomaticSize = Enum.AutomaticSize.Y
		l.Parent = content
		return l
	end

	line("Reseñas del hotel:  " .. stars(r.stars), { Font = Enum.Font.Merriweather, TextSize = 28, TextColor3 = C.brass })
	for _, review in r.reviews do
		line(stars(review.stars) .. "  \"" .. review.text .. "\"", { TextSize = 17 })
	end
	line(" ", { TextSize = 6 })
	line("💰 Sueldo: +" .. r.pay .. " propinas" .. (r.multipliers.doublePay and "  (x2 con tu pase)" or "") .. "   ·   ⭐ x" .. string.format("%.2f", r.multipliers.stars) .. (r.multipliers.coop > 0 and ("   ·   👥 +" .. math.floor(r.multipliers.coop * 100) .. "%") or ""), { Font = Enum.Font.BuilderSansBold, TextSize = 20 })
	line("📈 Experiencia: +" .. r.xp .. " XP", { Font = Enum.Font.BuilderSansBold, TextSize = 20 })
	if r.streak and r.streak > 0 then
		line("🔥 Racha: " .. r.streak .. " turnos seguidos" .. ((r.bestStreak or 0) > r.streak and ("  (récord: " .. r.bestStreak .. ")") or "  ¡Tu récord!"), { Font = Enum.Font.BuilderSansBold, TextSize = 20, TextColor3 = Color3.fromRGB(220, 110, 20) })
	elseif r.streak == 0 then
		line("💔 Perdiste la racha. Vuelves a 0. ¡La próxima noche la recuperas!", { Font = Enum.Font.BuilderSansBold, TextSize = 18, TextColor3 = C.wine })
	end
	if r.rankUp then
		line("🎉 ¡Subiste de cargo! Ahora eres " .. r.rankUp, { Font = Enum.Font.Merriweather, TextSize = 24, TextColor3 = C.wine })
	end
	line("🔍 Tus reportes: " .. r.correct .. " correctos, " .. r.wrong .. " errores (precisión " .. r.accuracy .. "%)   ·   🔧 Arreglos: " .. r.fixes, { TextSize = 17 })
	line("🏨 Equipo: " .. r.team.fixed .. "/" .. r.team.spawned .. " anomalías resueltas   ·   🛎️ Huéspedes: " .. r.team.guestsGood .. " bien, " .. r.team.guestsBad .. " mal", { TextSize = 17 })

	if #r.newCards > 0 or #r.golden > 0 then
		line("📁 Fichas nuevas en el Archivo:", { Font = Enum.Font.BuilderSansBold, TextSize = 19 })
		for _, id in r.newCards do
			local def = Catalog.get(id)
			if def then
				line("   • " .. def.name, { TextSize = 17 })
			end
		end
		for _, id in r.golden do
			local def = Catalog.get(id)
			if def then
				line("   ✨ Variante dorada: " .. def.name, { TextSize = 17, TextColor3 = Color3.fromRGB(170, 130, 0) })
			end
		end
	end
	task.delay(25, function()
		if screen.Parent then
			screen:Destroy()
		end
	end)
end

function Results.start()
	Remotes.get("Results").OnClientEvent:Connect(Results.show)
end

return Results
