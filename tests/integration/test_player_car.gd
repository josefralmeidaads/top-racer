extends GutTest
## Carro do jogador na cena (seam 3): só lê o CarState do simulador e desenha o carro e o
## que sai dos pneus. Cada caso monta o estado à mão, como o simulador o entregaria.

const PLAYER_CAR := preload("res://scenes/player_car.tscn")
const P := preload("res://scripts/art/top_racer_palette.gd")

var view: PlayerCarView
var car: CarState


func before_each() -> void:
	car = CarState.new()
	view = add_child_autofree(PLAYER_CAR.instantiate())
	view.bind(car)
	view.set_ground(RoadTheme.Ground.SAND, PackedColorArray([P.color(P.SAND_LIGHT), P.color(P.SAND_DARK)]))
	view.set_condition(TuningData.Condition.DRY)


func test_reto_no_asfalto_seco_nada_sai_dos_pneus() -> void:
	car.speed_kmh = 150.0
	await wait_process_frames(2)
	for nome in ["TireSmoke", "Dirt", "Spray", "Sparks"]:
		assert_false(view.get_node(nome).emitting, nome)


func test_virar_passa_pela_curva_leve_ate_a_forte_e_frear_acende_a_luz() -> void:
	# ritmo observado no original: curva leve em ~0,1 s, forte em ~0,25 s
	var body: Sprite2D = view.get_node("Body")
	car.speed_kmh = 100.0
	await wait_process_frames(1)
	assert_eq(body.frame_coords.x / view.sheet.phase_count, 2, "reto: coluna do meio")
	assert_eq(body.frame_coords.y % 4, 0, "sem freio")
	car.steer = -1.0
	car.braking = true
	var viradas := {}
	for i in 30:
		await wait_seconds(0.02)
		viradas[body.frame_coords.x / view.sheet.phase_count] = true
	assert_true(viradas.has(1), "passou pela curva leve à esquerda")
	assert_eq(body.frame_coords.x / view.sheet.phase_count, 0, "chegou à curva forte à esquerda")
	assert_eq(body.frame_coords.y % 4, 1, "luz de freio")
	car.steer = 1.0
	await wait_seconds(0.7)
	assert_eq(body.frame_coords.x / view.sheet.phase_count, 4, "curva forte à direita")


func test_pneu_gira_em_movimento_e_para_parado() -> void:
	var body: Sprite2D = view.get_node("Body")
	var fases := {}
	car.speed_kmh = 120.0
	for i in 30:
		await wait_process_frames(1)
		fases[body.frame_coords.x % view.sheet.phase_count] = true
	assert_eq(fases.size(), view.sheet.phase_count, "todas as fases da banda de rodagem aparecem")
	car.speed_kmh = 0.0
	await wait_process_frames(1)
	var fase := body.frame_coords.x % view.sheet.phase_count
	for i in 10:
		await wait_process_frames(1)
		assert_eq(body.frame_coords.x % view.sheet.phase_count, fase, "parado, o pneu não gira")


func test_areia_fora_da_pista_levanta_areia() -> void:
	car.offroad = true
	car.speed_kmh = 60.0
	await wait_process_frames(2)
	var dirt: CPUParticles2D = view.get_node("Dirt")
	assert_true(dirt.emitting, "levanta o chão")
	assert_true(_cores(dirt).has(P.SAND_LIGHT), "cor de areia")


func test_grama_suja_o_pneu_e_a_sujeira_fica_um_tempo() -> void:
	view.set_ground(RoadTheme.Ground.GRASS, PackedColorArray([P.color(P.GREEN), P.color(P.GREEN_DARK)]))
	var body: Sprite2D = view.get_node("Body")
	car.offroad = true
	car.speed_kmh = 60.0
	await wait_process_frames(2)
	assert_true(_cores(view.get_node("Dirt")).has(P.GREEN), "levanta grama")
	assert_gte(body.frame_coords.y % 4, 2, "pneu sujo de grama")
	car.offroad = false
	car.speed_kmh = 120.0
	await wait_process_frames(2)
	assert_gte(body.frame_coords.y % 4, 2, "a sujeira não some na hora")
	view.dirty_time_s = 0.05
	car.offroad = true
	await wait_process_frames(1)
	car.offroad = false
	await wait_seconds(0.2)
	assert_lt(body.frame_coords.y % 4, 2, "o pneu limpa depois de rodar no asfalto")


