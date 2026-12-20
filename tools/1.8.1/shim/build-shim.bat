@echo off
REM Build every GlobalOrbit shim DLL (x64 + x86).
REM Env: AIRSDK = AIR SDK root, VCVARS = folder holding vcvars64.bat/vcvars32.bat
setlocal
set "SHIMDIR=%~dp0"
cd /d "%SHIMDIR%"
if "%AIRSDK%"=="" set "AIRSDK=%~dp0..\..\AIRSDK\AIRSDK_51.5.1"
if "%VCVARS%"=="" set "VCVARS=%ProgramFiles(x86)%\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build"
call :arch x64 vcvars64.bat win64 || exit /b 1
call :arch x86 vcvars32.bat win || exit /b 1
echo ALL SHIM DLLS BUILT
exit /b 0

:arch
setlocal
call "%VCVARS%\%2" >NUL || exit /b 1
if not exist %1 mkdir %1
if not exist obj\%1 mkdir obj\%1
for %%E in (GOOGLEID:googleid GPLAY:gplay FREKOTLIN:frekotlin LEITING:leiting GBITSTOOLS:gbitstools ASSETDL:assetdl) do (
  for /f "tokens=1,2 delims=:" %%A in ("%%E") do (
    cl /nologo /W3 /D_CRT_SECURE_NO_WARNINGS /LD /I"%AIRSDK%\include" /DEXT_%%A /DEXT_TAG=%%B shim.c shim_common.c extensions\select.c /Foobj\%1\ /Fe%1\%%B.dll /link /IMPLIB:obj\%1\%%B.lib "%AIRSDK%\lib\%3\FlashRuntimeExtensions.lib" || exit /b 1
  )
)
exit /b 0
