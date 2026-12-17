@echo off
title Syafiiyah Mobile - TARIK DATA DARI GITHUB (PULL)
color 0A
cd /d "%~dp0"

echo ========================================================
echo   SYAFIIYAH MOBILE - TARIK PERUBAHAN DARI GITHUB (PULL)
echo ========================================================
echo.

echo [1/3] Mengecek perubahan lokal...
git status -s
echo.

echo [2/3] Menarik pembaruan dari GitHub (origin/main)...
git pull origin main
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [PERINGATAN] Pull gagal! Kemungkinan ada perubahan lokal yang bentrok.
    echo Silakan commit/push dulu perubahan lokal atau simpan sementara.
    pause
    exit /b 1
)

echo.
echo [3/3] Sinkronisasi package Flutter (flutter pub get)...
call "C:\Users\Mr.Reborn\Videos\flutter\flutter\bin\flutter.bat" pub get

echo.
echo ========================================================
echo   SELESAI! Laptop sudah sinkron dengan GitHub.
echo ========================================================
pause
