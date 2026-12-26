[ "$(getprop ro.product.model)" = P30 ] || abort "P30 required"
set_perm "$MODPATH/action.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
