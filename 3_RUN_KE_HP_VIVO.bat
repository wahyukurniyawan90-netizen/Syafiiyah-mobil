@echo off
title Syafiiyah Mobile - JALANKAN KE HP VIVO
color 0E
cd /d "%~dp0"

set ADB=C:\Users\Mr.Reborn\AppData\Local\Android\sdk\platform-tools\adb.exe
set FLUTTER=C:\Users\Mr.Reborn\Videos\flutter\flutter\bin\flutter.bat

echo ========================================================
echo   SYAFIIYAH MOBILE - RUN LANGSUNG KE HP VIVO
echo ========================================================
echo.

"%ADB%" start-server >nul 2>&1
echo Daftar perangkat terdeteksi:
"%ADB%" devices
echo.

set /p CONN="Jika HP Vivo belum muncul, ketik IP:PORT (atau langsung tekan Enter): "
if not "%CONN%"=="" (
    echo Menyambungkan ke %CONN% ...
    "%ADB%" connect %CONN%
    echo.
    "%ADB%" devices
)

echo.
echo Menjalankan Syafiiyah Mobile ke HP Vivo...
echo (Tekan 'r' untuk Hot Reload, 'R' untuk Hot Restart, 'q' untuk keluar)
echo.
call "%FLUTTER%" run

echo.
pause
