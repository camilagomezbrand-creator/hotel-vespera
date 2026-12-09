-- Nombres para huéspedes (se mezclan nombre + apellido)

local Names = {}

Names.first = {
	"Lucía", "Mateo", "Valentina", "Diego", "Sofía", "Tomás", "Camila", "Joaquín", "Renata", "Bruno",
	"Isabela", "Gael", "Martina", "Emilio", "Paula", "Iker", "Julieta", "Andrés", "Olivia", "Hugo",
	"Ana", "Pedro", "Grace", "Oliver", "Yuki", "Marco", "Amara", "Felix", "Nina", "León",
}

Names.last = {
	"Robles", "Fuentes", "Montero", "Salinas", "Ibarra", "Del Valle", "Quintero", "Varela", "Ochoa", "Benítez",
	"Castillo", "Navarro", "Ferreira", "Moreau", "Tanaka", "Rossi", "Okafor", "Blackwood", "Vidal", "Serrano",
}

-- Nombres "raros" para huéspedes anómalos
Names.weird = {
	"Sr. Nadie", "La Señora de la 113", "Huésped Sin Reserva", "Sr. Véspera", "Niño del Pasillo",
	"Dama Gris", "Sr. Ayer", "Huésped 000",
}

Names.vipTitles = { "Cantante famosa", "Millonario", "Crítica de hoteles", "Estrella de cine" }

function Names.random(rng: Random?): string
	local r = rng or Random.new()
	return Names.first[r:NextInteger(1, #Names.first)] .. " " .. Names.last[r:NextInteger(1, #Names.last)]
end

return Names
