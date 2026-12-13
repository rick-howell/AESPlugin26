@echo off
rem Starts MATLAB in this folder and opens MUE the way a judge with MATLAB sees it:
rem Audio Test Bench with MUE loaded (the standard control window), and MUE's own panel.
rem No audio plays until an input is chosen in Audio Test Bench and Run is pressed.
start "" matlab -sd "%~dp0." -r "plugin = MUE; audioTestBench(plugin); visualize(plugin);"
