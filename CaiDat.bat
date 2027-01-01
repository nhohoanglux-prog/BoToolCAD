@echo off
set "NGUON=%~dp0BoToolCAD.bundle"
set "DICH=%APPDATA%\Autodesk\ApplicationPlugins\BoToolCAD.bundle"
if not exist "%NGUON%\PackageContents.xml" goto loi
xcopy "%NGUON%" "%DICH%" /E /I /Y >nul
if errorlevel 1 goto loi
echo Da cai BoToolCAD. Dong AutoCAD, mo lai: co thanh nut BoToolCAD.
pause
exit /b 0
:loi
echo Chua cai duoc. Hay giai nen ca file zip truoc roi bam lai CaiDat.bat.
pause
