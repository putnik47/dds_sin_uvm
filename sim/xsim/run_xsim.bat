@echo off
rem Vivado xsim with its built-in UVM 1.2. Run from this folder (the sine table is read from ../../rtl).
cd /d "%~dp0"
call xvlog -sv -L uvm -i ../../include -i ../../bench ../../include/dds_sin_if.sv ../../rtl/dds_sin.sv ../../bench/dds_sin_package.sv ../../bench/tb_top.sv || exit /b 1
call xelab -L uvm -timescale 1ns/100ps tb_top -s tb_top_sim || exit /b 1
call xsim tb_top_sim -R -testplusarg "UVM_VERBOSITY=UVM_LOW"
