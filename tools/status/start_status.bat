@echo off
rem Makes sure the Strange Ranger status page is up (port 8090). It also starts by itself at log-on.
cd /d "%~dp0..\.."
python tools\status\server.py --live
pause
