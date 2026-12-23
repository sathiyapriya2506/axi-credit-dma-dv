@echo off
cd /d "%~dp0"

REM Temporarily look in C:\iverilog if Windows cannot find the tools automatically
if exist "C:\iverilog\bin\iverilog.exe" (
    set "PATH=C:\iverilog\bin;C:\iverilog\gtkwave\bin;%PATH%"
)

echo ========================================
echo  Step 1: Compiling SystemVerilog files
echo ========================================
iverilog -g2012 -o dma_sim.out ..\rtl\axi_credit_dma.sv ..\tb\bus_if.sv ..\tb\tb_dma.sv
if errorlevel 1 (
    echo.
    echo [ERROR] Compile failed. Copy or screenshot the message above!
    pause
    exit /b 1
)

echo.
echo ========================================
echo  Step 2: Running simulation (vvp)
echo ========================================
vvp dma_sim.out
if errorlevel 1 (
    echo.
    echo [ERROR] Simulation failed. Copy or screenshot the message above!
    pause
    exit /b 1
)

echo.
echo ========================================
echo  Step 3: Opening GTKWave
echo ========================================
where gtkwave >nul 2>&1
if errorlevel 1 (
    echo [INFO] GTKWave was not found automatically.
    echo        Open gtkwave.exe manually and load sim\dma.vcd
) else (
    start "" gtkwave dma.vcd
)

echo.
pause