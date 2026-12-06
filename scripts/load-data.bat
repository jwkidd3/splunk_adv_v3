@echo off
REM Load all course data (everything Lab 1 does). Safe to re-run.
call "%~dp0..\tools\load_data.bat" --with-data
pause
