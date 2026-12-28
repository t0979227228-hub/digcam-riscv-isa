@echo off
rem Sets QBIN to the Quartus program folder.
set "QBIN="
if exist "D:\quartus\bin64\quartus_stp.exe" set "QBIN=D:\quartus\bin64"
if not defined QBIN if exist "%QUARTUS_ROOTDIR%\bin64\quartus_stp.exe" set "QBIN=%QUARTUS_ROOTDIR%\bin64"
if not defined QBIN echo ERROR: Quartus not found. Edit the path in find_quartus.bat.
