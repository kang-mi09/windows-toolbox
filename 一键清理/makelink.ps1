$h=$PSScriptRoot
$n='一键清理'
$w=New-Object -ComObject WScript.Shell
$l=Join-Path ([Environment]::GetFolderPath('Desktop')) ($n+'.lnk')
$s=$w.CreateShortcut($l)
$s.TargetPath=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$s.Arguments='-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "'+(Join-Path $h 'SystemClean.ps1')+'"'
$s.WorkingDirectory=$h
$s.IconLocation=(Join-Path $h 'icon_clean_v2.ico')+',0'
$s.Save()
Write-Host ('OK '+$n)
