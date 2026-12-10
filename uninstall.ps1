# Remove a tarefa agendada e os arquivos instalados. Os downloads ja movidos ficam onde estao.
param(
  [string]$TaskName   = 'Organizar Downloads',
  [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'OrganizadorDownloads')
)
$ErrorActionPreference = 'Stop'

if(Get-ScheduledTask -TaskName $TaskName -ErrorAction SilentlyContinue){
  Stop-ScheduledTask -TaskName $TaskName
  Unregister-ScheduledTask -TaskName $TaskName -Confirm:$false
}

# apaga so o que o instalador criou
foreach($name in 'Organize-Downloads.ps1','Organize-Downloads.vbs','organizer.log'){
  $file = Join-Path $InstallDir $name
  if(Test-Path -LiteralPath $file){ Remove-Item -LiteralPath $file -Force }
}
if((Test-Path -LiteralPath $InstallDir) -and !(Get-ChildItem -LiteralPath $InstallDir -Force)){
  Remove-Item -LiteralPath $InstallDir
}

"Desinstalado."
