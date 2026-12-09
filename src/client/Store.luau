-- Store: lo que el jugador sabe del juego (sus datos y el estado del turno).

local Store = {}

Store.data = nil -- monedas, XP, Archivo, uniformes, pases...
Store.snap = nil -- libro de huéspedes, tareas, roles

local dataChanged = Instance.new("BindableEvent")
local snapChanged = Instance.new("BindableEvent")
Store.DataChanged = dataChanged.Event
Store.SnapChanged = snapChanged.Event

function Store.setData(d)
	Store.data = d
	dataChanged:Fire(d)
end

function Store.setSnap(s)
	Store.snap = s
	snapChanged:Fire(s)
end

function Store.phase(): string
	return workspace:GetAttribute("Phase") or "Lobby"
end

function Store.inShift(): boolean
	return Store.phase() == "Shift" and Store.snap ~= nil and Store.snap.inShift == true
end

function Store.ownsPass(key: string): boolean
	return Store.data ~= nil and Store.data.passes ~= nil and Store.data.passes[key] == true
end

function Store.myRole(): string
	return Store.snap and Store.snap.myRole or "Todos"
end

return Store
