@echo off
setlocal
rem  Convierte un nivel del editor en un juego de ZX Spectrum (.tap y .sna)
rem  Uso: arrastra el .json exportado por el editor encima de este fichero.
rem       Sin .json, convierte el nivel 1 original.
rem  Necesita Python 3 con numpy y Pillow:  pip install numpy pillow
rem  y tu gng.zip en esta misma carpeta.
cd /d "%~dp0"
if not exist "gng.zip" (
  echo Falta gng.zip: copia aqui tu romset de Ghosts'n Goblins.
  pause & exit /b 1
)
set "GNG_ZIP=%~dp0gng.zip"
where python >nul 2>&1 || (echo Falta Python 3: https://www.python.org/downloads/ & pause & exit /b 1)
if "%~1"=="" (
  python tools\build_all.py --solo-zx
) else (
  python tools\build_all.py --solo-zx --project "%~1"
)
if errorlevel 1 (echo. & echo Algo ha fallado. Si dice "No module named", ejecuta: pip install numpy pillow & pause & exit /b 1)
echo.
echo Listo: zx\build\gng48.tap  (cargalo en un emulador de Spectrum 48K)
pause
