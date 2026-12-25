# Eldoria 0.2.4 — compilação

Projeto em C99 com raylib 5.5 vendorizada (`external/raylib-5.5`) e CMake (mínimo 3.22). A 0.2.4 é a penúltima versão antes da 1.0 e foca em desktop: Windows, Linux e macOS, em x86_64 e ARM64. Android/iOS ficam fora desta versão.

## Jeito rápido: presets

O `CMakePresets.json` na raiz traz um preset por plataforma. Exemplo (Linux x86_64):

```sh
cmake --preset linux-x64
cmake --build --preset linux-x64 --parallel
ctest --preset linux-x64
```

Presets disponíveis: `linux-x64`, `linux-arm64`, `windows-x64`, `windows-arm64`, `macos-x64` (deployment 10.13, para o iMac 2011), `macos-arm64` (11.0) e `macos-universal` (x86_64+arm64, deployment 11.0 — **não** roda no High Sierra/iMac 2011; para ele use `macos-x64`).

Notas:

- `linux-arm64` pressupõe build **nativo** em ARM64 (ex.: runner `ubuntu-24.04-arm`). Cross-compile a partir de x86_64 exige um toolchain file (`CMAKE_TOOLCHAIN_FILE` com compilador aarch64 e sysroot), que não faz parte do repo.
- `windows-arm64` usa o gerador Visual Studio 2022 com arquitetura `ARM64`; funciona no runner `windows-11-arm` e como cross num PC x64 com as ferramentas ARM64 do VS instaladas.
- O executável fica em `build/<preset>/bin/` (no Windows, `build/<preset>/bin/Release/eldoria.exe`), com a pasta `assets/` copiada ao lado.

## Dependências no Linux (Ubuntu/Debian)

```sh
sudo apt-get update
sudo apt-get install -y build-essential cmake pkg-config \
  libasound2-dev libx11-dev libxrandr-dev libxi-dev \
  libxcursor-dev libxinerama-dev libgl1-mesa-dev libglu1-mesa-dev
```

## Sem presets (comando direto)

```sh
# Linux
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DELDORIA_BUILD_LINUX=ON -DELDORIA_BUILD_TESTS=ON
cmake --build build --parallel
ctest --test-dir build --output-on-failure

# Windows (PowerShell, Visual Studio 2022)
cmake -S . -B build -A x64        # ou -A ARM64
cmake --build build --config Release --parallel

# macOS Intel / iMac 2011 (High Sierra)
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=x86_64 -DCMAKE_OSX_DEPLOYMENT_TARGET=10.13
cmake --build build --parallel

# macOS Apple Silicon
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_OSX_ARCHITECTURES=arm64 -DCMAKE_OSX_DEPLOYMENT_TARGET=11.0
cmake --build build --parallel
```

## GitHub Actions

O workflow `.github/workflows/build-024.yml` roda manualmente (`workflow_dispatch`) ou na tag `v0.2.4` e gera seis zips como artifacts (não publica release sozinho):

| Job | Runner | Pacote |
| --- | --- | --- |
| Windows x86_64 | `windows-latest` | `Eldoria-0.2.4-Windows-x86_64.zip` |
| Windows ARM64 | `windows-11-arm` | `Eldoria-0.2.4-Windows-ARM64.zip` |
| Linux x86_64 | `ubuntu-24.04` | `Eldoria-0.2.4-Linux-x86_64.zip` |
| Linux ARM64 | `ubuntu-24.04-arm` | `Eldoria-0.2.4-Linux-ARM64.zip` |
| macOS Intel (10.13+) | `macos-15-intel` | `Eldoria-0.2.4-macOS-Intel.zip` |
| macOS Apple Silicon (11.0+) | `macos-15` | `Eldoria-0.2.4-macOS-Apple-Silicon.zip` |

Cada zip contém o binário (ou `.app` no macOS), a pasta `assets/`, `docs/RELEASE_NOTES_0.2.4.md`, a história e a licença da raylib. Os jobs Linux também rodam o `ctest`. O job Windows ARM64 está com `continue-on-error` porque é o alvo mais novo e ainda não foi validado; os demais precisam passar.

## Estado de validação

Só o build **Linux x86_64** é compilado e testado localmente. Windows, macOS e ARM64 são gerados pelo CI e **precisam de teste em hardware real** (iMac 2011, Windows ARM64, Linux ARM64) — compilar no CI não prova que o jogo abre e roda bem. Os binários ainda não são assinados/notarizados.

Veja também [notas da versão](docs/RELEASE_NOTES_0.2.4.md), [história](docs/HISTORIA.md), [changelog](CHANGELOG.md) e [roadmap da 1.0](ROADMAP_1.0.md).

## Next Engine 2.0 e Eldoria Launcher

O Eldoria 0.2.4 roda na **Next Engine 2.0** (motor reutilizável; ver
`docs/NEXT_ENGINE_2.0.md` e `examples/next_engine_minimal.c`).
O **Eldoria Launcher** (`tools/launcher/eldoria_launcher.py`) baixa o
código-fonte hospedado, confere o SHA-256, pede autorização antes de
baixar ferramentas de desenvolvedor, compila numa pasta oculta de cache
e apaga o source após o sucesso, deixando só o jogo pronto
(`docs/LAUNCHER.md`).

**Requisitos mínimos oficiais:** Core i3 de 2ª geração ou equivalente,
12 GB de armazenamento livre, 6 GB de RAM, 256 MB de VRAM.
