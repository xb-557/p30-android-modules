# P30 Android Modules

Battery level and charging tools for the stock Android 16 slot A of the Teclast P30 (P5Y6). Each directory contains an Android app and a Magisk module. The two feature sets can be installed independently as needed.

| Directory | APK | Magisk ZIP | Features |
|---|---|---|---|
| [Battery display](p30-battery-reader/) | P30BatteryUI.apk | p30-battery-reader-v2.zip | Reads the SC27xx estimated battery level and updates the status bar, lock screen, and quick settings |
| [Bypass charging](p30-bypass/) | P30Bypass.apk | p30-bypass.zip | Stock control, always-on bypass, custom charging range |

Battery display requires Zygisk and Vector, with the scope limited to the system UI com.android.systemui. It only changes the displayed value; the system's low-battery shutdown protection still uses the stock reading. The bypass app does not require Vector; after installing the module, it uses the stock policy by default. Read the usage and rollback instructions in each directory first. Do not install on other models.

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

[SHA256SUMS](SHA256SUMS) records the APK and module ZIP files already present in the workspace, including the older read-only modules. The current source corresponds to the v2 battery module. Digests may differ after repackaging or signing. No APKs, device keys, Magisk, or Vector framework are bundled.
