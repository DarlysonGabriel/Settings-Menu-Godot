<p align="center">
  <img src="assets/imgs/Logo.png" alt="Settings Menu for Godot logo" width="180">
</p>

<h1 align="center">Settings Menu — Godot</h1>

<p align="center">
  A code-generated settings menu prototype for Godot 4 projects.
  Configure graphics, audio, keyboard bindings, and gamepad input from one reusable CanvasLayer script.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.7-478cbf?logo=godot-engine&logoColor=white" alt="Godot 4.7">
  <img src="https://img.shields.io/badge/Language-GDScript-478cbf" alt="GDScript">
  <img src="https://img.shields.io/badge/License-MIT-green" alt="MIT License">
  <img src="https://img.shields.io/badge/Status-Prototype-orange" alt="Prototype">
</p>

## Overview

**Settings Menu — Godot** is an experimental, reusable settings interface built with GDScript. Its UI is generated at runtime, so the menu does not depend on a large pre-authored control hierarchy.

The project is intended as a starting point for small and medium-sized games. You can use the included demo scene to inspect the menu, then adapt the script to your own project's input actions, audio buses, visual style, and defaults.

This repository is a prototype rather than a packaged Godot Asset Library plugin. Integration and compatibility should be tested in the target game before release.

## Preview

<p align="center">
  <img src="assets/imgs/1.jpg" alt="Settings menu preview — first screenshot" width="720">
</p>

<p align="center">
  <img src="assets/imgs/2.jpg" alt="Settings menu preview — second screenshot" width="720">
</p>

## Features

### Graphics

- V-Sync: disabled, enabled, or adaptive.
- Window mode: windowed, borderless windowed, fullscreen, and borderless fullscreen.
- 2D MSAA selection on renderers that support it.
- Texture filtering: nearest or linear.
- Optional pixel snapping control.
- FPS limit presets: 30, 60, 120, 144, 240, or unlimited.
- Inspector-configurable defaults and a graphics reset option.

**Renderer note:** the demo project uses Godot's GL Compatibility renderer, which does not support the 2D MSAA setting exposed here. The anti-aliasing control is therefore shown as unavailable and disabled in Compatibility mode. On renderers that support 2D MSAA, the menu exposes Disabled, 2x, 4x, and 8x. This setting controls 2D MSAA only; it does not configure 3D MSAA or FXAA.

### Audio

- Separate volume sliders for the Master, Music, and SFX buses.
- Configurable bus names through exported properties.
- Volume values are converted to decibels and restored when the project starts.
- Reset-to-default and apply actions.

The default bus names are `Master`, `Music`, and `SFX`. The latter two must exist in the target project's Audio Bus Layout, or be changed in the Inspector to match the project's actual bus names.

### Controls

- Runtime remapping for keyboard keys.
- Runtime remapping for gamepad buttons.
- Runtime remapping for gamepad axes.
- Configurable action names, display labels, and default keyboard keys.
- Existing InputMap bindings are kept when the menu initializes and default bindings are only added when an action has no events.
- A reset option restores the configured keyboard defaults and clears custom gamepad bindings for the managed actions.

The game itself must use the same InputMap action names configured in the menu. The menu changes bindings; it does not implement the player's movement or gameplay actions.

### Persistence and UI

- Settings are saved locally through Godot's `ConfigFile` API.
- Save location: `user://settings.cfg`.
- The panel, sidebar, pages, and controls are created by the script at runtime.
- Panel width, UI scale, sidebar/accent colors, animation duration, localization manager path, and other defaults are exposed in the Inspector.
- Sidebar and navigation-button colors are applied at runtime from `sidebar_color` and `accent_color`.
- The menu can open through a configured key or an optional button reference.

## Getting started

### Run the demo

