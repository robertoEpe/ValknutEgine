@echo off
rem Ejecuta iteraciones del agente maestro hasta terminar, bloquearse o llegar al maximo.
rem Uso: loop.bat [max_iteraciones]   (por defecto 30)
setlocal EnableDelayedExpansion
chcp 65001 >nul

set "MAX=%~1"
if "%MAX%"=="" set "MAX=30"
set "LOG_DIR=logs"
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"

where claude >nul 2>&1 || (echo [ERROR] No se encontro "claude" en el PATH. & exit /b 1)
where git >nul 2>&1    || (echo [ERROR] No se encontro "git" en el PATH. & exit /b 1)
if not exist PROMPT_MAESTRO.md (echo [ERROR] Falta PROMPT_MAESTRO.md. Ejecuta esto desde la raiz del repo. & exit /b 1)
if not exist PROGRESS.md       (echo [ERROR] Falta PROGRESS.md. & exit /b 1)

for /L %%N in (1,1,%MAX%) do (
    call :leer_estado
    if /I "!ESTADO!"=="COMPLETADO" goto :fin_estado
    if /I "!ESTADO!"=="BLOQUEADO"  goto :fin_estado

    for /f %%T in ('powershell -NoProfile -Command "Get-Date -Format yyyyMMdd-HHmmss"') do set "TS=%%T"
    set "LOG=%LOG_DIR%\iter-!TS!.log"
    echo.
    echo ^>^> Iteracion %%N/%MAX% (!TS!^)  log: !LOG!

    rem El prompt se envia por stdin para evitar problemas con saltos de linea y comillas.
    type PROMPT_MAESTRO.md | claude -p --max-turns 200 --output-format text > "!LOG!" 2>&1
    type "!LOG!"

    rem Red de seguridad: si el maestro no hizo commit, guarda lo que haya.
    set "DIRTY="
    for /f "delims=" %%L in ('git status --porcelain') do set "DIRTY=1"
    if defined DIRTY (
        git add -A
        git commit -q -m "wip: iteracion %%N sin commit del maestro (!TS!)"
    )

    timeout /t 5 /nobreak >nul
)

echo.
echo ^>^> Se alcanzo el maximo de %MAX% iteraciones.
exit /b 0

:fin_estado
echo.
echo ^>^> ESTADO: %ESTADO%. Fin del loop. Revisa PROGRESS.md.
exit /b 0

:leer_estado
set "ESTADO="
for /f "tokens=2" %%A in ('findstr /b /c:"ESTADO:" PROGRESS.md') do (
    if not defined ESTADO set "ESTADO=%%A"
)
exit /b 0