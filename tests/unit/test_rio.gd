extends GutTest
## Pistas/04: Rio de Janeiro (Brasil). Dados do original (pista 4: 2,46 km, 6 voltas;
## ADR-0002) e traçado nosso: reta longa da orla (mar à esquerda, por fora do laço que gira
## para a direita), chicane, curvas contornando um morro, túnel curto no meio da volta e pit
## na reta dos boxes. Tanque para ~4 voltas: 6 voltas sem pit = pane seca.

const TUNING_PATH := "res://resources/tuning_padrao.tres"
const DT := 1.0 / 60.0
const CURVA_MAXIMA := 3.5
## Reta da orla: a mais longa da volta, com pelo menos 400 m.
const RETA_DA_ORLA_SEGMENTOS := 80
const ANTECEDENCIA_PLACA := 20
const PLACAS_POR_CURVA := 3

var pista: TrackData
var tuning: TuningData


func before_each() -> void:
	pista = RioTrack.build()
	tuning = load(TUNING_PATH)


func test_identidade_e_dados_do_original() -> void:
	assert_eq(pista.display_name, "Rio de Janeiro")
	assert_eq(pista.country, "Brasil")
	assert_eq(pista.theme, &"rio")
	assert_eq(pista.laps, 6)
	assert_almost_eq(pista.length_m(), 2460.0, 2460.0 * 0.01, "2,46 km por volta (±1%)")


func test_volta_fecha_na_linha_sem_degrau() -> void:
	assert_almost_eq(pista.segments[-1].elevation_m, 0.0, 0.001, "chega à linha na altura em que largou")
	assert_eq(pista.segments[0].curve, 0.0, "larga numa reta")
	assert_eq(pista.segments[-1].curve, 0.0, "chega à linha numa reta")


func test_laco_gira_para_a_direita_com_o_mar_por_fora() -> void:
	var total := 0.0
	for s in pista.segments:
		total += s.curve
	assert_gt(total, 0.0, "mais curva à direita que à esquerda: o mar (à esquerda) fica por fora")


func test_reta_longa_da_orla() -> void:
	var maior := 0
	var atual := 0
	for s in pista.segments:
		atual = atual + 1 if s.curve == 0.0 else 0
		maior = maxi(maior, atual)
	assert_gte(maior, RETA_DA_ORLA_SEGMENTOS, "uma reta de pelo menos 400 m")
	var orla := RioTrack.SEAFRONT
	for i in range(orla.x, orla.y + 1):
		assert_eq(pista.segments[i].curve, 0.0, "a orla é reta (segmento %d)" % i)
	assert_gte(orla.y - orla.x + 1, RETA_DA_ORLA_SEGMENTOS)


func test_chicane_esquerda_e_direita_coladas() -> void:
	var achou := false
	for i in pista.segments.size():
		if not pista.is_curve_start(i):
			continue
		# a próxima curva começa logo depois (até 4 segmentos de reta) e vira para o outro lado
		var lado := signf(pista.segments[i].curve)
		var k := i + 1
		while k < pista.segments.size() and signf(pista.segments[k].curve) == lado:
			k += 1
		var reta := 0
		while k < pista.segments.size() and pista.segments[k].curve == 0.0:
			k += 1
			reta += 1
		if k < pista.segments.size() and reta <= 4 and signf(pista.segments[k].curve) == -lado:
			achou = true
	assert_true(achou, "uma chicane: duas curvas para lados opostos, coladas")


func test_morro_com_curvas_em_volta() -> void:
	var mais_alto := 0.0
	var curva_no_alto := false
	for s in pista.segments:
		mais_alto = maxf(mais_alto, s.elevation_m)
	for s in pista.segments:
		if s.elevation_m > mais_alto * 0.5 and s.curve != 0.0:
			curva_no_alto = true
	assert_gt(mais_alto, 10.0, "sobe mais de 10 m contornando o morro")
	assert_true(curva_no_alto, "curvas lá em cima, contornando o morro")


func test_tunel_curto_no_meio_da_volta() -> void:
	var tunel: Array[int] = []
	for i in pista.segments.size():
		if pista.segments[i].tunnel:
			tunel.append(i)
	assert_false(tunel.is_empty(), "túnel marcado")
	assert_eq(tunel[-1] - tunel[0] + 1, tunel.size(), "um túnel só, contínuo")
	assert_lte(tunel.size() * TrackData.SEGMENT_LENGTH_M, 200.0, "túnel curto")
	assert_gte(tunel.size() * TrackData.SEGMENT_LENGTH_M, 60.0)
	var n := float(pista.segments.size())
	var meio := (tunel[0] + tunel[-1]) / 2.0
	assert_between(meio / n, 0.35, 0.65, "no meio da volta")
	for i in tunel:
		assert_eq(pista.segments[i].surface, SegmentData.Surface.ROAD, "pit fora do túnel")
		assert_eq(pista.segments[i].objects.size(), 0, "nada de objeto de beira dentro do túnel (segmento %d)" % i)


