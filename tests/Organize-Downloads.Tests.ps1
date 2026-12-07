# Testes para Pester 3.4 (incluido no Windows 10 e 11).
$root   = Split-Path $PSScriptRoot -Parent
$script = Join-Path $root 'Organize-Downloads.ps1'

function New-OldFile($dir, $name) {
  $p = Join-Path $dir $name
  Set-Content -LiteralPath $p -Value 'x'
  (Get-Item -LiteralPath $p).LastWriteTime = (Get-Date).AddMinutes(-5)
  $p
}

Describe 'Organize-Downloads' {
  BeforeEach {
    $dl  = Join-Path $TestDrive ([guid]::NewGuid())
    New-Item -ItemType Directory $dl | Out-Null
    $log = Join-Path $dl '.organizer.log'
  }

  It 'move cada arquivo para a pasta do seu tipo' {
    New-OldFile $dl 'foto.PNG'   | Out-Null
    New-OldFile $dl 'aula.pdf'   | Out-Null
    New-OldFile $dl 'estranho.xyz' | Out-Null
    & $script -Path $dl -LogPath $log -Once
    Test-Path (Join-Path $dl 'Imagens\foto.PNG')    | Should Be $true
    Test-Path (Join-Path $dl 'Documentos\aula.pdf') | Should Be $true
    Test-Path (Join-Path $dl 'Outros\estranho.xyz') | Should Be $true
  }

  It 'nao sobrescreve arquivo com o mesmo nome' {
    New-Item -ItemType Directory (Join-Path $dl 'Documentos') | Out-Null
    Set-Content (Join-Path $dl 'Documentos\a.txt') 'antigo'
    New-OldFile $dl 'a.txt' | Out-Null
    & $script -Path $dl -LogPath $log -Once
    Get-Content (Join-Path $dl 'Documentos\a.txt')    | Should Be 'antigo'
    Get-Content (Join-Path $dl 'Documentos\a (1).txt') | Should Be 'x'
  }

  It 'ignora downloads incompletos, ocultos por ponto e desktop.ini' {
    'v.mp4.crdownload','v.part','.config','desktop.ini' | ForEach-Object { New-OldFile $dl $_ | Out-Null }
    & $script -Path $dl -LogPath $log -Once
    @(Get-ChildItem -LiteralPath $dl -File).Count | Should Be 4
  }

  It 'ignora arquivo alterado ha pouco' {
    Set-Content (Join-Path $dl 'novo.pdf') 'x'
    & $script -Path $dl -LogPath $log -Once
    Test-Path (Join-Path $dl 'novo.pdf') | Should Be $true
  }

  It 'ignora arquivo em uso' {
    $p = New-OldFile $dl 'aberto.pdf'
    $s = [IO.File]::Open($p, 'Open', 'Read', 'None')
    try { & $script -Path $dl -LogPath $log -Once } finally { $s.Close() }
    Test-Path $p | Should Be $true
  }

  It 'registra o que moveu' {
    New-OldFile $dl 'm.mp3' | Out-Null
    & $script -Path $dl -LogPath $log -Once
    (Get-Content $log) -match 'm\.mp3 -> Musicas' | Should Not BeNullOrEmpty
  }

  It 'continua com os outros arquivos quando um falha' {
    # um arquivo chamado "Imagens" impede a criacao da pasta Imagens
    New-OldFile $dl 'Imagens' | Out-Null
    (Get-Item (Join-Path $dl 'Imagens')).LastWriteTime = Get-Date
    New-OldFile $dl 'a.png' | Out-Null
    New-OldFile $dl 'b.pdf' | Out-Null
    & $script -Path $dl -LogPath $log -Once
    Test-Path (Join-Path $dl 'Documentos\b.pdf') | Should Be $true
    (Get-Content $log) -match 'ERRO: a\.png' | Should Not BeNullOrEmpty
  }
}

Describe 'install.ps1 e uninstall.ps1' {
  # Usa um nome de tarefa e pastas proprios: nao toca numa instalacao real.
  $name = 'OrganizadorDownloads-teste'
  $app  = Join-Path $TestDrive 'app'
  $dl   = Join-Path $TestDrive 'dl'
  New-Item -ItemType Directory $dl | Out-Null

  It 'instala a tarefa e ela move um arquivo' {
    New-OldFile $dl 'z.zip' | Out-Null
    & (Join-Path $root 'install.ps1') -TaskName $name -InstallDir $app -Path $dl | Out-Null
    $moved = Join-Path $dl 'Compactados\z.zip'
    foreach ($i in 1..30) { if (Test-Path $moved) { break }; Start-Sleep -Seconds 1 }
    Test-Path $moved | Should Be $true
    (Get-ScheduledTask -TaskName $name).State | Should Be 'Running'
  }

  It 'desinstala a tarefa e os arquivos' {
    & (Join-Path $root 'uninstall.ps1') -TaskName $name -InstallDir $app | Out-Null
    Get-ScheduledTask -TaskName $name -ErrorAction SilentlyContinue | Should BeNullOrEmpty
    Test-Path $app | Should Be $false
  }
}
