# Eldoria Launcher

O Eldoria Launcher baixa o código-fonte + assets hospedados, confere a
integridade, compila o jogo no seu computador e deixa instalado só o
executável + a pasta `assets/`. Ele é um script Python
(`tools/launcher/eldoria_launcher.py`) que usa **somente a biblioteca
padrão** do Python 3.8+ — nada para instalar além do Python e das
ferramentas de compilação.

> Este documento é para a versão **0.2.4** do Eldoria (Next Engine **2.0**).

## Requisitos mínimos oficiais

| Item | Mínimo |
| --- | --- |
| Processador | Core i3 de 2ª geração ou equivalente |
| Armazenamento | **12 GB livres** |
| Memória RAM | 6 GB |
| Placa de vídeo | 256 MB de VRAM |
| Sistemas | Windows, Linux ou macOS (x86_64 ou ARM64) |

**Por que 12 GB, se o jogo instalado é bem menor?** Porque a instalação
compila o jogo na sua máquina. Durante o processo ficam no disco, ao mesmo
tempo: as ferramentas de desenvolvedor (CMake e compilador), o pacote
baixado, o código-fonte extraído (incluindo a raylib vendorizada) e os
arquivos temporários da compilação. No fim, o launcher apaga o código-fonte
e os temporários — sobra só o executável + `assets/`. Os 12 GB são o espaço
livre necessário *durante* a instalação, não o tamanho final do jogo.

## Como usar

```sh
# 1. Só verificar sistema, espaço e ferramentas (não baixa o jogo):
python3 tools/launcher/eldoria_launcher.py check --manifest manifest.json

# 2. Ver o plano sem baixar nem compilar nada:
python3 tools/launcher/eldoria_launcher.py install --manifest manifest.json --dry-run

# 3. Instalar de verdade:
python3 tools/launcher/eldoria_launcher.py install --manifest manifest.json
```

No Windows, use `py` ou `python` no lugar de `python3`, conforme a sua
instalação do Python.

### Opções

| Opção | O que faz |
| --- | --- |
| `--manifest ARQUIVO_OU_URL` | Manifest JSON local ou em URL HTTPS (obrigatório no `install`, salvo se houver um `manifest.json` ao lado do launcher) |
| `--install-dir PASTA` | Onde deixar o executável + `assets/` |
| `--cache-dir PASTA` | Pasta oculta de compilação (padrões abaixo) |
| `--yes` / `-y` | Autoriza de antemão o download de ferramenta oficial (CMake no Windows), sem perguntar |
| `--keep-source` | Mantém o código-fonte baixado depois de instalar (padrão: apagar) |
| `--dry-run` | Mostra verificações e o plano; não baixa, extrai nem compila |
| `--package ARQUIVO_OU_URL` | Usa este `.zip` em vez do `package.url` do manifest (o SHA-256 do manifest continua sendo conferido) |
| `--skip-disk-check` | Pula a exigência de 12 GB livres (só para testes pequenos) |
| `--cmake-arg ARG` | Argumento extra para a configuração do CMake (pode repetir) |

### Pastas padrão

| | Pasta oculta de compilação (cache) | Pasta de instalação |
| --- | --- | --- |
| Windows | `%LOCALAPPDATA%\Eldoria\.build` | `%LOCALAPPDATA%\Eldoria\game` |
| Linux | `~/.cache/eldoria/.build` | `~/.local/share/eldoria` |
| macOS | `~/Library/Caches/Eldoria/.build` | `~/Applications/Eldoria` |

Dentro da pasta oculta ficam, durante a instalação, o pacote baixado
(`downloads/`), o código-fonte extraído (`source-<versão>/`), a compilação
(`build-<versão>/`), o CMake portátil baixado no Windows (`tools/`, mantido
para a próxima instalação) e os logs (`logs/`). Depois do sucesso, fonte,
pacote e temporários são apagados; ficam só `tools/` e `logs/`.

