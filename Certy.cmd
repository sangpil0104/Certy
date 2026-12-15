@echo off
setlocal
cd /d "%~dp0"
where py >nul 2>&1
if errorlevel 1 (
    python -I tool\preview.py
) else (
    py -3 -I tool\preview.py
)
if errorlevel 1 pause