func test_pit_na_reta_dos_boxes_dentro_da_volta() -> void:
	assert_gt(pista.pit_entry_segment, 0, "tem pit, depois da linha")
	assert_lt(pista.pit_entry_segment, pista.pit_exit_segment)
	assert_lt(pista.pit_exit_segment, pista.segments.size(), "dentro da volta")
	for i in pista.segments.size():
		var no_pit: bool = i >= pista.pit_entry_segment and i <= pista.pit_exit_segment
		var s := pista.segments[i]
		assert_eq(s.surface, SegmentData.Surface.PIT if no_pit else SegmentData.Surface.ROAD, "segmento %d" % i)
		if no_pit:
			assert_eq(s.curve, 0.0, "pit na reta (segmento %d)" % i)
			for obj in s.objects:
				assert_lt(obj.offset, 0.0, "nada à direita no pit lane (segmento %d)" % i)


func test_curvas_tem_placas_e_sao_contornaveis() -> void:
	var n := pista.segments.size()
	for i in n:
		assert_lte(absf(pista.segments[i].curve), CURVA_MAXIMA, "força da curva no segmento %d" % i)
		if not pista.is_curve_start(i):
			continue
		var agora := pista.segments[i].curve
		var tipo := RoadsideObject.CURVE_SIGN_RIGHT if agora > 0.0 else RoadsideObject.CURVE_SIGN_LEFT
		var placas := 0
		for k in range(1, ANTECEDENCIA_PLACA + 1):
			for obj in pista.segments[posmod(i - k, n)].objects:
				if obj.kind == tipo and signf(obj.offset) == -signf(agora):
					placas += 1
		assert_gte(placas, PLACAS_POR_CURVA, "placas %s antes da curva do segmento %d" % [tipo, i])


func test_objetos_fora_do_asfalto_e_sem_sobrepor() -> void:
	var total := 0
	for i in pista.segments.size():
		var objs := pista.segments[i].objects
		total += objs.size()
		for a in objs.size():
			assert_gt(absf(objs[a].offset), 1.0, "%s no segmento %d fora do asfalto" % [objs[a].kind, i])
			for b in range(a + 1, objs.size()):
				if signf(objs[a].offset) == signf(objs[b].offset):
					assert_gte(absf(objs[a].offset - objs[b].offset), TrackBuilder.MIN_LATERAL_GAP,
						"%s e %s no segmento %d" % [objs[a].kind, objs[b].kind, i])
	assert_gte(total, pista.segments.size(), "beira de pista viva")


func test_objetos_tem_arte_no_tema_do_rio() -> void:
	var def := TrackCatalog.def(&"rio")
	for i in pista.segments.size():
		for obj in pista.segments[i].objects:
			assert_true(def.theme.object_sizes.has(obj.kind), "%s tem arte no tema" % obj.kind)


func test_montagem_e_deterministica() -> void:
	var outra := RioTrack.build()
	assert_eq(outra.segments.size(), pista.segments.size())
	for i in pista.segments.size():
		var a := pista.segments[i]
		var b := outra.segments[i]
		assert_eq(a.objects.size(), b.objects.size(), "mesmos objetos no segmento %d" % i)
		for j in mini(a.objects.size(), b.objects.size()):
			assert_eq(a.objects[j].kind, b.objects[j].kind)
			assert_eq(a.objects[j].offset, b.objects[j].offset)


func test_ficha_do_rio_no_catalogo() -> void:
	assert_eq(TrackCatalog.ids()[0], &"las_vegas", "Las Vegas continua a primeira")
	assert_true(TrackCatalog.ids().has(&"rio"))
	var def := TrackCatalog.def(&"rio")
	assert_eq(def.id, &"rio")
	assert_eq(def.display_name, "Rio de Janeiro")
	assert_eq(def.country, "Brasil")
	var names: Array[String] = []
	for w in def.weathers:
		names.append(w.resource_path.get_file().get_basename())
	assert_eq(names, ["arido", "tarde", "noite", "escuro", "chuva", "tempestade"], "climas do Rio, na ordem do F2")
	assert_eq(def.tunnel_lighting.resource_path, "res://resources/weather/tunel.tres")
	assert_eq(def.theme.ground, RoadTheme.Ground.GRASS, "tema básico do Rio: grama fora da pista")
	assert_false(def.theme.heat_haze, "sem calor do deserto")
	assert_eq(def.build().segments.size(), pista.segments.size())


