@echo off
chcp 65001 >nul
setlocal
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0packaging\build_windows_installer.ps1" %*
if errorlevel 1 (
    echo.
    echo [错误] 打包未能完成，请查看上方提示信息。
    pause
    exit /b 1
)
echo.
pause
