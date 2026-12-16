@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$d=[Environment]::GetFolderPath('Desktop'); $s=(New-Object -ComObject WScript.Shell).CreateShortcut((Join-Path $d 'Backrooms.lnk')); $s.TargetPath='%~dp0Backrooms.exe'; $s.WorkingDirectory='%~dp0'; $s.IconLocation='%~dp0Backrooms.exe,0'; $s.Save()"
echo Masaustune Backrooms kisayolu olusturuldu.
pause
