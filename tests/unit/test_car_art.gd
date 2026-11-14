extends GutTest
## Proporção dos carros gerados (folhas cars/<id>_rear.png), no quadro reto e plano.
## Referência medida no emulador em 2026-11-14 (só composição, ADR-0002): visto de trás, o
## pneu aparece só numa faixa baixa sob a carroceria (~13% da altura do carro). O nosso
## desenho é próprio; aqui só se limita quanto do pneu fica à mostra, sem sumir com ele
## (a banda de rodagem animada precisa continuar visível).

const CARROS: Array[String] = ["vermelho", "branco", "roxo", "azul"]
const LATARIA := {
	"vermelho": [TopRacerPalette.CAR_RED_SHADOW, TopRacerPalette.RED_DARK, TopRacerPalette.RED, TopRacerPalette.CAR_RED_LIGHT, TopRacerPalette.CAR_RED_HI],
	"branco": [TopRacerPalette.CAR_WHITE_SHADOW, TopRacerPalette.CAR_WHITE_DARK, TopRacerPalette.CAR_WHITE, TopRacerPalette.CAR_WHITE_LIGHT, TopRacerPalette.CAR_WHITE_HI],
	"roxo": [TopRacerPalette.CAR_PURPLE_SHADOW, TopRacerPalette.CAR_PURPLE_DARK, TopRacerPalette.CAR_PURPLE, TopRacerPalette.CAR_PURPLE_LIGHT, TopRacerPalette.CAR_PURPLE_HI],
	"azul": [TopRacerPalette.CAR_BLUE_SHADOW, TopRacerPalette.CAR_BLUE_DARK, TopRacerPalette.CAR_BLUE, TopRacerPalette.CAR_BLUE_LIGHT, TopRacerPalette.CAR_BLUE_HI],
}
## Fração da altura do carro abaixo da lataria (pneus, para-choque e difusor).
const MAX_ABAIXO_DA_LATARIA := 0.22
const MIN_ABAIXO_DA_LATARIA := 0.12


func _quadro_reto(id: String) -> Image:
	var sheet: CarSheet = load("res://resources/cars/%s.tres" % id)
	var img := Image.load_from_file(ProjectSettings.globalize_path("res://assets/sprites/cars/%s_rear.png" % id))
	img.convert(Image.FORMAT_RGBA8)
	var c := sheet.coords(sheet.straight_yaw(), sheet.level_pitch(), 0, 0)
	return img.get_region(Rect2i(c * sheet.frame_size, sheet.frame_size))


func test_o_pneu_aparece_so_numa_faixa_baixa_sob_a_carroceria(id = use_parameters(CARROS)) -> void:
	var img := _quadro_reto(id)
	var cores := {}
	for i: int in LATARIA[id]:
		cores[TopRacerPalette.color(i).to_rgba32()] = true
	var topo := img.get_height()
	var chao := -1
	var lataria := -1
	for y in img.get_height():
		for x in img.get_width():
			var p := img.get_pixel(x, y)
			if p.a8 == 0:
				continue
			topo = mini(topo, y)
			chao = maxi(chao, y)
			if cores.has(p.to_rgba32()):
				lataria = maxi(lataria, y)
	var altura := chao - topo + 1
	var abaixo := float(chao - lataria) / altura
	assert_lte(abaixo, MAX_ABAIXO_DA_LATARIA, "%s: pneu à mostra demais (%d de %d px)" % [id, chao - lataria, altura])
	assert_gte(abaixo, MIN_ABAIXO_DA_LATARIA, "%s: o pneu precisa continuar visível" % id)
