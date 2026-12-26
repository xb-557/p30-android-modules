# P30 Android Modules

台电 P30（P5Y6）原厂 Android 16 A 槽的电量与充电工具。每个目录包含一个 Android 应用和一个 Magisk 模块。可按需独立安装两套功能。

| 目录 | APK | Magisk ZIP | 功能 |
|---|---|---|---|
| [电量显示](p30-battery-reader/) | P30BatteryUI.apk | p30-battery-reader-v2.zip | 读取 SC27xx 估算电量，更新状态栏、锁屏和快捷设置 |
| [旁路充电](p30-bypass/) | P30Bypass.apk | p30-bypass.zip | 原厂控制、常驻旁路、自定义充电区间 |

电量显示需要 Zygisk 和 Vector，作用域仅选系统界面 com.android.systemui。它只改变显示，系统低电量关机保护仍依据原厂读数。旁路应用不需要 Vector，安装模块后默认使用原厂策略。请先阅读各目录的使用与回退说明。勿在其他型号上安装。

## 从源码构建

已测试 JDK 21、Gradle 9.8、Android SDK Platform 36 和 Build Tools 36.0.0。设置 ANDROID_HOME，在仓库外准备 Xposed API 82 编译依赖。以下为 Bash 示例。

```sh
export XPOSED_API_JAR="$HOME/p30-api-82.jar"
curl -fL https://api.xposed.info/de/robv/android/xposed/api/82/api-82.jar -o "$XPOSED_API_JAR"
gradle --offline clean assemble
```

构建任务核对 API 文件摘要。仅构建旁路工具时，可省略 Xposed 依赖，执行 `gradle --offline alignP30Bypass zipP30Bypass`。

输出在 build/outputs 下。两个 ZIP 可由 Magisk 安装。APK 需要用自己的密钥签名，密钥请保存在仓库外。以下命令使用已创建的密钥库。

```sh
cd build/outputs
for app in P30BatteryUI P30Bypass; do
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" sign --ks "$HOME/p30-release.p12" --out "$app.apk" "$app-unsigned.apk"
  "$ANDROID_HOME/build-tools/36.0.0/apksigner" verify "$app.apk"
done
```

更新已有 APK 需要相同签名。不同密钥签名的 APK 不能直接覆盖旧版；卸载应用会丢失配置。旁路工具卸载前先切回原厂控制。

[SHA256SUMS](SHA256SUMS) 记录工作区已有的 APK 和模块 ZIP，含旧版只读模块。当前源码对应 v2 电量模块。重新打包或签名后的摘要可能不同。未附带 APK、设备密钥、Magisk 或 Vector 框架。