func test_neve_na_pista_de_gelo_levanta_po_de_gelo() -> void:
	view.set_condition(TuningData.Condition.ICE)
	car.speed_kmh = 90.0
	await wait_process_frames(2)
	var spray: CPUParticles2D = view.get_node("Spray")
	assert_true(spray.emitting, "pó de gelo no asfalto congelado")
	assert_true(_cores(spray).has(P.WHITE))
	car.offroad = true
	await wait_process_frames(2)
	assert_true(_cores(view.get_node("Dirt")).has(P.WHITE), "fora da pista no gelo levanta neve, não areia")


func test_asfalto_molhado_joga_agua_dos_pneus() -> void:
	# o mesmo spray do pelotão (pedido do usuário, 2026-11-16), no tamanho do carro grande
	const FX := preload("res://resources/cars/far_effects.tres")
	view.set_condition(TuningData.Condition.WET)
	car.speed_kmh = 15.0
	await wait_process_frames(2)
	var water: Sprite2D = view.get_node("WaterSpray")
	assert_false(water.visible, "devagar quase não espirra")
	car.speed_kmh = 90.0
	await wait_process_frames(2)
	assert_true(water.visible, "água saindo dos pneus")
	assert_true(water.texture in [FX.spray(0, 0), FX.spray(0, 1)], "spray fraco")
	car.speed_kmh = 200.0
	await wait_process_frames(2)
	assert_true(water.texture in [FX.spray(0, 2), FX.spray(0, 3)], "rápido: spray forte")
	assert_gt(water.get_index(), view.get_node("Body").get_index(), "na frente da carroceria (espirra para a câmera)")
	assert_false((view.get_node("Spray") as CPUParticles2D).emitting, "as partículas ficam só para o gelo")
	car.offroad = true
	await wait_process_frames(2)
	assert_false(water.visible, "fora da pista é terra, não água")


func test_pneu_cantando_solta_fumaca_branca() -> void:
	car.tire_squeal = true
	car.speed_kmh = 10.0
	await wait_process_frames(2)
	var smoke: CPUParticles2D = view.get_node("TireSmoke")
	assert_true(smoke.emitting)
	assert_true(_cores(smoke).has(P.WHITE))
	car.tire_squeal = false
	await wait_process_frames(2)
	assert_false(smoke.emitting)


func test_batida_solta_faiscas_e_fumaca() -> void:
	car.speed_kmh = 80.0
	view.on_collision()
	await wait_process_frames(1)
	assert_true(view.get_node("Sparks").emitting)
	assert_true(view.get_node("TireSmoke").emitting, "fumaça dos pneus na batida")


func test_particulas_so_com_cores_da_paleta() -> void:
	for nome in ["TireSmoke", "Dirt", "Spray", "Sparks"]:
		var p: CPUParticles2D = view.get_node(nome)
		for c in _cores(p):
			assert_gte(c, 0, "%s: cor fora da paleta" % nome)
		if p.color_initial_ramp != null:
			assert_eq(p.color_initial_ramp.interpolation_mode, Gradient.GRADIENT_INTERPOLATE_CONSTANT,
					"%s: sorteia uma cor da lista, sem misturar" % nome)


## Índices da paleta das cores que a partícula pode ter.
func _cores(p: CPUParticles2D) -> Array[int]:
	var out: Array[int] = []
	if p.color_initial_ramp != null:
		for c in p.color_initial_ramp.colors:
			out.append(P.index_of(c))
	else:
		out.append(P.index_of(p.color))
	return out


func test_subida_e_descida_trocam_a_inclinacao_do_carro() -> void:
	var body: Sprite2D = view.get_node("Body")
	car.speed_kmh = 120.0
	await wait_process_frames(1)
	assert_eq(body.frame_coords.y / 4, 1, "plano")
	view.set_slope(0.15)
	await wait_process_frames(1)
	assert_eq(body.frame_coords.y / 4, 2, "subida: aparece mais tampa e teto")
	view.set_slope(-0.15)
	await wait_process_frames(1)
	assert_eq(body.frame_coords.y / 4, 0, "descida")


func test_nitro_acende_a_chama_nos_escapes_e_as_lanternas() -> void:
	var body: Sprite2D = view.get_node("Body")
	var chama: Sprite2D = view.get_node("FlameLeft")
	car.speed_kmh = 150.0
	await wait_process_frames(1)
	assert_false(chama.visible)
	car.nitro_active = true
	var quadros := {}
	for i in 12:
		await wait_process_frames(1)
		quadros[chama.frame] = true
	assert_true(chama.visible, "chama no escape")
	assert_gt(quadros.size(), 1, "a chama tremula (anima)")
	assert_eq(body.frame_coords.y % 2, 0, "o nitro não acende as lanternas (pedido de 2026-11-14)")
	car.nitro_active = false
	await wait_process_frames(1)
	assert_false(chama.visible)


