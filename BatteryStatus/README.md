# BatteryStatus

A small draggable window in LOTRO that shows the laptop battery: a battery icon
plus `95% -  2:13` (`+` charging, `-` discharging, `=` plugged in/full, time left
when known). Green above 50 %, yellow up to 50 %, red at 20 % and below.

## How it works

LOTRO's Lua sandbox can't read anything from the OS, so a small helper on the
host (`helper/battery-feeder.sh`) reads `/sys/class/power_supply` every 10 s and
writes `PluginData/<account>/AllServers/BatteryStatus.plugindata`. The plugin
re-reads that file every 5 s. If the file stops changing for 45 s the window
shows `stale`; with no file it shows `no helper`.

## Install (Linux, Steam/Proton)

```sh
./install.sh
```

This symlinks the plugin into
`.../compatdata/212500/.../Documents/The Lord of the Rings Online/Plugins/Agold/`
and starts the feeder as the systemd user service `lotro-battery-feeder`.
Set `LOTRO_DOCS` if your LOTRO documents folder is somewhere else.

In game: `/plugins load BatteryStatus` (or use the Plugin Manager to auto-load it).

## In game

- Drag the window to move it; position is saved per character.
- `/battery` toggles, `/battery show|hide|reset`.

## Layout

```
Plugins/Agold/BatteryStatus.plugin      plugin manifest
Plugins/Agold/BatteryStatus/Main.lua    settings, /battery command
Plugins/Agold/BatteryStatus/BatteryWindow.lua
helper/battery-feeder.sh                host-side writer (--once for a single write)
helper/lotro-battery-feeder.service     systemd user unit
install.sh
```
