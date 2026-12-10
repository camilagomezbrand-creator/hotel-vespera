-- Places: encuentra el id del lugar "Hotel" y del "Lobby" dentro de la experiencia.
-- Solo funciona en el servidor y con el juego publicado.

local AssetService = game:GetService("AssetService")
local Config = require(script.Parent.Config)

local Places = {}
local cache: { [string]: number } = {}

function Places.find(name: string): number?
	local fromConfig = name == "Hotel" and Config.Places.HotelPlaceId or Config.Places.LobbyPlaceId
	if fromConfig and fromConfig ~= 0 then
		return fromConfig
	end
	if cache[name] then
		return cache[name]
	end
	local ok, pages = pcall(function()
		return AssetService:GetGamePlacesAsync()
	end)
	if not ok then
		return nil
	end
	while true do
		for _, place in pages:GetCurrentPage() do
			if string.find(string.lower(place.Name), string.lower(name), 1, true) and place.PlaceId ~= game.PlaceId then
				cache[name] = place.PlaceId
				return place.PlaceId
			end
		end
		if pages.IsFinished then
			break
		end
		local more = pcall(function()
			pages:AdvanceToNextPageAsync()
		end)
		if not more then
			break
		end
	end
	return nil
end

return Places
