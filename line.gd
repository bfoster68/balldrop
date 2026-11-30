extends Node2D

# Visual-only line segment. Ball collision is done with custom segment math in
# ball.gd and deletion uses Geometry2D in main.gd, so no physics body is needed.

var a: Vector2
var b: Vector2

@onready var line2d: Line2D = $spr

func set_ends(p1: Vector2, p2: Vector2) -> void:
	a = p1
	b = p2
	if line2d:
		line2d.points = PackedVector2Array([a, b])
	else:
		push_error("Missing line node.")
