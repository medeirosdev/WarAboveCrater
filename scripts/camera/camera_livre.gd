class_name CameraLivre
extends Camera3D
## Câmera de comandante: gira em volta de um foco no chão.
## WASD move, Q/E gira, roda do mouse aproxima, botão do meio (ou direito,
## se permitido) arrastado gira e inclina. Shift acelera.

var foco := Vector3.ZERO
var yaw := PI
var inclinacao := 0.85
var distancia := 40.0
var ativa := true
## Botão direito também gira (na preparação ele apaga tropas).
var girar_com_direito := true
## Nó seguido (opcional): o foco acompanha.
var seguir: Node3D
var limite := Vector2(60, 50)

var _alvo_foco := Vector3.ZERO
var _alvo_yaw := PI
var _alvo_incl := 0.85
var _alvo_dist := 40.0
var _girando := false
var _tremor := 0.0


func posicionar(f: Vector3, y: float, incl: float, dist: float, instantaneo := true) -> void:
	_alvo_foco = f
	_alvo_yaw = y
	_alvo_incl = incl
	_alvo_dist = dist
	if instantaneo:
		foco = f
		yaw = y
		inclinacao = incl
		distancia = dist
		_aplicar()


func tremer(forca: float) -> void:
	_tremor = maxf(_tremor, forca)


func _unhandled_input(e: InputEvent) -> void:
	if not ativa:
		return
	if e is InputEventMouseButton:
		var mb := e as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_alvo_dist = maxf(6.0, _alvo_dist * 0.88)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_alvo_dist = minf(110.0, _alvo_dist * 1.13)
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_RIGHT and girar_com_direito):
			_girando = mb.pressed
	elif e is InputEventMouseMotion and _girando:
		var mm := e as InputEventMouseMotion
		_alvo_yaw -= mm.relative.x * 0.005
		_alvo_incl = clampf(_alvo_incl + mm.relative.y * 0.004, 0.12, 1.45)


func _process(delta: float) -> void:
	if not ativa:
		return
	var vel := _alvo_dist * (1.6 if Input.is_key_pressed(KEY_SHIFT) else 0.8)
	var frente := Vector3(-sin(_alvo_yaw), 0, -cos(_alvo_yaw))
	var direita := frente.cross(Vector3.UP)
	var mov := Vector3.ZERO
	if not Input.is_key_pressed(KEY_CTRL):
		if Input.is_key_pressed(KEY_W): mov += frente
		if Input.is_key_pressed(KEY_S): mov -= frente
		if Input.is_key_pressed(KEY_D): mov += direita
		if Input.is_key_pressed(KEY_A): mov -= direita
	if Input.is_key_pressed(KEY_Q): _alvo_yaw += delta * 1.6
	if Input.is_key_pressed(KEY_E): _alvo_yaw -= delta * 1.6
	if mov != Vector3.ZERO:
		seguir = null
		_alvo_foco += mov.normalized() * vel * delta
	if is_instance_valid(seguir):
		_alvo_foco = seguir.global_position
	_alvo_foco.x = clampf(_alvo_foco.x, -limite.x, limite.x)
	_alvo_foco.z = clampf(_alvo_foco.z, -limite.y, limite.y)
	var k := minf(1.0, delta * 8.0)
	foco = foco.lerp(_alvo_foco, k)
	yaw = lerp_angle(yaw, _alvo_yaw, k)
	inclinacao = lerpf(inclinacao, _alvo_incl, k)
	distancia = lerpf(distancia, _alvo_dist, k)
	_tremor = move_toward(_tremor, 0.0, delta * 2.0)
	_aplicar()


func _aplicar() -> void:
	var off := Vector3(sin(yaw) * cos(inclinacao), sin(inclinacao), cos(yaw) * cos(inclinacao)) * distancia
	global_position = foco + off
	look_at(foco + Vector3(0, 0.8, 0), Vector3.UP)
	if _tremor > 0.0:
		global_position += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * _tremor * 0.25


## Ponto do chão (y = 0) sob a posição de tela.
func ponto_no_chao(tela: Vector2) -> Variant:
	var o := project_ray_origin(tela)
	var d := project_ray_normal(tela)
	if absf(d.y) < 0.0001:
		return null
	var t := -o.y / d.y
	if t < 0.0:
		return null
	return o + d * t
