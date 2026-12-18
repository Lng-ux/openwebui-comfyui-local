@echo off
chcp 936 >nul
title Open WebUI
set "ROOT=%~dp0"
if not exist "%ROOT%owui\Scripts\python.exe" (
  if exist "%ROOT%..\owui\Scripts\python.exe" set "ROOT=%~dp0..\"
)
if not defined OWUI_DIR set "OWUI_DIR=%ROOT%owui"
if not defined OWUI_DATA set "OWUI_DATA=%ROOT%owui-data\data"
set "OWUI_PORT=8080"
if not exist "%OWUI_DIR%\Scripts\python.exe" (
  echo [ERROR] Open WebUI venv not found: %OWUI_DIR%
  echo         把本脚本放到 owui / owui-data 的上一级，或在开头写死路径。
  pause
  exit /b 1
)
set "DATA_DIR=%OWUI_DATA%"
set "OFFLINE_MODE=true"
set "HF_ENDPOINT=https://hf-mirror.com"
netstat -ano | findstr ":%OWUI_PORT% " | findstr LISTENING >nul
if not errorlevel 1 (
  echo [INFO] Open WebUI 已经在 %OWUI_PORT% 端口运行：http://127.0.0.1:%OWUI_PORT%
  pause
  exit /b 0
)
cd /d "%OWUI_DIR%"
"%OWUI_DIR%\Scripts\python.exe" -c "from open_webui import app; app()" serve --host 0.0.0.0 --port %OWUI_PORT% >> "%OWUI_DIR%\owui.log" 2>&1
