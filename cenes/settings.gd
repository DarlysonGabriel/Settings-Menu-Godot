extends CanvasLayer

## BLR - Settings Menu
## Menu de configurações 3D para Godot 4.x.
## Cria toda a interface em runtime; não precisa de uma cena de UI separada.

static var instance: Node = null

@export_group("Abrir / Fechar")
@export var start_closed: bool = true
@export var toggle_key: Key = KEY_ESCAPE
@export var open_button: Button

@export_group("Interface")
@export_range(560.0, 1100.0, 1.0) var panel_width: float = 760.0
@export_range(120.0, 240.0, 1.0) var sidebar_width: float = 166.0
@export_range(0.50, 1.00, 0.01) var content_width_scale: float = 0.96
@export_range(0.0, 32.0, 1.0) var scrollbar_padding: float = 12.0
@export_range(0.70, 1.30, 0.01) var ui_scale: float = 1.0
@export var panel_color: Color = Color(0.095, 0.105, 0.085, 0.98)
@export var sidebar_color: Color = Color(0.055, 0.065, 0.052, 1.0)
@export var accent_color: Color = Color(0.76, 0.69, 0.39, 1.0)
@export var text_color: Color = Color(0.88, 0.88, 0.80, 1.0)
@export var muted_text_color: Color = Color(0.61, 0.63, 0.56, 1.0)

@export_group("Áudio - Padrões")
@export var master_bus_name: String = "Master"
@export var music_bus_name: String = "Music"
@export var sfx_bus_name: String = "SFX"
@export_range(0.0, 100.0, 1.0) var default_master_volume: float = 100.0
@export_range(0.0, 100.0, 1.0) var default_music_volume: float = 80.0
@export_range(0.0, 100.0, 1.0) var default_sfx_volume: float = 80.0

@export_group("Gráficos - Padrões")
@export_enum("30 FPS:30", "60 FPS:60") var default_fps_limit: int = 60
@export_enum("Desativado:0", "Ativado:1", "30 FPS (V-Sync):2") var default_vsync_mode: int = 1
@export_enum("Janela:0", "Janela sem bordas:1", "Tela cheia:2", "Tela cheia sem bordas:3") var default_window_mode: int = 0
@export_enum("Original:0", "Leve:1", "Avançado:2") var default_antialiasing: int = 0
@export_range(0.0, 100.0, 1.0) var default_resolution_scale: float = 50.0
@export_range(90.0, 120.0, 1.0) var default_fog_scale_percent: float = 100.0

## Informe o WorldEnvironment aqui caso o BLR tenha mais de um ambiente ou
## caso o ambiente não seja encontrado automaticamente.
@export var world_environment_path: NodePath

@export_group("Animações - Padrões")
@export_enum("Nenhuma:0", "Fade:1", "Slide:2", "Fade + Slide:3") var default_menu_transition: int = 3
@export_enum("Nenhuma:0", "Fade:1", "Slide:2", "Fade + Slide:3") var default_page_transition: int = 3
@export_enum("Suave:0", "Cúbica:1", "Quíntica:2") var default_animation_curve: int = 1
@export_range(0.05, 0.80, 0.01) var default_animation_duration: float = 0.24
@export_range(8.0, 64.0, 1.0) var default_slide_distance: float = 28.0
@export var default_reduce_motion: bool = false

const SAVE_PATH: String = "user://blr_settings.cfg"
const FPS_LIMITS: Array[int] = [30, 60]

# Interface
var root_panel: Panel
var sidebar_panel: PanelContainer
var sidebar: VBoxContainer
var scroll_container: ScrollContainer
var content: VBoxContainer
var sidebar_buttons: Dictionary = {}
var active_page: String = ""

# Áudio
var master_slider: HSlider
var music_slider: HSlider
var sfx_slider: HSlider
var master_volume: float = 100.0
var music_volume: float = 80.0
var sfx_volume: float = 80.0

# Gráficos
var fps_limit: int = 60
var vsync_mode: int = 1
var window_mode: int = 0
var antialiasing_mode: int = 0
var resolution_scale_value: float = 50.0
var fog_scale_percent: float = 100.0
var resolution_slider: HSlider
var fog_slider: HSlider
var resolution_value_label: Label
var fog_value_label: Label

# Animações
var menu_transition: int = 3
var page_transition: int = 3
var animation_curve: int = 1
var animation_duration: float = 0.24
var slide_distance: float = 28.0
var reduce_motion: bool = false
var animation_duration_slider: HSlider
var slide_distance_slider: HSlider
var reduce_motion_checkbox: CheckBox

# Estado interno
var opened: bool = false
var menu_tween: Tween
var page_tween: Tween
var language_code: String = "en"

# Valores originais capturados antes de aplicar as configurações do jogador.
var original_resolution_scale: float = 1.0
var original_scaling_3d_mode: Viewport.Scaling3DMode = Viewport.SCALING_3D_MODE_BILINEAR
var original_screen_space_aa: Viewport.ScreenSpaceAA = Viewport.SCREEN_SPACE_AA_DISABLED
var original_msaa_3d: Viewport.MSAA = Viewport.MSAA_DISABLED
var fog_originals: Dictionary = {}


