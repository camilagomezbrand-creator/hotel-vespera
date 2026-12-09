-- Characters: usa los personajes 3D importados si existen.
-- Pon los modelos importados (con su nombre original, ej. "U01_Botones", "N03_Turista")
-- dentro de una carpeta ServerStorage > Personajes. Si un modelo no está, el juego usa los bloques de siempre.

local ServerStorage = game:GetService("ServerStorage")

local Characters = {}

-- Uniforme del juego -> modelo 3D
Characters.uniformModels = {
	Hotel = "U00_Hotel",
	Botones = "U01_Botones",
	Recepcionista = "U02_Recepcionista",
	Conserje = "U03_Conserje",
	Seguridad = "U04_Seguridad",
	Spa = "U05_Spa",
	Chef = "U06_Chef",
	Gala = "U07_Gala",
	Disenador = "U10_Disenador",
}

Characters.guests = { "N02_Senora", "N03_Turista", "N04_Nino", "N05_Cantante" }
Characters.vips = { "N06_Millonario", "N07_Critica", "N05_Cantante" }

-- Si al importar los personajes salen mirando hacia atrás, cambia esto a 180
Characters.yawOffset = 0
-- Si salen grises: sube Paleta_Vespera.png a Roblox y pega aquí su id (ej. "rbxassetid://123456")
Characters.paletteTextureId = ""

local function folder(): Instance?
	return ServerStorage:FindFirstChild("Personajes")
end

function Characters.has(name: string?): boolean
	local f = folder()
	return name ~= nil and f ~= nil and f:FindFirstChild(name, true) ~= nil
end

function Characters.pick(list: { string }, rng: Random?): string?
	local available = {}
	for _, n in list do
		if Characters.has(n) then
			table.insert(available, n)
		end
	end
	if #available == 0 then
		return nil
	end
	return available[(rng or Random.new()):NextInteger(1, #available)]
end

local function paint(m: Instance)
	if Characters.paletteTextureId == "" then
		return
	end
	for _, d in m:GetDescendants() do
		if d:IsA("MeshPart") and d.TextureID == "" then
			d.TextureID = Characters.paletteTextureId
		end
	end
end

-- Copia del modelo, limpia (sin Humanoid ni scripts propios), lista para pegar a un NPC
function Characters.visual(name: string?): Model?
	local f = folder()
	local src = name and f and f:FindFirstChild(name, true)
	if not src or not src:IsA("Model") then
		return nil
	end
	local m = src:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("Humanoid") or d:IsA("AnimationController") or d:IsA("Script") or d:IsA("LocalScript") then
			d:Destroy()
		end
	end
	local hrp = m:FindFirstChild("HumanoidRootPart")
	if hrp then
		hrp:Destroy()
	end
	paint(m)
	return m
end

-- Copia completa para usar como personaje del jugador (necesita Humanoid y HumanoidRootPart)
function Characters.playerModel(name: string?): Model?
	local f = folder()
	local src = name and f and f:FindFirstChild(name, true)
	if not src or not src:IsA("Model") then
		return nil
	end
	if not src:FindFirstChildOfClass("Humanoid") or not src:FindFirstChild("HumanoidRootPart") then
		warn("[Personajes] " .. src.Name .. " no tiene Humanoid o HumanoidRootPart; impórtalo con rig R15.")
		return nil
	end
	local m = src:Clone()
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = false
		end
	end
	paint(m)
	return m
end

-- Coloca un modelo para que sus pies toquen groundY, centrado en cf
function Characters.place(m: Model, cf: CFrame, groundY: number)
	local rot = cf.Rotation * CFrame.Angles(0, math.rad(Characters.yawOffset), 0)
	m:PivotTo(CFrame.new(cf.Position) * rot)
	local box, size = m:GetBoundingBox()
	local delta = Vector3.new(cf.Position.X - box.Position.X, groundY - (box.Position.Y - size.Y / 2), cf.Position.Z - box.Position.Z)
	m:PivotTo(m:GetPivot() + delta)
end

return Characters