func test_particulas_saem_dos_pneus_do_quadro_atual() -> void:
	var smoke: CPUParticles2D = view.get_node("TireSmoke")
	car.speed_kmh = 100.0
	await wait_process_frames(1)
	var reto := smoke.emission_points
	assert_eq(reto, view.sheet.rear_tires_of(2, 1), "pneus do quadro reto")
	car.steer = 1.0
	await wait_seconds(0.5)
	assert_ne(smoke.emission_points, reto, "virando, os pneus mudam de lugar na tela")


func test_farol_nasce_na_frente_do_carro() -> void:
	await wait_process_frames(1)
	assert_lt(view.front_offset().y, -2.0, "a frente fica acima do pé do carro na tela")


func test_lanternas_brilham_a_noite_e_mais_forte_na_freada() -> void:
	var glow: Sprite2D = view.get_node("LampGlowLeft")
	car.speed_kmh = 120.0
	await wait_process_frames(1)
	assert_false(glow.visible, "de dia, sem freio, a lanterna não brilha")
	car.braking = true
	await wait_process_frames(1)
	assert_true(glow.visible, "de dia, a freada acende o brilho")
	car.braking = false
	view.set_lights(true)
	await wait_process_frames(1)
	assert_true(glow.visible, "à noite a lanterna já fica acesa")
	assert_eq(glow.frame, 0, "brilho fraco")
	car.braking = true
	await wait_process_frames(1)
	assert_eq(glow.frame, 1, "freando, brilho maior e mais forte")
	assert_almost_eq(glow.position, view.sheet.lamps_of(2, 1)[0], Vector2(0.01, 0.01), "em cima da lanterna desenhada")


func test_nitro_a_noite_ilumina_o_asfalto_e_solta_fagulhas() -> void:
	var reflexo: Sprite2D = view.get_node("NitroGlowLeft")
	car.speed_kmh = 150.0
	car.nitro_active = true
	await wait_process_frames(2)
	assert_true(view.get_node("NitroSparks").emitting, "fagulhas do nitro")
	assert_false(reflexo.visible, "de dia o reflexo não aparece")
	view.set_lights(true)
	await wait_process_frames(2)
	assert_true(reflexo.visible, "à noite o fogo ilumina o asfalto")
	assert_lt(reflexo.get_index(), view.get_node("Body").get_index(), "o reflexo fica no chão, embaixo do carro")


## Ticket mundo-vivo/08: um reflexo no asfalto embaixo de cada chama, como no carro de um
## escape (azul), em todos os carros, reto e virando.
func test_nitro_um_reflexo_embaixo_de_cada_chama_nos_quatro_carros(
		p = use_parameters([[&"vermelho", 2], [&"branco", 2], [&"roxo", 2], [&"azul", 1]])) -> void:
	view.sheet = load("res://resources/cars/%s.tres" % p[0])
	view.set_lights(true)
	car.speed_kmh = 150.0
	car.nitro_active = true
	for virada in [0.0, 1.0]:
		car.steer = virada
		await wait_seconds(0.4)
		var chamas: Array[Sprite2D] = []
		var reflexos: Array[Sprite2D] = []
		for lado in ["Left", "Right"]:
			var chama: Sprite2D = view.get_node("Flame" + lado)
			var reflexo: Sprite2D = view.get_node("NitroGlow" + lado)
			if chama.visible:
				chamas.append(chama)
			if reflexo.visible:
				reflexos.append(reflexo)
				assert_lt(reflexo.get_index(), view.get_node("Body").get_index(), "%s: reflexo no chão, embaixo do carro" % p[0])
		assert_eq(chamas.size(), p[1], "%s: chamas" % p[0])
		assert_eq(reflexos.size(), chamas.size(), "%s (virada %s): um reflexo por chama" % [p[0], virada])
		for i in mini(chamas.size(), reflexos.size()):
			assert_almost_eq(reflexos[i].position.x, chamas[i].position.x, 0.01, "%s: reflexo embaixo do fogo" % p[0])
			assert_gt(reflexos[i].position.y, chamas[i].position.y, "%s: no asfalto, abaixo do escape" % p[0])
	view.set_lights(false)
	await wait_process_frames(1)
	for lado in ["Left", "Right"]:
		assert_false(view.get_node("NitroGlow" + lado).visible, "%s: de dia, sem reflexo" % p[0])


