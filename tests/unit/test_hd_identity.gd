extends GutTest
## Identidade visual HD (experimento): chave, folhas da F40 HD, efeitos, pit e climas.

const P := preload("res://scripts/art/top_racer_palette.gd")
const HD_SHEET := "res://resources/cars_hd/vermelho.tres"


func test_padrao_e_a_arte_original() -> void:
	assert_eq(ArtIdentity.car_sheet_path(&"vermelho", ArtIdentity.CLASSIC), "res://resources/cars/vermelho.tres")


func test_modo_hd_usa_a_folha_hd_e_volta_para_a_original_sem_ela() -> void:
	assert_eq(ArtIdentity.car_sheet_path(&"vermelho", ArtIdentity.HD), HD_SHEET)
	assert_eq(ArtIdentity.car_sheet_path(&"branco", ArtIdentity.HD), "res://resources/cars/branco.tres",
			"carro sem arte HD continua com a original")


func test_folha_hd_tem_todos_os_quadros_e_pontos_dentro_do_quadro() -> void:
	var s: CarSheet = load(HD_SHEET)
	assert_eq(s.frame_size, Vector2i(176, 80))
	assert_eq(s.texture.get_width(), s.frame_size.x * s.yaw_count * s.phase_count, "5 viradas × 3 fases")
	assert_eq(s.texture.get_height(), s.frame_size.y * s.pitch_count * s.variant_count, "3 inclinações × 4 variações")
	assert_true(s.paired_exhausts, "F40: 4 escapes em 2 pares")
	var n := s.yaw_count * s.pitch_count
	assert_eq(s.exhausts.size(), n * 2)
	assert_eq(s.lamps.size(), n * 2)
	var box := Rect2(-s.origin, Vector2(s.frame_size))
	for p in s.exhausts + s.lamps + s.rear_tires:
		assert_true(box.has_point(p), "ponto %s dentro do quadro" % p)
	for p in s.fronts:
		assert_lt(p.y, -50.0, "o facho sai acima do teto do carro HD")


func test_nada_cortado_nas_bordas_do_quadro() -> void:
	var s: CarSheet = load(HD_SHEET)
	var img := s.texture.get_image()
	var f := s.frame_size
	for fy in img.get_height() / f.y:
		for fx in img.get_width() / f.x:
			for x in f.x:
				assert_eq(img.get_pixel(fx * f.x + x, fy * f.y).a, 0.0, "linha de cima vazia")
			for y in f.y:
				assert_eq(img.get_pixel(fx * f.x, fy * f.y + y).a, 0.0, "coluna da esquerda vazia")
				assert_eq(img.get_pixel(fx * f.x + f.x - 1, fy * f.y + y).a, 0.0, "coluna da direita vazia")


func test_freada_acende_o_nucleo_das_lanternas_e_normal_nao() -> void:
	var s: CarSheet = load(HD_SHEET)
	var img := s.texture.get_image()
	var core := P.color(P.HD_LAMP_CORE)
	var reto := 2 * s.phase_count
	var plano := 1 * s.variant_count
	assert_true(_has(img, Rect2i(reto * s.frame_size.x, (plano + 1) * s.frame_size.y, s.frame_size.x, s.frame_size.y), core), "freando")
	assert_false(_has(img, Rect2i(reto * s.frame_size.x, plano * s.frame_size.y, s.frame_size.x, s.frame_size.y), core), "normal")


func test_efeitos_proprios_e_vista_de_cima() -> void:
	var s: CarSheet = load(HD_SHEET)
	assert_not_null(s.lamp_glow_texture)
	assert_not_null(s.flame_texture)
	assert_not_null(s.nitro_glow_texture)
	assert_eq(s.top_texture.get_width(), s.top_frame_size.x * 16, "16 quadros de rodas")
	assert_eq(s.top_wheels.size(), 4)


func test_toda_a_arte_hd_so_usa_cores_da_paleta() -> void:
	for dir in ["cars", "pit", "particles"]:
		var path := "res://assets/sprites/hd/%s/" % dir
		for file in DirAccess.get_files_at(path):
			if not file.ends_with(".png"):
				continue
			var img: Image = load(path + file).get_image()
			var bad := 0
			for y in img.get_height():
				for x in img.get_width():
					var c := img.get_pixel(x, y)
					if c.a > 0.0 and P.index_of(c) < 0:
						bad += 1
			assert_eq(bad, 0, "%s: só cores da paleta" % file)


func test_equipe_hd_tem_as_9_poses() -> void:
	var crew: Texture2D = load("res://assets/sprites/hd/pit/crew.png")
	assert_eq(crew.get_width(), 20 * PitCrew.Pose.size())
	assert_eq(crew.get_height(), 24)


func test_climas_acendem_o_miolo_da_lanterna_hd_com_as_lanternas() -> void:
	var dia: WeatherPreset = load("res://resources/weather/arido.tres")
	var noite: WeatherPreset = load("res://resources/weather/noite.tres")
	var gelo: WeatherPreset = load("res://resources/weather/gelo.tres")
	assert_eq(dia.car_map[P.HD_TAIL_CORE], P.CAR_RED_LIGHT, "de dia apagado")
	assert_eq(gelo.car_map[P.HD_TAIL_CORE], P.CAR_RED_LIGHT, "gelo de dia: lanternas apagadas")
	assert_eq(noite.car_map[P.HD_TAIL_CORE], P.BRAKE_LIGHT, "à noite aceso")
	assert_eq(noite.car_map[P.HD_LAMP_CORE], P.HD_LAMP_CORE, "o núcleo da freada não escurece")


func test_cores_originais_nao_mudaram_de_lugar() -> void:
	assert_eq(P.NAMES[P.TREAD_LINE], "tread_line")
	assert_eq(P.TREAD_LINE, 91, "as 92 cores originais continuam nos mesmos índices")


func _has(img: Image, r: Rect2i, c: Color) -> bool:
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var p := img.get_pixel(x, y)
			if p.a > 0.0 and p.r8 == c.r8 and p.g8 == c.g8 and p.b8 == c.b8:
				return true
	return false