func _ready() -> void:
	instance = self
	layer = 999

	_capture_original_graphics_values()
	_set_values_to_defaults()
	_build_ui()
	_load_settings()
	_apply_graphics_settings()
	_apply_audio_settings()
	_show_general_page()

	if open_button != null:
		open_button.pressed.connect(open_settings)

	if start_closed:
		close_settings_instant()
	else:
		open_settings_instant()

	# Alguns projetos instanciam o WorldEnvironment um pouco depois do menu.
	call_deferred("_refresh_world_environments")


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key_event: InputEventKey = event as InputEventKey
		if key_event.pressed and not key_event.echo and key_event.keycode == toggle_key:
			toggle_settings()
			get_viewport().set_input_as_handled()


# -----------------------------------------------------------------------------
# VALORES INICIAIS E CAPTURA DO PADRÃO DO PROJETO
# -----------------------------------------------------------------------------

func _set_values_to_defaults() -> void:
	fps_limit = default_fps_limit if FPS_LIMITS.has(default_fps_limit) else 60
	vsync_mode = clampi(default_vsync_mode, 0, 2)
	window_mode = clampi(default_window_mode, 0, 3)
	antialiasing_mode = clampi(default_antialiasing, 0, 2)
	resolution_scale_value = clampf(default_resolution_scale, 0.0, 100.0)
	fog_scale_percent = clampf(default_fog_scale_percent, 90.0, 120.0)

	master_volume = clampf(default_master_volume, 0.0, 100.0)
	music_volume = clampf(default_music_volume, 0.0, 100.0)
	sfx_volume = clampf(default_sfx_volume, 0.0, 100.0)

	menu_transition = clampi(default_menu_transition, 0, 3)
	page_transition = clampi(default_page_transition, 0, 3)
	animation_curve = clampi(default_animation_curve, 0, 2)
	animation_duration = clampf(default_animation_duration, 0.05, 0.80)
	slide_distance = clampf(default_slide_distance, 8.0, 64.0)
	reduce_motion = default_reduce_motion


func _capture_original_graphics_values() -> void:
	var viewport: Viewport = get_viewport()
	if viewport != null:
		original_resolution_scale = maxf(viewport.scaling_3d_scale, 0.01)
		original_scaling_3d_mode = viewport.scaling_3d_mode
		original_screen_space_aa = viewport.screen_space_aa
		original_msaa_3d = viewport.msaa_3d

	_capture_fog_defaults()


func _get_world_environments() -> Array[WorldEnvironment]:
	var result: Array[WorldEnvironment] = []

	if world_environment_path != NodePath():
		var specified_node: Node = get_node_or_null(world_environment_path)
		if specified_node is WorldEnvironment:
			result.append(specified_node as WorldEnvironment)
			return result

	var found_nodes: Array[Node] = get_tree().root.find_children(
		"*", "WorldEnvironment", true, false
	)
	for node in found_nodes:
		if node is WorldEnvironment:
			result.append(node as WorldEnvironment)

	return result


func _capture_fog_defaults() -> void:
	for world_environment in _get_world_environments():
		if world_environment.environment == null:
			continue

		var environment: Environment = world_environment.environment
		var environment_id: int = environment.get_instance_id()
		if not fog_originals.has(environment_id):
			fog_originals[environment_id] = {
				"environment": environment,
				"fog_density": environment.fog_density
			}


func _refresh_world_environments() -> void:
	_capture_fog_defaults()
	_apply_fog_scale()


# -----------------------------------------------------------------------------
# CONSTRUÇÃO DA INTERFACE
# -----------------------------------------------------------------------------

func _build_ui() -> void:
	root_panel = Panel.new()
	root_panel.name = "BLRSettingsPanel"
	root_panel.anchor_left = 0.0
	root_panel.anchor_top = 0.0
	root_panel.anchor_right = 0.0
	root_panel.anchor_bottom = 1.0
	root_panel.offset_left = 0.0
	root_panel.offset_top = 0.0
	root_panel.offset_right = panel_width
	root_panel.offset_bottom = 0.0
	root_panel.scale = Vector2(ui_scale, ui_scale)
	root_panel.add_theme_stylebox_override("panel", _make_panel_style(panel_color, 8))
	add_child(root_panel)

	var margin: MarginContainer = MarginContainer.new()
	margin.anchor_right = 1.0
	margin.anchor_bottom = 1.0
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	root_panel.add_child(margin)

	var main: HBoxContainer = HBoxContainer.new()
	main.add_theme_constant_override("separation", 8)
	margin.add_child(main)

	sidebar_panel = PanelContainer.new()
	sidebar_panel.custom_minimum_size.x = sidebar_width
	sidebar_panel.add_theme_stylebox_override("panel", _make_panel_style(sidebar_color, 6))
	main.add_child(sidebar_panel)

	sidebar = VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 5)
	sidebar_panel.add_child(sidebar)

	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll_container.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(scroll_container)

	# Margem à direita para a barra de rolagem não apertar os controles.
	var content_margin: MarginContainer = MarginContainer.new()
	content_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_margin.add_theme_constant_override("margin_left", 8)
	content_margin.add_theme_constant_override("margin_top", 8)
	content_margin.add_theme_constant_override("margin_right", int(scrollbar_padding))
	content_margin.add_theme_constant_override("margin_bottom", 8)
	scroll_container.add_child(content_margin)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.custom_minimum_size.x = 500.0 * content_width_scale
	content.add_theme_constant_override("separation", 12)
	content_margin.add_child(content)

	_build_sidebar()


