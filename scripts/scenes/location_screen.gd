class_name LocationScreen
extends CanvasLayer
## Tela de local antes da largada (ticket 09): cidade e país, mapa da pista, distância por
## volta, recorde e voltas, com o fundo do tema. Desenho nosso (a ordem das informações é a
## do original; o visual, não). Acelerar pula (a corrida cuida disso).

@onready var _city: Label = %City
@onready var _country: Label = %Country
@onready var _map: TrackMapView = %Map
@onready var _distance: Label = %Distance
@onready var _record: Label = %Record
@onready var _laps: Label = %Laps
@onready var _hint: Label = %Hint


## Mostra a pista; `record_s` = tempo recorde da corrida (0 = ainda não há).
func show_track(track: TrackData, record_s: float = 0.0) -> void:
	_city.text = track.display_name.to_upper()
	_country.text = track.country.to_upper()
	_map.set_track(track)
	_distance.text = ("%.2f KM" % (track.length_m() / 1000.0)).replace(".", ",")
	_record.text = RaceFlow.clock(record_s) if record_s > 0.0 else "-'--\"--"
	_laps.text = str(track.laps)


func map_points() -> PackedVector2Array:
	return _map.points()


## Todo o texto da tela (testes).
func all_text() -> String:
	var out := PackedStringArray()
	for label in find_children("*", "Label", true, false):
		out.append((label as Label).text)
	return " ".join(out)


func _on_blink_timeout() -> void:
	_hint.visible = not _hint.visible
