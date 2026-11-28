<p align="center">
  <img src="assets/imgs/Logo.png" alt="Settings Menu for Godot logo" width="180">
</p>

<h1 align="center">Settings Menu — Godot 3D</h1>

<p align="center">
  A code-generated 3D settings menu for Godot 4 projects, focused on graphics,
  rendering quality, performance, audio, and interface animations.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Godot-4.7-478cbf?logo=godot-engine&logoColor=white" alt="Godot 4.7">
  <img src="https://img.shields.io/badge/Language-GDScript-478cbf" alt="GDScript">
  <img src="https://img.shields.io/badge/License-MIT-green" alt="MIT License">
  <img src="https://img.shields.io/badge/Branch-3D%20Settings%20Menu-blue" alt="3D Settings Menu branch">
  <img src="https://img.shields.io/badge/Status-Development-orange" alt="In development">
</p>

## Overview

**Settings Menu — Godot 3D** is an experimental settings interface built with GDScript. The complete interface is generated at runtime by a single `CanvasLayer` script, without requiring a pre-authored hierarchy of menu controls.

This branch introduces settings intended for 3D games. It removes the previous 2D-specific options and input-remapping page, replacing them with 3D rendering controls such as resolution scaling, WorldEnvironment fog intensity, and 3D anti-aliasing.

The project is a reusable starting point, not a packaged Godot Asset Library plugin. Test and adapt it in the target project before shipping.

## Preview

> **Screenshots coming soon.**
>
> The interface is being updated for the 3D version. New screenshots and previews of the current menu will be added here in a future update.
>
> The screenshots from the previous 2D-oriented menu are intentionally not displayed in this branch.

## Features

### 3D Graphics

- **FPS limit:** 30 or 60 FPS.
- **V-Sync:** disabled, enabled, or enabled with a 30 FPS cap.
- **Window mode:** windowed, borderless windowed, fullscreen, and borderless fullscreen.
- **Anti-aliasing:** Original, Light, and Advanced.
- **3D resolution scale:** adjustable from 80% to 120% of the project's original scale.
  - Slider value 0: 80% of the original.
  - Slider value 50: 100% (original).
  - Slider value 100: 120% of the original.
- **Fog intensity:** adjustable from 90% to 120% of the original WorldEnvironment fog density.
- **Graphics reset:** restores the defaults configured in the Inspector.

The resolution scale is applied through the active `Viewport` 3D scaling properties. Increasing it above the original value can significantly increase GPU workload.

Fog intensity modifies the `fog_density` property of discovered `WorldEnvironment` resources. It does not enable fog automatically. The target environment must already have fog enabled. If the project has multiple environments or the automatic search does not find the intended one, assign `world_environment_path` in the Inspector.

**Anti-aliasing renderer note:** the menu captures the project's original anti-aliasing values for the Original option. In the Compatibility renderer, the Light option uses MSAA 2x and Advanced uses MSAA 4x. In renderers that support screen-space FXAA, Light uses FXAA and Advanced uses MSAA 4x. Verify the selected mode with the renderer used by your project.

### Audio

- Separate volume sliders for Master, Music, and SFX buses.
- Configurable audio bus names through exported properties.
- Volume values are converted to decibels and restored when the game starts.
- Reset-to-default and apply actions.

The default bus names are `Master`, `Music`, and `SFX`. The latter two must exist in the target project's Audio Bus Layout, or their names must be changed in the Inspector.

### General and localization

- Optional language selector integrated with a `LocalizationManager` autoload.
- Settings are saved locally using Godot's `ConfigFile` API.
- The menu continues to work when no compatible localization manager is present.

The localization manager is an integration point; this repository does not include translation catalogs or a complete localization system.

### Interface animations

- Menu opening and closing: None, Fade, Slide, or Fade + Slide.
- Page transitions: None, Fade, Slide, or Fade + Slide.
- Animation curves: Quad, Cubic, and Quint.
- Adjustable animation duration and slide distance.
- Reduce-motion option.

### Persistence and UI

- Settings are stored in `user://blr_settings.cfg`.
- The panel, sidebar, pages, and controls are generated at runtime.
- Panel dimensions, colors, UI scale, audio defaults, graphics defaults, and animation defaults are configurable in the Inspector.
- The menu opens and closes with a configurable key (Escape by default) or an optional external button reference.

## Getting started

### Run the demo

1. Install [Godot 4.7](https://godotengine.org/download/).
2. Clone or download this repository and switch to the `feature/3d-settings-menu` branch.
3. Import the repository's `project.godot` file in Godot's Project Manager.
4. Open the project and run the configured main scene with **F6** or **F5**.

The included scene is a demonstration of the settings script, not a complete game.

### Integrate the menu into another project

1. Copy `cenes/settings.gd` into your project.
2. Add a `CanvasLayer` node to the scene where the menu should live.
3. Attach `settings.gd` to that `CanvasLayer`.
4. Configure the exported properties in the Inspector.
5. Optionally assign a `Button` to `open_button`; pressing it calls `open_settings()`.
6. Ensure the configured audio buses exist in the project's Audio Bus Layout.
7. If you use localization, add an autoload named `LocalizationManager` that exposes a `LANGUAGES` dictionary and a `change_language(code)` method.

The script creates its panel and page controls in `_ready()`; you do not need to recreate the menu's internal UI nodes manually.

### Configure the 3D environment

- Ensure the active camera uses a `Viewport` with 3D scaling enabled.
- Set the intended `WorldEnvironment` as the active environment and enable its fog before using the fog intensity slider.
- If automatic environment discovery is not suitable, set `world_environment_path` to the desired `WorldEnvironment` node.
- Test anti-aliasing options with the rendering method selected in `project.godot`.

## Project structure

```text
.
├── assets/
│   └── imgs/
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

- The menu is a prototype and has not been documented as a tested, drop-in plugin package.
- Fog control changes the density of existing fog; it does not enable fog or create a WorldEnvironment.
- The 3D resolution scale changes rendering workload and may affect performance substantially, especially above 100%.
- Anti-aliasing behavior depends on the active rendering method and hardware.
- Localization requires a compatible autoload supplied by the target project.
- The screenshots for this 3D version have not been added yet; they will be published in a future update.

Issues and focused improvement proposals are tracked in the [GitHub Issues](https://github.com/DarlysonGabriel/Settings-Menu-Godot/issues) page.

## AI-assisted development

Generative AI tools have been used as development assistance for analysis, debugging, and problem-solving. The maintainer reviews suggestions and remains responsible for project decisions, implementation, and verification.

## License

The project includes an [MIT License](LICENSE). Check the origin and licensing of any third-party resources before redistributing them; the repository's code license should not be assumed to override the terms of separate assets.

---

<p align="center">
  <sub>Maintained by <a href="https://github.com/DarlysonGabriel">DarlysonGabriel</a>.</sub>
</p>