func _build_sidebar() -> void:
	for child in sidebar.get_children():
		child.queue_free()
	sidebar_buttons.clear()

	var title: Label = _create_label("BLR  /  SETTINGS", 15, text_color)
	title.custom_minimum_size.y = 50.0
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sidebar.add_child(title)

	_add_sidebar_button("Geral", "general", _show_general_page)
	_add_sidebar_button("Gráficos", "graphics", _show_graphics_page)
	_add_sidebar_button("Áudio", "audio", _show_audio_page)
	_add_sidebar_button("Animações", "animations", _show_animations_page)

	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sidebar.add_child(spacer)

	var close_button: Button = Button.new()
	close_button.text = "Fechar"
	close_button.custom_minimum_size.y = 38.0
	close_button.pressed.connect(close_settings)
	sidebar.add_child(close_button)


func _add_sidebar_button(button_text: String, page_id: String, callback: Callable) -> void:
	var button: Button = Button.new()
	button.text = button_text
	button.custom_minimum_size.y = 42.0
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.pressed.connect(callback)
	sidebar.add_child(button)
	sidebar_buttons[page_id] = button


func _set_active_page(page_id: String) -> void:
	active_page = page_id
	for key in sidebar_buttons.keys():
		var button: Button = sidebar_buttons[key]
		if not is_instance_valid(button):
			continue
		if str(key) == page_id:
			button.add_theme_color_override("font_color", accent_color)
		else:
			button.remove_theme_color_override("font_color")


func _change_page(page_id: String, builder: Callable) -> void:
	if content == null:
		return

	if page_tween != null and page_tween.is_running():
		page_tween.kill()

	_clear_container(content)
	_set_active_page(page_id)
	builder.call()
	scroll_container.scroll_vertical = 0

	if not opened or reduce_motion or page_transition == 0:
		content.position.x = 0.0
		content.modulate.a = 1.0
		return

	var use_fade: bool = page_transition == 1 or page_transition == 3
	var use_slide: bool = page_transition == 2 or page_transition == 3

	content.position.x = slide_distance if use_slide else 0.0
	content.modulate.a = 0.0 if use_fade else 1.0

	page_tween = create_tween()
	page_tween.set_trans(_get_animation_transition())
	page_tween.set_ease(Tween.EASE_OUT)
	page_tween.set_parallel(true)
	if use_fade:
		page_tween.tween_property(content, "modulate:a", 1.0, animation_duration)
	if use_slide:
		page_tween.tween_property(content, "position:x", 0.0, animation_duration)


# -----------------------------------------------------------------------------
# ABA GERAL
# -----------------------------------------------------------------------------

func _show_general_page() -> void:
	_change_page("general", _build_general_page)


func _build_general_page() -> void:
	content.add_child(_create_title("Configurações gerais"))
	content.add_child(_create_subtitle("Preferências básicas do BLR."))
	content.add_child(_create_separator())

	content.add_child(_create_section_label("Idioma"))
	var localization_manager: Node = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_method("change_language"):
		var languages: Variant = null
		var localization_script: Script = localization_manager.get_script()
		if localization_script != null:
			languages = localization_script.get_script_constant_map().get("LANGUAGES", {})
		if not (languages is Dictionary):
			languages = localization_manager.get("LANGUAGES")
		if languages is Dictionary and not languages.is_empty():
			var options: Array[String] = []
			var codes: Array[String] = []
			for code in languages.keys():
				codes.append(str(code))
				options.append(str(languages[code]))

			var language_option: OptionButton = _add_option_row(
				"Idioma da interface", options, _find_language_index(codes), _on_language_selected
			)
			language_option.name = "LanguageOption"
			for i in range(codes.size()):
				language_option.set_item_metadata(i, codes[i])
		else:
			content.add_child(_create_info_label("O LocalizationManager não forneceu uma lista de idiomas."))
	else:
		content.add_child(_create_info_label("Nenhum LocalizationManager foi encontrado. O menu continuará funcionando normalmente."))

	content.add_child(_create_separator())
	content.add_child(_create_section_label("Sobre as configurações"))
	content.add_child(_create_info_label("As opções gráficas são aplicadas ao jogo e salvas em user://blr_settings.cfg."))
	content.add_child(_create_info_label("A escala de resolução atua no renderizador 3D. A névoa tradicional é ajustada pelo WorldEnvironment."))


func _find_language_index(codes: Array[String]) -> int:
	var localization_manager: Node = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null:
		var current: Variant = localization_manager.get("current_language")
		if current != null:
			var index: int = codes.find(str(current))
			if index >= 0:
				return index
	return maxi(codes.find(language_code), 0)


func _on_language_selected(index: int) -> void:
	if not is_instance_valid(content):
		return
	var option: OptionButton = content.find_child("LanguageOption", true, false) as OptionButton
	if option == null:
		return
	language_code = str(option.get_item_metadata(index))
	var localization_manager: Node = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_method("change_language"):
		localization_manager.call("change_language", language_code)
	save_settings()


