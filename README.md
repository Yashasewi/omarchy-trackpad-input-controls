# Trackpad Settings

A Quattro bar widget for changing Hyprland pointer and trackpad settings from Omarchy.

![Trackpad Settings panel](preview.png)

## Requirements

- Omarchy Quattro with Hyprland
- `hyprctl`, provided by Hyprland
- Python 3, provided by Omarchy

The plugin runs inside Omarchy Shell with your user permissions. It does not use `sudo` or network access.

## Install

```bash
omarchy plugin add https://github.com/Yashasewi/omarchy-trackpad-input-controls.git --enable --yes
```

The widget is added to the right side of the bar. Click its pointer icon to open the controls.

## First-Time Setup

Click **Enable Input Controls** in the panel. After confirmation, it:

1. Creates `~/.config/hypr/trackpad_input_controls.lua` with the plugin's settings.
2. Appends one clearly marked, removable optional include block to `~/.config/hypr/hyprland.lua`.
3. Reloads Hyprland.

It does not rewrite `~/.config/hypr/input.lua` or any of your other input overrides.

## Controls

- Pointer sensitivity
- Acceleration profile (adaptive or flat)
- Trackpad scroll speed
- Natural scrolling
- Disable trackpad while typing
- Tap to click
- Tap and drag
- Reset all controls to plugin defaults

Changes apply immediately with `hyprctl` and persist in `~/.config/hypr/trackpad_input_controls.lua`. Normal adjustments do not reload Hyprland.

## Remove

Remove the plugin's dedicated Hyprland settings first:

```bash
~/.config/omarchy/plugins/io.github.yashasewi.trackpad-input-controls/input-control remove --delete-settings
```

Then disable and remove the plugin:

```bash
omarchy plugin disable io.github.yashasewi.trackpad-input-controls
omarchy plugin remove io.github.yashasewi.trackpad-input-controls
```

To keep the settings for a future reinstall, omit `--delete-settings`. The helper removes only its exact marked include block. If you edited that block manually, it refuses to change `hyprland.lua` and asks you to remove it yourself.

## Development

```bash
omarchy plugin validate .
qmllint -I "$OMARCHY_PATH/shell" BarWidget.qml Panel.qml
```

This project is independent and is not submitted to the Omarchy Plugin Marketplace.
