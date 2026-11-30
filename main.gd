extends Node

const MIN_LINE_LENGTH: float = 10.0
const LINE_PICK_RADIUS: float = 10.0

var current_line: Node2D = null
var p1: Vector2
var p2: Vector2

var last_mouse_pos: Vector2

@onready var camera: Camera2D = $cam
@onready var LineScene: PackedScene = preload("res://line.tscn")
@onready var EmitterScene: PackedScene = preload("res://emitter.tscn")

func _ready() -> void:
	# Use viewport rect — it always matches the actual rendering area
	var vp_size := get_viewport().get_visible_rect().size
	camera.position = vp_size / 2.0

	# Emitters appear after the intro logo has faded in. process_always=false
	# so the countdown stops while the Esc menu has the game paused.
	get_tree().create_timer(5, false).timeout.connect(_spawn_emitters)

func _spawn_emitters() -> void:
	spawn_emitter("bell", Vector2(0.3, 0.2))
	spawn_emitter("kick", Vector2(0.3, 0.6))
	spawn_emitter("snare", Vector2(0.7, 0.2))
	spawn_emitter("laser", Vector2(0.7, 0.6))

func spawn_emitter(sound_name: String, pos: Vector2) -> void:
	var emitter = EmitterScene.instantiate()
	emitter.sound = sound_name
	emitter.position = pos * get_viewport().get_visible_rect().size
	add_child(emitter)

func _process(delta: float) -> void:
	last_mouse_pos = camera.get_global_mouse_position()
	p2 = last_mouse_pos

	if current_line != null and is_instance_valid(current_line):
		current_line.set_ends(p1, p2)

func _notification(what: int) -> void:
	# The Esc menu pauses the game.
	if what == NOTIFICATION_PAUSED:
		# The mouse-up that ends a line in progress would never reach us.
		_finish_line()
		# Hide the intro text (frozen mid-fade while paused) behind the menu.
		$center.hide()
	elif what == NOTIFICATION_UNPAUSED:
		$center.show()

# _unhandled_input (not _input) so clicks on the Esc menu's buttons never
# start or erase lines. Esc itself is handled by the menu.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			p1 = last_mouse_pos
			p2 = p1

			current_line = LineScene.instantiate()
			add_child(current_line)
			current_line.set_ends(p1, p2)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			_finish_line()
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_delete_line_at(last_mouse_pos)

func _finish_line() -> void:
	if is_instance_valid(current_line) and p1.distance_to(p2) < MIN_LINE_LENGTH:
		current_line.queue_free()
	current_line = null

func _delete_line_at(pos: Vector2) -> void:
	# Erase the line closest to the cursor (within LINE_PICK_RADIUS), so the
	# intended line is picked where lines cross or run close together.
	var best: Node = null
	var best_dist := LINE_PICK_RADIUS
	for line in get_tree().get_nodes_in_group("line"):
		# Never delete the line currently being drawn: its endpoint sits under
		# the cursor, so it would always match.
		if not is_instance_valid(line) or line == current_line or line.is_queued_for_deletion():
			continue
		var closest := Geometry2D.get_closest_point_to_segment(pos, line.a, line.b)
		var dist := pos.distance_to(closest)
		if dist <= best_dist:
			best_dist = dist
			best = line
	if best:
		best.queue_free()