# -----------------------------------------------------------------------------
# ABA GRÁFICOS
# -----------------------------------------------------------------------------

func _show_graphics_page() -> void:
	_change_page("graphics", _build_graphics_page)


func _build_graphics_page() -> void:
	content.add_child(_create_title("Gráficos"))
	content.add_child(_create_subtitle("Ajustes de renderização 3D e desempenho."))
	content.add_child(_create_separator())

	content.add_child(_create_section_label("Tela e desempenho"))

	var window_options: Array[String] = [
		"Janela", "Janela sem bordas", "Tela cheia", "Tela cheia sem bordas"
	]
	_add_option_row("Modo de janela", window_options, window_mode, _on_window_mode_selected)

	var fps_options: Array[String] = ["30 FPS", "60 FPS"]
	_add_option_row("Limite de FPS", fps_options, 0 if fps_limit == 30 else 1, _on_fps_selected)

	var vsync_options: Array[String] = [
		"Desativado", "Ativado", "30 FPS (V-Sync)"
	]
	_add_option_row("V-Sync", vsync_options, vsync_mode, _on_vsync_selected)
	content.add_child(_create_info_label("O modo V-Sync de 30 FPS ativa a sincronização vertical e fixa o limite em 30 FPS."))

	content.add_child(_create_separator())
	content.add_child(_create_section_label("Qualidade de imagem"))

	var aa_options: Array[String] = ["Original", "Leve", "Avançado"]
	_add_option_row("Antisserrilhado", aa_options, antialiasing_mode, _on_antialiasing_selected)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		content.add_child(_create_info_label("No Compatibility: Leve usa MSAA 2x; Avançado usa MSAA 4x e pode custar mais desempenho."))
	else:
		content.add_child(_create_info_label("Original restaura o padrão do projeto. Leve usa FXAA; Avançado usa MSAA 4x."))

	var resolution_box: VBoxContainer = VBoxContainer.new()
	resolution_box.add_theme_constant_override("separation", 5)
	var resolution_header: HBoxContainer = HBoxContainer.new()
	var resolution_title: Label = _create_label("Escala de resolução 3D", 14, text_color)
	resolution_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_header.add_child(resolution_title)
	resolution_value_label = _create_label("100% do original", 13, accent_color)
	resolution_header.add_child(resolution_value_label)
	resolution_box.add_child(resolution_header)

	resolution_slider = HSlider.new()
	resolution_slider.min_value = 0.0
	resolution_slider.max_value = 100.0
	resolution_slider.step = 1.0
	resolution_slider.value = resolution_scale_value
	resolution_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_slider.value_changed.connect(_on_resolution_scale_changed)
	resolution_slider.drag_ended.connect(_on_graphics_slider_released)
	resolution_box.add_child(resolution_slider)
	content.add_child(resolution_box)
	content.add_child(_create_info_label("0 = 80% da resolução original  •  50 = 100%  •  100 = 120%."))

	var fog_box: VBoxContainer = VBoxContainer.new()
	fog_box.add_theme_constant_override("separation", 5)
	var fog_header: HBoxContainer = HBoxContainer.new()
	var fog_title: Label = _create_label("Intensidade da névoa", 14, text_color)
	fog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fog_header.add_child(fog_title)
	fog_value_label = _create_label("100% do original", 13, accent_color)
	fog_header.add_child(fog_value_label)
	fog_box.add_child(fog_header)

	fog_slider = HSlider.new()
	fog_slider.min_value = 90.0
	fog_slider.max_value = 120.0
	fog_slider.step = 1.0
	fog_slider.value = fog_scale_percent
	fog_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fog_slider.value_changed.connect(_on_fog_scale_changed)
	fog_slider.drag_ended.connect(_on_graphics_slider_released)
	fog_box.add_child(fog_slider)
	content.add_child(fog_box)
	content.add_child(_create_info_label("A névoa varia de 10% abaixo até 20% acima da densidade original. A opção não ativa a névoa caso ela esteja desligada no WorldEnvironment."))
	if _get_world_environments().is_empty():
		content.add_child(_create_info_label("Aviso: nenhum WorldEnvironment foi encontrado. Configure world_environment_path no Inspector para vincular o ambiente."))

	content.add_child(_create_separator())
	var reset_button: Button = Button.new()
	reset_button.text = "Restaurar padrões gráficos"
	reset_button.custom_minimum_size.y = 38.0
	reset_button.pressed.connect(reset_graphics_to_default)
	content.add_child(reset_button)

	var apply_button: Button = Button.new()
	apply_button.text = "Aplicar e salvar"
	apply_button.custom_minimum_size.y = 38.0
	apply_button.pressed.connect(apply_graphics_changes)
	content.add_child(apply_button)

	_update_graphics_value_labels()


func _on_window_mode_selected(index: int) -> void:
	window_mode = clampi(index, 0, 3)
	_apply_window_mode()
	save_settings()


func _on_fps_selected(index: int) -> void:
	fps_limit = FPS_LIMITS[clampi(index, 0, FPS_LIMITS.size() - 1)]
	_apply_fps_and_vsync()
	save_settings()


func _on_vsync_selected(index: int) -> void:
	vsync_mode = clampi(index, 0, 2)
	_apply_fps_and_vsync()
	save_settings()


