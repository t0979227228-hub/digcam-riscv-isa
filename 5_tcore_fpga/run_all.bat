@echo off
rem Compiles the project, programs the board, then reads the results.
cd /d "%~dp0"
call find_quartus.bat
if not defined QBIN goto end
"%QBIN%\quartus_sh.exe" --flow compile T_CORE_dot2
if errorlevel 1 goto failed
"%QBIN%\quartus_pgm.exe" -m jtag -c 1 -o "p;output_files/T_CORE_dot2.sof"
if errorlevel 1 goto failed
ping -n 6 127.0.0.1 >nul
if exist result.txt del result.txt
"%QBIN%\quartus_stp.exe" -t read_result.tcl
if exist result.txt cls
if exist result.txt type result.txt
goto end
:failed
echo.
echo FAILED. Please send a screenshot of the messages above.
:end
pause
