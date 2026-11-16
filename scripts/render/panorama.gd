class_name Panorama
extends RefCounted
## Fundo em panorama (pistas/05): uma camada que dá uma volta inteira por volta da pista. A
## coluna da textura no meio da tela depende só de onde a câmera está — o giro acumulado das
## curvas até ali, dividido pelo giro da volta inteira (como no TrackMap) —, então um marco
## desenhado numa coluna aparece sempre no mesmo trecho, volta após volta. Puro.


## Giro acumulado no começo de cada segmento (e, no fim, o da volta inteira).
static func turns(track: TrackData) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(track.segments.size() + 1)
	var total := 0.0
	for i in track.segments.size():
		out[i] = total
		total += track.segments[i].curve
	out[track.segments.size()] = total
	return out


## Fração da volta de giro (0..1) a `track_z_m` metros (dando a volta na linha).
static func fraction(turns_at: PackedFloat32Array, track: TrackData, track_z_m: float) -> float:
	var total := turns_at[turns_at.size() - 1]
	if absf(total) < 1e-6:
		return 0.0
	var z := fposmod(track_z_m, track.length_m()) / TrackData.SEGMENT_LENGTH_M
	var i := mini(floori(z), track.segments.size() - 1)
	var c := turns_at[i] + track.segments[i].curve * (z - i)
	return fposmod(c / total, 1.0)


## Deslocamento (scroll) de uma camada de `width_px` de largura: a coluna
## `width_px * fraction` fica no meio da tela (x de tela = coluna + deslocamento - largura·k).
static func scroll_px(turns_at: PackedFloat32Array, track: TrackData, track_z_m: float, width_px: int) -> float:
	return -roundf(width_px * fraction(turns_at, track, track_z_m))
