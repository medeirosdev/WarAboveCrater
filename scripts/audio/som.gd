extends Node
## Autoload "Som": toca efeitos (com variação e posição), ambiente e música.
##
## Os arquivos ficam em res://assets/audio/ e são gerados por
## tools/gerar_sons.py. Variações: "impacto_1", "impacto_2"... são sorteadas
## quando se pede "impacto".
##   Som.tocar("aparar", posicao)      # posição 3D (ou omita para 2D)
##   Som.combate(1.0)                  # mistura a música de combate
##   Som.musica(true)                  # liga a música/ambiente

const PASTA := "res://assets/audio"
const CONFIG := "user://config.cfg"
const BUSES := ["Musica", "Efeitos", "Ambiente"]
const LACOS := ["musica_exploracao", "musica_combate", "amb_vento"]

var volumes := {"Musica": 0.7, "Efeitos": 0.9, "Ambiente": 0.8}

var _sons: Dictionary = {}          # nome -> AudioStream
var _grupos: Dictionary = {}        # nome base -> [nomes]
var _ultimo: Dictionary = {}        # nome base -> último índice (evita repetir)
var _pool3d: Array[AudioStreamPlayer3D] = []
var _pool2d: Array[AudioStreamPlayer] = []
var _i3d := 0
var _i2d := 0
var _mus_exp: AudioStreamPlayer
var _mus_cmb: AudioStreamPlayer
var _vento: AudioStreamPlayer
var _alvo_combate := 0.0
var _combate := 0.0
var _musica_ligada := false
var _cooldown: Dictionary = {}      # nome -> tempo restante (evita empilhar)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_criar_buses()
	_carregar()
	for i in 32:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Efeitos"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		p.panning_strength = 0.7
		p.max_polyphony = 1
		add_child(p)
		_pool3d.append(p)
	for i in 16:
		var p := AudioStreamPlayer.new()
		p.bus = "Efeitos"
		add_child(p)
		_pool2d.append(p)
	_mus_exp = _laco("musica_exploracao", "Musica")
	_mus_cmb = _laco("musica_combate", "Musica")
	_vento = _laco("amb_vento", "Ambiente")
	_ler_config()


func _criar_buses() -> void:
	for nome: String in BUSES:
		if AudioServer.get_bus_index(nome) == -1:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, nome)
			AudioServer.set_bus_send(i, "Master")
	# limitador no master para os picos de várias explosões juntas
	var master := AudioServer.get_bus_index("Master")
	if AudioServer.get_bus_effect_count(master) == 0:
		var lim := AudioEffectHardLimiter.new()
		lim.ceiling_db = -0.8
		AudioServer.add_bus_effect(master, lim)


func _carregar() -> void:
	var arquivos := ResourceLoader.list_directory(PASTA)
	for arq: String in arquivos:
		if not arq.ends_with(".wav"):
			continue
		var nome := arq.get_basename()
		var s := load(PASTA + "/" + arq) as AudioStream
		if s == null:
			continue
		if nome in LACOS and s is AudioStreamWAV:
			var w := s as AudioStreamWAV
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_begin = 0
			w.loop_end = int(w.get_length() * w.mix_rate)
		_sons[nome] = s
		var partes := nome.rsplit("_", true, 1)
		var base := nome
		if partes.size() == 2 and partes[1].is_valid_int():
			base = partes[0]
		if not _grupos.has(base):
			_grupos[base] = []
		_grupos[base].append(nome)


func _laco(nome: String, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.stream = _sons.get(nome)
	p.volume_db = -80.0
	add_child(p)
	return p


func existe(nome: String) -> bool:
	return _grupos.has(nome)


## Toca um som. `pos` = posição no mundo (Vector3) ou null para 2D.
## `var_tom` = variação aleatória do tom (0.06 = ±6%).
func tocar(nome: String, pos: Variant = null, volume_db := 0.0, tom := 1.0, var_tom := 0.06) -> void:
	if not _grupos.has(nome):
		return
	if _cooldown.get(nome, 0.0) > 0.0:
		return
	_cooldown[nome] = 0.03
	var lista: Array = _grupos[nome]
	var idx := randi() % lista.size()
	if lista.size() > 1 and idx == _ultimo.get(nome, -1):
		idx = (idx + 1) % lista.size()
	_ultimo[nome] = idx
	var stream: AudioStream = _sons[lista[idx]]
	var pitch := tom * (1.0 + randf_range(-var_tom, var_tom))
	if pos is Vector3:
		var p := _pool3d[_i3d]
		_i3d = (_i3d + 1) % _pool3d.size()
		p.stream = stream
		p.global_position = pos
		p.volume_db = volume_db
		p.pitch_scale = pitch
		p.play()
	else:
		var p := _pool2d[_i2d]
		_i2d = (_i2d + 1) % _pool2d.size()
		p.stream = stream
		p.volume_db = volume_db
		p.pitch_scale = pitch
		p.play()


func ui(nome: String) -> void:
	tocar("ui_" + nome, null, -4.0, 1.0, 0.02)


## Liga/desliga a música e o vento (exploração). Fora disso, só efeitos.
func musica(ligada: bool) -> void:
	_musica_ligada = ligada
	if ligada:
		for p in [_mus_exp, _mus_cmb, _vento]:
			if not p.playing:
				p.play()
	_alvo_combate = 0.0


## Intensidade do combate (0 = calmo, 1 = luta). A música troca suavemente.
## Vento extra (nevasca): 0 = normal, 1 = tempestade.
var vento_extra := 0.0


func combate(intensidade: float) -> void:
	_alvo_combate = clampf(intensidade, 0.0, 1.0)


func _process(delta: float) -> void:
	for k in _cooldown.keys():
		_cooldown[k] -= delta
	var sobe := 1.2 if _alvo_combate > _combate else 0.25
	_combate = move_toward(_combate, _alvo_combate, delta * sobe)
	var alvo_exp := -80.0
	var alvo_cmb := -80.0
	var alvo_vento := -80.0
	if _musica_ligada:
		alvo_exp = linear_to_db(maxf(0.0001, 0.85 * (1.0 - 0.75 * _combate)))
		alvo_cmb = linear_to_db(maxf(0.0001, _combate * 0.9))
		alvo_vento = linear_to_db(0.7 + 1.1 * vento_extra)
	_mus_exp.volume_db = move_toward(_mus_exp.volume_db, alvo_exp, delta * 30.0)
	_mus_cmb.volume_db = move_toward(_mus_cmb.volume_db, alvo_cmb, delta * 30.0)
	_vento.volume_db = move_toward(_vento.volume_db, alvo_vento, delta * 20.0)


# --- Volumes -----------------------------------------------------------------------

func definir_volume(bus: String, linear: float) -> void:
	volumes[bus] = clampf(linear, 0.0, 1.0)
	var i := AudioServer.get_bus_index(bus)
	if i >= 0:
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, volumes[bus])))
		AudioServer.set_bus_mute(i, volumes[bus] <= 0.001)
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	cfg.set_value("audio", bus, volumes[bus])
	cfg.save(CONFIG)


func _ler_config() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG)
	for bus: String in BUSES:
		volumes[bus] = cfg.get_value("audio", bus, volumes[bus])
		var i := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, volumes[bus])))
		AudioServer.set_bus_mute(i, volumes[bus] <= 0.001)
