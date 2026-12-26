# P30 P5Y6 Dual-System Battery Display

The tested environment on Android 16 slot A is Magisk 30.6, built-in Zygisk, and JingMatrix Vector v2.2 (3080).
Install p30-battery-reader-v2.zip in Magisk, install P30BatteryUI.apk, then enable "P30 Battery Display" in Vector and check only the system UI com.android.systemui for the current user. Changes take effect after a reboot. The APK is signed with the local Android debug key and is for testing on this device only.

The Magisk service reads the SC27xx per-mille estimate every 15 seconds and rounds it to a percentage. It updates the Android global setting p30_fgu_sample (boot count, boot seconds, percentage) whenever the value changes or every 120 seconds. The UI checks every 15 seconds and ignores samples from a different boot or older than 165 seconds. It does not actively wake the device during sleep.
The status bar, lock screen, and quick settings use this estimate. The stock low-battery prompt, shutdown protection, Settings page, and other apps still use the system battery level, so the two may differ. Pay attention to system low-battery warnings.
Disable P30 Battery Display in Vector and reboot to restore the stock UI. You can uninstall the battery reader module from Magisk and reboot to stop sampling.

P30BatteryUI-source.zip contains the APK source code and the sampling script. It is compiled with Android SDK 36, Xposed API 82 (build dependency only), and Java 8 bytecode; assets/xposed_init is the entry point.
