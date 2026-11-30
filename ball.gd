extends Node2D

# === Constants ===
const GRAVITY: float = 20.0
# Balls are freed once they fall this far below the bottom of the visible area.
const OFFSCREEN_MARGIN: float = 200.0
const RESTITUTION: float = 0.8
const COLLISION_OFFSET: float = 0.1
const ShockwaveScene: PackedScene = preload("res://shockwave.tscn")

# === Variables ===
var vel: Vector2 = Vector2.ZERO
var prevpos: Vector2 = Vector2.ZERO
var sound: String = "bell" # Default; should be assigned dynamically as needed
var notes: Array = [] # Make sure this is populated before running
var max_y: float = 2000.0

@onready var spr = $spr
@onready var parts = $parts

func _ready():
	prevpos = position

	# Visible area in world coordinates (accounts for the camera and stretch).
	var vp := get_viewport()
	var visible_rect := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	max_y = visible_rect.end.y + OFFSCREEN_MARGIN

	var goalcol: Color

	match sound:
		"bell":
			goalcol = Color(0, 1, 1)
		"kick":
			goalcol = Color(1, 0, 0)
		"snare":
			goalcol = Color(0, 1, 0)
		"laser":
			goalcol = Color(1, 1, 0)
		_:
			goalcol = Color(1, 1, 1)

	spr.modulate = goalcol
	parts.modulate = goalcol * 0.3


func _physics_process(delta: float) -> void:
	if position.y > max_y:
		queue_free()
		return

	# Basic gravity and motion
	vel += Vector2.DOWN * GRAVITY * delta
	prevpos = position
	position += vel

	# Collision with custom line segments.
	# The group is queried every tick (not cached) so balls already in flight
	# collide with lines drawn after they spawned.
	for c in get_tree().get_nodes_in_group("line"):
		if not is_instance_valid(c) or c.is_queued_for_deletion():
			continue

		var p1: Vector2 = c.a
		var p2: Vector2 = c.b
		# Skip degenerate (zero-length) segments, e.g. a line that was just
		# started; normalizing a zero vector would break reflect().
		if p1.distance_squared_to(p2) < 0.0001:
			continue
		var norm := (p2 - p1).orthogonal().normalized()

		var coll = Geometry2D.segment_intersects_segment(prevpos, position, p1, p2)
		if coll:
			var speed := vel.length()
			# Only audible hits play a sound and spawn a shockwave. A ball resting
			# or sliding on a line collides nearly every tick; without this gate it
			# would spawn ~60 shockwave nodes per second.
			var audible := speed > 1.0
			if audible:
				var pitch := speed
				if sound != "bell":
					pitch *= 2

				if notes.size() > 0:
					var index := clampi(roundi(pitch), 0, notes.size() - 1)
					pitch = notes[index]
					pitch += randf_range(-1, 1) * 0.002
					AudioPlayer.play_at(sound, position, pitch)

			# Flip norm to oppose velocity so the pushout moves the ball back
			# to the side it came from. reflect() and slide() are invariant
			# to sign of norm, so only the pushout on the next line is affected.
			if vel.dot(norm) > 0:
				norm = -norm

			# Reflect and slide with restitution
			vel = (-vel.reflect(norm)).lerp(vel.slide(norm), 1.0 - RESTITUTION)
			position = coll + norm * COLLISION_OFFSET

			if audible:
				var shockwave = ShockwaveScene.instantiate()
				shockwave.position = position
				shockwave.modulate = spr.modulate
				get_parent().add_child(shockwave)
