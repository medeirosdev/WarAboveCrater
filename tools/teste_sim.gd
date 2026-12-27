extends SceneTree
## Teste de determinismo e benchmark da simulação (sem gráficos).
## godot --headless --path . --script tools/teste_sim.gd -- --unidades=400

func _init() -> void:
	var n := 300
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--unidades="):
			n = arg.get_slice("=", 1).to_int()
	var exercito := _exercito(n, 1234)
	var r1 := _rodar(exercito, 99, true)
	var r2 := _rodar(exercito, 99, false)
	print("hash 1 = %d  hash 2 = %d  -> %s" % [r1[0], r2[0], "OK (determinístico)" if r1[0] == r2[0] else "FALHOU"])
	print("vencedor=%d ticks=%d tempo médio por tick=%.2f ms (pior %.2f ms) com %d unidades" % [r1[1], r1[2], r1[3], r1[4], n])
	quit(0 if r1[0] == r2[0] else 1)


func _exercito(n: int, semente: int) -> Array:
	var rng := Prng.new(semente)
	var lista: Array = []
	for i in n:
		var time := i % 2
		var tipo: String = TiposUnidade.ORDEM[rng.ate(TiposUnidade.ORDEM.size())]
		var x := rng.entre(-30000, 30000)
		var z := rng.entre(5000, 25000) * (-1 if time == 0 else 1)
		lista.append([time, tipo, x, z, 1 + time])
	return lista


func _rodar(exercito: Array, semente: int, medir: bool) -> Array:
	var sim := BatalhaSim.new()
	sim.iniciar(semente, exercito, {1: 0, 2: 1})
	var total := 0.0
	var pior := 0.0
	# um "jogador" controla uma unidade e ataca de vez em quando (testa a 1ª pessoa)
	while sim.vencedor == -1 and sim.tick < BatalhaSim.TEMPO_MAX:
		var cmd1: Array = BatalhaSim.CMD_VAZIO.duplicate()
		if sim.tick == 5:
			cmd1[4] = 1
		elif sim.tick > 5:
			cmd1 = [300, 1000, (sim.tick * 7) % 4096, 1 if sim.tick % 10 == 0 else 0, 0]
		var t0 := Time.get_ticks_usec()
		sim.passo({1: cmd1, 2: BatalhaSim.CMD_VAZIO})
		var dt := (Time.get_ticks_usec() - t0) / 1000.0
		total += dt
		pior = maxf(pior, dt)
	return [sim.hash_estado(), sim.vencedor, sim.tick, total / maxi(1, sim.tick), pior]
