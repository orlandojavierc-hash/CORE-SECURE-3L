@echo off
title CORE-SECURE 3L - Panel de Control Core Bancario
color 0B
cls

:menu
cls
echo =====================================================================
echo    🛡️  CORE-SECURE 3L - PANEL DE CONTROL DE OPERACIONES CORE BANCARIAS
echo =====================================================================
echo    Capa 1 (Presentacion): React.js (Port: 3000)
echo    Capa 2 (Logica): Node.js + TypeScript (Port: 4000)
echo    Capa 3 (Datos): PostgreSQL (RLS enabled)
echo =====================================================================
echo.
echo    [1] Inicializar y Sembrar Base de Datos (npm run seed)
echo    [2] Iniciar Servidor de API (Tier 2 Backend)
echo    [3] Iniciar Servidor Web de Cliente (Tier 1 Frontend)
echo    [4] Ejecutar Suite de Pruebas de Concurrencia (Conditions Test)
echo    [5] Ejecutar Suite de Pruebas de Ledger Criptografico (Integrity Test)
echo    [6] Ejecutar Suite de Pruebas de RLS (Database Isolation Test)
echo    [7] Ejecutar Suite de Pruebas de Step-up Authentication
echo    [8] Ejecutar Suite de Pruebas de Caducidad y Bloqueo de Claves
echo    [9] Salir
echo.
echo =====================================================================
set /p opcion="Seleccione una opcion (1-9): "

if "%opcion%"=="1" goto seed
if "%opcion%"=="2" goto backend
if "%opcion%"=="3" goto frontend
if "%opcion%"=="4" goto test_concurrency
if "%opcion%"=="5" goto test_ledger
if "%opcion%"=="6" goto test_rls
if "%opcion%"=="7" goto test_stepup
if "%opcion%"=="8" goto test_pass
if "%opcion%"=="9" goto salir
goto menu

:seed
cls
echo =====================================================================
echo ⚙️  INICIALIZANDO SEMBRADO DE BASE DE DATOS...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/database/seed.ts
if %errorlevel% neq 0 (
    echo.
    echo ❌ ERROR: No se pudo ejecutar el sembrado de base de datos.
    echo Asegurese de que Node.js esta instalado, corrio 'npm install' y PostgreSQL esta activo.
) else (
    echo.
    echo ✅ PROCESO COMPLETADO EXITOSAMENTE.
)
echo.
pause
goto menu

:backend
cls
echo =====================================================================
echo 🚀 INICIANDO API SERVER (TIER 2 BACKEND)...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
start cmd /k "title CORE-SECURE 3L Backend API && color 0A && npm run dev"
echo.
echo Servidor de Lógica lanzado en nueva ventana (Puerto 4000).
echo.
pause
goto menu

:frontend
cls
echo =====================================================================
echo 🎨 INICIANDO WEB SERVER CLIENTE (TIER 1 FRONTEND)...
echo =====================================================================
echo.
cd /d "%~dp0\core-web-tier1"
start cmd /k "title CORE-SECURE 3L Frontend Client && color 0E && npm run dev"
echo.
echo Servidor de Presentación lanzado en nueva ventana (Puerto 3000).
echo.
pause
goto menu

:test_concurrency
cls
echo =====================================================================
echo 🧪 EJECUTANDO TEST DE CONDICIONES DE CARRERA (LOCKS)...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/tests/concurrency_test.ts
echo.
pause
goto menu

:test_ledger
cls
echo =====================================================================
echo 🧪 EJECUTANDO TEST DE INTEGRIDAD DEL LEDGER (TAMPERING)...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/tests/ledger_tampering_test.ts
echo.
pause
goto menu

:test_rls
cls
echo =====================================================================
echo 🧪 EJECUTANDO TEST DE ROW LEVEL SECURITY (DATABASE)...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/tests/rls_test.ts
echo.
pause
goto menu

:test_stepup
cls
echo =====================================================================
echo 🧪 EJECUTANDO TEST DE STEP-UP AUTHENTICATION (UMBRAL)...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/tests/step_up_test.ts
echo.
pause
goto menu

:test_pass
cls
echo =====================================================================
echo 🧪 EJECUTANDO TEST DE CADUCIDAD Y LOCKOUT DE CLAVES...
echo =====================================================================
echo.
cd /d "%~dp0\core-api-tier2"
call npx ts-node src/tests/password_expiration_test.ts
echo.
pause
goto menu

:salir
cls
echo =====================================================================
echo   🛡️ CORE-SECURE 3L Cerrado de forma segura.
echo =====================================================================
echo.
exit
