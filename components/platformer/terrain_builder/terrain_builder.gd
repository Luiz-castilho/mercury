class_name TerrainBuilder
extends RefCounted
## Converte o mapa ASCII da fase em células do TileMapLayer (escolhendo o tile certo pelas bordas expostas)
## e devolve o que não é tile: início, chegada, recursos e zonas de perigo.
##
## O atlas segue a convenção de tools/art/gen_tiles.py:
##   terreno: coluna = material*4 + máscara%4, linha = máscara/4  (máscara: topo=1 direita=2 baixo=4 esquerda=8 EXPOSTOS)
##   linha 4: variações do miolo | linha 5: plataformas finas | linha 6: espinhos

const TILE := 64
const SOLID := "#DCM"
const MATERIALS := {"#": 0, "D": 1, "C": 2, "M": 3}
const PLATFORMS := {"-": 0, "~": 1, "=": 2}


static func cell(map: Array, x: int, y: int) -> String:
	if y < 0 or y >= map.size():
		return "#"                       # fora do mapa conta como rocha: sem contorno nas bordas do mundo
	var row: String = map[y]
	if x < 0 or x >= row.length():
		return "#"
	return row[x]


static func is_solid(map: Array, x: int, y: int) -> bool:
	return SOLID.contains(cell(map, x, y))


static func cell_center(x: int, y: int) -> Vector2:
	return Vector2((x + 0.5) * TILE, (y + 0.5) * TILE)


static func build(map: Array, layer: TileMapLayer) -> Dictionary:
	layer.clear()
	var info := {
		"start": Vector2(TILE * 3, TILE * 3),
		"goal": Vector2.ZERO,
		"pickups": [],
		"enemies": [],
		"vents": [],
		"anchors": [],
		"hearts": [],
		"flyers": [],
		"bosses": [],
		"hazards": [],
		"size": Vector2i(String(map[0]).length(), map.size()),
	}
	for y in map.size():
		var row: String = map[y]
		for x in row.length():
			var c := row[x]
			var pos := Vector2i(x, y)
			if MATERIALS.has(c):
				layer.set_cell(pos, 0, _terrain_atlas(map, x, y, MATERIALS[c]))
			elif PLATFORMS.has(c):
				var idx := 0
				if cell(map, x - 1, y) == c:
					idx += 1
				if cell(map, x + 1, y) == c:
					idx += 2
				layer.set_cell(pos, 0, Vector2i(PLATFORMS[c] * 4 + idx, 5))
			elif c == "^" or c == "v":
				var v := posmod(hash(Vector3i(x, y, 9)), 3)
				layer.set_cell(pos, 0, Vector2i(v if c == "^" else 3 + v, 6))
			elif c == "P":
				# pés encostam no chão da célula de baixo (o corpo tem 100 px de altura)
				info["start"] = Vector2((x + 0.5) * TILE, (y + 1) * TILE - 51.0)
			elif c == "G":
				info["goal"] = cell_center(x, y)
			elif c == "B":
				info["bosses"].append(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 112.0))
			elif c == "F":
				info["flyers"].append(cell_center(x, y))
			elif c == "h":
				info["hearts"].append(cell_center(x, y))
			elif c == "g":
				info["anchors"].append(cell_center(x, y))
			elif c == "V":
				info["vents"].append(Vector2((x + 0.5) * TILE, (y + 1) * TILE))
			elif c == "E":
				info["enemies"].append(Vector2((x + 0.5) * TILE, (y + 1) * TILE - 56.0))
			elif c == "r":
				info["pickups"].append(cell_center(x, y))
	info["hazards"] = _hazard_rects(map)
	return info


static func _terrain_atlas(map: Array, x: int, y: int, material: int) -> Vector2i:
	var mask := 0
	if not is_solid(map, x, y - 1):
		mask |= 1
	if not is_solid(map, x + 1, y):
		mask |= 2
	if not is_solid(map, x, y + 1):
		mask |= 4
	if not is_solid(map, x - 1, y):
		mask |= 8
	if mask == 0:
		var v := posmod(hash(Vector3i(x, y, material)), 4)
		return Vector2i(material * 4, 0) if v == 0 else Vector2i(material * 4 + v - 1, 4)
	return Vector2i(material * 4 + mask % 4, mask >> 2)


## Junta espinhos vizinhos na mesma linha num retângulo só (menos nós de colisão).
static func _hazard_rects(map: Array) -> Array:
	var rects: Array = []
	for y in map.size():
		var row: String = map[y]
		var x := 0
		while x < row.length():
			var c := row[x]
			if c == "^" or c == "v":
				var x0 := x
				while x < row.length() and row[x] == c:
					x += 1
				var width := (x - x0) * TILE - 12.0
				var top := y * TILE + TILE - 36.0 if c == "^" else y * TILE + 4.0
				rects.append(Rect2(x0 * TILE + 6.0, top, width, 32.0))
			else:
				x += 1
	return rects
