extends GutTest
## Bug do usuário (2026-11-16): jogando, a pista tremia nas curvas; nos vídeos (60 quadros
## exatos), não. O simulador anda em passos fixos de 1/60 s e a tela desenha no ritmo do
## monitor: sem interpolar, uns quadros não têm passo e outros têm dois, e a câmera anda aos
## solavancos (na curva a pista desliza de lado). Agora a cena desenha entre o passo anterior e
## o atual (CarState.z_at/x_at com RaceSimulator.render_alpha), como manda o "fixed timestep".

const TUNING_PATH := "res://resources/tuning_padrao.tres"

var tuning: TuningData


func before_each() -> void:
	tuning = load(TUNING_PATH)


func _run(frame_s: float, seconds: float, curve: float) -> PackedFloat32Array:
	var b := TrackBuilder.new().add_curve(10, 200, 10, curve)
	var sim := RaceSimulator.new(tuning, 0, b.build())
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	car.speed_kmh = 180.0
	var input := CarInput.new()
	input.accelerate = true
	var out := PackedFloat32Array()
	var t := 0.0
	while t < seconds:
		sim.step(frame_s, input)
		out.append(car.z_at(sim.render_alpha()))
		t += frame_s
	return out


func _steps(zs: PackedFloat32Array) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	for k in range(1, zs.size()):
		d.append(zs[k] - zs[k - 1])
	return d


func test_alfa_entre_os_passos() -> void:
	var sim := RaceSimulator.new(tuning, 0, TrackBuilder.new().add_straight(50).build())
	sim.step(1.5 / tuning.tick_rate_hz, CarInput.new())
	assert_almost_eq(sim.render_alpha(), 0.5, 0.01, "meio passo sobrando")
	sim.step(0.5 / tuning.tick_rate_hz, CarInput.new())
	assert_almost_eq(sim.render_alpha(), 0.0, 0.01)


func test_posicao_desenhada_fica_entre_o_passo_anterior_e_o_atual() -> void:
	var car := CarState.new()
	car.prev_track_z_m = 10.0
	car.track_z_m = 12.0
	car.prev_x = -0.5
	car.x = 0.5
	assert_almost_eq(car.z_at(0.25), 10.5, 1e-6)
	assert_almost_eq(car.x_at(0.5), 0.0, 1e-6)


## Monitor de 144 Hz: a câmera anda sempre um pouco a cada quadro, sem parar e sem pular.
func test_a_144_hz_a_camera_anda_lisa() -> void:
	# a partir do 4º quadro (antes do primeiro passo de 1/60 s o carro ainda não andou)
	var d := _steps(_run(1.0 / 144.0, 1.5, 2.5)).slice(4)
	var mean := 0.0
	for v in d:
		mean += v
	mean /= d.size()
	for k in d.size():
		assert_gt(d[k], 0.0, "anda em todo quadro (%d)" % k)
		assert_almost_eq(d[k], mean, mean * 0.25, "passo regular no quadro %d" % k)


## Monitor de 75 Hz com quadros irregulares (vsync que oscila): também liso.
func test_quadros_irregulares_tambem_lisos() -> void:
	var b := TrackBuilder.new().add_curve(10, 200, 10, 2.5)
	var sim := RaceSimulator.new(tuning, 0, b.build())
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	car.speed_kmh = 180.0
	var input := CarInput.new()
	var frames: Array[float] = [0.012, 0.015, 0.013, 0.014, 0.0125, 0.0145]
	for k in 3:
		sim.step(frames[k], input)
	var last := car.z_at(sim.render_alpha())
	for k in 90:
		sim.step(frames[k % frames.size()], input)
		var z := car.z_at(sim.render_alpha())
		assert_gt(z - last, 0.0, "nunca para nem volta (quadro %d)" % k)
		last = z
