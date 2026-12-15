@echo off
rem Doble clic: prepara y compila Vidrio Presupuestos para AppGallery.
rem Deja un registro en tool\registro.txt (sin contrasenas).
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -Command "Start-Transcript -Path tool\registro.txt -Force | Out-Null; try { & .\tool\compilar_appgallery.ps1 } finally { Stop-Transcript | Out-Null }"
echo.
echo Puedes cerrar esta ventana.
pause
