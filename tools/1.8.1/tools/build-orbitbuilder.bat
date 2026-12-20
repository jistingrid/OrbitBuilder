@echo off
REM Compile the OrbitBuilder fork into OrbitBuilder\bin, using only the tools in GlobalOrbit\toolchain.
REM hxcpp breaks on folder names with spaces, so the build runs through a temporary drive letter.
setlocal
for %%I in ("%~dp0..") do set "ROOT=%%~fI"
if "%OBDRIVE%"=="" set "OBDRIVE=W:"
if exist %OBDRIVE%\ echo Drive %OBDRIVE% is in use, set OBDRIVE to a free letter. & exit /b 1
subst %OBDRIVE% "%ROOT%" || exit /b 1
call :build
set "RC=%ERRORLEVEL%"
cd /d "%ROOT%"
subst %OBDRIVE% /d
if "%RC%"=="0" echo ORBITBUILDER BUILT
exit /b %RC%

:build
set "TC=%OBDRIVE%\toolchain"
set "HAXEPATH=%TC%\haxe"
set "NEKOPATH=%TC%\neko"
set "HAXE_STD_PATH=%TC%\haxe\std"
set "HAXELIB_PATH=%TC%\haxelib"
set "WXWIN=%TC%\wx"
if "%VCVARS%"=="" set "VCVARS=%ProgramFiles(x86)%\Microsoft Visual Studio\2019\BuildTools\VC\Auxiliary\Build"
call "%VCVARS%\vcvars64.bat" >NUL || exit /b 1
set "PATH=%TC%\haxe;%TC%\neko;%PATH%"
cd /d "%OBDRIVE%\OrbitBuilder"
haxe build.hxml -D HXCPP_M64 || exit /b 1
copy /y "%WXWIN%\lib\vc_x64_dll\*.dll" bin\ >NUL || exit /b 1
exit /b 0
