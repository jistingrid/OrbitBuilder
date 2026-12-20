@echo off
REM Compile the PC menu into build\pc-menu.swf with the AIR SDK (first argument, or the AIRSDK variable).
setlocal
set "SDK=%~1"
if "%SDK%"=="" set "SDK=%AIRSDK%"
if not exist "%SDK%\bin\amxmlc.bat" echo Give the AIR SDK folder as the first argument. & exit /b 1
cd /d "%~dp0"
REM The game has its own Starling; the stub only tells the compiler what it looks like.
call "%SDK%\bin\compc.bat" -swf-version=51 -source-path=stub -include-sources=stub -output=build\stub.swc || exit /b 1
call "%SDK%\bin\amxmlc.bat" -debug=false -optimize=true -swf-version=51 -compress=false -external-library-path+=build\stub.swc -output=build\pc-menu.swf src\PcMenu.as
