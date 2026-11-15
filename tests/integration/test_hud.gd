extends GutTest
## Ticket 10: HUD de uma metade (256×112): mini-mapa, rotação, velocidade, cronômetro,
## combustível, nitros, marcha, posição e avisos. Snapshot dos estados-chave e layout sem
## sobreposição.

const HUD_SCENE := preload("res://scenes/hud.tscn")
const HALF := Rect2(0, 0, 256, 112)
## Elementos que não podem se sobrepor (o Banner tem a sua faixa no meio).
const PARTS: Array[String] = ["Minimap", "FuelTop", "FuelBar", "FuelBottom", "Clock", "RpmBar", "Speed", "Unit", "Gear", "Nitro", "Position", "Banner"]

var tuning: TuningData
var track: TrackData
var sim: RaceSimulator
var hud: Hud


func before_each() -> void:
	tuning = load("res://resources/tuning_padrao.tres")
	track = LasVegasTrack.build()
	sim = RaceSimulator.new(tuning, 0, track, tuning.field_size)
	var holder := SubViewport.new()
	holder.size = Vector2i(256, 112)
	add_child_autofree(holder)
	hud = HUD_SCENE.instantiate()
	holder.add_child(hud)
	hud.bind(sim, RaceSimulator.PLAYER_INDEX, track, tuning)


func _rect(part: String) -> Rect2:
	return (hud.get_node("%" + part) as Control).get_global_rect()


func test_largada() -> void:
	hud.refresh(0.0)
	var s := hud.snapshot()
	assert_eq(s.speed, "0")
	assert_eq(s.unit, "KM/H")
	assert_eq(s.clock, "0'00\"00")
	assert_eq(s.gear, "AUTO:1")
	assert_eq(s.position, "20º", "o jogador larga em último")
	assert_eq(s.nitro_full, 3, "3 garrafas cheias")
	assert_eq(s.rpm_lit, 0)
	assert_eq(s.fuel_fraction, 1.0)
	assert_eq(s.fuel_color, TopRacerPalette.GREEN)
	assert_true(s.fuel_visible)
	assert_eq(s.fuel_level, 13, "tubo cheio")
	assert_eq(s.banner, "")
	assert_false((hud.get_node("%Banner") as Control).visible, "sem aviso, nada no meio")


func test_correndo_mostra_rotacao_velocidade_e_tempo() -> void:
	var input := CarInput.new()
	input.accelerate = true
	for i in 240:
		sim.step(1.0 / 60.0, input)
	hud.refresh(4.0)
	var s := hud.snapshot()
	var car := sim.get_car_state(0)
	assert_eq(s.speed, str(roundi(car.speed_kmh)))
	assert_gt(s.rpm_lit, 0)
	assert_eq(s.clock, RaceFlow.clock(sim.race_time_s()))
	assert_eq(s.gear, "AUTO:%d" % car.gear)


func test_pane_seca() -> void:
	var car := sim.get_car_state(0)
	car.fuel = 0.0
	hud.refresh(0.0)
	var s := hud.snapshot()
	assert_eq(s.fuel_fraction, 0.0)
	assert_eq(s.fuel_color, TopRacerPalette.RED)
	assert_true(s.fuel_visible, "vazio fica aceso")
	assert_eq(s.fuel_level, 0, "tubo vazio")


func test_reserva_pisca() -> void:
	var car := sim.get_car_state(0)
	car.fuel = tuning.fuel_tank_units * 0.2
	var seen := {}
	for k in 12:
		hud.refresh(1.0 / 20.0)
		seen[hud.snapshot().fuel_visible] = true
	assert_eq(seen.size(), 2, "abaixo de 25% a barra pisca")


func test_ultimo_nitro() -> void:
	var car := sim.get_car_state(0)
	car.nitros_left = 1
	hud.refresh(0.0)
	assert_eq(hud.snapshot().nitro_full, 1, "uma cheia, duas vazias")
	car.nitros_left = 0
	car.nitro_active = true
	hud.refresh(0.0)
	assert_eq(hud.snapshot().nitro_full, 0, "gastou o último: todas vazias")


func test_cambio_manual_e_mph() -> void:
	sim.set_gearbox(0, CarState.Gearbox.MANUAL)
	hud.mph = true
	sim.get_car_state(0).speed_kmh = 200.0
	hud.refresh(0.0)
	var s := hud.snapshot()
	assert_eq(s.gear, "MANUAL:1")
	assert_eq(s.speed, "124")
	assert_eq(s.unit, "MPH")


func test_aviso_entra_no_meio() -> void:
	hud.set_banner("GO!")
	assert_eq(hud.snapshot().banner, "GO!")
	assert_true((hud.get_node("%Banner") as Control).visible)
	hud.set_banner("")
	assert_false((hud.get_node("%Banner") as Control).visible)


func test_mini_mapa_com_os_carros() -> void:
	hud.refresh(0.0)
	var dots: Array = hud.minimap_dots()
	assert_eq(dots.size(), sim.car_count(), "um ponto por carro")
	var map := hud.get_node("%Minimap") as Minimap
	var own := map.dot_of(RaceSimulator.PLAYER_INDEX)
	var expected := TrackMap.point_at(map.points(), track, sim.get_car_state(0).track_z_m)
	assert_almost_eq(own.position + own.size / 2.0, expected, Vector2(1.01, 1.01), "o ponto fica onde o carro está")
	assert_eq(own.get_index(), own.get_parent().get_child_count() - 1, "o seu ponto por cima dos outros")
	assert_ne(map.dot_of(RaceSimulator.RIVAL_INDEX).texture, map.dot_of(2).texture, "rival destacado")
	assert_gt(own.size.x, map.dot_of(2).size.x, "o seu ponto é maior que o do pelotão")


func test_tudo_cabe_na_metade_sem_sobrepor() -> void:
	# o pior caso de cada texto
	sim.set_gearbox(0, CarState.Gearbox.MANUAL)
	var car := sim.get_car_state(0)
	car.speed_kmh = 288.0
	car.gear = 6
	hud.refresh(0.0)
	hud.set_banner("2 VOLTAS RESTANTES")
	(hud.get_node("%Clock") as Label).text = "9'59\"99"
	(hud.get_node("%Position") as Label).text = "20º"
	await wait_process_frames(2)
	for part in PARTS:
		var r := _rect(part)
		assert_true(HALF.encloses(r), "%s dentro de 256×112: %s" % [part, r])
		assert_gt(r.get_area(), 0.0, "%s tem tamanho" % part)
	for i in PARTS.size():
		for j in range(i + 1, PARTS.size()):
			assert_false(_rect(PARTS[i]).intersects(_rect(PARTS[j])), "%s não encosta em %s" % [PARTS[i], PARTS[j]])


func test_textos_com_a_fonte_do_hud() -> void:
	var clock := hud.get_node("%Clock") as Label
	var font := clock.get_theme_font("font")
	assert_true(font.resource_path.begins_with("res://assets/fonts/hud_"), "fonte própria do HUD")
	assert_eq(font.get_string_size("0'00\"00", HORIZONTAL_ALIGNMENT_LEFT, -1, clock.get_theme_font_size("font_size")).x, 42.0, "6 px por glifo, sem escala")
