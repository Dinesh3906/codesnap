@echo off
echo Stopping CodeSnap Background Server...
taskkill /F /IM python.exe /T
taskkill /F /IM pythonw.exe /T
echo Server Stopped.
pause
