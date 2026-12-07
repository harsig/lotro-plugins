#!/usr/bin/env bash
# Installs the BatteryStatus plugin (as symlinks, so edits here are live after
# /plugins refresh) and the battery feeder as a systemd user service.
set -eu
HERE="$(cd "$(dirname "$0")" && pwd)"
LOTRO_DOCS="${LOTRO_DOCS:-$HOME/.local/share/Steam/steamapps/compatdata/212500/pfx/drive_c/users/steamuser/Documents/The Lord of the Rings Online}"
PLUGINS="$LOTRO_DOCS/Plugins/Agold"

mkdir -p "$PLUGINS"
ln -sfn "$HERE/Plugins/Agold/BatteryStatus.plugin" "$PLUGINS/BatteryStatus.plugin"
ln -sfn "$HERE/Plugins/Agold/BatteryStatus"        "$PLUGINS/BatteryStatus"
echo "Plugin linked into $PLUGINS"

mkdir -p "$HOME/.local/bin" "$HOME/.config/systemd/user"
ln -sfn "$HERE/helper/battery-feeder.sh" "$HOME/.local/bin/lotro-battery-feeder"
cp "$HERE/helper/lotro-battery-feeder.service" "$HOME/.config/systemd/user/"
systemctl --user daemon-reload
systemctl --user enable --now lotro-battery-feeder.service
echo "Feeder service running: systemctl --user status lotro-battery-feeder"