1. Install [Godot 4.7](https://godotengine.org/download/).
2. Clone or download this repository.
3. Import the repository's `project.godot` file in Godot's Project Manager.
4. Open the project and run the configured main scene with **F6** or **F5**.

The included scene is a demonstration of the settings script, not a complete game.

### Integrate the menu into another project

1. Copy `cenes/settings.gd` into your project.
2. Add a `CanvasLayer` node to the scene where the menu should live.
3. Attach `settings.gd` to that `CanvasLayer`.
4. Configure the exported properties in the Inspector.
5. Optionally assign a `Button` to `open_button`. Pressing it will call `open_settings()`.
6. Ensure the configured audio buses exist in the project's Audio Bus Layout.
7. Set the control action names to the same actions used by your game.
8. If you use localization, add an autoload named `LocalizationManager` (or set `localization_manager_path` to its node path).

The script creates its panel and page controls in `_ready()`; you do not need to recreate the menu's internal UI nodes manually.

### Configure the controls

The menu uses three exported arrays:

| Property | Purpose |
|---|---|
| `action_names` | InputMap action names that the menu will manage. |
| `action_labels` | Human-readable labels displayed beside each action. |
| `default_keys` | Keyboard defaults used when an action has no binding or when controls are reset. |

Keep the arrays aligned by index. For example, the first label and first default key belong to the first action name. Define the actions you want the player to remap, and make sure your game reads those same action names through Godot's InputMap.

### Configure audio

By default, the script looks for these AudioServer buses:

- `Master`
- `Music`
- `SFX`

Create the missing buses in your project's Audio Bus Layout, or change `master_bus_name`, `music_bus_name`, and `sfx_bus_name` in the Inspector. A bus that cannot be found is skipped by the current script.

## Project structure

```text
.
├── assets/
│   └── imgs/
│       ├── 1.jpg
│       ├── 2.jpg
│       └── Logo.png
├── cenes/
│   ├── main.tscn
│   └── settings.gd
├── icon.svg
├── LICENSE
├── project.godot
└── README.md
```

> The directory is currently named `cenes/`. The README preserves that exact path so the documented file locations match the repository.

## Localization integration

The menu can connect to a project-provided localization autoload. It does not ship translation catalogs or a localization manager; the target game remains responsible for translating its own interface and registering supported locales.

Set `localization_manager_path` to the autoload node (default: `/root/LocalizationManager`). The node must implement this interface:

| Method | Expected result |
|---|---|
| `get_supported_languages()` | An `Array` of locale codes (for example, `["en", "pt_BR"]`) or a `Dictionary` mapping locale codes to display labels. |
| `get_current_language()` | The currently active locale code as a `String`. |
| `change_language(code: String)` | Applies the requested locale in the game. |

When the manager is present and implements the interface, the General page displays a language selector. Selecting a locale calls `change_language(code)` and saves the active locale in `user://settings.cfg` under `[general]`. The saved locale is applied when the settings script loads.

If no compatible manager is present, the language selector is omitted and the rest of the settings menu continues to work. The menu's own labels remain English; the manager is responsible for translating the host game's text and any menu strings you choose to localize.

## Current limitations and development notes

- The demo project uses GL Compatibility. 2D MSAA is unavailable with this renderer, so its anti-aliasing control is disabled and explicitly reports that limitation. Choose a renderer that supports 2D MSAA to use the 2x/4x/8x options.
- Localization is an integration point, not a bundled translation system. No translation catalogs or `LocalizationManager` implementation are included.
- Audio controls depend on the target project's bus names and layout.
- The project has not been documented as a tested, drop-in plugin package. Verify behavior in your own project before shipping.

Issues and focused improvement proposals are tracked in the [GitHub Issues](https://github.com/DarlysonGabriel/Settings-Menu-Godot/issues) page.

## AI-assisted development

Generative AI tools have been used as development assistance for analysis, debugging, and problem-solving. The maintainer reviews suggestions and remains responsible for project decisions, implementation, and verification.

## License

The project includes an [MIT License](LICENSE). Check the origin and licensing of any third-party resources before redistributing them; the repository's code license should not be assumed to override the terms of separate assets.

---

<p align="center">
  <sub>Maintained by <a href="https://github.com/DarlysonGabriel">DarlysonGabriel</a>.</sub>
</p>
