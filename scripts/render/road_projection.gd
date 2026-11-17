class_name RoadProjection
extends RefCounted
## Projeção pseudo-3D da pista (ADR-0001, skill pseudo3d-road). Funções puras: recebe a
## TrackData e a câmera e devolve os segmentos visíveis na tela, de perto para longe.
## A curva sai do deslocamento acumulado (x += dx; dx += curva) e o morro esconde o que
## vem depois do topo (clipping por max_y).

var settings: RoadViewSettings
## Área de jogo desta metade de tela (256×112 com a tela dividida, ADR-0005).
var view_size: Vector2i


func _init(view_settings: RoadViewSettings, size: Vector2i) -> void:
	settings = view_settings
	view_size = size


## Pixels por metro a 1 m da câmera (o mesmo nos dois eixos: pixel quadrado).
func focal_px() -> float:
	return view_size.x / 2.0 * settings.camera_depth()


func horizon_y() -> float:
	return view_size.y * settings.horizon_ratio


## Projeta um ponto relativo à câmera (metros; `cz_m` > 0 à frente).
## Devolve (x na tela, y na tela, pixels por metro naquela distância).
func project(cx_m: float, cy_m: float, cz_m: float) -> Vector3:
	var scale := focal_px() / cz_m
	return Vector3(view_size.x / 2.0 + scale * cx_m, horizon_y() - scale * cy_m, scale)


## Preenche `out` com os segmentos visíveis (de perto para longe) e devolve quantos.
## Os RoadStrip de `out` são reaproveitados; a lista só cresce até o maior número visto.
func build_strips(track: TrackData, camera: RoadCamera, out: Array[RoadStrip]) -> int:
	var segments := track.segments
	var n := segments.size()
	var seg_len := TrackData.SEGMENT_LENGTH_M
	var cam_z := fposmod(camera.z_m, track.length_m())
	var base := floori(cam_z / seg_len)
	var frac := cam_z / seg_len - base
	var cam_y := ground_height_at(track, cam_z + camera.height_ref_ahead_m) + settings.camera_height_m
	var cam_x := camera.x * settings.road_half_width_m
	var k := settings.curve_m_per_unit
	var half_w := settings.road_half_width_m
	# Curva ancorada na câmera (bug do usuário, 2026-11-16: a pista tremia nas curvas). O
	# desvio começa no início do segmento da câmera, que fica `frac` atrás dela; com só o dx
	# parcial (-curva·frac), a câmera ficava fora do zero e, a cada divisa de segmento, todas as
	# linhas de longe pulavam para o lado. x0 = curva·k·frac² põe a câmera em x = 0 e deixa a
	# pista contínua ao cruzar a divisa.
	var x := segments[base].curve * k * frac * frac
	var dx := -segments[base].curve * k * frac
	var max_y := float(view_size.y)
	var count := 0
	for step in settings.draw_segments:
		var i := (base + step) % n
		var z1 := (base + step) * seg_len - cam_z
		var z2 := z1 + seg_len
		var y1 := _elevation_near(segments, i) - cam_y
		var y2 := segments[i].elevation_m - cam_y
		var x1 := x - cam_x
		var x2 := x + dx - cam_x
		x += dx
		dx += segments[i].curve * k
		if z2 <= settings.near_m:
			continue
		if z1 < settings.near_m:
			var t := (settings.near_m - z1) / seg_len
			x1 = lerpf(x1, x2, t)
			y1 = lerpf(y1, y2, t)
			z1 = settings.near_m
		var p1 := project(x1, y1, z1)
		var p2 := project(x2, y2, z2)
		if p2.y >= p1.y or p2.y >= max_y:
			continue
		if count == out.size():
			out.append(RoadStrip.new())
		var strip := out[count]
		strip.index = i
		strip.near = Vector3(p1.x, p1.y, p1.z * half_w)
		strip.far = Vector3(p2.x, p2.y, p2.z * half_w)
		strip.near_scale = p1.z
		strip.clip_y = max_y
		strip.near_z_m = cam_z + z1
		strip.far_z_m = cam_z + z2
		max_y = p2.y
		count += 1
	return count


## Ponto da pista `ahead_m` metros à frente da câmera, mesmo escondido atrás de um morro
## (pistas/08: a boca do túnel atrás da crista): (centro x, linha do chão, meia largura em px),
## com a curva acumulada exatamente como em build_strips.
func point_ahead(track: TrackData, camera: RoadCamera, ahead_m: float) -> Vector3:
	var segments := track.segments
	var n := segments.size()
	var seg_len := TrackData.SEGMENT_LENGTH_M
	var cam_z := fposmod(camera.z_m, track.length_m())
	var base := floori(cam_z / seg_len)
	var frac := cam_z / seg_len - base
	var cam_y := ground_height_at(track, cam_z + camera.height_ref_ahead_m) + settings.camera_height_m
	var cam_x := camera.x * settings.road_half_width_m
	var k := settings.curve_m_per_unit
	var x := segments[base].curve * k * frac * frac
	var dx := -segments[base].curve * k * frac
	for step in n:
		var i := (base + step) % n
		var z1 := (base + step) * seg_len - cam_z
		if ahead_m < z1 + seg_len:
			var t := clampf((ahead_m - z1) / seg_len, 0.0, 1.0)
			var px := lerpf(x - cam_x, x + dx - cam_x, t)
			var p := project(px, ground_height_at(track, cam_z + ahead_m) - cam_y, ahead_m)
			return Vector3(p.x, p.y, p.z * settings.road_half_width_m)
		x += dx
		dx += segments[i].curve * k
	return Vector3.ZERO


## Linha da tela do chão `ahead_m` metros à frente da `camera`, seguindo os morros (o pé
## do carro do jogador fica aqui; com `height_ref_ahead_m` no carro, a linha é fixa).
func ground_y_ahead(track: TrackData, camera: RoadCamera, ahead_m: float) -> float:
	var cam_y := ground_height_at(track, camera.z_m + camera.height_ref_ahead_m) + settings.camera_height_m
	return project(0.0, ground_height_at(track, camera.z_m + ahead_m) - cam_y, ahead_m).y


## Altura do chão na distância `track_z_m` (dando a volta), interpolada dentro do segmento.
static func ground_height_at(track: TrackData, track_z_m: float) -> float:
	var z := fposmod(track_z_m, track.length_m())
	var i := floori(z / TrackData.SEGMENT_LENGTH_M)
	var frac := z / TrackData.SEGMENT_LENGTH_M - i
	return lerpf(_elevation_near(track.segments, i), track.segments[i].elevation_m, frac)


## Altura da borda de perto do segmento `i` = borda de longe do anterior.
static func _elevation_near(segments: Array[SegmentData], i: int) -> float:
	return segments[posmod(i - 1, segments.size())].elevation_m
