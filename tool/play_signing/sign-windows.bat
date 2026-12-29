@echo off
rem Signs the Google Play bundle in this folder with YOUR upload key.
rem The first time it also makes that key. Nothing leaves your computer.
rem Double-click it, or run it from a command window.
setlocal
cd /d "%~dp0"
set "KEY=%USERPROFILE%\dreamloom-upload.jks"
if defined DREAMLOOM_KEY set "KEY=%DREAMLOOM_KEY%"

where keytool >nul 2>nul
if errorlevel 1 (
  echo Java is missing. Install it from https://adoptium.net, then run this again.
  goto fail
)
set "IN="
for %%f in (dreamloom-play-*-unsigned.aab) do set "IN=%%f"
if not defined IN (
  echo No dreamloom-play-...-unsigned.aab next to this script.
  goto fail
)
set "OUT=%IN:-unsigned.aab=-signed.aab%"

rem Java itself asks for the password, so it is never stored. (The build
rem checks set DREAMLOOM_PASS to run this without a person.)
set "PASS="
if defined DREAMLOOM_PASS set "PASS=-storepass:env DREAMLOOM_PASS"

if exist "%KEY%" goto sign
echo Making your upload key: %KEY%
echo Choose a password (6 or more characters). You do not see it while typing.
keytool -genkeypair -keystore "%KEY%" -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=Dreamloom" %PASS%
if errorlevel 1 goto fail

:sign
echo Signing. Type the password of your upload key when asked.
if exist "%OUT%" del "%OUT%"
jarsigner -keystore "%KEY%" %PASS% -sigalg SHA256withRSA -digestalg SHA-256 -signedjar "%OUT%" "%IN%" upload >nul
if errorlevel 1 goto fail
jarsigner -verify "%OUT%" | findstr /c:"jar verified" >nul
if errorlevel 1 goto fail

echo.
echo Done. Upload this file to Play Console: %OUT%
echo Keep a copy of %KEY% and its password somewhere safe. Never share them.
if not defined DREAMLOOM_PASS pause
exit /b 0

:fail
echo.
echo It did not work. Nothing was changed in the game file.
if not defined DREAMLOOM_PASS pause
exit /b 1
