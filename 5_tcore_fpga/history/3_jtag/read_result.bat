@echo off
rem Reads the results from a board that is already programmed.
cd /d "%~dp0"
call find_quartus.bat
if defined QBIN "%QBIN%\quartus_stp.exe" -t read_result.tcl
pause
