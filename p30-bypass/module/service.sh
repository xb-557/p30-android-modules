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
trap 'release_hold; settings delete global p30_charge_service; settings delete global p30_fgu_sample' EXIT
trap 'exit' TERM INT
until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 3; done
number() {
    case "$1" in ''|*[!0-9]*|0?*|?????*) return 1;; esac
}
# P5Y6 stock /battery ocv-capacity-table-0, mV and 5% steps.
ocv_level() {
    mv=$1
    top=4313
    pct=100
    for bottom in 4254 4201 4151 4102 4060 4006 3973 3930 3882 3851 3829 3810 3795 3781 3765 3746 3722 3684 3602 3450; do
        if [ "$mv" -ge "$top" ]; then echo "$pct"; return; fi
        if [ "$mv" -ge "$bottom" ]; then
            echo $((pct-((top-mv)*5+(top-bottom)/2)/(top-bottom)))
            return
        fi
        pct=$((pct-5))
        top=$bottom
    done
    echo 0
}
# Use boot UI SOC plus net mAh only if the raw estimate is grossly
# inconsistent with the live OCV. Never write to the fuel gauge.
anchor=
checked=0
estimate() {
    level=$system
    source=system
    number "$system" && [ "$system" -le 100 ] || { level=; return; }
    number "$raw" && [ "$raw" -le 1000 ] || return
    read -r uv < "$base/sc27xx-fgu/voltage_ocv" || return
    case "$uv" in [34][0-9][0-9][0-9][0-9][0-9][0-9]) ;; *) return;; esac
    [ "$uv" -ge 3100000 ] && [ "$uv" -le 4500000 ] || return
    ref=$(ocv_level $((uv/1000)))
    gauge=$(((raw+5)/10))
    delta=$((ref-gauge))
    if [ "$delta" -lt 35 ] && [ "$delta" -gt -35 ] && [ -z "$anchor" ]; then
        level=$gauge
        source=fgu
        return
    fi
    read -r tag count < "$base/sc27xx-fgu/debug/fgu_charge_now" || return
    count=${count#cc_mah:}
    count=${count%]}
    number "${count#-}" || return
    if [ "$checked" = 0 ]; then
        checked=1
        initial=$(dmesg | sed -n 's/^.*old_uisoc = \([0-9]*\),.*/\1/p' | head -n 1)
        if number "$initial" && [ "$initial" -le 1000 ]; then
            anchor=$(((initial+5)/10))
        else
            anchor=$((system-count/65))
        fi
    fi
    level=$(( (anchor*65+count+32)/65 ))
    [ "$level" -gt 0 ] || level=0
    [ "$level" -le 100 ] || level=100
    source=counter
    if [ "$level" -gt $((ref+18)) ] || [ "$level" -lt $((ref-18)) ]; then
        level=$ref
        source=ocv
    fi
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
    number "$system" && [ "$system" -gt 20 ] || return 1
    number "$level" &&
        [ "$level" -gt 20 ] && [ "$level" -le 100 ] || return 1
    case "$mode" in
        bypass) [ "$owned" = 1 ] || [ "$level" -ge 25 ];;
        window) [ "$level" -ge "$hi" ] ||
            { [ "$owned" = 1 ] && [ "$level" -gt "$lo" ]; };;
        *) return 1;;
    esac
}
# Keep publishing the existing SystemUI protocol even on battery power.
boot=$(settings get global boot_count)
sent=-120
last=
heartbeat=-120
previous=
while [ -d "$dir" ] && [ ! -f "$dir/disable" ] && [ ! -f "$dir/remove" ]; do
    read -r uptime rest < /proc/uptime
    now=${uptime%.*}
    read -r raw < "$base/sc27xx-fgu/capacity" || raw=
    read -r system < "$base/battery/capacity" || system=
    estimate
    if number "$level" && [ "$level" -le 100 ]; then
        if [ "$level" != "$last" ] || [ $((now-sent)) -ge 60 ]; then
            settings put global p30_fgu_sample "$boot:$now:$level" && last=$level && sent=$now
        fi
    elif [ -n "$last" ]; then
        settings delete global p30_fgu_sample
        last=
    fi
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
    case "$mode" in stock|window|bypass) ;; *) mode=stock;; esac
    if ! number "$raw" || [ "$raw" -gt 1000 ]; then raw=-; fi
    state="$mode:$owned:$raw:$source"
    if [ "$mode:$owned:$source" != "$previous" ] || [ $((now-heartbeat)) -ge 60 ]; then
        settings put global p30_charge_service "$boot:$now:$state" && previous=$mode:$owned:$source && heartbeat=$now
    fi
    sleep 8
done
