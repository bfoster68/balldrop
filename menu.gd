extends CanvasLayer
# Esc menu: Resume / Options (resolution) / Quit.
# Pauses the game while open; this node runs with process_mode = Always.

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

@onready var main_panel: Control = $center/main_panel
@onready var options_panel: Control = $center/options_panel
@onready var resume_button: Button = $center/main_panel/ResumeButton
@onready var res_option: OptionButton = $center/options_panel/ResolutionRow/ResOption

func _ready() -> void:
	visible = false
	resume_button.pressed.connect(close)
	$center/main_panel/OptionsButton.pressed.connect(_show_options)
	$center/main_panel/QuitButton.pressed.connect(_quit)
	$center/options_panel/BackButton.pressed.connect(_show_main)
	res_option.item_selected.connect(_on_res_selected)

func _unhandled_input(event: InputEvent) -> void:
	# _unhandled_input, so Esc that closes the resolution dropdown is used up
	# by the dropdown and doesn't also close the menu.
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if not visible:
		open()
	elif options_panel.visible:
		_show_main()
	else:
		close()

func open() -> void:
	visible = true
	get_tree().paused = true
	_show_main()

func close() -> void:
	visible = false
	get_tree().paused = false

func _quit() -> void:
	get_tree().quit()

func _show_main() -> void:
	options_panel.hide()
	main_panel.show()
	resume_button.grab_focus()

func _show_options() -> void:
	_populate_resolutions()
	main_panel.hide()
	options_panel.show()
	res_option.grab_focus()

# --- Resolution -------------------------------------------------------------
# All window changes go through the Window node (get_window()), not
# DisplayServer.window_set_*. The Window node is what the viewport and the
# stretch settings follow; changing the OS window behind its back leaves the
# game drawing a stale 1280x720 frame (cropped, off-centre, unscaled).

func _is_fullscreen(win: Window) -> bool:
	return win.mode == Window.MODE_FULLSCREEN or win.mode == Window.MODE_EXCLUSIVE_FULLSCREEN

func _populate_resolutions() -> void:
	var win := get_window()
	var fullscreen := _is_fullscreen(win)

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
	# If the window is at a size not in the list, include it so the picker
	# never shows a size the window isn't.
	if not fullscreen and not sizes.has(win.size):
		sizes.append(win.size)
		sizes.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.x * a.y < b.x * b.y)

	res_option.clear()
	var current_index := 0
	for res in sizes:
		res_option.add_item("%d × %d" % [res.x, res.y])
		var idx := res_option.item_count - 1
		res_option.set_item_metadata(idx, res)
		if not fullscreen and res == win.size:
			current_index = idx
	res_option.add_item("Fullscreen")
	var fs_idx := res_option.item_count - 1
	res_option.set_item_metadata(fs_idx, FULLSCREEN_META)
	if fullscreen:
		current_index = fs_idx
	res_option.select(current_index)

func _on_res_selected(index: int) -> void:
	var meta: Vector2i = res_option.get_item_metadata(index)
	var win := get_window()
	if meta == FULLSCREEN_META:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		win.size = meta
		win.move_to_center()  # centres on the monitor the window is on
