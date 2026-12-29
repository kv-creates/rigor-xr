extends RefCounted
class_name RigorTheme

## RIGOR XR — "Obsidian & Brass" Scientific Instrument Design System
## Centralized color tokens, color-vision-safe discipline & chart scales,
## and reusable StyleBox builders for Desktop & OpenXR world-space panels.
## Local-first and offline: uses only built-in Godot fonts and procedural styles.

# --- Neutral Foundation (Warm Obsidian / Graphite) ---
const BG_VOID := Color("#111316")
const SURFACE_WELL := Color("#171A1F")
const SURFACE_PANEL := Color("#1D2128")
const SURFACE_ELEVATED := Color("#262C36")
const SURFACE_HEADER := Color("#16191F")
const SURFACE_HUD := Color(0.094, 0.106, 0.125, 0.96)

const BORDER_SUBTLE := Color("#2F3642")
const BORDER_STRONG := Color("#434C5C")
const BORDER_FOCUS := Color("#E2B35F")

const TEXT_PRIMARY := Color("#F3F1EC")
const TEXT_SECONDARY := Color("#C7C3BA")
const TEXT_MUTED := Color("#949088")
const TEXT_ON_ACCENT := Color("#16120B")

# --- Primary Brand Accent (Instrument Brass) ---
const ACCENT_PRIMARY := Color("#E2B35F")
const ACCENT_PRIMARY_HOVER := Color("#F0CA82")
const ACCENT_PRIMARY_PRESSED := Color("#C69642")

# --- Semantic Status Tokens ---
const STATUS_SUCCESS := Color("#5AC293")
const STATUS_CAUTION := Color("#E8B85C")
const STATUS_ERROR := Color("#E87C7C")

# --- Color-Vision-Safe Chart Series Tokens (Okabe-Ito inspired) ---
const CHART_PRIMARY := Color("#56B4E9")     # Sky Blue
const CHART_REFERENCE := Color("#E69F00")   # Amber Orange
const CHART_ADDITIONAL := Color("#C59BF2")  # Soft Iris
const CHART_GRID := Color("#2B313B")
const CHART_AXIS := Color("#9C9890")
const CHART_PLOT_BG := Color("#13161B")


static func discipline_accent(discipline: String) -> Color:
    match discipline.to_upper():
        "ENVIRONMENT":
            return Color("#4FC3C7") # Rain / water
        "LIFE SCIENCE":
            return Color("#5AC293") # Diffusion / biology
        "PHYSICS":
            return Color("#56B4E9") # Cerulean
        "ENGINEERING":
            return Color("#E69F00") # Machined Amber
        "CHEMISTRY":
            return Color("#C29BF5") # Amethyst
        "BIOPHYSICS":
            return Color("#5AC293") # Botanical Jade
        "CLIMATE SCIENCE":
            return Color("#4FC3C7") # Glacier Teal
        "GEOSCIENCE":
            return Color("#E58E63") # Terracotta
        "HYDRAULICS":
            return Color("#73A2F0") # Cobalt
        "ASTRONOMY":
            return Color("#EA8FBE") # Nebula Rose
        "ELECTROCHEMISTRY":
            return Color("#A8CE5F") # Anode Chartreuse
        _:
            return ACCENT_PRIMARY


static func discipline_code(discipline: String) -> String:
    match discipline.to_upper():
        "PHYSICS":
            return "PHY"
        "ENGINEERING":
            return "ENG"
        "CHEMISTRY":
            return "CHM"
        "BIOPHYSICS":
            return "BIO"
        "CLIMATE SCIENCE":
            return "CLM"
        "GEOSCIENCE":
            return "GEO"
        "HYDRAULICS":
            return "HYD"
        "ASTRONOMY":
            return "AST"
        "ELECTROCHEMISTRY":
            return "ELC"
        _:
            return "LAB"


