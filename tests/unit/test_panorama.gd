extends GutTest
## Pistas/05: camada de fundo em panorama. Ela dá uma volta inteira por volta da pista: a
## coluna da textura no meio da tela depende só de onde a câmera está (o giro acumulado das
## curvas até ali, como no TrackMap), então os marcos do Rio (Pão de Açúcar, Cristo) aparecem
## sempre no mesmo trecho, volta após volta.

const SCREEN_W := 256

var rio: TrackData


func before_each() -> void:
	rio = RioTrack.build()


func test_giro_comeca_em_zero_e_da_a_volta() -> void:
	var turns := Panorama.turns(rio)
	assert_eq(turns.size(), rio.segments.size() + 1)
	assert_almost_eq(Panorama.fraction(turns, rio, 0.0), 0.0, 1e-6, "na linha de chegada")
	assert_almost_eq(Panorama.fraction(turns, rio, rio.length_m()), 0.0, 1e-6, "dá a volta")
	assert_almost_eq(Panorama.fraction(turns, rio, rio.length_m() * 3.0 + 7.5),
		Panorama.fraction(turns, rio, 7.5), 1e-6, "igual em toda volta")


func test_reta_nao_gira_e_curva_a_direita_avanca() -> void:
	var turns := Panorama.turns(rio)
	var seg := TrackData.SEGMENT_LENGTH_M
	var a := Panorama.fraction(turns, rio, RioTrack.SEAFRONT.x * seg)
	var b := Panorama.fraction(turns, rio, (RioTrack.SEAFRONT.y + 0.9) * seg)
	assert_almost_eq(a, b, 1e-6, "na reta da orla o fundo fica parado")
	assert_gt(a, 0.0, "a curva à direita antes da orla girou o fundo")
	assert_lt(a, 1.0)


func test_dentro_do_segmento_interpola() -> void:
	var turns := Panorama.turns(rio)
	var i := 60 # na curva à direita para a orla
	var z := (i + 0.5) * TrackData.SEGMENT_LENGTH_M
	var meio := Panorama.fraction(turns, rio, z)
	var antes := Panorama.fraction(turns, rio, i * TrackData.SEGMENT_LENGTH_M)
	var depois := Panorama.fraction(turns, rio, (i + 1) * TrackData.SEGMENT_LENGTH_M)
	assert_almost_eq(meio, (antes + depois) / 2.0, 1e-6)


func test_deslocamento_da_camada_poe_a_coluna_no_meio_da_tela() -> void:
	var turns := Panorama.turns(rio)
	var z := 300.0 * TrackData.SEGMENT_LENGTH_M
	var w := 512
	var s := Panorama.scroll_px(turns, rio, z, w)
	assert_eq(posmod(roundi(SCREEN_W / 2.0 - s), w), posmod(roundi(SCREEN_W / 2.0 + w * Panorama.fraction(turns, rio, z)), w))


func test_pista_sem_curva_nao_gira() -> void:
	var reta := TrackBuilder.new().add_straight(10).build()
	var turns := Panorama.turns(reta)
	assert_eq(Panorama.fraction(turns, reta, 23.0), 0.0)


## Os marcos do Rio ficam na camada distante e aparecem onde a spec pede.
func test_pao_de_acucar_na_orla_e_cristo_nos_morros() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	var layer: BackdropLayer = null
	for b in theme.backdrops:
		if b.landmarks.has(&"pao_de_acucar"):
			layer = b
	assert_not_null(layer, "uma camada com o Pão de Açúcar")
	if layer == null:
		return
	assert_true(layer.panorama, "a camada dos marcos é panorama")
	assert_true(layer.landmarks.has(&"cristo"))
	var turns := Panorama.turns(rio)
	var w := layer.texture.get_width()
	var seg := TrackData.SEGMENT_LENGTH_M
	var orla := (RioTrack.SEAFRONT.x + RioTrack.SEAFRONT.y) / 2.0 * seg
	_assert_in_view(layer, turns, orla, &"pao_de_acucar", "Pão de Açúcar à frente na reta da orla")
	_assert_in_view(layer, turns, (RioTrack.HILLTOP.x + RioTrack.HILLTOP.y) / 2.0 * seg, &"cristo",
		"Cristo no trecho dos morros")
	var img := layer.texture.get_image()
	for key: StringName in [&"pao_de_acucar", &"cristo"]:
		var col: int = layer.landmarks[key]
		var opaque := 0
		for y in img.get_height():
			if img.get_pixel(posmod(col, w), y).a > 0.5:
				opaque += 1
		assert_gt(opaque, 10, "%s desenhado na coluna %d" % [key, col])


## A coluna do marco aparece entre o mini-mapa e o conta-giros (x de 48 a 168).
func _assert_in_view(layer: BackdropLayer, turns: PackedFloat32Array, z: float, key: StringName, msg: String) -> void:
	var w := layer.texture.get_width()
	var s := Panorama.scroll_px(turns, rio, z, w)
	var x := posmod(roundi(layer.landmarks[key] + s), w)
	assert_between(x, 48, 168, msg)


func test_camadas_panorama_emendam_na_volta() -> void:
	var theme := TrackCatalog.def(&"rio").theme
	var panoramas := 0
	for b in theme.backdrops:
		if b.panorama:
			panoramas += 1
			assert_gte(b.texture.get_width(), SCREEN_W * 2, "o marco não se repete na mesma tela")
	assert_gte(panoramas, 2, "marcos e morros/orla presos ao traçado")
