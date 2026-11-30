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

	# Connect rather than await: if the player returns to the title screen
	# before the timer fires, the connection is dropped with this node instead
	# of resuming a coroutine on a freed instance.
	get_tree().create_timer(5).timeout.connect(_spawn_emitters)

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

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://title.tscn")
		return

	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			p1 = last_mouse_pos
			p2 = p1

			current_line = LineScene.instantiate()
			add_child(current_line)
			current_line.set_ends(p1, p2)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if is_instance_valid(current_line) and p1.distance_to(p2) < MIN_LINE_LENGTH:
				current_line.queue_free()
			current_line = null
		elif event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			_delete_line_at(last_mouse_pos)

func _delete_line_at(pos: Vector2) -> void:
	for line in get_tree().get_nodes_in_group("line"):
		# Never delete the line currently being drawn: its endpoint sits under
		# the cursor, so it would always match.
		if not is_instance_valid(line) or line == current_line:
			continue
		var closest := Geometry2D.get_closest_point_to_segment(pos, line.a, line.b)
		if pos.distance_to(closest) <= LINE_PICK_RADIUS:
			line.queue_free()
			return
