# P30 P5Y6 双系统电量显示

Android 16 A 槽实测环境为 Magisk 30.6、内置 Zygisk 和 JingMatrix Vector v2.2 (3080)。
安装 p30-battery-reader-v2.zip 到 Magisk，安装 P30BatteryUI.apk 后在 Vector 启用“P30 电量显示”，仅勾选当前用户的系统界面 com.android.systemui。重启后生效。APK 使用本机 Android 调试签名，仅供这台设备测试。

Magisk 服务每 15 秒读取 SC27xx 千分制估算值，四舍五入为百分比。数值变化或满 120 秒时更新 Android 全局设置 p30_fgu_sample（开机计数、开机秒数、百分比）。界面每 15 秒检查一次，跨重启或超过 165 秒的样本不采用。休眠期间不主动唤醒设备。
状态栏、锁屏、快捷设置使用该估算值。原厂低电量提示、关机保护、设置页和其他应用仍依据系统电量，两者可能不同。留意系统低电量警告。
在 Vector 禁用 P30 电量显示并重启可恢复原厂界面。可从 Magisk 卸载电量重读模块并重启以停止采样。

P30BatteryUI-source.zip 包含 APK 源码和采样脚本。编译用 Android SDK 36、Xposed API 82（仅编译依赖）、Java 8 字节码，assets/xposed_init 为入口。
