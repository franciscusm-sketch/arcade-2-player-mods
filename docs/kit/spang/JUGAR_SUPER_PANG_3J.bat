@echo off
setlocal DisableDelayedExpansion
title Super Pang - 3 jugadores
set "AQUI=%~dp0"
set "RUTA=%AQUI%mame_ruta.txt"
set "MAME="
set "EXTRA="
if /i "%~1"=="trucos" set "EXTRA=1"
if defined EXTRA shift
if not "%~1"=="" set "MAME=%~1"
if defined MAME goto comprobar
if not exist "%RUTA%" goto enpath
set /p MAME=<"%RUTA%"
if not defined MAME goto enpath
set "MAME=%MAME:"=%"
if exist "%MAME%" goto comprobar
set "MAME="
:enpath
for %%I in (mame.exe mame64.exe) do if not defined MAME set "MAME=%%~$PATH:I"
if defined MAME goto comprobar
:preguntar
echo.
echo  No se donde esta MAME.
echo  Arrastra aqui el fichero mame.exe (o su carpeta) y pulsa INTRO.
echo  Para salir, pulsa INTRO sin escribir nada.
echo.
set "MAME="
set /p "MAME=  MAME: "
if not defined MAME exit /b 1
set "MAME=%MAME:"=%"
if not defined MAME exit /b 1
:comprobar
if exist "%MAME%\mame.exe" set "MAME=%MAME%\mame.exe"
if exist "%MAME%\mame64.exe" set "MAME=%MAME%\mame64.exe"
if not exist "%MAME%" goto nohay
set "ATR="
for %%I in ("%MAME%") do set "MAME=%%~fI"
for %%I in ("%MAME%") do set "ATR=%%~aI"
if /i "%ATR:~0,1%"=="d" goto nohay
>"%RUTA%" echo "%MAME%"
for %%I in ("%MAME%") do set "DIRM=%%~dpI"
if not exist "%AQUI%snap" mkdir "%AQUI%snap"
echo.
echo  Super Pang para 3 jugadores
echo  ---------------------------
echo  Para el tercer jugador hace falta mamehacks.exe (se descarga en la web).
echo  Con el MAME normal se juega a dos, como el original.
echo  P3: 3 = START, 7 = moneda, I K J L = mover, Ctrl der = disparar.
echo  5 = moneda    1 = START P1    2 = START P2    F12 = captura
echo.
echo  MAME avisara de que la suma (CRC) de algunas ROM no coincide: es normal,
echo  son las modificadas. Pulsa una tecla en ese aviso.
echo.
pushd "%DIRM%"
set "JUEGO=spang3p"
"%MAME%" -listfull spang3p >nul 2>&1
if errorlevel 1 set "JUEGO=spang"
if defined EXTRA goto contrucos
"%MAME%" %JUEGO% -rompath "%AQUI%roms;%DIRM%roms;%AQUI%roms_sonido" -snapshot_directory "%AQUI%snap" -nowriteconfig -noautosave
goto fin
:contrucos
echo  Trucos: pulsa TAB dentro del juego y entra en "Cheat" (Trucos).
echo.
"%MAME%" %JUEGO% -rompath "%AQUI%roms;%DIRM%roms;%AQUI%roms_sonido" -snapshot_directory "%AQUI%snap" -nowriteconfig -noautosave -cheat -cheatpath "%AQUI%cheat"
:fin
set "ERR=%ERRORLEVEL%"
popd
if "%ERR%"=="0" exit /b 0
echo.
echo  MAME ha terminado con el error %ERR%.
echo  Si esa no era la ruta buena, borra mame_ruta.txt y vuelve a empezar,
echo  o arrastra el mame.exe correcto encima de este fichero.
pause
exit /b %ERR%
:nohay
echo.
echo  No encuentro MAME en:
echo  "%MAME%"
goto preguntar
