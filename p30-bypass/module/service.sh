#!/system/bin/sh
# P30 Android 16. Only toggle the charger-manager user hold.
dir=${0%/*}
base=/sys/class/power_supply
hold=$base/battery/charger.0/stop_charge
cfg=/data/user_de/0/org.teclast.p30.bypass/files/mode
[ "$(getprop ro.product.model)" = P30 ] || exit 1
[ "$(getprop ro.boot.slot_suffix)" = _a ] || exit 1
[ -w "$hold" ] && [ -d "$base/bq2560x_charger" ] || exit 1
owned=0
release_hold() {
    if [ "$owned" = 1 ]; then
        echo 0 > "$hold" && owned=0
    fi
}
trap 'release_hold' EXIT
trap 'exit' TERM INT
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done
number() {
    case "$1" in ''|*[!0-9]*|0?*|?????*) return 1;; esac
}
policy() {
    mode=stock
    lo=60
    hi=85
    if [ -f "$cfg" ] && [ ! -L "$cfg" ]; then
        IFS=' ' read -r mode lo hi extra < "$cfg" || return 1
        [ -z "$extra" ] || return 1
    fi
    number "$lo" && number "$hi" && [ "$lo" -ge 25 ] &&
        [ "$hi" -le 100 ] && [ "$hi" -ge $((lo+5)) ] || return 1
    read -r online < "$base/battery/online" && [ "$online" = 1 ] || return 1
    read -r raw < "$base/sc27xx-fgu/capacity" && number "$raw" &&
        [ "$raw" -gt 200 ] && [ "$raw" -le 1000 ] || return 1
    case "$mode" in
        bypass) [ "$owned" = 1 ] || [ "$raw" -ge 250 ];;
        window) [ "$raw" -ge $((hi*10)) ] ||
            { [ "$owned" = 1 ] && [ "$raw" -gt $((lo*10)) ]; };;
        *) return 1;;
    esac
}
while [ -d "$dir" ] && [ ! -f "$dir/disable" ] && [ ! -f "$dir/remove" ]; do
    if policy; then
        read -r state < "$base/bq2560x_charger/status" || state=unknown
        read -r path < "$base/battery/charger.0/enable_power_path" || path=0
        read -r health < "$base/battery/health" || health=unknown
        # Full and thermal holds also read as stop_charge=1. Do not undo them.
        if [ "$state" = Charging ] && [ "$path" = 1 ] && [ "$health" = Good ]; then
            echo 1 > "$hold" && owned=1
        fi
    else
        release_hold
    fi
    sleep 8
done
