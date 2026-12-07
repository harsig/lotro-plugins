#!/usr/bin/env bash
# Feeds the host's battery state to the LOTRO BatteryStatus plugin.
# Writes PluginData/<account>/AllServers/BatteryStatus.plugindata for every
# account folder found, every $INTERVAL seconds.
#
#   LOTRO_DOCS  path to "Documents/The Lord of the Rings Online"
#   INTERVAL    seconds between writes (default 10)
#   --once      write once and exit
set -u

LOTRO_DOCS="${LOTRO_DOCS:-$HOME/.local/share/Steam/steamapps/compatdata/212500/pfx/drive_c/users/steamuser/Documents/The Lord of the Rings Online}"
INTERVAL="${INTERVAL:-10}"
KEY="BatteryStatus"

read_file() { [ -r "$1" ] && cat "$1" 2>/dev/null; }

find_battery() {
    for d in /sys/class/power_supply/*; do
        [ "$(read_file "$d/type")" = "Battery" ] && [ "$(read_file "$d/present" || echo 1)" != "0" ] && { echo "$d"; return; }
    done
}

# Prints the plugindata body (Lua table) on stdout.
build_data() {
    local bat percent status now full rate minutes=0
    bat="$(find_battery)"
    if [ -z "$bat" ]; then
        printf 'return\n{\n\t["stamp"] = "%s",\n}\n' "$(date +%s)"
        return
    fi
    percent="$(read_file "$bat/capacity")"
    status="$(read_file "$bat/status")"

    # energy_* (µWh) / power_now (µW), or charge_* (µAh) / current_now (µA)
    now="$(read_file "$bat/energy_now" || read_file "$bat/charge_now")"
    full="$(read_file "$bat/energy_full" || read_file "$bat/charge_full")"
    rate="$(read_file "$bat/power_now" || read_file "$bat/current_now")"
    rate="${rate#-}"
    if [ -n "$now" ] && [ -n "$full" ] && [ -n "$rate" ] && [ "$rate" -gt 0 ]; then
        case "$status" in
            Discharging) minutes=$(( now * 60 / rate )) ;;
            Charging)    minutes=$(( (full - now) * 60 / rate )) ;;
        esac
    fi

    printf 'return\n{\n\t["percent"] = "%s",\n\t["status"] = "%s",\n\t["minutes"] = "%s",\n\t["stamp"] = "%s",\n}\n' \
        "${percent:-}" "${status//\"/}" "$minutes" "$(date +%s)"
}

write_all() {
    local data acct dir found=0
    data="$(build_data)"
    for acct in "$LOTRO_DOCS"/PluginData/*/; do
        [ -d "$acct" ] || continue
        dir="${acct}AllServers"
        mkdir -p "$dir"
        printf '%s' "$data" > "$dir/$KEY.plugindata.tmp" && mv -f "$dir/$KEY.plugindata.tmp" "$dir/$KEY.plugindata"
        found=1
    done
    [ "$found" = 1 ] || echo "battery-feeder: no account folder under $LOTRO_DOCS/PluginData (log in to LOTRO once)" >&2
}

if [ "${1:-}" = "--once" ]; then
    write_all
    exit 0
fi
while true; do
    write_all
    sleep "$INTERVAL"
done