## Pedido de 2026-11-14: o halo da lanterna vem da freada (e das luzes do ambiente), nunca
## do nitro.
func test_nitro_nao_acende_o_halo_da_lanterna() -> void:
	var glow: Sprite2D = view.get_node("LampGlowLeft")
	car.speed_kmh = 150.0
	car.nitro_active = true
	await wait_process_frames(2)
	assert_false(glow.visible, "de dia, nitro sem freada: sem halo")
	car.braking = true
	await wait_process_frames(1)
	assert_true(glow.visible, "de dia, a freada acende o halo")
	assert_eq(glow.frame, 1, "forte na freada")
	car.braking = false
	view.set_lights(true)
	await wait_process_frames(1)
	assert_true(glow.visible, "com as luzes do ambiente, aceso")
	assert_eq(glow.frame, 0, "nitro não deixa o halo mais forte")


## Pedido de 2026-11-14: carros de 4 escapes (vermelho, roxo) soltam uma chama maior entre
## os 2 escapes de cada lado (o fogo se mistura), com o reflexo um pouco maior; os de 1 e 2
## escapes continuam como estão.
func test_quatro_escapes_chama_combinada_maior_no_meio_de_cada_par(
		p = use_parameters([[&"vermelho", true], [&"roxo", true], [&"branco", false], [&"azul", false]])) -> void:
	view.sheet = load("res://resources/cars/%s.tres" % p[0])
	assert_eq(view.sheet.paired_exhausts, p[1], "%s: 4 escapes em pares" % p[0])
	view.set_lights(true)
	car.speed_kmh = 150.0
	car.nitro_active = true
	await wait_process_frames(2)
	var chama: Sprite2D = view.get_node("FlameLeft")
	var reflexo: Sprite2D = view.get_node("NitroGlowLeft")
	var largura_chama := chama.texture.get_width() / chama.hframes
	var largura_reflexo := reflexo.texture.get_width() / reflexo.hframes
	if p[1]:
		assert_gt(largura_chama, 12, "%s: chama combinada maior" % p[0])
		assert_gt(largura_reflexo, 26, "%s: reflexo um pouco maior" % p[0])
		var par: float = {&"vermelho": 12.0, &"roxo": 5.0}[p[0]]
		assert_almost_eq(absf(chama.position.x), par, 0.6, "%s: no meio dos 2 escapes do lado" % p[0])
		assert_almost_eq(reflexo.position.x, chama.position.x, 0.01, "%s: reflexo embaixo da chama" % p[0])
	else:
		assert_eq(largura_chama, 12, "%s: chama de sempre" % p[0])
		assert_eq(largura_reflexo, 26, "%s: reflexo de sempre" % p[0])


## Pedido de 2026-11-14: o nitro nunca acende as lanternas (nem lente vermelho forte, nem
## halo forte); só a freada, com ou sem as luzes do ambiente.
func test_so_a_freada_acende_a_luz_de_freio_nunca_o_nitro() -> void:
	var body: Sprite2D = view.get_node("Body")
	var glow: Sprite2D = view.get_node("LampGlowLeft")
	car.speed_kmh = 150.0
	for ambiente in [false, true]:
		view.set_lights(ambiente)
		car.braking = false
		car.nitro_active = true
		await wait_process_frames(2)
		assert_eq(body.frame_coords.y % 2, 0, "nitro (luzes do ambiente: %s): lente sem luz de freio" % ambiente)
		assert_eq(glow.visible, ambiente, "nitro (luzes do ambiente: %s): halo só se o ambiente acende" % ambiente)
		if ambiente:
			assert_eq(glow.frame, 0, "nitro: halo fraco do ambiente, nunca o forte")
		car.braking = true
		await wait_process_frames(1)
		assert_eq(body.frame_coords.y % 2, 1, "freando (luzes do ambiente: %s): luz de freio" % ambiente)
		assert_true(glow.visible and glow.frame == 1, "freando (luzes do ambiente: %s): halo forte" % ambiente)
		car.nitro_active = false
		await wait_process_frames(1)
		assert_eq(body.frame_coords.y % 2, 1, "freando sem nitro: luz de freio")
		assert_eq(glow.frame, 1, "freando sem nitro: halo forte")
