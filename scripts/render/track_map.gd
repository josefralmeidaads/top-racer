class_name TrackMap
extends RefCounted
## Mapa da pista visto de cima (tela de local; o mini-mapa do HUD usa o mesmo), calculado
## das curvas da TrackData: cada segmento vira um passo de 5 m, girando pela curva dele;
## o giro total vira uma volta inteira e o pequeno erro de fechamento é distribuído pelo
## caminho. Puro.


## Um ponto por segmento mais o de chegada (igual ao primeiro), ajustados a `rect`
## mantendo a proporção. O primeiro é a linha de chegada; y cresce para baixo.
static func points(track: TrackData, rect: Rect2) -> PackedVector2Array:
	var n := track.segments.size()
	var total := 0.0
	for seg in track.segments:
		total += seg.curve
	var k := TAU / total if absf(total) > 1e-6 else 0.0
	var raw := PackedVector2Array()
	var p := Vector2.ZERO
	# a reta de largada sobe na tela
	var heading := -PI / 2.0
	raw.append(p)
	for seg in track.segments:
		heading += seg.curve * k
		p += Vector2.from_angle(heading) * TrackData.SEGMENT_LENGTH_M
		raw.append(p)
	var gap := raw[n] - raw[0]
	for i in raw.size():
		raw[i] -= gap * (float(i) / n)
	var box := Rect2(raw[0], Vector2.ZERO)
	for q in raw:
		box = box.expand(q)
	var scale := minf(rect.size.x / maxf(box.size.x, 1e-6), rect.size.y / maxf(box.size.y, 1e-6))
	var offset := rect.position + (rect.size - box.size * scale) / 2.0
	var out := PackedVector2Array()
	for q in raw:
		out.append(offset + (q - box.position) * scale)
	return out


## Onde fica no mapa (`pts` de points()) quem está a `track_z_m` metros (dando a volta).
static func point_at(pts: PackedVector2Array, track: TrackData, track_z_m: float) -> Vector2:
	var z := fposmod(track_z_m, track.length_m()) / TrackData.SEGMENT_LENGTH_M
	var i := floori(z)
	return pts[i].lerp(pts[i + 1], z - i)
