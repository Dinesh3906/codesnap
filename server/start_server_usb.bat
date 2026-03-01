@echo off
set ADB_PATH=C:\Users\chala\AppData\Local\Android\Sdk\platform-tools\adb.exe
echo Starting CodeSnap Auto-Typing Server...

:: Check if ADB is available and set up reverse proxy
echo Setting up ADB reverse port forwarding (USB)...
"%ADB_PATH%" reverse tcp:5000 tcp:5000
if %errorlevel% neq 0 (
    echo [WARNING] ADB reverse failed! 
    echo 1. Ensure your phone is connected via USB.
    echo 2. Ensure "USB Debugging" is ON in Developer Options.
    echo 3. Check for any "Allow USB Debugging?" prompt on your phone screen!
) else (
    echo [SUCCESS] ADB reverse port 5000 mapped!
    echo Mobile app can now connect to localhost:5000 via USB.
)

echo.
echo Installing requirements...
pip install -r requirements.txt

echo.
echo Starting server...
python server.py

pause