func test_tunel_do_rio_montado_pela_ficha() -> void:
	# pistas/08: o túnel desenhado vem da ficha (tema do Rio): rampas completas, só cores da
	# paleta; boca de granito com mata e friso verde, e a luz do túnel com o céu claro na saída
	var tema := TrackCatalog.def(&"rio").theme
	for nome in ["tunnel_kerb", "tunnel_tile", "tunnel_stripe", "tunnel_concrete", "tunnel_ceiling",
			"portal_rock", "portal_green", "portal_concrete"]:
		var rampa: PackedColorArray = tema.get(nome)
		assert_eq(rampa.size(), TunnelShape.TONES, "%s com %d tons" % [nome, TunnelShape.TONES])
		for cor in rampa:
			assert_gte(TopRacerPalette.index_of(cor), 0, "%s na paleta" % nome)
	assert_eq(tema.tunnel_floor.size(), 2, "calçada clara e escura")
	for cor in [tema.tunnel_lamp, tema.tunnel_lamp_housing] + Array(tema.tunnel_floor):
		assert_gte(TopRacerPalette.index_of(cor), 0, "cor do túnel na paleta")
	assert_eq(TopRacerPalette.index_of(tema.portal_rock[2]), TopRacerPalette.GRANITE, "boca no granito do morro")
	assert_eq(TopRacerPalette.index_of(tema.portal_green[2]), TopRacerPalette.GREEN, "mata em bolotas")
	assert_eq(TopRacerPalette.index_of(tema.tunnel_stripe[1]), TopRacerPalette.GREEN, "friso verde nos azulejos")
	# o feixe das luminárias aparece também sobre o fundo escuro do túnel (pedido de 2026-11-17)
	var luz: WeatherPreset = TrackCatalog.def(&"rio").tunnel_lighting
	for escuro in [TopRacerPalette.INK, TopRacerPalette.NIGHT_ROAD_DARK]:
		assert_ne(luz.lamp_map[escuro], escuro, "sob a luminária o tom %s clareia (o feixe aparece)" % TopRacerPalette.NAMES[escuro])
	assert_eq(luz.palette_map[TopRacerPalette.INK], TopRacerPalette.INK, "fora do feixe o fundo continua escuro")
	var noite: WeatherPreset = load("res://resources/weather/noite.tres")
	assert_eq(noite.lamp_map[TopRacerPalette.INK], TopRacerPalette.INK, "a luz dos postes não muda")
	# a luz da luminária no chão aparece por cima do farol (pedido de 2026-11-17): no asfalto e nos
	# cinzas do túnel ela é mais clara que a luz do farol
	for cor in [TopRacerPalette.ASPHALT_DARK, TopRacerPalette.ASPHALT, TopRacerPalette.GREY_DARK, TopRacerPalette.GREY]:
		var sob_luminaria := TopRacerPalette.color(luz.lamp_map[cor]).get_luminance()
		var sob_farol := TopRacerPalette.color(luz.lit_map[cor]).get_luminance()
		assert_gt(sob_luminaria, sob_farol, "%s: a luminária clareia mais que o farol" % TopRacerPalette.NAMES[cor])


## O piloto automático (sozinho na pista) completa uma volta sem ficar preso.
func test_piloto_automatico_completa_a_volta() -> void:
	var sim := RaceSimulator.new(tuning, 0, pista)
	var voltas: Array[float] = []
	sim.lap_completed.connect(func(_i: int, _lap: int, t: float) -> void: voltas.append(t))
	var pilot := Autopilot.new(pista, tuning)
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var t := 0.0
	while t < 90.0 and voltas.is_empty():
		sim.step(DT, pilot.drive(car))
		t += DT
	assert_eq(voltas.size(), 1, "fechou a volta em menos de 90 s")
	if not voltas.is_empty():
		assert_between(voltas[0], 35.0, 75.0, "volta de 2,46 km num ritmo de corrida")


