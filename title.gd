extends Control

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(800, 600),
	Vector2i(1024, 768),
	Vector2i(1280, 720),
	Vector2i(1280, 800),
	Vector2i(1366, 768),
	Vector2i(1440, 900),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]
const FULLSCREEN_META := Vector2i(-1, -1)
# Title bar + borders to allow for when the real size can't be measured
# (e.g. while fullscreen).
const FALLBACK_DECORATIONS := Vector2i(16, 40)

@onready var res_option: OptionButton = $center/vbox/ResolutionRow/ResOption

var _selected_size: Vector2i = Vector2i(1280, 720)
var _selected_fullscreen: bool = false

# All window changes go through the Window node (get_window()), not
# DisplayServer.window_set_*. The Window node is what the viewport and the
# stretch settings follow; changing the OS window behind its back leaves the
# game drawing a stale 1280x720 frame (cropped, off-centre, unscaled).

func _ready() -> void:
	var win := get_window()
	_selected_fullscreen = _is_fullscreen(win)
	if not _selected_fullscreen:
		_selected_size = win.size

	# Offer only window sizes that fit on this monitor's desktop area
	# (taskbar excluded) once the title bar and borders are added.
	var usable := DisplayServer.screen_get_usable_rect(win.current_screen).size
	var decorations := win.get_size_with_decorations() - win.size
	if decorations == Vector2i.ZERO:
		decorations = FALLBACK_DECORATIONS
	var sizes: Array[Vector2i] = []
	for res in RESOLUTIONS:
		if res.x + decorations.x <= usable.x and res.y + decorations.y <= usable.y:
			sizes.append(res)
	# If the window is currently at a size not in the list, include it so the
	# picker never shows a size the window isn't.
	if not _selected_fullscreen and not sizes.has(_selected_size):
		sizes.append(_selected_size)
		sizes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x * a.y < b.x * b.y)

	var current_index := 0
	for res in sizes:
		res_option.add_item("%d × %d" % [res.x, res.y])
		var idx := res_option.item_count - 1
		res_option.set_item_metadata(idx, res)
		if not _selected_fullscreen and res == _selected_size:
			current_index = idx

	res_option.add_item("Fullscreen")
	var fs_idx := res_option.item_count - 1
	res_option.set_item_metadata(fs_idx, FULLSCREEN_META)
	if _selected_fullscreen:
		current_index = fs_idx

	res_option.selected = current_index
	res_option.item_selected.connect(_on_res_option_item_selected)
	$center/vbox/PlayButton.pressed.connect(_on_play_pressed)
	$center/vbox/QuitButton.pressed.connect(_quit)
	$center/vbox/PlayButton.grab_focus()

func _unhandled_input(event: InputEvent) -> void:
	# _unhandled_input, so Esc closing the resolution dropdown doesn't also quit.
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_quit()

func _is_fullscreen(win: Window) -> bool:
	return win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN

func _apply_resolution() -> void:
	var win := get_window()
	if _selected_fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		win.size = _selected_size
		win.move_to_center()  # centres on the monitor the window is on

func _on_res_option_item_selected(index: int) -> void:
	var meta: Vector2i = res_option.get_item_metadata(index)
	_selected_fullscreen = meta == FULLSCREEN_META
	if not _selected_fullscreen:
		_selected_size = meta
	_apply_resolution()

func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://main.tscn")

func _quit() -> void:
	get_tree().quit()
