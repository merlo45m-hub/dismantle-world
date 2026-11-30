extends Control

@onready var status_label: Label = $CenterBox/Card/Margin/VBox/StatusLabel
@onready var play_button: Button = $CenterBox/Card/Margin/VBox/PlayButton
@onready var reset_button: Button = $CenterBox/Card/Margin/VBox/ResetButton
@onready var card: PanelContainer = $CenterBox/Card

func _ready() -> void:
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

func _refresh_status() -> void:
	var wp = get_node_or_null("/root/WorldProgression")
	var inv = get_node_or_null("/root/InventoryManager")
	var reg = wp.current_region if wp != null else 1
	var tier = inv.equipped_tool_tier if inv != null else 1
	var reg_name = "Rust Basin"
	match reg:
		2: reg_name = "Drowned Sector"
		3: reg_name = "Crater Colony"
	var has_save = FileAccess.file_exists(SaveSystem.SAVE_PATH)
	if has_save:
		var save = get_node_or_null("/root/SaveSystem")
		var d_cnt = save.stat_objects_dismantled if save != null else 0
		var b_cnt = wp.get_bosses_defeated_count() if wp != null else 0
		var m_cnt = wp.get_mastered_regions_count() if wp != null else 0
		var rifle_tag = "  |  Rifle" if (inv != null and inv.has_rifle) else ""
		status_label.text = "Saved: R%d (%s)  |  Tool T%d%s\nDismantled: %d  |  Bosses: %d/3  |  Mastered: %d/3" % [reg, reg_name, tier, rifle_tag, d_cnt, b_cnt, m_cnt]
		play_button.text = "CONTINUE EXPEDITION"
	else:
		status_label.text = "3 Regions: Rust Basin  ->  Drowned Sector  ->  Crater Colony"
		play_button.text = "START EXPEDITION"

func _on_play_pressed() -> void:
	var audio = get_node_or_null("/root/AudioManager")
	if audio != null:
		audio.play("upgrade", 0.02)
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")

func _on_reset_pressed() -> void:
	var save = get_node_or_null("/root/SaveSystem")
	if save != null:
		save.reset_save()
	var inv = get_node_or_null("/root/InventoryManager")
	if inv != null:
		inv.inventory.clear()
		inv.unlocked_perks.clear()
		inv.has_rifle = false
		inv.inventory["scrap_grenade"] = 2
		inv.upgrade_tool(1, 25.0)
	var wp = get_node_or_null("/root/WorldProgression")
	if wp != null:
		wp.reset_state()
	get_tree().change_scene_to_file("res://scenes/main/main.tscn")