func _on_antialiasing_selected(index: int) -> void:
	antialiasing_mode = clampi(index, 0, 2)
	_apply_antialiasing()
	save_settings()


func _on_resolution_scale_changed(value: float) -> void:
	resolution_scale_value = clampf(value, 0.0, 100.0)
	_update_graphics_value_labels()
	_apply_resolution_scale()


func _on_fog_scale_changed(value: float) -> void:
	fog_scale_percent = clampf(value, 90.0, 120.0)
	_update_graphics_value_labels()
	_apply_fog_scale()


func _on_graphics_slider_released(_changed: bool) -> void:
	save_settings()


func _update_graphics_value_labels() -> void:
	var resolution_percent: int = roundi(80.0 + (resolution_scale_value * 0.4))
	if is_instance_valid(resolution_value_label):
		resolution_value_label.text = "%d%% do original" % resolution_percent
	if is_instance_valid(fog_value_label):
		fog_value_label.text = "%d%% do original" % roundi(fog_scale_percent)


func _apply_graphics_settings() -> void:
	_apply_fps_and_vsync()
	_apply_window_mode()
	_apply_antialiasing()
	_apply_resolution_scale()
	_apply_fog_scale()


func _apply_fps_and_vsync() -> void:
	match vsync_mode:
		0:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		1, 2:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)

	# A opção V-Sync 30 FPS prevalece sobre o limite escolhido no outro campo.
	Engine.max_fps = 30 if vsync_mode == 2 else fps_limit


func _apply_window_mode() -> void:
	match window_mode:
		0:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		1:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
		2:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		3:
			DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _apply_antialiasing() -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return

	var is_compatibility: bool = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	match antialiasing_mode:
		0:
			# Mantém exatamente o estado que o projeto tinha antes do menu iniciar.
			viewport.screen_space_aa = original_screen_space_aa
			viewport.msaa_3d = original_msaa_3d
		1:
			if is_compatibility:
				# FXAA não é suportado pelo Compatibility; usa MSAA 2x como opção leve.
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
				viewport.msaa_3d = Viewport.MSAA_2X
			else:
				viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
				viewport.msaa_3d = Viewport.MSAA_DISABLED
		2:
			viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
			viewport.msaa_3d = Viewport.MSAA_4X


func _apply_resolution_scale() -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null:
		return

	# 0 -> 0.80x; 50 -> 1.00x; 100 -> 1.20x, sempre relativo ao padrão.
	var multiplier: float = 0.80 + (resolution_scale_value / 100.0) * 0.40
	var target_scale: float = original_resolution_scale * multiplier
	# Escalas finais acima de 1.0 precisam do modo bilinear para supersampling.
	viewport.scaling_3d_mode = (
		Viewport.SCALING_3D_MODE_BILINEAR
		if target_scale > 1.0
		else original_scaling_3d_mode
	)
	viewport.scaling_3d_scale = target_scale


func _apply_fog_scale() -> void:
	_capture_fog_defaults()
	var multiplier: float = clampf(fog_scale_percent / 100.0, 0.90, 1.20)

	for world_environment in _get_world_environments():
		if world_environment.environment == null:
			continue

		var environment: Environment = world_environment.environment
		var environment_id: int = environment.get_instance_id()
		if not fog_originals.has(environment_id):
			continue

		var original: Dictionary = fog_originals[environment_id]
		environment.fog_density = maxf(0.0, float(original["fog_density"]) * multiplier)


func apply_graphics_changes() -> void:
	_apply_graphics_settings()
	save_settings()


func reset_graphics_to_default() -> void:
	fps_limit = default_fps_limit if FPS_LIMITS.has(default_fps_limit) else 60
	vsync_mode = clampi(default_vsync_mode, 0, 2)
	window_mode = clampi(default_window_mode, 0, 3)
	antialiasing_mode = clampi(default_antialiasing, 0, 2)
	resolution_scale_value = clampf(default_resolution_scale, 0.0, 100.0)
	fog_scale_percent = clampf(default_fog_scale_percent, 90.0, 120.0)
	_apply_graphics_settings()
	save_settings()
	_show_graphics_page()


# -----------------------------------------------------------------------------
# ABA ÁUDIO
# -----------------------------------------------------------------------------

func _show_audio_page() -> void:
	_change_page("audio", _build_audio_page)


func _build_audio_page() -> void:
	content.add_child(_create_title("Áudio"))
	content.add_child(_create_subtitle("Volume geral, música e efeitos sonoros."))
	content.add_child(_create_separator())

	master_slider = _create_volume_slider("Volume geral", master_volume, _on_master_volume_changed)
	music_slider = _create_volume_slider("Música", music_volume, _on_music_volume_changed)
	sfx_slider = _create_volume_slider("Efeitos sonoros", sfx_volume, _on_sfx_volume_changed)

	content.add_child(master_slider.get_parent())
	content.add_child(music_slider.get_parent())
	content.add_child(sfx_slider.get_parent())

	content.add_child(_create_separator())
	var reset_button: Button = Button.new()
	reset_button.text = "Restaurar volumes padrão"
	reset_button.custom_minimum_size.y = 38.0
	reset_button.pressed.connect(reset_audio_to_default)
	content.add_child(reset_button)

	var apply_button: Button = Button.new()
	apply_button.text = "Aplicar e salvar"
	apply_button.custom_minimum_size.y = 38.0
	apply_button.pressed.connect(apply_and_save_audio)
	content.add_child(apply_button)


