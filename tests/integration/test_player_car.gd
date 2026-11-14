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


func test_virar_e_frear_trocam_o_quadro_do_carro() -> void:
	var body: Sprite2D = view.get_node("Body")
	car.speed_kmh = 100.0
	await wait_process_frames(1)
	assert_eq(body.frame_coords.x / 2, 1, "reto: coluna do meio")
	assert_eq(body.frame_coords.y, 0, "sem freio")
	car.steer = -1.0
	car.braking = true
	await wait_process_frames(1)
	assert_eq(body.frame_coords.x / 2, 0, "virando à esquerda")
	assert_eq(body.frame_coords.y, 1, "luz de freio")
	car.steer = 1.0
	await wait_process_frames(1)
	assert_eq(body.frame_coords.x / 2, 2, "virando à direita")


func test_pneu_gira_em_movimento_e_para_parado() -> void:
	var body: Sprite2D = view.get_node("Body")
	var fases := {}
	car.speed_kmh = 120.0
	for i in 30:
		await wait_process_frames(1)
		fases[body.frame_coords.x % 2] = true
	assert_eq(fases.size(), 2, "as duas fases da banda de rodagem aparecem")
	car.speed_kmh = 0.0
	await wait_process_frames(1)
	var fase := body.frame_coords.x % 2
	for i in 10:
		await wait_process_frames(1)
		assert_eq(body.frame_coords.x % 2, fase, "parado, o pneu não gira")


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
	assert_gte(body.frame_coords.y, 2, "pneu sujo de grama")
	car.offroad = false
	car.speed_kmh = 120.0
	await wait_process_frames(2)
	assert_gte(body.frame_coords.y, 2, "a sujeira não some na hora")
	view.dirty_time_s = 0.05
	car.offroad = true
	await wait_process_frames(1)
	car.offroad = false
	await wait_seconds(0.2)
	assert_lt(body.frame_coords.y, 2, "o pneu limpa depois de rodar no asfalto")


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
	view.set_condition(TuningData.Condition.WET)
	car.speed_kmh = 15.0
	await wait_process_frames(2)
	var spray: CPUParticles2D = view.get_node("Spray")
	assert_false(spray.emitting, "devagar quase não espirra")
	car.speed_kmh = 120.0
	await wait_process_frames(2)
	assert_true(spray.emitting, "água saindo dos pneus")
	assert_true(_cores(spray).has(P.GREY_LIGHT))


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
