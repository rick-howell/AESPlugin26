@echo off
rem Starts MATLAB in this folder and plays a file through MUE with its panel
rem (scripts/playMue.m). A window asks for the audio file; Cancel plays a drum loop.
start "" matlab -sd "%~dp0." -r "addpath scripts; playMue"