## Tanque para ~4 voltas: o carro que mais gasta passa da 3ª volta e para antes da 5ª; o
## que menos gasta também não chega ao fim das 6 sem pit.
func test_seis_voltas_sem_pit_da_pane_seca() -> void:
	var gastao := 0
	var economico := 0
	for k in tuning.cars.size():
		if tuning.cars[k].fuel_per_s_fast > tuning.cars[gastao].fuel_per_s_fast:
			gastao = k
		if tuning.cars[k].fuel_per_s_fast < tuning.cars[economico].fuel_per_s_fast:
			economico = k
	var mais := _laps_until_dry(gastao)
	assert_between(mais, 3.3, 4.7, "o carro que mais gasta: ~4 voltas por tanque")
	var menos := _laps_until_dry(economico)
	assert_lt(menos, 6.0, "o mais econômico também precisa do pit")


## Voltas (com fração) que o carro `car_index` anda no piloto automático até a pane seca.
func _laps_until_dry(car_index: int) -> float:
	var sim := RaceSimulator.new(tuning, car_index, pista)
	var pilot := Autopilot.new(pista, tuning)
	var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
	var seco := [false]
	sim.fuel_empty.connect(func(_i: int) -> void: seco[0] = true)
	var t := 0.0
	while t < 600.0 and not seco[0] and not sim.is_finished():
		sim.step(DT, pilot.drive(car))
		t += DT
	assert_true(seco[0], "pane seca do carro %d antes do fim" % car_index)
	assert_false(car.finished, "não termina as 6 voltas sem pit")
	return car.track_z_m / pista.length_m()


## O consumo por metro da pista (TrackData.fuel_burn_scale) multiplica o gasto da ficha.
func test_consumo_da_pista_multiplica_o_gasto() -> void:
	var gastos: Array[float] = []
	for escala: float in [1.0, 2.0]:
		var reta := TrackBuilder.new().add_straight(400).build()
		reta.fuel_burn_scale = escala
		var sim := RaceSimulator.new(tuning, 0, reta)
		var car := sim.get_car_state(RaceSimulator.PLAYER_INDEX)
		var input := CarInput.new()
		input.accelerate = true
		for _k in 300:
			sim.step(DT, input)
		gastos.append(tuning.fuel_tank_units - car.fuel)
	assert_gt(gastos[0], 0.0)
	assert_almost_eq(gastos[1] / gastos[0], 2.0, 0.01, "o dobro de consumo, a mesma distância")


## Pistas/06: só os objetos do Rio (nada de cacto, pedra ou outdoor de cassino) e os sólidos certos.
const KINDS_DO_RIO: Array[StringName] = [&"palm_tall", &"palm_short", &"tall_grass", &"grass_patch", &"shrub", &"kiosk",
	&"parasol_red", &"parasol_yellow", &"lifeguard_post", &"newsstand", &"seawall", &"street_sign",
	&"billboard_coco", &"billboard_radio", &"street_lamp", &"curve_sign_left", &"curve_sign_right", &"pit_sign"]
const SO_DO_DESERTO: Array[StringName] = [&"cactus", &"cactus_small", &"cactus_barrel", &"rock", &"butte",
	&"bush", &"pebbles", &"dry_grass", &"pole", &"billboard_cola", &"billboard_casino", &"billboard_motel"]


func test_so_objetos_do_rio() -> void:
	var vistos := {}
	for i in pista.segments.size():
		for obj in pista.segments[i].objects:
			vistos[obj.kind] = true
			assert_false(SO_DO_DESERTO.has(obj.kind), "%s (do deserto) no segmento %d" % [obj.kind, i])
			assert_true(KINDS_DO_RIO.has(obj.kind), "%s é do Rio" % obj.kind)
	for k in KINDS_DO_RIO:
		assert_true(vistos.has(k), "o Rio tem %s" % k)


func test_solidos_e_nao_solidos() -> void:
	var solidos: Array[StringName] = [&"palm_tall", &"palm_short", &"kiosk", &"lifeguard_post", &"newsstand",
		&"seawall", &"street_sign", &"billboard_coco", &"billboard_radio"]
	for k in solidos:
		assert_gt(tuning.solid_objects.get(k, -1.0), 0.0, "%s é obstáculo" % k)
	for k: StringName in [&"tall_grass", &"grass_patch", &"shrub", &"parasol_red", &"parasol_yellow"]:
		assert_false(tuning.solid_objects.has(k), "%s o carro atravessa" % k)


func test_praia_na_orla_a_esquerda() -> void:
	var praia: Array[StringName] = [&"kiosk", &"parasol_red", &"parasol_yellow", &"lifeguard_post"]
	for i in pista.segments.size():
		for obj in pista.segments[i].objects:
			if praia.has(obj.kind):
				assert_true(pista.segments[i].seafront, "%s só na orla (segmento %d)" % [obj.kind, i])
				assert_lt(obj.offset, -2.0, "%s na areia, depois do calçadão" % obj.kind)
