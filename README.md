# P30 Android Modules

Battery level and charging tools for the stock Android 16 slot A of the Teclast P30 (P5Y6). Use one Magisk module, p30_bypass v2.2, for sampling and charging. Disable the old p30_battery_reader before upgrading. Keep the P30 Battery Display APK enabled in Vector for SystemUI.

| Directory | APK | Magisk ZIP | Features |
|---|---|---|---|
| [Battery display](p30-battery-reader/) | P30BatteryUI.apk | p30-bypass.zip | Uses the shared battery estimate and updates the status bar, lock screen, and quick settings |
| [Bypass charging](p30-bypass/) | P30Bypass.apk | p30-bypass.zip | Stock control, always-on bypass, custom charging range |

Battery display requires Zygisk and Vector, with the scope limited to the system UI com.android.systemui. It only changes the displayed value; the system's low-battery shutdown protection still uses the stock reading. The bypass app does not require Vector; after installing the module, it uses the stock policy by default. Read the usage and rollback instructions in each directory first. Do not install on other models.

The optional SystemUI hook only affects presentation. The shared service also includes a narrowly gated stock FGU warm-boot correction. Review [the calibration conditions and refresh behavior](p30-bypass/README.md) before installation.

## Building from source

Tested with JDK 21, Gradle 9.8, Android SDK Platform 36, and Build Tools 36.0.0. Set ANDROID_HOME and prepare the Xposed API 82 build dependency outside the repository. The following are Bash examples.

```sh
export XPOSED_API_JAR="$HOME/p30-api-82.jar"
curl -fL https://api.xposed.info/de/robv/android/xposed/api/82/api-82.jar -o "$XPOSED_API_JAR"
gradle --offline clean assemble
```

The build tasks verify the digest of the API file. To build only the bypass tool, you can skip the Xposed dependency and run `gradle --offline alignP30Bypass zipP30Bypass`.

Outputs are under build/outputs. Both ZIPs can be installed via Magisk. The APKs must be signed with your own key; keep the key outside the repository. The commands below use an existing keystore.

```sh
cd build/outputs
for app in P30BatteryUI P30Bypass; do
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" sign --ks "$HOME/p30-release.p12" --out "$app.apk" "$app-unsigned.apk"
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" verify "$app.apk"
done
```

Updating an existing APK requires the same signing key. An APK signed with a different key cannot overwrite an older version directly; uninstalling the app loses its configuration. For the bypass tool, switch back to stock control before uninstalling.

The original reader module is kept only as historical source. Do not run two samplers. No APKs, device keys, Magisk, or Vector framework are bundled.
