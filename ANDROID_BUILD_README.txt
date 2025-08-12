# Android build fixed (AGP 8.5.2 / Kotlin 2.0.20 / Gradle 8.7 / JDK 17)

Adımlar (PowerShell, proje kökünde):
1) flutter clean
2) rd /s /q "%USERPROFILE%\.gradle\caches"
3) flutter pub get
4) flutter doctor --android-licenses
5) flutter run

Android Studio → File → Settings → Build Tools → Gradle → **Gradle JDK = 17**
