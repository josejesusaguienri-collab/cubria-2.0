# Controles táctiles multitoque y barra de bloques
extends Control
var player
var fingers := {}
var origin := Vector2.ZERO

func _ready():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func buttons() -> Dictionary:
	var s = get_viewport_rect().size
	var d = {
		"jump": Rect2(s.x - 170, s.y - 260, 130, 100),
		"mine": Rect2(s.x - 320, s.y - 200, 130, 100),
		"place": Rect2(s.x - 170, s.y - 380, 130, 100)}
	for i in 9:
		d["slot%d" % i] = Rect2(s.x / 2 - 324 + i * 72, s.y - 80, 68, 68)
	return d

func _input(e):
	if e is InputEventScreenTouch:
		if e.pressed:
			var role = "look"
			var all = buttons()
			for k in all:
				if all[k].has_point(e.position): role = k
			if role == "look" and e.position.x < get_viewport_rect().size.x * 0.4:
				role = "stick"
				origin = e.position
			fingers[e.index] = role
			if role == "jump": player.jumping = true
			elif role == "mine": player.mining = true
			elif role == "place": player.place()
			elif role.begins_with("slot"): player.selected = int(role.substr(4))
		else:
			var role = fingers.get(e.index, "")
			if role == "jump": player.jumping = false
			elif role == "mine": player.mining = false
			elif role == "stick": player.move = Vector2.ZERO
			fingers.erase(e.index)
	elif e is InputEventScreenDrag:
		var role = fingers.get(e.index, "")
		if role == "stick": player.move = ((e.position - origin) / 80.0).limit_length(1.0)
		elif role == "look": player.look(e.relative)

func _process(_dt):
	queue_redraw()

func _draw():
	var s = get_viewport_rect().size
	draw_circle(s / 2, 4, Color.WHITE)
	draw_circle(Vector2(160, s.y - 180), 90, Color(1, 1, 1, 0.2))
	draw_circle(Vector2(160, s.y - 180) + player.move * 60, 35, Color(1, 1, 1, 0.5))
	var all = buttons()
	var names = {"jump": "Saltar", "mine": "Romper", "place": "Poner"}
	for k in all:
		var r: Rect2 = all[k]
		if k.begins_with("slot"):
			var i = int(k.substr(4))
			draw_rect(r, Color(player.world.COLORS[i + 1]))
			if i == player.selected: draw_rect(r, Color("ffb33f"), false, 6)
		else:
			draw_rect(r, Color(0.14, 0.13, 0.29, 0.6))
			draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 58), names[k], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24)
