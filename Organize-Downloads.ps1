# Organiza automaticamente a pasta Downloads em subpastas por tipo.
# Roda em loop; o install.ps1 cria uma tarefa agendada que o inicia no logon.
param(
  [string]$Path,             # padrao: a pasta Downloads do usuario
  [string]$LogPath,          # padrao: organizer.log ao lado deste script
  [int]$WaitSeconds = 15,    # segundos sem alteracao antes de mover
  [switch]$Once              # faz uma passada e sai
)

if(!$Path){ $Path = (New-Object -ComObject Shell.Application).Namespace('shell:Downloads').Self.Path }
if(!$LogPath){ $LogPath = Join-Path $PSScriptRoot 'organizer.log' }

$map = @{
  'Imagens'      = 'jpg','jpeg','png','gif','webp','bmp','svg','heic','ico','tiff'
  'Videos'       = 'mp4','mkv','avi','mov','webm','wmv','flv'
  'Musicas'      = 'mp3','wav','flac','ogg','m4a','aac'
  'Documentos'   = 'pdf','doc','docx','xls','xlsx','ppt','pptx','txt','csv','odt','rtf','epub'
  'Compactados'  = 'zip','rar','7z','tar','gz','iso'
  'Instaladores' = 'exe','msi','msix','appx','apk'
  'Torrents'     = 'torrent'
  'Codigo e Dados' = 'sql','json','py','js','ts','c','cpp','java','ipynb','r','xml','yml','yaml'
}
$ext2dir = @{}
foreach($k in $map.Keys){ foreach($e in $map[$k]){ $ext2dir[$e] = $k } }
$partial = 'crdownload','part','tmp','opdownload','download','partial'

# uma falha ao gravar o registro (ex.: arquivo travado) nao pode parar o organizador
function Write-Log($m){
  try { Add-Content -LiteralPath $LogPath -Value ("{0:yyyy-MM-dd HH:mm:ss}  {1}" -f (Get-Date),$m) -ErrorAction Stop } catch {}
}

function Test-Unlocked($file){
  try { $s=[IO.File]::Open($file,'Open','Read','None'); $s.Close(); $true } catch { $false }
}

function Move-Download($file){
  if($file.Name.StartsWith('.') -or $file.Name -eq 'desktop.ini'){ return }
  $ext = $file.Extension.TrimStart('.').ToLower()
  if($ext -in $partial){ return }
  if(((Get-Date) - $file.LastWriteTime).TotalSeconds -lt $WaitSeconds){ return }
  if(!(Test-Unlocked $file.FullName)){ return }
  $dirName = if($ext2dir.ContainsKey($ext)){ $ext2dir[$ext] } else { 'Outros' }
  $destDir = Join-Path $Path $dirName
  New-Item -ItemType Directory -Force $destDir -ErrorAction Stop | Out-Null
  $dest = Join-Path $destDir $file.Name
  $i = 1
  while(Test-Path -LiteralPath $dest){
    $dest = Join-Path $destDir ("{0} ({1}){2}" -f $file.BaseName,$i,$file.Extension); $i++
  }
  Move-Item -LiteralPath $file.FullName -Destination $dest -ErrorAction Stop
  Write-Log "$($file.Name) -> $dirName"
}

do {
  foreach($f in @(Get-ChildItem -LiteralPath $Path -File -ErrorAction SilentlyContinue)){
    try { Move-Download $f } catch { Write-Log "ERRO: $($f.Name): $($_.Exception.Message)" }
  }
  if(!$Once){ Start-Sleep -Seconds 5 }
} while(!$Once)
