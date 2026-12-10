# Organizador de Downloads

![PowerShell 5.1](https://img.shields.io/badge/PowerShell-5.1-5391FE)
![Windows 11](https://img.shields.io/badge/Windows-11-0078D4)
[![Testes](https://github.com/Magnumja/organizador-downloads/actions/workflows/testes.yml/badge.svg)](https://github.com/Magnumja/organizador-downloads/actions/workflows/testes.yml)
![Licença MIT](https://img.shields.io/badge/licen%C3%A7a-MIT-lightgrey)

Script em PowerShell que separa a pasta Downloads em subpastas por tipo de arquivo, sozinho e em segundo plano, para quem usa Windows.

![Pasta de demonstração antes e depois de uma passada do organizador](docs/imagens/antes-depois.png)

Imagem gerada com a saída real do script sobre arquivos de demonstração.

## Sumário

- [Telas](#telas)
- [O que faz](#o-que-faz)
- [Como funciona](#como-funciona)
- [Como instalar](#como-instalar)
- [Configuração](#configuração)
- [Testes](#testes)
- [Segurança](#segurança)

## Telas

O programa não tem interface gráfica. As imagens mostram a saída de texto, renderizada em uma página.

| ![Registro dos arquivos movidos](docs/imagens/registro.png) | ![Saída dos testes](docs/imagens/testes.png) |
|---|---|
| Registro de uma execução com arquivos de demonstração. | Saída dos testes com Pester 3.4. |

## O que faz

| Pasta | Extensões |
|---|---|
| Imagens | jpg, jpeg, png, gif, webp, bmp, svg, heic, ico, tiff |
| Videos | mp4, mkv, avi, mov, webm, wmv, flv |
| Musicas | mp3, wav, flac, ogg, m4a, aac |
| Documentos | pdf, doc, docx, xls, xlsx, ppt, pptx, txt, csv, odt, rtf, epub |
| Compactados | zip, rar, 7z, tar, gz, iso |
| Instaladores | exe, msi, msix, appx, apk |
| Torrents | torrent |
| Codigo e Dados | sql, json, py, js, ts, c, cpp, java, ipynb, r, xml, yml, yaml |
| Outros | qualquer outra extensão, ou sem extensão |

Ficam onde estão:

- downloads incompletos (crdownload, part, tmp, opdownload, download, partial);
- arquivos alterados há menos de 15 segundos ou em uso;
- arquivos ocultos, nomes que começam com ponto e `desktop.ini`;
- pastas.

Se já existir um arquivo com o mesmo nome no destino, o novo recebe um número: `arquivo (1).pdf`.

## Como funciona

```mermaid
flowchart LR
  A[Logon no Windows] --> B[Tarefa agendada]
  B --> C[Organize-Downloads.ps1]
  C -->|a cada 5 s| D[Pasta Downloads]
  D --> E[Subpastas por tipo]
  C --> F[organizer.log]
```

## Como instalar

Atenção: na primeira execução, os arquivos que já estão soltos em Downloads também são movidos.

Com o [Git](https://git-scm.com/download/win) instalado, cole este comando no PowerShell. Ele clona o repositório na pasta atual e instala:

```powershell
git clone https://github.com/Magnumja/organizador-downloads.git; if ($?) { powershell -ExecutionPolicy Bypass -File .\organizador-downloads\install.ps1 }
```

Sem Git, use "Code" e "Download ZIP", extraia, abra o PowerShell na pasta e rode:

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

O instalador copia o script para `%LOCALAPPDATA%\OrganizadorDownloads`, cria a tarefa agendada "Organizar Downloads" e a inicia. Não precisa de administrador.

A tarefa roda totalmente oculta (lançador `wscript`, sem piscar janela do PowerShell) e é verificada a cada 5 minutos: se o processo for encerrado, ela o reinicia sozinha. Para iniciar manualmente:

```powershell
Start-ScheduledTask -TaskName 'Organizar Downloads'
```

Para desinstalar:

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

Os arquivos já organizados continuam nas subpastas.

## Configuração

Não há variáveis de ambiente para definir. A configuração é feita por parâmetros.

| Script | Parâmetro | Padrão |
|---|---|---|
| `install.ps1` | `-Path` | pasta Downloads do usuário |
| `install.ps1`, `uninstall.ps1` | `-TaskName` | `Organizar Downloads` |
| `install.ps1`, `uninstall.ps1` | `-InstallDir` | `%LOCALAPPDATA%\OrganizadorDownloads` |
| `Organize-Downloads.ps1` | `-Path` | pasta Downloads do usuário |
| `Organize-Downloads.ps1` | `-LogPath` | `organizer.log` ao lado do script |
| `Organize-Downloads.ps1` | `-WaitSeconds` | `15` |
| `Organize-Downloads.ps1` | `-Once` | desligado (roda em loop) |

Para mudar pastas e extensões, edite a tabela `$map` em `Organize-Downloads.ps1` e rode o instalador de novo.

## Testes

```powershell
Import-Module Pester -RequiredVersion 3.4.0
Invoke-Pester .\tests
```

São 9 testes, executados no Windows 11 com Windows PowerShell 5.1. Eles usam pastas temporárias. Os testes de instalação criam e removem uma tarefa chamada `OrganizadorDownloads-teste`.

Os testes rodam sozinhos no GitHub Actions, num Windows com Windows PowerShell 5.1, a cada push e pull request ([`.github/workflows/testes.yml`](.github/workflows/testes.yml)). O badge no topo mostra o resultado da última execução.

## Segurança

- O script não acessa a rede.
- Não apaga nem sobrescreve downloads; apenas move.
- A tarefa roda com o seu usuário, sem privilégios elevados.
- A tarefa usa `-ExecutionPolicy Bypass`. Leia os scripts antes de instalar.
- O `organizer.log` guarda os nomes dos arquivos movidos. Revise antes de compartilhar.

## Licença

[MIT](LICENSE).