static func make_box(
    bg: Color,
    border: Color = Color.TRANSPARENT,
    radius: int = 10,
    border_width: int = 1,
    pad_x: int = 14,
    pad_y: int = 10
) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = bg
    box.border_color = border
    box.set_border_width_all(border_width if border.a > 0.0 else 0)
    box.set_corner_radius_all(radius)
    box.content_margin_left = pad_x
    box.content_margin_right = pad_x
    box.content_margin_top = pad_y
    box.content_margin_bottom = pad_y
    return box


static func make_card_box(accent: Color, hovered: bool = false) -> StyleBoxFlat:
    var box := StyleBoxFlat.new()
    box.bg_color = Color("#222730") if hovered else SURFACE_PANEL
    box.border_color = Color(accent.r, accent.g, accent.b, 0.78) if hovered else BORDER_SUBTLE
    box.border_width_left = 1
    box.border_width_right = 1
    box.border_width_bottom = 1
    box.border_width_top = 3
    box.set_corner_radius_all(12)
    box.content_margin_left = 18
    box.content_margin_right = 18
    box.content_margin_top = 15
    box.content_margin_bottom = 14
    return box


static func apply_primary_button(button: Button, accent: Color = ACCENT_PRIMARY, min_height: float = 42.0) -> void:
    button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, min_height)
    button.focus_mode = Control.FOCUS_ALL
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_color_override("font_color", TEXT_ON_ACCENT)
    button.add_theme_color_override("font_hover_color", TEXT_ON_ACCENT)
    button.add_theme_color_override("font_pressed_color", TEXT_ON_ACCENT)
    button.add_theme_color_override("font_focus_color", TEXT_ON_ACCENT)
    button.add_theme_color_override("font_disabled_color", Color("#737069"))
    button.add_theme_font_size_override("font_size", 13)
    button.add_theme_stylebox_override("normal", make_box(accent, Color.TRANSPARENT, 8, 0, 16, 9))
    button.add_theme_stylebox_override("hover", make_box(accent.lightened(0.14), TEXT_PRIMARY, 8, 1, 16, 9))
    button.add_theme_stylebox_override("pressed", make_box(accent.darkened(0.14), accent.lightened(0.2), 8, 1, 16, 9))
    button.add_theme_stylebox_override("focus", make_box(accent.lightened(0.08), BORDER_FOCUS, 8, 2, 16, 9))
    button.add_theme_stylebox_override("disabled", make_box(Color("#252930"), BORDER_SUBTLE, 8, 1, 16, 9))


static func apply_secondary_button(button: Button, min_height: float = 38.0) -> void:
    button.custom_minimum_size.y = maxf(button.custom_minimum_size.y, min_height)
    button.focus_mode = Control.FOCUS_ALL
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_color_override("font_color", TEXT_PRIMARY)
    button.add_theme_color_override("font_hover_color", ACCENT_PRIMARY_HOVER)
    button.add_theme_color_override("font_pressed_color", ACCENT_PRIMARY)
    button.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
    button.add_theme_color_override("font_disabled_color", Color("#64615B"))
    button.add_theme_font_size_override("font_size", 12)
    button.add_theme_stylebox_override("normal", make_box(SURFACE_ELEVATED, BORDER_STRONG, 8, 1, 14, 8))
    button.add_theme_stylebox_override("hover", make_box(Color("#2F3643"), ACCENT_PRIMARY, 8, 1, 14, 8))
    button.add_theme_stylebox_override("pressed", make_box(Color("#1A1E25"), ACCENT_PRIMARY, 8, 1, 14, 8))
    button.add_theme_stylebox_override("focus", make_box(Color("#2B313C"), BORDER_FOCUS, 8, 2, 14, 8))
    button.add_theme_stylebox_override("disabled", make_box(Color("#181B21"), Color("#292E38"), 8, 1, 14, 8))


