@echo off
setlocal enabledelayedexpansion
title Hubungkan HP Vivo ke Laptop (ADB Wireless & USB)
color 0A

:: Cek lokasi ADB
where adb >nul 2>&1
if %errorlevel%==0 (
    set "ADB=adb"
) else if exist "%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe" (
    set "ADB=%LOCALAPPDATA%\Android\Sdk\platform-tools\adb.exe"
) else (
    echo [ERROR] adb.exe tidak ditemukan di PATH maupun Android SDK!
    echo Pastikan Android Platform-Tools sudah terpasang.
    pause
    exit /b 1
)

set "DEFAULT_IP=192.168.90.201"
set "APK_PATH=C:\Users\Mr.Reborn\Documents\PROJECT APLIKASI\safiyah_mobile\build\app\outputs\flutter-apk\app-release.apk"

:MENU
cls
echo ============================================================
echo        HUBUNGKAN HP VIVO KE LAPTOP (ADB MANUAL)
echo ============================================================
echo  1. Pair + Connect Wi-Fi (Wireless Debugging baru)
echo  2. Connect Wi-Fi Langsung (sudah pernah pair)
echo  3. Cek Perangkat Terhubung (USB / Wi-Fi)
echo  4. Install APK Syafiiyah Release ke Vivo
echo  5. Restart ADB Server (jika error / macet)
echo  6. Keluar
echo ============================================================
echo.
set /p "PILIH=Pilih menu [1-6]: "

if "%PILIH%"=="1" goto PAIR_CONNECT
if "%PILIH%"=="2" goto DIRECT_CONNECT
if "%PILIH%"=="3" goto CHECK_DEVICES
if "%PILIH%"=="4" goto INSTALL_APK
if "%PILIH%"=="5" goto RESTART_ADB
if "%PILIH%"=="6" exit /b 0
goto MENU

:PAIR_CONNECT
echo.
echo --- PAIR + CONNECT WI-FI ADB ---
echo Pastikan HP Vivo dan Laptop di jaringan yang bisa saling ping.
echo.
set "IP="
set /p "IP=Masukkan IP Vivo [Enter = %DEFAULT_IP%]: "
if "%IP%"=="" set "IP=%DEFAULT_IP%"

set /p "PAIR_PORT=Masukkan Port Pairing (dari dialog Pair with code): "
set /p "PAIR_CODE=Masukkan Kode Pairing 6 digit: "
set /p "CONN_PORT=Masukkan Port Connect utama (di halaman Wireless Debugging): "

echo.
echo [1/3] Cek koneksi jaringan ke %IP%...
ping -n 1 -w 1500 %IP% >nul
if errorlevel 1 (
    echo [PERINGATAN] Ping ke %IP% gagal! Pastikan tidak terblokir AP Isolation / beda Wi-Fi.
)

echo.
echo [2/3] Pairing ke %IP%:%PAIR_PORT% ...
"%ADB%" pair %IP%:%PAIR_PORT% %PAIR_CODE%

echo.
echo [3/3] Menghubungkan ke %IP%:%CONN_PORT% ...
"%ADB%" connect %IP%:%CONN_PORT%

echo.
echo --- Status Perangkat ---
"%ADB%" devices -l
echo.
pause
goto MENU

:DIRECT_CONNECT
echo.
echo --- CONNECT WI-FI LANGSUNG ---
set "IP="
set /p "IP=Masukkan IP Vivo [Enter = %DEFAULT_IP%]: "
if "%IP%"=="" set "IP=%DEFAULT_IP%"
set /p "CONN_PORT=Masukkan Port Connect (contoh 33365): "

echo.
echo Menghubungkan ke %IP%:%CONN_PORT% ...
"%ADB%" connect %IP%:%CONN_PORT%
echo.
"%ADB%" devices -l
echo.
pause
goto MENU

:CHECK_DEVICES
echo.
echo --- DAFTAR PERANGKAT TERHUBUNG ---
"%ADB%" devices -l
echo.
pause
goto MENU

:INSTALL_APK
echo.
if not exist "%APK_PATH%" (
    echo [ERROR] File APK tidak ditemukan:
    echo %APK_PATH%
    pause
    goto MENU
)
echo Memasang APK Release ke Vivo...
echo File: %APK_PATH%
echo.
"%ADB%" install -r "%APK_PATH%"
echo.
pause
goto MENU

:RESTART_ADB
echo.
echo Merestart ADB Server...
"%ADB%" kill-server
"%ADB%" start-server
"%ADB%" devices -l
echo.
pause
goto MENU
