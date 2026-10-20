@echo off
REM ============================================================
REM  ReadMe - one-time project setup (Windows)
REM  Double-click this file, or run "setup.bat" in a terminal
REM  opened in this folder.
REM ============================================================
cd /d "%~dp0"

echo.
echo [1/4] Checking Flutter...
call flutter --version
if errorlevel 1 (
  echo Flutter was not found. Make sure Flutter is in your PATH.
  pause
  exit /b 1
)

echo.
echo [2/4] Generating the Android project files...
REM Existing files (lib, test, pubspec.yaml, README.md) are NOT overwritten.
call flutter create . --org com.readme --project-name readme_app --platforms android
if errorlevel 1 goto :error

echo.
echo [3/4] Adding Firebase packages (versions that match your Flutter)...
call flutter pub add firebase_core firebase_auth cloud_firestore
if errorlevel 1 goto :error

echo.
echo [4/4] Running the algorithm tests...
call flutter test
if errorlevel 1 (
  echo Some tests failed - see the output above.
)

echo.
echo ============================================================
echo  Done! Next step: connect Firebase (README.md, Step 3):
echo     firebase login
echo     dart pub global activate flutterfire_cli
echo     flutterfire configure
echo ============================================================
pause
exit /b 0

:error
echo.
echo Setup stopped because of the error above.
pause
exit /b 1
