$h=$PSScriptRoot
$n=(@(0x8F6F,0x4EF6,0x7BA1,0x7406)|ForEach-Object{[char]$_}) -join ''
$w=New-Object -ComObject WScript.Shell
$l=Join-Path ([Environment]::GetFolderPath('Desktop')) ($n+'.lnk')
$s=$w.CreateShortcut($l)
$s.TargetPath=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$s.Arguments='-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "'+(Join-Path $h 'SoftwareManager.ps1')+'"'
$s.WorkingDirectory=$h
$s.IconLocation=(Join-Path $h 'icon_soft_v2.ico')+',0'
$s.Save()
Write-Host ('OK '+$n)
