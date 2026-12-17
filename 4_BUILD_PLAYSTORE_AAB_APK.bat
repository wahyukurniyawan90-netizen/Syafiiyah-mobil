@echo off
title Syafiiyah Mobile - BUILD RELEASE APK & AAB PLAY STORE
color 0D
cd /d "%~dp0"

set FLUTTER=C:\Users\Mr.Reborn\Videos\flutter\flutter\bin\flutter.bat

echo ========================================================
echo   SYAFIIYAH MOBILE - BUILD APK & AAB PLAY STORE
echo ========================================================
echo.

echo [1/3] flutter pub get...
call "%FLUTTER%" pub get

echo.
echo [2/3] Membangun APK Release (app-release.apk)...
call "%FLUTTER%" build apk --release
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Build APK gagal!
    pause
    exit /b 1
)

echo.
echo [3/3] Membangun Play Store App Bundle (app-release.aab)...
call "%FLUTTER%" build appbundle --release
if %ERRORLEVEL% NEQ 0 (
    echo [ERROR] Build AAB gagal!
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   BUILD SUKSES!
echo   APK : build\app\outputs\flutter-apk\app-release.apk
echo   AAB : build\app\outputs\bundle\release\app-release.aab
echo ========================================================
explorer "build\app\outputs\bundle\release"
pause
