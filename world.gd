# Generación procedural, chunks y mallas
extends Node3D
const S = 16
const H = 48
const SEA = 14
const RADIUS = 3
const WATER = 10
const BEDROCK = 11
const COLORS = ["000000", "79c96b", "a4785a", "8b86a5", "e3c478", "7d5368", "359b80", "d4975a", "c6585f", "f5b83e", "3b9fd1", "322e47"]
const DIRS = [Vector3i(1,0,0), Vector3i(-1,0,0), Vector3i(0,1,0), Vector3i(0,-1,0), Vector3i(0,0,1), Vector3i(0,0,-1)]
const SHADE = [0.82, 0.82, 1.0, 0.55, 0.91, 0.73]
var noise := FastNoiseLite.new()
var blocks := {}
var meshes := {}
var edits: Dictionary
var material := StandardMaterial3D.new()

func setup(data):
	noise.seed = str(data.seed).hash()
	noise.frequency = 0.015
	edits = data.edits
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	material.vertex_color_is_srgb = true

func height(x: int, z: int) -> int:
	return clampi(int(17 + noise.get_noise_2d(x, z) * 26), 3, H - 9)

func chunk(c: Vector2i) -> PackedByteArray:
	if blocks.has(c):
		return blocks[c]
	var d = PackedByteArray()
	d.resize(S * S * H)
	for x in S:
		for z in S:
			var wx = c.x * S + x
			var wz = c.y * S + z
			var h = height(wx, wz)
			for y in maxi(h, SEA) + 1:
				var id = 3
				if y == 0: id = BEDROCK
				elif y > h: id = WATER
				elif y >= h - 3: id = 4 if h <= SEA + 1 else (1 if y == h else 2)
				d[x + z * S + y * S * S] = id
			# Árboles dentro del chunk
			if x > 1 and x < 14 and z > 1 and z < 14 and h > SEA + 1 and posmod(hash(Vector2i(wx, wz)), 70) == 0:
				for a in range(-2, 3):
					for b in range(-2, 3):
						for k in range(3, 7):
							if a * a + b * b + (k - 4) * (k - 4) < 6:
								d[x + a + (z + b) * S + (h + k) * S * S] = 6
				for k in range(1, 5):
					d[x + z * S + (h + k) * S * S] = 5
	var changed = edits.get("%d,%d" % [c.x, c.y], {})
	for i in changed:
		d[int(i)] = int(changed[i])
	blocks[c] = d
	return d

func to_chunk(x: int, z: int) -> Vector2i:
	return Vector2i(floori(x / float(S)), floori(z / float(S)))

func get_block(p: Vector3i) -> int:
	if p.y < 0: return BEDROCK
	if p.y >= H: return 0
	var c = to_chunk(p.x, p.z)
	return chunk(c)[p.x - c.x * S + (p.z - c.y * S) * S + p.y * S * S]

func set_block(p: Vector3i, id: int):
	if p.y < 1 or p.y >= H: return
	var c = to_chunk(p.x, p.z)
	var i = p.x - c.x * S + (p.z - c.y * S) * S + p.y * S * S
	var d = chunk(c)
	d[i] = id
	blocks[c] = d
	var key = "%d,%d" % [c.x, c.y]
	if not edits.has(key): edits[key] = {}
	edits[key][str(i)] = id
	var near = {}
	for off in [Vector2i(0,0), Vector2i(1,0), Vector2i(-1,0), Vector2i(0,1), Vector2i(0,-1)]:
		near[to_chunk(p.x + off.x, p.z + off.y)] = true
	for n in near:
		if meshes.has(n): build(n)

func build(c: Vector2i):
	var d = chunk(c)
	var verts = PackedVector3Array()
	var cols = PackedColorArray()
	for i in d.size():
		var id = d[i]
		if id == 0: continue
		var p = Vector3i(i % S, i / (S * S), (i / S) % S)
		var wp = p + Vector3i(c.x * S, 0, c.y * S)
		for f in 6:
			var n: Vector3i = DIRS[f]
			var nb = get_block(wp + n)
			if nb != 0 and (nb != WATER or id == WATER): continue
			var ax = 0 if n.x != 0 else (1 if n.y != 0 else 2)
			var q = []
			for uv in [[0,0], [1,0], [1,1], [0,1]]:
				var v = Vector3(p)
				if n[ax] > 0: v[ax] += 1
				v[(ax + 1) % 3] += uv[0]
				v[(ax + 2) % 3] += uv[1]
				q.append(v)
			var col = Color(COLORS[id]) * SHADE[f]
			col.a = 1.0
			for k in ([0,2,1,0,3,2] if n[ax] > 0 else [0,1,2,0,2,3]):
				verts.append(q[k])
				cols.append(col)
	if meshes.has(c): meshes[c].queue_free()
	var mi = MeshInstance3D.new()
	if verts.size() > 0:
		var arrays = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_COLOR] = cols
		var m = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		m.surface_set_material(0, material)
		mi.mesh = m
	mi.position = Vector3(c.x * S, 0, c.y * S)
	add_child(mi)
	meshes[c] = mi

# Un chunk por fotograma; descarga los lejanos
func stream(pos: Vector3):
	var center = to_chunk(floori(pos.x), floori(pos.z))
	for c in meshes.keys():
		if maxi(absi(c.x - center.x), absi(c.y - center.y)) > RADIUS + 1:
			meshes[c].queue_free()
			meshes.erase(c)
			blocks.erase(c)
	for r in RADIUS + 1:
		for x in range(-r, r + 1):
			for z in range(-r, r + 1):
				var c = center + Vector2i(x, z)
				if not meshes.has(c):
					build(c)
					return