func _create_volume_slider(label_text: String, initial_value: float, callback: Callable) -> HSlider:
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)

	var label: Label = _create_label(label_text, 14, text_color)
	box.add_child(label)

	var slider: HSlider = HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 100.0
	slider.step = 1.0
	slider.value = initial_value
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(callback)
	slider.drag_ended.connect(_on_audio_slider_released)
	box.add_child(slider)

	return slider


func _on_master_volume_changed(value: float) -> void:
	master_volume = value
	apply_bus_volume(master_bus_name, master_volume)


func _on_music_volume_changed(value: float) -> void:
	music_volume = value
	apply_bus_volume(music_bus_name, music_volume)


func _on_sfx_volume_changed(value: float) -> void:
	sfx_volume = value
	apply_bus_volume(sfx_bus_name, sfx_volume)


func _on_audio_slider_released(_changed: bool) -> void:
	save_settings()


func apply_and_save_audio() -> void:
	_apply_audio_settings()
	save_settings()


func _apply_audio_settings() -> void:
	apply_bus_volume(master_bus_name, master_volume)
	apply_bus_volume(music_bus_name, music_volume)
	apply_bus_volume(sfx_bus_name, sfx_volume)


func apply_bus_volume(bus_name: String, value: float) -> void:
	var bus_index: int = AudioServer.get_bus_index(bus_name)
	if bus_index == -1:
		return

	var linear: float = clampf(value / 100.0, 0.0, 1.0)
	if linear <= 0.0:
		AudioServer.set_bus_mute(bus_index, true)
		AudioServer.set_bus_volume_db(bus_index, -80.0)
	else:
		AudioServer.set_bus_mute(bus_index, false)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(linear))


func reset_audio_to_default() -> void:
	master_volume = clampf(default_master_volume, 0.0, 100.0)
	music_volume = clampf(default_music_volume, 0.0, 100.0)
	sfx_volume = clampf(default_sfx_volume, 0.0, 100.0)
	_apply_audio_settings()
	save_settings()
	_show_audio_page()


# -----------------------------------------------------------------------------
# ABA ANIMAÇÕES
# -----------------------------------------------------------------------------

func _show_animations_page() -> void:
	_change_page("animations", _build_animations_page)


func _build_animations_page() -> void:
	content.add_child(_create_title("Animações"))
	content.add_child(_create_subtitle("Transições do menu e das abas de configuração."))
	content.add_child(_create_separator())

	content.add_child(_create_section_label("Animação do menu"))
	var transition_options: Array[String] = ["Nenhuma", "Fade", "Slide", "Fade + Slide"]
	_add_option_row("Ao abrir / fechar", transition_options, menu_transition, _on_menu_transition_selected)
	_add_option_row("Ao trocar de aba", transition_options, page_transition, _on_page_transition_selected)

	content.add_child(_create_separator())
	content.add_child(_create_section_label("Ajustes de movimento"))
	var curve_options: Array[String] = ["Suave (Quad)", "Cúbica", "Quíntica"]
	_add_option_row("Curva da animação", curve_options, animation_curve, _on_animation_curve_selected)

	var duration_header: HBoxContainer = HBoxContainer.new()
	var duration_title: Label = _create_label("Duração", 14, text_color)
	duration_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	duration_header.add_child(duration_title)
	var duration_value: Label = _create_label("%.2f s" % animation_duration, 13, accent_color)
	duration_value.name = "DurationValue"
	duration_header.add_child(duration_value)
	content.add_child(duration_header)

	animation_duration_slider = HSlider.new()
	animation_duration_slider.min_value = 0.05
	animation_duration_slider.max_value = 0.80
	animation_duration_slider.step = 0.01
	animation_duration_slider.value = animation_duration
	animation_duration_slider.value_changed.connect(_on_animation_duration_changed)
	animation_duration_slider.drag_ended.connect(_on_animation_slider_released)
	content.add_child(animation_duration_slider)

	var distance_header: HBoxContainer = HBoxContainer.new()
	var distance_title: Label = _create_label("Distância do slide", 14, text_color)
	distance_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	distance_header.add_child(distance_title)
	var distance_value: Label = _create_label("%d px" % roundi(slide_distance), 13, accent_color)
	distance_value.name = "SlideDistanceValue"
	distance_header.add_child(distance_value)
	content.add_child(distance_header)

	slide_distance_slider = HSlider.new()
	slide_distance_slider.min_value = 8.0
	slide_distance_slider.max_value = 64.0
	slide_distance_slider.step = 1.0
	slide_distance_slider.value = slide_distance
	slide_distance_slider.value_changed.connect(_on_slide_distance_changed)
	slide_distance_slider.drag_ended.connect(_on_animation_slider_released)
	content.add_child(slide_distance_slider)

	reduce_motion_checkbox = CheckBox.new()
	reduce_motion_checkbox.text = "Reduzir / desativar animações"
	reduce_motion_checkbox.button_pressed = reduce_motion
	reduce_motion_checkbox.toggled.connect(_on_reduce_motion_toggled)
	content.add_child(reduce_motion_checkbox)

	content.add_child(_create_info_label("Fade altera a opacidade. Slide movimenta o painel ou o conteúdo da aba. Fade + Slide combina os dois efeitos."))

	content.add_child(_create_separator())
	var reset_button: Button = Button.new()
	reset_button.text = "Restaurar animações padrão"
	reset_button.custom_minimum_size.y = 38.0
	reset_button.pressed.connect(reset_animations_to_default)
	content.add_child(reset_button)

	var apply_button: Button = Button.new()
	apply_button.text = "Salvar animações"
	apply_button.custom_minimum_size.y = 38.0
	apply_button.pressed.connect(save_settings)
	content.add_child(apply_button)


