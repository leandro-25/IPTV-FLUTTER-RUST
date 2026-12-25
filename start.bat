@echo off
cd /d "%~dp0"

set "BUN=bun"
where bun >nul 2>nul
if errorlevel 1 (
  if exist "%USERPROFILE%\.bun\bin\bun.exe" (
    set "BUN=%USERPROFILE%\.bun\bin\bun.exe"
  ) else if exist "%LOCALAPPDATA%\Programs\@codebufffreebuff-desktop\resources\bun\bun.exe" (
    set "BUN=%LOCALAPPDATA%\Programs\@codebufffreebuff-desktop\resources\bun\bun.exe"
  ) else (
    echo [ERRO] bun nao encontrado no PATH.
    echo Instale em https://bun.sh ou ajuste o caminho no start.bat
    pause
    exit /b 1
  )
)

start "IPTV Backend" cmd /k "cd /d ""%~dp0backend"" && ""%BUN%"" index.js"

set "PY=python"
where python >nul 2>nul
if errorlevel 1 (
  echo [AVISO] python nao encontrado no PATH. O servidor web SPA nao sera iniciado.
  echo Instale o Python ou inicie manualmente: python spa_server.py
) else (
  start "IPTV Web" cmd /k "cd /d ""%~dp0"" && python spa_server.py"
)

timeout /t 2 >nul
start "" "http://127.0.0.1:8093"