static func apply_input(input: LineEdit, min_height: float = 42.0) -> void:
    input.custom_minimum_size.y = maxf(input.custom_minimum_size.y, min_height)
    input.add_theme_color_override("font_color", TEXT_PRIMARY)
    input.add_theme_color_override("font_placeholder_color", TEXT_MUTED)
    input.add_theme_color_override("font_uneditable_color", STATUS_SUCCESS)
    input.add_theme_color_override("caret_color", ACCENT_PRIMARY)
    input.add_theme_font_size_override("font_size", 12)
    input.add_theme_stylebox_override("normal", make_box(SURFACE_WELL, BORDER_STRONG, 8, 1, 12, 8))
    input.add_theme_stylebox_override("focus", make_box(SURFACE_WELL, BORDER_FOCUS, 8, 2, 12, 8))
    input.add_theme_stylebox_override("read_only", make_box(Color("#16231F"), Color("#3E8569"), 8, 1, 12, 8))


static func apply_option_button(opt: OptionButton, min_height: float = 40.0) -> void:
    opt.custom_minimum_size.y = maxf(opt.custom_minimum_size.y, min_height)
    opt.focus_mode = Control.FOCUS_ALL
    opt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    opt.add_theme_color_override("font_color", TEXT_PRIMARY)
    opt.add_theme_color_override("font_hover_color", ACCENT_PRIMARY_HOVER)
    opt.add_theme_color_override("font_focus_color", TEXT_PRIMARY)
    opt.add_theme_color_override("font_pressed_color", ACCENT_PRIMARY)
    opt.add_theme_font_size_override("font_size", 12)
    opt.add_theme_stylebox_override("normal", make_box(SURFACE_WELL, BORDER_STRONG, 8, 1, 12, 8))
    opt.add_theme_stylebox_override("hover", make_box(SURFACE_ELEVATED, ACCENT_PRIMARY, 8, 1, 12, 8))
    opt.add_theme_stylebox_override("pressed", make_box(SURFACE_WELL, BORDER_FOCUS, 8, 1, 12, 8))
    opt.add_theme_stylebox_override("focus", make_box(SURFACE_WELL, BORDER_FOCUS, 8, 2, 12, 8))


static func apply_slider(slider: HSlider, accent: Color = ACCENT_PRIMARY) -> void:
    slider.custom_minimum_size.y = maxf(slider.custom_minimum_size.y, 26.0)
    slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    var track := StyleBoxFlat.new()
    track.bg_color = Color("#2C323E")
    track.set_corner_radius_all(4)
    track.content_margin_top = 3
    track.content_margin_bottom = 3
    slider.add_theme_stylebox_override("slider", track)

    var fill := StyleBoxFlat.new()
    fill.bg_color = accent
    fill.set_corner_radius_all(4)
    fill.content_margin_top = 3
    fill.content_margin_bottom = 3
    slider.add_theme_stylebox_override("grabber_area", fill)

    var fill_hi := StyleBoxFlat.new()
    fill_hi.bg_color = accent.lightened(0.14)
    fill_hi.set_corner_radius_all(4)
    fill_hi.content_margin_top = 3
    fill_hi.content_margin_bottom = 3
    slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)


static func make_badge(text_value: String, accent: Color, filled: bool = false) -> PanelContainer:
    var badge := PanelContainer.new()
    var bg := Color(accent.r, accent.g, accent.b, 0.16) if not filled else accent
    var border := Color(accent.r, accent.g, accent.b, 0.52) if not filled else Color.TRANSPARENT
    var fg := accent.lightened(0.16) if not filled else TEXT_ON_ACCENT
    badge.add_theme_stylebox_override("panel", make_box(bg, border, 6, 1, 8, 3))
    var lbl := Label.new()
    lbl.text = text_value
    lbl.add_theme_color_override("font_color", fg)
    lbl.add_theme_font_size_override("font_size", 10)
    lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    badge.add_child(lbl)
    return badge


static func make_step_header(step_num: String, title_text: String, accent: Color) -> Control:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 8)
    row.alignment = BoxContainer.ALIGNMENT_CENTER
    row.add_child(make_badge(step_num, accent, true))
    var lbl := Label.new()
    lbl.text = title_text
    lbl.add_theme_color_override("font_color", TEXT_PRIMARY)
    lbl.add_theme_font_size_override("font_size", 11)
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(lbl)
    return row
