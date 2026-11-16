extends GutTest
## Bug do usuário (2026-11-16): "a pista treme nas curvas". Medido: a borda da pista, no meio da
## distância, ia e voltava 1 px (100+ inversões em 349 quadros; no Top Gear original, 0). O
## desvio da curva era medido a partir do começo do segmento da câmera, não da câmera: a cada
## 5 m as linhas de longe pulavam para o lado. Agora o desvio é ancorado na posição da câmera e
## um ponto fixo da pista anda liso ao cruzar a divisa entre segmentos.

const SIZE := Vector2i(256, 112)


func _far_x_of(track: TrackData, cam_z: float, index: int) -> float:
	var settings: RoadViewSettings = load("res://resources/road_view_padrao.tres")
	var proj := RoadProjection.new(settings, SIZE)
	var cam := RoadCamera.new()
	cam.z_m = cam_z
	var strips: Array[RoadStrip] = []
	var n := proj.build_strips(track, cam, strips)
	for k in n:
		if strips[k].index == index:
			return strips[k].far.x
	return NAN


func test_ponto_fixo_nao_pula_na_divisa_dos_segmentos() -> void:
	for curve: float in [2.5, -1.8, 3.0]:
		var track := TrackBuilder.new().add_straight(10).add_curve(4, 120, 4, curve).build()
		var alvo := 40 # segmento lá na frente, dentro da curva
		var seg := TrackData.SEGMENT_LENGTH_M
		for base: int in [16, 17, 18]:
			var antes := _far_x_of(track, base * seg - 0.001, alvo)
			var depois := _far_x_of(track, base * seg + 0.001, alvo)
			assert_almost_eq(depois, antes, 0.05, "curva %.1f, divisa do segmento %d: sem pulo" % [curve, base])


func test_ponto_fixo_anda_sempre_para_o_mesmo_lado_na_curva() -> void:
	var track := TrackBuilder.new().add_straight(10).add_curve(4, 120, 4, 2.5).build()
	var seg := TrackData.SEGMENT_LENGTH_M
	var last := _far_x_of(track, 16 * seg, 40)
	var sentido := 0.0
	var z := 16 * seg + 0.25
	while z < 19 * seg:
		var x := _far_x_of(track, z, 40)
		var d := x - last
		if absf(d) > 1e-4:
			if sentido == 0.0:
				sentido = signf(d)
			assert_eq(signf(d), sentido, "sem ir e voltar (z = %.2f)" % z)
		last = x
		z += 0.25