func _on_menu_transition_selected(index: int) -> void:
	menu_transition = clampi(index, 0, 3)
	save_settings()


func _on_page_transition_selected(index: int) -> void:
	page_transition = clampi(index, 0, 3)
	save_settings()


func _on_animation_curve_selected(index: int) -> void:
	animation_curve = clampi(index, 0, 2)
	save_settings()


func _on_animation_duration_changed(value: float) -> void:
	animation_duration = clampf(value, 0.05, 0.80)
	var label: Label = content.find_child("DurationValue", true, false) as Label
	if label != null:
		label.text = "%.2f s" % animation_duration


func _on_slide_distance_changed(value: float) -> void:
	slide_distance = clampf(value, 8.0, 64.0)
	var label: Label = content.find_child("SlideDistanceValue", true, false) as Label
	if label != null:
		label.text = "%d px" % roundi(slide_distance)


func _on_reduce_motion_toggled(enabled: bool) -> void:
	reduce_motion = enabled
	save_settings()


func _on_animation_slider_released(_changed: bool) -> void:
	save_settings()


func reset_animations_to_default() -> void:
	menu_transition = clampi(default_menu_transition, 0, 3)
	page_transition = clampi(default_page_transition, 0, 3)
	animation_curve = clampi(default_animation_curve, 0, 2)
	animation_duration = clampf(default_animation_duration, 0.05, 0.80)
	slide_distance = clampf(default_slide_distance, 8.0, 64.0)
	reduce_motion = default_reduce_motion
	save_settings()
	_show_animations_page()


func _get_animation_transition():
	match animation_curve:
		1:
			return Tween.TRANS_CUBIC
		2:
			return Tween.TRANS_QUINT
		_:
			return Tween.TRANS_QUAD


# -----------------------------------------------------------------------------
# SALVAR / CARREGAR
# -----------------------------------------------------------------------------

