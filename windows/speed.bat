@echo off
rem Speed + exactness test for Nantiro 150M on this Windows PC (about 2-3 minutes).
rem For best numbers: plug in the charger, close other apps, set Windows power mode to "Best performance".
chcp 65001 >nul
cd /d "%~dp0"
if not exist ..\model\weights.npz (echo The model file model\weights.npz is missing: download it again. & pause & exit /b 1)
for %%A in (..\model\weights.npz) do if not "%%~zA"=="123683132" (echo The model file model\weights.npz is incomplete: %%~zA of 123683132 bytes. Download it again. & pause & exit /b 1)
set OUT=speed-result-%COMPUTERNAME%.txt
echo Nantiro 150M speed test on %COMPUTERNAME% %DATE% %TIME% > "%OUT%"
powershell -NoProfile -Command "(Get-CimInstance Win32_Processor).Name" >> "%OUT%" 2>nul
echo.
echo 1) Exactness: does this PC write exactly the same answers as ours? (12 prompts x 128 tokens)
nantiro.exe --model ..\model --draft-table drafts.bin --exact speed-prompts.json --trace-in speed-trace.txt >> "%OUT%" 2>&1
if errorlevel 1 (echo    DIFFERENT - please report this; the details are in %OUT%) else (echo    PASS: same tokens and same internal bits as on our computers.)
echo.
echo 2) Speed: tokens per second while writing (median of 5 runs per prompt)...
nantiro.exe --model ..\model --draft-table drafts.bin --threads tune --bench speed-prompts.json --runs 5 >> "%OUT%" 2>&1
findstr /C:"kernel" /C:"tune: using" /C:" decode " /C:"DECODE" "%OUT%"
echo.
echo    Ours (same 12 prompts): Intel Core i5-1335U laptop about 820 tok/s on short questions,
echo    about 590 tok/s after the ~600-token documents; Intel Core i3-1115G4 about 290 / 200 tok/s.
echo.
echo DONE. Saved to %OUT%
echo.
echo To chat with Nantiro later: double-click windows\chat.bat (or type .\windows\chat.bat)
choice /c YN /m "Start chatting with Nantiro now"
if errorlevel 2 goto :eof
call chat.bat
