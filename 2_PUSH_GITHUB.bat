@echo off
title Syafiiyah Mobile - KIRIM DATA KE GITHUB (PUSH)
color 0B
cd /d "%~dp0"

echo ========================================================
echo   SYAFIIYAH MOBILE - KIRIM PERUBAHAN KE GITHUB (PUSH)
echo ========================================================
echo.

git status -s
echo.

set /p MSG="Masukkan catatan perubahan (Enter untuk otomatis): "
if "%MSG%"=="" (
    for /f "tokens=1-3 delims=/ " %%a in ("%date%") do set D=%%c-%%b-%%a
    set MSG=update: perbaikan aplikasi %date% %time:~0,5%
)

echo.
echo [1/3] Menambahkan file (keystore & key.properties tetap aman diabaikan)...
git add .

echo [2/3] Membuat commit...
git commit -m "%MSG%"

echo [3/3] Mengirim ke GitHub (origin/main)...
git push origin main
if %ERRORLEVEL% NEQ 0 (
    echo.
    echo [INFO] Push gagal. Mencoba tarik perubahan GitHub dulu lalu push ulang...
    git pull --rebase origin main
    git push origin main
)

echo.
echo ========================================================
echo   SELESAI! Perubahan sudah tersimpan di GitHub.
echo ========================================================
pause
