extends Control

@onready var status_label: Label = $CenterBox/Card/Margin/VBox/StatusLabel
@onready var play_button: Button = $CenterBox/Card/Margin/VBox/PlayButton
@onready var reset_button: Button = $CenterBox/Card/Margin/VBox/ResetButton
@onready var card: PanelContainer = $CenterBox/Card

var slot_button: Button = null
var _confirm_reset: bool = false

func _ready() -> void:
	var vbox = $CenterBox/Card/Margin/VBox
	if vbox != null and vbox.find_child("SlotButton", true, false) == null:
		slot_button = Button.new()
		slot_button.name = "SlotButton"
		slot_button.pressed.connect(_on_slot_pressed)
		vbox.add_child(slot_button)
		vbox.move_child(slot_button, reset_button.get_index() + 1)
	
	_apply_style()
	play_button.pressed.connect(_on_play_pressed)
	reset_button.pressed.connect(_on_reset_pressed)
	_refresh_status()

func _make_box(bg: Color, border: Color, radius: int = 12, border_w: int = 2) -> StyleBoxFlat:
	var sb = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	return sb

func _apply_style() -> void:
	if card != null:
		card.add_theme_stylebox_override("panel", _make_box(Color(Palette.SURFACE.r, Palette.SURFACE.g, Palette.SURFACE.b, 0.94), Palette.BORDER, 14, 2))
	if play_button != null:
		play_button.add_theme_stylebox_override("normal", _make_box(Palette.PRIMARY, Palette.PRIMARY, 12, 2))
		play_button.add_theme_stylebox_override("pressed", _make_box(Color(Palette.PRIMARY.r * 0.75, Palette.PRIMARY.g * 0.75, Palette.PRIMARY.b * 0.75, 1.0), Palette.TEXT, 12, 2))
		play_button.add_theme_stylebox_override("hover", _make_box(Color(Palette.PRIMARY.r * 1.1, Palette.PRIMARY.g * 1.1, Palette.PRIMARY.b * 1.1, 1.0), Palette.TEXT, 12, 2))
	if reset_button != null:
		reset_button.add_theme_stylebox_override("normal", _make_box(Palette.SURFACE_RAISED, Palette.BORDER, 12, 2))
		reset_button.add_theme_stylebox_override("pressed", _make_box(Palette.SURFACE, Palette.BORDER, 12, 2))
	if slot_button != null:
		slot_button.add_theme_stylebox_override("normal", _make_box(Palette.SURFACE_RAISED, Palette.BORDER, 12, 2))
		slot_button.add_theme_stylebox_override("pressed", _make_box(Palette.SURFACE, Palette.BORDER, 12, 2))

func _refresh_status() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	var slot_num = save.current_slot if save != null else 1
	var summary = save.get_slot_summary(slot_num) if save != null else {"has_save": false}
	if slot_button != null:
		slot_button.text = "Profile Slot: %d / 3 (Tap to Switch)" % slot_num
	
	if summary.get("has_save", false):
		var reg = int(summary.get("region", 1))
		var tier = int(summary.get("tool_tier", 1))
		var reg_name = "Rust Basin"
		match reg:
			2: reg_name = "Santa Monica Coast"
			3: reg_name = "Crater Colony"
			4: reg_name = "Chicago"
		var d_cnt = int(summary.get("dismantled", 0))
		var t_str = str(summary.get("time_str", "00:00"))
		status_label.text = "[Slot %d] Saved: R%d (%s)  |  Tool T%d  |  Time: %s\nDismantled: %d" % [slot_num, reg, reg_name, tier, t_str, d_cnt]
		play_button.text = "CONTINUE EXPEDITION"
	else:
		status_label.text = "[Slot %d] Empty Profile — Ready for New Expedition" % slot_num
		play_button.text = "START EXPEDITION"
	_confirm_reset = false
	if reset_button != null:
		reset_button.text = "NEW EXPEDITION"

func _on_slot_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		var next_slot = (save.current_slot % 3) + 1
		save.select_slot(next_slot)
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null and inv.has_method("load_saved_data"):
		inv.load_saved_data()
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null and wp.has_method("load_saved_data"):
		wp.load_saved_data()
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("pickup", 0.04)
	_refresh_status()

func _on_play_pressed() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.02)
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")

func _on_reset_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	var slot_num = save.current_slot if save != null else 1
	var has_existing: bool = save != null and save.get_slot_summary(slot_num).get("has_save", false)
	if has_existing and not _confirm_reset:
		_confirm_reset = true
		if reset_button != null:
			reset_button.text = "TAP AGAIN TO WIPE SLOT %d" % slot_num
		return
	if save != null:
		save.reset_save()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.reset_state()
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.reset_state()
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")

