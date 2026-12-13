@echo off
rem Nantiro 150M chat on Windows (Intel or AMD CPU). Type a question and press Enter; /exit to quit.
rem Options can be added after the file name, for example:  chat.bat --max-tokens 900
chcp 65001 >nul
cd /d "%~dp0"
if not exist ..\model\weights.npz (echo The model file model\weights.npz is missing: download it again. & pause & exit /b 1)
for %%A in (..\model\weights.npz) do if not "%%~zA"=="123683132" (echo The model file model\weights.npz is incomplete: %%~zA of 123683132 bytes. Download it again. & pause & exit /b 1)
nantiro.exe --model ..\model --draft-table drafts.bin --threads tune --max-tokens 512 %*
pause
