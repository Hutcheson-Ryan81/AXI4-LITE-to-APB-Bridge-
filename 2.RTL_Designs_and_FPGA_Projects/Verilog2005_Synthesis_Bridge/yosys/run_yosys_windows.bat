@echo off
setlocal
cd /d "%~dp0.."
where yosys >nul 2>&1
if errorlevel 1 (
  echo ERROR: Yosys was not found. Launch OSS CAD Suite start.bat first.
  pause
  exit /b 1
)
yosys -l yosys\synthesis.log -s yosys\run_generic_yosys.ys
if errorlevel 1 (
  echo ERROR: Yosys failed. Inspect yosys\synthesis.log.
  pause
  exit /b 1
)
echo Yosys finished. Check the synthesized cell count and structural checks.
pause
