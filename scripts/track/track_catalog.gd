class_name TrackCatalog
extends RefCounted
## Catálogo das pistas jogáveis (pistas/01), na ordem da troca de prévia (F3). Uma pista
## desconhecida cai na primeira (Las Vegas).

const PATHS: Array[String] = [
	"res://resources/tracks/las_vegas.tres",
	"res://resources/tracks/rio.tres",
]


static func ids() -> Array[StringName]:
	var out: Array[StringName] = []
	for p in PATHS:
		out.append(StringName(p.get_file().get_basename()))
	return out


static func def(id: StringName) -> TrackDef:
	var k := ids().find(id)
	return load(PATHS[maxi(k, 0)])


## A pista seguinte na troca de prévia (depois da última, a primeira).
static func next_id(id: StringName) -> StringName:
	var list := ids()
	var k := list.find(id)
	return list[(k + 1) % list.size()] if k >= 0 else list[0]
