@echo off
rem Starts the Strange Ranger status page in a window (port 8090). It also starts by itself at log-on.
cd /d "%~dp0..\.."
python tools\status\server.py
pause
