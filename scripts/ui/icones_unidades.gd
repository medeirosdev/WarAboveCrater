class_name IconesUnidades
extends Node
## Retratos das unidades (para as cartas da preparação): renderiza cada
## modelo uma vez num SubViewport transparente e guarda a textura.

signal pronto(tipo: String, textura: Texture2D)

static var cache: Dictionary = {}


func gerar(tipos: Array) -> void:
	var falta: Array = []
	for t in tipos:
		if cache.has(t):
			pronto.emit(t, cache[t])
		else:
			falta.append(t)
	if falta.is_empty():
		return
	var vp := SubViewport.new()
	vp.size = Vector2i(220, 220)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb0c8")
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var luz := DirectionalLight3D.new()
	luz.rotation_degrees = Vector3(-35, 30, 0)
	luz.light_energy = 1.4
	vp.add_child(luz)
	var contra := DirectionalLight3D.new()
	contra.rotation_degrees = Vector3(-20, 200, 0)
	contra.light_color = Color("#ffc68a")
	contra.light_energy = 0.8
	vp.add_child(contra)
	var cam := Camera3D.new()
	cam.fov = 30.0
	vp.add_child(cam)
	for tipo: String in falta:
		var r := Modelos.rig(tipo)
		vp.add_child(r)
		r.rotation.y = 0.55
		await get_tree().process_frame
		var caixa := AABB()
		var primeiro := true
		for m in r.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			caixa = a if primeiro else caixa.merge(a)
			primeiro = false
		var centro := caixa.get_center()
		var raio := caixa.size.length() * 0.5
		cam.global_position = centro + Vector3(0, raio * 0.25, raio / tan(deg_to_rad(cam.fov * 0.5)) * 1.02)
		cam.look_at(centro, Vector3.UP)
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var tex := ImageTexture.create_from_image(img)
		cache[tipo] = tex
		pronto.emit(tipo, tex)
		r.queue_free()
	vp.queue_free()
