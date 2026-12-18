@echo off
setlocal enabledelayedexpansion
title ComfyUI + Open WebUI launcher

rem ======================= 路径（可留空，自动找） =======================
rem 默认：本脚本上一级目录里找 ComfyUI / owui / owui-data
rem 也可以手动指定（去掉 rem）：
rem set "COMFY_DIR=D:\ComfyUI"
rem set "OWUI_DIR=D:\owui"
rem set "OWUI_DATA=D:\owui-data\data"
set "COMFY_PORT=8188"
set "OWUI_PORT=8080"
rem =====================================================================

set "ROOT=%~dp0"
if not exist "%ROOT%ComfyUI\python_embeded\python.exe" (
  if exist "%ROOT%..\ComfyUI\python_embeded\python.exe" set "ROOT=%~dp0..\"
)
if not defined COMFY_DIR set "COMFY_DIR=%ROOT%ComfyUI"
if not defined OWUI_DIR set "OWUI_DIR=%ROOT%owui"
if not defined OWUI_DATA set "OWUI_DATA=%ROOT%owui-data\data"

if not exist "%COMFY_DIR%\python_embeded\python.exe" (
  echo [ERROR] ComfyUI not found: %COMFY_DIR%
  echo         把本脚本放到 ComfyUI / owui / owui-data 的上一级，或在开头写死路径。
  pause
  exit /b 1
)
if not exist "%OWUI_DIR%\Scripts\python.exe" (
  echo [ERROR] Open WebUI venv not found: %OWUI_DIR%
  echo         把本脚本放到 ComfyUI / owui / owui-data 的上一级，或在开头写死路径。
  pause
  exit /b 1
)

echo ============================================
echo   ComfyUI  = %COMFY_DIR%  (:%COMFY_PORT%)
echo   Open UI  = %OWUI_DIR%  (:%OWUI_PORT%)
echo ============================================

netstat -ano | findstr ":%COMFY_PORT% " | findstr LISTENING >nul
if not errorlevel 1 (
  echo [1/3] ComfyUI already running
  goto owui_check
)
echo [1/3] starting ComfyUI ... this takes 40-90s (torch import + model load)
start "ComfyUI" /D "%COMFY_DIR%" /MIN "%COMFY_DIR%\python_embeded\python.exe" -s ComfyUI\main.py --windows-standalone-build --listen 0.0.0.0 --enable-cors-header *

set /a n=0
:loop_comfy
netstat -ano | findstr ":%COMFY_PORT% " | findstr LISTENING >nul
if not errorlevel 1 goto comfy_ready
set /a n+=1
if !n! geq 180 goto comfy_fail
ping -n 2 127.0.0.1 >nul
goto loop_comfy
:comfy_ready
echo        ComfyUI ready (:%COMFY_PORT%)

:owui_check
netstat -ano | findstr ":%OWUI_PORT% " | findstr LISTENING >nul
if not errorlevel 1 (
  echo [2/3] Open WebUI already running
  goto owui_ready
)
echo [2/3] starting Open WebUI ...
set "DATA_DIR=%OWUI_DATA%"
set "OFFLINE_MODE=true"
set "HF_ENDPOINT=https://hf-mirror.com"
start "Open WebUI" /D "%OWUI_DIR%" /MIN "%OWUI_DIR%\Scripts\python.exe" -c "from open_webui import app; app()" serve --host 0.0.0.0 --port %OWUI_PORT%

set /a n=0
:loop_owui
curl -s -o nul -w "%%{http_code}" --max-time 2 http://127.0.0.1:%OWUI_PORT%/ > "%TEMP%\owui_code.txt" 2>nul
set "code="
set /p code=<"%TEMP%\owui_code.txt"
if "!code!"=="200" goto owui_ready
set /a n+=1
if !n! geq 180 goto owui_fail
ping -n 2 127.0.0.1 >nul
goto loop_owui

:owui_ready
echo        Open WebUI ready (:%OWUI_PORT%)
echo.
echo [3/3] desktop : http://127.0.0.1:%OWUI_PORT%
echo        phone   : (same WiFi, any of these)
for /f "tokens=2 delims=:" %%a in ('ipconfig ^| findstr /c:"IPv4"') do (
  for /f "tokens=* delims= " %%b in ("%%a") do (
    echo %%b | findstr /r /c:"^ *192\.168\." /c:"^ *10\." >nul && echo                   http://%%b:%OWUI_PORT%
  )
)
echo.
if /i "%~1"=="nobrowser" goto done
start "" http://127.0.0.1:%OWUI_PORT%
goto done

:comfy_fail
echo [ERROR] ComfyUI not up in 180s. Run %COMFY_DIR%\run_nvidia_gpu.bat manually and read its console.
goto end
:owui_fail
echo [ERROR] Open WebUI not up in 180s. Run %OWUI_DIR%\start_owui.bat manually and read its console.
goto end

:done
echo.
echo All ready. You can close this window; the services keep running.
ping -n 9 127.0.0.1 >nul
:end
endlocal
