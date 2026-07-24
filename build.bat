@echo off
cd /d "C:\Users\kabir\OneDrive\Desktop\PinWindow"
echo Building Pinnacle...
"C:\Program Files\dotnet\dotnet.exe" build Pinnacle.sln
if %ERRORLEVEL% NEQ 0 (
    echo Build failed!
    pause
    exit /b 1
)
echo Build successful!
pause