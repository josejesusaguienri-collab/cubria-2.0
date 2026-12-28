# Movimiento, colisiones, extracción y colocación
extends Node3D
var world
var camera := Camera3D.new()
var yaw := 0.0
var pitch := -0.3
var vy := 0.0
var grounded := false
var move := Vector2.ZERO
var jumping := false
var mining := false
var progress := 0.0
var target := Vector3i.ZERO
var selected := 0

func _ready():
	camera.fov = 75
	camera.position.y = 1.62
	add_child(camera)

func restore(p: Array):
	if p.size() == 5:
		position = Vector3(p[0], p[1], p[2])
		yaw = p[3]
		pitch = p[4]
	else:
		position = Vector3(8.5, maxi(world.height(8, 8), world.SEA) + 8, 8.5)

func solid(p: Vector3) -> bool:
	var b = world.get_block(Vector3i(p.floor()))
	return b != 0 and b != world.WATER

func hits(p: Vector3) -> bool:
	for x in [-0.3, 0.3]:
		for z in [-0.3, 0.3]:
			for y in [0.0, 0.9, 1.79]:
				if solid(p + Vector3(x, y, z)): return true
	return false

func look(delta: Vector2):
	yaw -= delta.x * 0.005
	pitch = clampf(pitch - delta.y * 0.005, -1.55, 1.55)

func aim() -> Dictionary:
	var dir = -camera.global_transform.basis.z
	var prev = null
	for i in 100:
		var p = Vector3i((camera.global_position + dir * i * 0.05).floor())
		var b = world.get_block(p)
		if b != 0 and b != world.WATER:
			return {"pos": p, "prev": prev, "id": b}
		prev = p
	return {}

func place():
	var hit = aim()
	if hit.is_empty() or hit.prev == null: return
	var cell = AABB(Vector3(hit.prev), Vector3.ONE)
	if cell.intersects(AABB(position - Vector3(0.3, 0, 0.3), Vector3(0.6, 1.8, 0.6))): return
	world.set_block(hit.prev, selected + 1)

func _process(delta):
	var dt = minf(delta, 0.05)
	world.stream(position)
	rotation.y = yaw
	camera.rotation.x = pitch
	if hits(position):
		position.y += 1.0
		return
	var swim = world.get_block(Vector3i((position + Vector3(0, 0.6, 0)).floor())) == world.WATER
	var step = Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw) * (2.6 if swim else 4.3) * dt
	if not hits(position + Vector3(step.x, 0, 0)): position.x += step.x
	if not hits(position + Vector3(0, 0, step.z)): position.z += step.z
	if swim:
		vy = 3.5 if jumping else maxf(vy - 8.0 * dt, -2.5)
	else:
		if jumping and grounded: vy = 8.4
		vy = maxf(vy - 26.0 * dt, -40.0)
	grounded = false
	if not hits(position + Vector3(0, vy * dt, 0)):
		position.y += vy * dt
	else:
		if vy < 0:
			grounded = true
			position.y = floorf(position.y + vy * dt) + 1.0
		vy = 0.0
	var hit = aim() if mining else {}
	if hit.is_empty() or hit.id == world.BEDROCK:
		progress = 0.0
		return
	if hit.pos != target:
		target = hit.pos
		progress = 0.0
	progress += dt
	if progress > 0.4:
		world.set_block(target, 0)
		progress = 0.0
