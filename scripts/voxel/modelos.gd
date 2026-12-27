class_name Modelos
extends RefCounted
## Cache das criaturas voxel: monta cada modelo uma vez (VoxelBuilder) e
## devolve cópias prontas para animar (RigVoxel).

static var _cenas: Dictionary = {}


static func rig(tipo: String) -> RigVoxel:
	return cena(tipo).instantiate() as RigVoxel


static func cena(tipo: String) -> PackedScene:
	if _cenas.has(tipo):
		return _cenas[tipo]
	var novo := CriaturasVoxel.builder(tipo).construir_rig()
	CriaturasVoxel.configurar(novo, tipo)
	for filho in novo.find_children("*", "", true, false):
		filho.owner = novo
	var c := PackedScene.new()
	c.pack(novo)
	novo.free()
	_cenas[tipo] = c
	return c


## Rig já com a cor do time e a escala da ficha.
static func soldado(tipo: String, time: int) -> RigVoxel:
	var r := rig(tipo)
	var f := TiposUnidade.ficha(tipo)
	r.scale = Vector3.ONE * float(f["escala"])
	r.ready.connect(func() -> void:
		var cor := Times.cor(time)
		r.definir_tinta(Color(cor.r, cor.g, cor.b, 0.42), ["tronco", "corpo", "braco_e", "braco_d", "cauda"])
	, CONNECT_ONE_SHOT)
	return r
