extends Node3D
const Save = preload("res://save.gd")
var data: Dictionary
var world
var player
var timer := 0.0

func _ready():
	get_tree().quit_on_go_back = false
	data = Save.read()
	var env = WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("8fd3d0")
	add_child(env)
	world = preload("res://world.gd").new()
	world.setup(data)
	add_child(world)
	player = preload("res://player.gd").new()
	player.world = world
	add_child(player)
	player.restore(data.get("pos", []))
	var layer = CanvasLayer.new()
	var hud = preload("res://hud.gd").new()
	hud.player = player
	layer.add_child(hud)
	add_child(layer)

func _process(dt):
	timer += dt
	if timer > 10.0:
		save_game()

func save_game():
	timer = 0.0
	data["pos"] = [player.position.x, player.position.y, player.position.z, player.yaw, player.pitch]
	Save.write(data)

func _notification(what):
	if player == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		save_game()
		get_tree().quit()
