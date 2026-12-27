[ "$(getprop ro.product.model)" = P30 ] || abort "P30 required"
[ "$(getprop ro.boot.slot_suffix)" = _a ] || abort "Android A required"
[ -r /sys/class/power_supply/sc27xx-fgu/capacity ] || abort "SC27xx required"
[ -r /sys/class/power_supply/battery/capacity ] || abort "charger-manager required"
old=/data/adb/modules/p30_battery_reader
if [ -d "$old" ] && [ ! -e "$old/disable" ] && [ ! -e "$old/remove" ]; then
    abort "Disable p30_battery_reader before installing"
fi
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
