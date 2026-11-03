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
- 2D anti-aliasing selection.
- Texture filtering: nearest or linear.
- Optional pixel snapping control.
- FPS limit presets: 30, 60, 120, 144, 240, or unlimited.
- Inspector-configurable defaults and a graphics reset option.

**Renderer note:** the project is configured to use Godot's GL Compatibility renderer. In that renderer, the anti-aliasing selector enables or disables FXAA; the 2x, 4x, and 8x MSAA levels are used by renderers that support 2D MSAA.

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
- Panel width, UI scale, colors, animation duration, and other defaults are exposed in the Inspector.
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

## Current limitations and development notes

- The menu's visible interface is currently English-only.
- The script checks for an optional autoload at `/root/LocalizationManager` and calls `change_language()` when available, but a complete language selector and language-setting save flow are not implemented in this menu yet.
- The exported `sidebar_color` and `accent_color` properties are declared for theming, but the current script comments indicate they are not yet applied to the runtime UI.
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