func save_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	var load_error: Error = config.load(SAVE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_warning("BLR Settings: não foi possível ler o arquivo de configurações: " + error_string(load_error))

	config.set_value("graphics", "fps_limit", fps_limit)
	config.set_value("graphics", "vsync_mode", vsync_mode)
	config.set_value("graphics", "window_mode", window_mode)
	config.set_value("graphics", "antialiasing_mode", antialiasing_mode)
	config.set_value("graphics", "resolution_scale", resolution_scale_value)
	config.set_value("graphics", "fog_scale_percent", fog_scale_percent)

	config.set_value("audio", "master", master_volume)
	config.set_value("audio", "music", music_volume)
	config.set_value("audio", "sfx", sfx_volume)

	config.set_value("general", "language", language_code)

	config.set_value("animations", "menu_transition", menu_transition)
	config.set_value("animations", "page_transition", page_transition)
	config.set_value("animations", "curve", animation_curve)
	config.set_value("animations", "duration", animation_duration)
	config.set_value("animations", "slide_distance", slide_distance)
	config.set_value("animations", "reduce_motion", reduce_motion)

	var save_error: Error = config.save(SAVE_PATH)
	if save_error != OK:
		push_warning("BLR Settings: falha ao salvar configurações: " + error_string(save_error))


func _load_settings() -> void:
	var config: ConfigFile = ConfigFile.new()
	var load_error: Error = config.load(SAVE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_warning("BLR Settings: falha ao carregar configurações; serão usados os padrões.")
		return
	if load_error == ERR_FILE_NOT_FOUND:
		return

	fps_limit = int(config.get_value("graphics", "fps_limit", fps_limit))
	if not FPS_LIMITS.has(fps_limit):
		fps_limit = 60
	vsync_mode = clampi(int(config.get_value("graphics", "vsync_mode", vsync_mode)), 0, 2)
	window_mode = clampi(int(config.get_value("graphics", "window_mode", window_mode)), 0, 3)
	antialiasing_mode = clampi(int(config.get_value("graphics", "antialiasing_mode", antialiasing_mode)), 0, 2)
	resolution_scale_value = clampf(float(config.get_value("graphics", "resolution_scale", resolution_scale_value)), 0.0, 100.0)
	fog_scale_percent = clampf(float(config.get_value("graphics", "fog_scale_percent", fog_scale_percent)), 90.0, 120.0)

	master_volume = clampf(float(config.get_value("audio", "master", master_volume)), 0.0, 100.0)
	music_volume = clampf(float(config.get_value("audio", "music", music_volume)), 0.0, 100.0)
	sfx_volume = clampf(float(config.get_value("audio", "sfx", sfx_volume)), 0.0, 100.0)

	language_code = String(config.get_value("general", "language", language_code))

	menu_transition = clampi(int(config.get_value("animations", "menu_transition", menu_transition)), 0, 3)
	page_transition = clampi(int(config.get_value("animations", "page_transition", page_transition)), 0, 3)
	animation_curve = clampi(int(config.get_value("animations", "curve", animation_curve)), 0, 2)
	animation_duration = clampf(float(config.get_value("animations", "duration", animation_duration)), 0.05, 0.80)
	slide_distance = clampf(float(config.get_value("animations", "slide_distance", slide_distance)), 8.0, 64.0)
	reduce_motion = bool(config.get_value("animations", "reduce_motion", reduce_motion))

	var localization_manager: Node = get_node_or_null("/root/LocalizationManager")
	if localization_manager != null and localization_manager.has_method("change_language"):
		localization_manager.call("change_language", language_code)


# -----------------------------------------------------------------------------
# ABRIR / FECHAR
# -----------------------------------------------------------------------------

func open_settings() -> void:
	if opened or root_panel == null:
		return
	opened = true
	root_panel.visible = true

	if menu_tween != null and menu_tween.is_running():
		menu_tween.kill()

	var use_fade: bool = not reduce_motion and (menu_transition == 1 or menu_transition == 3)
	var use_slide: bool = not reduce_motion and (menu_transition == 2 or menu_transition == 3)

	root_panel.position.x = -panel_width * ui_scale if use_slide else 0.0
	root_panel.modulate.a = 0.0 if use_fade else 1.0

	if not use_fade and not use_slide:
		return

	menu_tween = create_tween()
	menu_tween.set_trans(_get_animation_transition())
	menu_tween.set_ease(Tween.EASE_OUT)
	menu_tween.set_parallel(true)
	if use_slide:
		menu_tween.tween_property(root_panel, "position:x", 0.0, animation_duration)
	if use_fade:
		menu_tween.tween_property(root_panel, "modulate:a", 1.0, animation_duration)


func close_settings() -> void:
	if not opened or root_panel == null:
		return
	opened = false

	if menu_tween != null and menu_tween.is_running():
		menu_tween.kill()

	var use_fade: bool = not reduce_motion and (menu_transition == 1 or menu_transition == 3)
	var use_slide: bool = not reduce_motion and (menu_transition == 2 or menu_transition == 3)

	if not use_fade and not use_slide:
		root_panel.visible = false
		root_panel.position.x = 0.0
		root_panel.modulate.a = 1.0
		return

	menu_tween = create_tween()
	menu_tween.set_trans(_get_animation_transition())
	menu_tween.set_ease(Tween.EASE_IN)
	menu_tween.set_parallel(true)
	if use_slide:
		menu_tween.tween_property(root_panel, "position:x", -panel_width * ui_scale, animation_duration)
	if use_fade:
		menu_tween.tween_property(root_panel, "modulate:a", 0.0, animation_duration)
	menu_tween.chain().tween_callback(_finish_close_animation)


func _finish_close_animation() -> void:
	if not opened and is_instance_valid(root_panel):
		root_panel.visible = false
		root_panel.position.x = 0.0
		root_panel.modulate.a = 1.0


func open_settings_instant() -> void:
	opened = true
	if root_panel != null:
		root_panel.visible = true
		root_panel.position.x = 0.0
		root_panel.modulate.a = 1.0


func close_settings_instant() -> void:
	opened = false
	if root_panel != null:
		root_panel.visible = false
		root_panel.position.x = 0.0
		root_panel.modulate.a = 1.0


func toggle_settings() -> void:
	if opened:
		close_settings()
	else:
		open_settings()


# -----------------------------------------------------------------------------
# HELPERS DE UI
# -----------------------------------------------------------------------------

func _add_option_row(label_text: String, options: Array[String], selected_index: int, callback: Callable) -> OptionButton:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var label: Label = _create_label(label_text, 14, text_color)
	label.custom_minimum_size.x = 205.0
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(label)

	var option: OptionButton = OptionButton.new()
	option.custom_minimum_size = Vector2(220.0, 34.0)
	option.size_flags_horizontal = Control.SIZE_SHRINK_END
	for i in range(options.size()):
		option.add_item(options[i], i)
	if not options.is_empty():
		option.select(clampi(selected_index, 0, options.size() - 1))
	option.item_selected.connect(callback)
	row.add_child(option)
	content.add_child(row)
	return option


func _create_title(label_text: String) -> Label:
	return _create_label(label_text, 26, text_color)


func _create_subtitle(label_text: String) -> Label:
	return _create_label(label_text, 14, muted_text_color)


func _create_section_label(label_text: String) -> Label:
	var label: Label = _create_label(label_text, 17, accent_color)
	label.custom_minimum_size.y = 28.0
	return label


func _create_info_label(label_text: String) -> Label:
	var label: Label = _create_label(label_text, 12, muted_text_color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _create_label(label_text: String, font_size: int, color: Color) -> Label:
	var label: Label = Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _create_separator() -> HSeparator:
	var separator: HSeparator = HSeparator.new()
	separator.custom_minimum_size.y = 8.0
	return separator


func _make_panel_style(color: Color, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _clear_container(container: Container) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()
