$h=$PSScriptRoot
$n=(@(0x5B89,0x88C5,0x54E8,0x5175)|ForEach-Object{[char]$_}) -join ''
$w=New-Object -ComObject WScript.Shell
$l=Join-Path ([Environment]::GetFolderPath('Desktop')) ($n+'.lnk')
$s=$w.CreateShortcut($l)
$s.TargetPath=Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$s.Arguments='-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "'+(Join-Path $h 'InstallSentinel.ps1')+'"'
$s.WorkingDirectory=$h
$s.IconLocation=(Join-Path $h 'icon_sentinel_v2.ico')+',0'
$s.Save()
Write-Host ('OK '+$n)
