@echo off
setlocal EnableDelayedExpansion
title aero2d - join this PC to the CFD cluster
echo ============================================================
echo  aero2d: join this PC to the cluster
echo ============================================================
set MAIN=DELL240359
set /p MAIN=Main lab PC name [DELL240359]:
set SHARE=\\!MAIN!\aero2d_shared
if exist "!SHARE!\config_prod.toml" goto connected
echo.
echo You need the MAIN PCs Windows login ONCE (Windows will remember it).
echo Use the account name shown when share_main was run on the main PC.
set MUSER=!MAIN!\obrag
set /p MUSER=Main PC username [!MAIN!\obrag]:
cmdkey /add:!MAIN! /user:!MUSER! /pass
net use "!SHARE!" /persistent:yes
if not exist "!SHARE!\config_prod.toml" (echo. & echo Could not reach !SHARE!. Check the main PC is on, shared, and the login is right. & pause & exit /b 1)
:connected
echo Connected to !SHARE!
if not exist C:\aero2d_node mkdir C:\aero2d_node

rem ---------------- Python: find it, or install it automatically ----------------
call :findpy
if defined PY goto havepy
echo.
echo Python not found - installing Python 3.12 for this user (no admin needed)...
set PYVER=3.12.8
set PYEXE=C:\aero2d_node\python-!PYVER!-amd64.exe
rem 1) installer copy on the main PC share (works without internet)
if exist "!SHARE!\tools\python-!PYVER!-amd64.exe" copy /y "!SHARE!\tools\python-!PYVER!-amd64.exe" "!PYEXE!" >nul
rem 2) otherwise download it from python.org
if not exist "!PYEXE!" (
  echo Downloading from python.org ...
  powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing 'https://www.python.org/ftp/python/!PYVER!/python-!PYVER!-amd64.exe' -OutFile '!PYEXE!'"
)
if exist "!PYEXE!" (
  echo Installing silently, about 1-2 minutes ...
  "!PYEXE!" /quiet InstallAllUsers=0 PrependPath=1 Include_test=0 Include_launcher=0 Shortcuts=0
)
call :findpy
rem 3) last resort: winget
if not defined PY (
  where winget >nul 2>nul && winget install -e --id Python.Python.3.12 --scope user --silent --accept-package-agreements --accept-source-agreements
  call :findpy
)
if not defined PY (echo. & echo Automatic Python install failed. Install Python 3.12 from python.org with "Add python.exe to PATH" ticked, then run this again. & pause & exit /b 1)
:havepy
echo Using Python: !PY!
echo !PY!> C:\aero2d_node\python.txt

echo Installing Python packages...
"!PY!" -m pip install -q --disable-pip-version-check numpy scipy gmsh
if errorlevel 1 (echo. & echo pip install failed - check the internet connection, then run this again. & pause & exit /b 1)
echo !MAIN!> C:\aero2d_node\main.txt
copy /y "!SHARE!\node_start.bat" "%USERPROFILE%\Desktop\aero2d_node_start.bat" >nul
copy /y "!SHARE!\node_start.bat" C:\aero2d_node\node_start.bat >nul
echo.
choice /m "Pause Windows Updates on this PC until 20 Jan 2027 (stops update restarts killing runs; asks for admin)"
if errorlevel 2 goto noupd
copy /y "!SHARE!\no_updates.ps1" C:\aero2d_node\no_updates.ps1 >nul 2>nul
if not exist C:\aero2d_node\no_updates.ps1 powershell -NoProfile -Command "[Net.ServicePointManager]::SecurityProtocol='Tls12'; Invoke-WebRequest -UseBasicParsing https://nadecbiju.me/aero/no_updates.ps1 -OutFile C:\aero2d_node\no_updates.ps1"
if not exist C:\aero2d_node\no_updates.ps1 (echo Could not get no_updates.ps1 - skipping the update pause. & goto noupd)
powershell -NoProfile -ep bypass -f C:\aero2d_node\no_updates.ps1 -Until 2027-01-20
:noupd
echo.
choice /m "Start the workers automatically whenever someone logs in to this PC"
if errorlevel 2 goto nostartup
copy /y C:\aero2d_node\node_start.bat "%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\aero2d_node_start.bat" >nul
echo Added to Startup.
:nostartup
echo.
call C:\aero2d_node\node_start.bat
exit /b 0

rem ---------------- finds a real python.exe (ignores the Microsoft Store shortcut) ----------------
:findpy
set PY=
for /d %%D in ("%LOCALAPPDATA%\Programs\Python\Python3*") do if exist "%%D\python.exe" set "PY=%%D\python.exe"
if defined PY goto :eof
for /d %%D in ("C:\Program Files\Python3*") do if exist "%%D\python.exe" set "PY=%%D\python.exe"
if defined PY goto :eof
for /f "delims=" %%P in ('where python 2^>nul ^| findstr /v /i "WindowsApps"') do if not defined PY set "PY=%%P"
goto :eof
