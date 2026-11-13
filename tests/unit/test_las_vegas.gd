extends GutTest
## Pista Las Vegas (EUA), tema deserto: dados fixos do original (análise §10, ADR-0002)
## e traçado recriado por nós (Q19).

## Placas de curva: 3 placas em até 20 segmentos (100 m) antes da curva.
const ANTECEDENCIA_PLACA := 20
const PLACAS_POR_CURVA := 3
## Curvas suaves: no original o rival não cai abaixo de ~158 km/h aqui (telemetria t00).
const CURVA_MAXIMA := 2.5
## Placa de entrada do pit (história 15): à direita, até 100 m antes da entrada.
const ANTECEDENCIA_PLACA_PIT := 20

var pista: TrackData


func before_each() -> void:
	pista = LasVegasTrack.build()


func test_identidade_e_dados_do_original() -> void:
	assert_eq(pista.display_name, "Las Vegas")
	assert_eq(pista.country, "EUA")
	assert_eq(pista.theme, &"desert")
	assert_eq(pista.laps, 3)
	assert_almost_eq(pista.length_m(), 1200.0, 0.001, "1,20 km por volta")


func test_comprimento_bate_com_segmentos_vezes_tamanho() -> void:
	assert_almost_eq(pista.length_m(), pista.segments.size() * TrackData.SEGMENT_LENGTH_M, 0.001)


func test_volta_fecha_na_linha_sem_degrau() -> void:
	assert_eq(pista.segment_index_at(pista.length_m()), 0, "depois da linha vem o segmento 0")
	assert_almost_eq(pista.segments[-1].elevation_m, 0.0, 0.001, "chega à linha na altura em que largou")
	assert_eq(pista.segments[0].curve, 0.0, "larga numa reta")
	assert_eq(pista.segments[-1].curve, 0.0, "chega à linha numa reta")


func test_pit_lane_na_reta_principal_entre_entrada_e_saida() -> void:
	assert_gt(pista.pit_entry_segment, -1, "tem pit")
	assert_lt(pista.pit_entry_segment, pista.pit_exit_segment)
	for i in pista.segments.size():
		var segmento := pista.segments[i]
		var no_pit: bool = i >= pista.pit_entry_segment and i <= pista.pit_exit_segment
		if no_pit:
			assert_eq(segmento.surface, SegmentData.Surface.PIT, "segmento %d é pit" % i)
			assert_eq(segmento.curve, 0.0, "pit fica na reta (segmento %d)" % i)
		else:
			assert_eq(segmento.surface, SegmentData.Surface.ROAD, "segmento %d não é pit" % i)


func test_tem_curvas_para_os_dois_lados_e_um_morro() -> void:
	var direita := false
	var esquerda := false
	var mais_alto := 0.0
	for s in pista.segments:
		direita = direita or s.curve > 0.0
		esquerda = esquerda or s.curve < 0.0
		mais_alto = maxf(mais_alto, s.elevation_m)
	assert_true(direita, "curva à direita")
	assert_true(esquerda, "curva à esquerda")
	assert_gt(mais_alto, 10.0, "um morro de mais de 10 m")


func test_cada_curva_tem_placas_antes_do_lado_de_fora() -> void:
	var n := pista.segments.size()
	var curvas := 0
	for i in n:
		if not pista.is_curve_start(i):
			continue
		curvas += 1
		var agora := pista.segments[i].curve
		var tipo := RoadsideObject.CURVE_SIGN_RIGHT if agora > 0.0 else RoadsideObject.CURVE_SIGN_LEFT
		var placas := 0
		for k in range(1, ANTECEDENCIA_PLACA + 1):
			for obj in pista.segments[posmod(i - k, n)].objects:
				# Lado de fora da curva: à esquerda numa curva à direita, e vice-versa.
				if obj.kind == tipo and signf(obj.offset) == -signf(agora):
					placas += 1
		assert_eq(placas, PLACAS_POR_CURVA, "placas %s antes da curva que começa no segmento %d" % [tipo, i])
	assert_eq(curvas, 4, "3 curvas à direita e a contracurva à esquerda")


func test_curvas_sao_suaves() -> void:
	for i in pista.segments.size():
		assert_lte(absf(pista.segments[i].curve), CURVA_MAXIMA, "força da curva no segmento %d" % i)


func test_placa_de_entrada_do_pit_a_direita_antes_da_entrada() -> void:
	var n := pista.segments.size()
	var placas := 0
	for k in range(1, ANTECEDENCIA_PLACA_PIT + 1):
		var segmento := pista.segments[posmod(pista.pit_entry_segment - k, n)]
		for obj in segmento.objects:
			if obj.kind == RoadsideObject.PIT_SIGN:
				assert_gt(obj.offset, 1.0, "placa do pit à direita, fora do asfalto")
				placas += 1
	assert_eq(placas, 1, "uma placa PITS antes da entrada do pit")


func test_cactos_dos_dois_lados_fora_do_asfalto_e_longe_do_pit() -> void:
	var cactos_esq := 0
	var cactos_dir := 0
	for i in pista.segments.size():
		var segmento := pista.segments[i]
		for obj in segmento.objects:
			assert_gt(absf(obj.offset), 1.0, "%s no segmento %d fora do asfalto" % [obj.kind, i])
			if segmento.surface == SegmentData.Surface.PIT:
				assert_lt(obj.offset, 0.0, "nada do lado direito no pit lane (segmento %d)" % i)
			if obj.kind == RoadsideObject.CACTUS:
				if obj.offset < 0.0:
					cactos_esq += 1
				else:
					cactos_dir += 1
	assert_gt(cactos_esq, 10)
	assert_gt(cactos_dir, 10)


func test_montagem_e_deterministica() -> void:
	var outra := LasVegasTrack.build()
	assert_eq(outra.segments.size(), pista.segments.size())
	for i in pista.segments.size():
		var a := pista.segments[i]
		var b := outra.segments[i]
		assert_eq(a.objects.size(), b.objects.size(), "mesmos objetos no segmento %d" % i)
		for j in mini(a.objects.size(), b.objects.size()):
			assert_eq(a.objects[j].kind, b.objects[j].kind)
			assert_eq(a.objects[j].offset, b.objects[j].offset)
