class_name Times
extends RefCounted
## Cores e nomes dos dois times.

const CORES := [Color("#3d8bff"), Color("#ff4a3d")]
const CORES_CLARAS := [Color("#9cc6ff"), Color("#ffab9f")]
const NOMES := ["Azul", "Vermelho"]
const NOMES_EXERCITO := ["Exército Azul", "Exército Vermelho"]


static func cor(time: int) -> Color:
	return CORES[clampi(time, 0, 1)]


static func clara(time: int) -> Color:
	return CORES_CLARAS[clampi(time, 0, 1)]


static func nome(time: int) -> String:
	return NOMES[clampi(time, 0, 1)]