## O que o launcher faz, passo a passo

1. **Lê o manifest** (arquivo local ou URL HTTPS) com a versão do jogo, a
   versão da Next Engine, a URL do pacote `.zip`, o tamanho e o SHA-256.
2. **Confere o computador**: sistema, RAM, espaço livre (mínimo de 12 GB) e
   ferramentas — CMake ≥ 3.22 e um compilador C.
3. **Ferramentas faltando:**
   - **Windows sem CMake:** pede a sua autorização no terminal e baixa o
     CMake portátil **somente de fonte oficial**
     (`github.com/Kitware/CMake/releases` ou `cmake.org/files`), conferindo
     o SHA-256 do manifest antes de extrair. Sem SHA-256 válido no
     manifest, ele não baixa ferramenta nenhuma. A flag `--yes` pula a
     pergunta (a autorização é sua, dada na linha de comando).
   - **Windows sem compilador:** o launcher **não** baixa compilador de site
     aleatório. Ele aponta as fontes oficiais — Microsoft C++ Build Tools
     (<https://visualstudio.microsoft.com/visual-cpp-build-tools/>, opção
     "Desenvolvimento para desktop com C++") ou MinGW-w64
     (<https://www.mingw-w64.org/downloads/>) — e para até você instalar.
   - **Linux/macOS:** detecta o que falta e mostra o comando oficial de
     instalação (apt/dnf/pacman, `xcode-select --install`, Homebrew). Ele
     **nunca roda `sudo` silencioso**: quem executa o comando é você.
4. **Baixa o pacote** para a pasta oculta, mostrando o progresso, e confere
   **tamanho e SHA-256 antes de extrair ou compilar**. Se não conferir, ele
   para, avisa os dois hashes (esperado × recebido) e apaga o arquivo
   recusado.
5. **Extrai com proteção contra zip-slip**: caminhos absolutos, `..`, links
   simbólicos e dispositivos dentro do `.zip` fazem o pacote ser recusado;
   também há tetos de quantidade de arquivos e tamanho descompactado
   (proteção contra zip-bomb).
6. **Compila com CMake** na pasta oculta, mostrando a saída na tela e
   salvando tudo num log (`logs/launcher-<data>-<hora>.log`).
7. **Instala só o executável + `assets/`** na pasta de instalação e apaga o
   código-fonte baixado (a menos que você use `--keep-source`).
8. **Se algo falhar**, ele mantém o log de erro (e os temporários, para
   diagnóstico) e avisa exatamente onde o log está. Você pode apagar a
   pasta oculta quando quiser.

## Para quem publica: hospedando o pacote e o manifest

O pacote é um `.zip` com a raiz do projeto (o `CMakeLists.txt` pode estar na
raiz do zip ou dentro de uma única pasta, ex.: `eldoria-0.2.4/CMakeLists.txt`),
incluindo `src/`, `include/`, `external/`, `assets/` etc. Gere o hash e o
tamanho depois de fechar o zip:

```sh
# Linux/macOS
sha256sum eldoria-0.2.4-source.zip
stat -c %s eldoria-0.2.4-source.zip        # macOS: stat -f %z

# Windows (PowerShell)
Get-FileHash .\eldoria-0.2.4-source.zip -Algorithm SHA256
(Get-Item .\eldoria-0.2.4-source.zip).Length
```

### Opção A — GitHub Releases (recomendada para começar)

1. Crie a release da versão (ex.: tag `v0.2.4`) no repositório do jogo.
2. Anexe `eldoria-0.2.4-source.zip` como asset da release.
3. A URL do pacote fica:
   `https://github.com/<dono>/<repo>/releases/download/v0.2.4/eldoria-0.2.4-source.zip`
4. Publique também o `manifest.json` preenchido (pode ser outro asset da
   release, ou um arquivo no repositório servido por HTTPS) e divulgue o
   comando: `eldoria_launcher.py install --manifest <URL do manifest>`.

### Opção B — Cloudflare (R2/Pages) ou outro CDN

1. Envie o `.zip` para um bucket R2 público (ou atrás de um Worker) ou para
   o Cloudflare Pages, sempre servindo por **HTTPS**.
2. Use a URL pública do objeto como `package.url` no manifest. O launcher
   não se importa com o host do pacote — a confiança vem do SHA-256 do
   manifest, não do servidor.
3. **Importante:** o manifest é a raiz de confiança. Sirva o `manifest.json`
   por um canal confiável (HTTPS do domínio oficial / GitHub) e, a cada
   nova versão do pacote, atualize `size_bytes` e `sha256` juntos — se o
   zip mudar e o manifest não, o launcher recusa a instalação (é o
   comportamento correto).

### Preenchendo o manifest

Copie `tools/launcher/manifest.example.json` para `manifest.json` e
substitua todos os placeholders:

- `game.version` / `engine.version`: versões do jogo e da Next Engine
  (ex.: `0.2.4` e `2.0`);
- `package.url`: URL HTTPS real do `.zip` (GitHub Releases, Cloudflare…);
- `package.size_bytes`: tamanho exato do zip, em bytes;
- `package.sha256`: SHA-256 do zip (64 caracteres hexadecimais);
- `package.executable`: nome do executável (`eldoria`; o launcher adiciona
  `.exe` sozinho no Windows);
- `tools.cmake.windows_x86_64` / `windows_arm64`: URL oficial do CMake
  portátil para Windows e o SHA-256 oficial dele (pegue do arquivo de
  hashes publicado na release do CMake em
  <https://github.com/Kitware/CMake/releases>). Atualize quando trocar a
  versão do CMake.

O `manifest.example.json` é recusado pelo launcher do jeito que está
(SHA-256/tamanho de exemplo) — isso é de propósito, para ninguém instalar
um pacote sem verificação.

## Segurança, em resumo

- Só Python padrão; comandos externos rodam sem shell, com argumentos
  separados.
- Downloads só por HTTPS (exceção: `localhost`, para teste local) e
  redirecionamentos que tentem baixar para HTTP são recusados.
- CMake do Windows só de `github.com/Kitware/CMake/releases` ou
  `cmake.org/files` (incluindo os hosts oficiais de redirecionamento do
  GitHub), sempre com SHA-256 conferido e autorização do usuário.
- SHA-256 do pacote conferido **antes** de extrair/compilar; extração
  protegida contra zip-slip, links e zip-bomb.
- Sem `sudo` silencioso, sem instalar compilador por conta própria, sem
  apagar nada fora das pastas de cache/instalação informadas.
- Transparente: o plano (`--dry-run`), cada comando executado e o log
  completo ficam visíveis para você conferir.

## Estado de teste

Testado de verdade em **Linux x86_64**: `--help`, `check`, `--dry-run`,
verificação de SHA-256 (pacote certo e pacote adulterado), recusa de
zip-slip e uma instalação completa de ponta a ponta com um pacote pequeno
de teste (projeto CMake mínimo gerando um executável `eldoria` + `assets/`),
incluindo a limpeza do código-fonte após o sucesso e a manutenção do log
após uma falha de compilação. A compilação do jogo completo pelo launcher
não foi repetida nesse teste (o build Linux do jogo já é validado pelo
fluxo normal do projeto).

**Não testado ainda:** Windows (download autorizado do CMake portátil,
detecção de MSVC via `vswhere`, caminho `%LOCALAPPDATA%`) e macOS (detecção
das Command Line Tools, arquiteturas Intel/Apple Silicon). O código desses
caminhos segue a documentação oficial de cada sistema, mas precisa de um
teste em hardware real antes de ser anunciado como pronto — em especial
num iMac 2011 (macOS Intel, deployment target 10.13) e num Windows ARM64.
