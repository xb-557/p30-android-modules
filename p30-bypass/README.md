# P30 Android Bypass Charging
Install P30Bypass.apk and the Magisk module p30-bypass.zip on Android slot A. After rebooting, configure it from "P30 Charging Settings" on the home screen or from the module's "Action" entry. The app does not request root. The service reads the local configuration for user 0 and checks every 8 seconds; it does not actively wake the device during sleep.

- Stock control releases any pause applied by the module. Charging may still stop when the system is fully charged or thermal protection is triggered.
- Always-on bypass pauses charging when the fuel gauge reading reaches 25% and allows charging again when it drops to 20%.
- The custom range accepts integers from 25% to 100%, with the upper and lower limits at least 5 percentage points apart. On first entering the range, the stock state is kept; charging pauses at the upper limit and resumes when the level drops to the lower limit.
- A fresh install with no saved settings defaults to stock control. Before uninstalling, switch back to stock control first, then uninstall the module and reboot. The module only asks charger-manager to pause charging; it does not change voltage, current, thermal control, or the power path. The battery can still discharge if the external power supply is insufficient.
