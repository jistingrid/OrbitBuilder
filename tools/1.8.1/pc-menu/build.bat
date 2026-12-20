@echo off
REM Compile the PC menu into build\pc-menu.swf with the AIR SDK (first argument, or the one next to GlobalOrbit).
setlocal
set "SDK=%~1"
if "%SDK%"=="" set "SDK=%~dp0..\..\AIRSDK\AIRSDK_51.5.1"
call "%SDK%\bin\amxmlc.bat" -debug=false -optimize=true -swf-version=51 -compress=false -output="%~dp0build\pc-menu.swf" "%~dp0src\PcMenu.as"
