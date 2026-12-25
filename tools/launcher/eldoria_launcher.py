#!/usr/bin/env python3
"""Eldoria Launcher — baixa, verifica, compila e instala o Eldoria.

Somente biblioteca padrão do Python 3.8+. Sem sudo silencioso, sem shell,
sem download de ferramenta fora de fonte oficial.

Fluxo do comando ``install``:
  1. lê o manifest JSON (arquivo local ou URL HTTPS);
  2. confere sistema, espaço em disco e ferramentas (CMake/compilador);
     - Windows sem CMake: pede autorização e baixa o CMake portátil
       apenas de github.com/Kitware/CMake ou cmake.org, conferindo o
       SHA-256 do manifest antes de extrair;
     - Linux/macOS sem ferramenta: mostra o comando oficial de
       instalação e para (nunca roda sudo por conta própria);
  3. baixa o pacote .zip (código-fonte + assets) para a pasta oculta de
     cache, confere tamanho e SHA-256 ANTES de extrair/compilar;
  4. extrai com proteção contra zip-slip (path traversal) e links;
  5. compila com CMake na pasta oculta, mostrando o log;
  6. copia só o executável + assets para a pasta de instalação e apaga
     o código-fonte baixado (use --keep-source para manter).
     Se algo falhar, o log de erro fica salvo e o caminho é avisado.

Veja docs/LAUNCHER.md para hospedar o pacote e preencher o manifest.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import platform
import re
import shutil
import stat
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import zipfile
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional, Tuple

LAUNCHER_VERSION = "0.2.4"
MIN_CMAKE = (3, 22)
MIN_DISK_BYTES = 12 * 1024 ** 3          # 12 GiB livres (ver docs/LAUNCHER.md)
MIN_RAM_BYTES = 6 * 1024 ** 3            # 6 GiB de RAM
MAX_MANIFEST_BYTES = 1024 * 1024         # manifest é um JSON pequeno
MAX_PACKAGE_BYTES = 8 * 1024 ** 3        # teto de segurança do download
MAX_EXTRACT_BYTES = 16 * 1024 ** 3       # teto anti zip-bomb (descompactado)
MAX_EXTRACT_FILES = 200_000
USER_AGENT = "Eldoria-Launcher/%s" % LAUNCHER_VERSION
SHA256_RE = re.compile(r"^[0-9a-fA-F]{64}$")

# Fontes oficiais aceitas para baixar o CMake no Windows. Qualquer outra
# origem é recusada, mesmo que o manifest aponte para ela.
CMAKE_OFFICIAL_HOSTS = {"github.com", "cmake.org", "www.cmake.org"}
# Hosts para onde o GitHub redireciona o download de um release oficial.
CMAKE_REDIRECT_HOSTS = CMAKE_OFFICIAL_HOSTS | {
    "objects.githubusercontent.com",
    "release-assets.githubusercontent.com",
}


class LauncherError(Exception):
    """Erro esperado, com mensagem amigável para o usuário."""


# --------------------------------------------------------------------------
# Utilidades básicas
# --------------------------------------------------------------------------

def say(msg: str = "") -> None:
    print(msg, flush=True)


def human_bytes(n: Optional[float]) -> str:
    if n is None:
        return "desconhecido"
    units = ["B", "KiB", "MiB", "GiB", "TiB"]
    value = float(n)
    for unit in units:
        if value < 1024 or unit == units[-1]:
            return "%.1f %s" % (value, unit) if unit != "B" else "%d B" % value
        value /= 1024
    return "%.1f TiB" % value


def sha256_file(path: Path) -> str:
    digest = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def verify_sha256(path: Path, expected: str, what: str) -> None:
    """Confere o SHA-256; se não conferir, para tudo com aviso claro."""
    actual = sha256_file(path)
    if actual.lower() != expected.lower():
        raise LauncherError(
            "SHA-256 NÃO confere para %s.\n"
            "  esperado: %s\n"
            "  recebido: %s\n"
            "O arquivo foi recusado e nada será compilado a partir dele. "
            "Baixe de novo ou confira se o manifest é o oficial da versão."
            % (what, expected.lower(), actual.lower()))
    say("  SHA-256 conferido: OK (%s...)" % actual[:16])


def ask_yes(question: str) -> bool:
    """Prompt interativo de autorização. Enter/EOF = não."""
    try:
        answer = input("%s [sim/NÃO] " % question).strip().lower()
    except EOFError:
        say("(sem terminal interativo — tratando como NÃO)")
        return False
    return answer in ("sim", "s", "yes", "y")


# --------------------------------------------------------------------------
# Sistema / caminhos
# --------------------------------------------------------------------------

def system_name() -> str:
    return platform.system()  # Windows | Linux | Darwin


def default_cache_dir() -> Path:
    """Pasta oculta de compilação, por sistema operacional."""
    system = system_name()
    if system == "Windows":
        base = os.environ.get("LOCALAPPDATA") or str(Path.home() / "AppData" / "Local")
        return Path(base) / "Eldoria" / ".build"
    if system == "Darwin":
        return Path.home() / "Library" / "Caches" / "Eldoria" / ".build"
    xdg = os.environ.get("XDG_CACHE_HOME")
    base = Path(xdg) if xdg else Path.home() / ".cache"
    return base / "eldoria" / ".build"


def default_install_dir() -> Path:
    system = system_name()
    if system == "Windows":
        base = os.environ.get("LOCALAPPDATA") or str(Path.home() / "AppData" / "Local")
        return Path(base) / "Eldoria" / "game"
    if system == "Darwin":
        return Path.home() / "Applications" / "Eldoria"
    xdg = os.environ.get("XDG_DATA_HOME")
    base = Path(xdg) if xdg else Path.home() / ".local" / "share"
    return base / "eldoria"


def total_ram_bytes() -> Optional[int]:
    system = system_name()
    try:
        if system == "Linux":
            with open("/proc/meminfo", "r", encoding="utf-8") as fh:
                for line in fh:
                    if line.startswith("MemTotal:"):
                        return int(line.split()[1]) * 1024
        elif system == "Darwin":
            out = subprocess.run(["sysctl", "-n", "hw.memsize"],
                                 capture_output=True, text=True, timeout=10)
            return int(out.stdout.strip())
        elif system == "Windows":
            import ctypes

            class MemoryStatus(ctypes.Structure):
                _fields_ = [("dwLength", ctypes.c_ulong),
                            ("dwMemoryLoad", ctypes.c_ulong),
                            ("ullTotalPhys", ctypes.c_ulonglong),
                            ("ullAvailPhys", ctypes.c_ulonglong),
                            ("ullTotalPageFile", ctypes.c_ulonglong),
                            ("ullAvailPageFile", ctypes.c_ulonglong),
                            ("ullTotalVirtual", ctypes.c_ulonglong),
                            ("ullAvailVirtual", ctypes.c_ulonglong),
                            ("ullAvailExtendedVirtual", ctypes.c_ulonglong)]

            status = MemoryStatus()
            status.dwLength = ctypes.sizeof(MemoryStatus)
            if ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(status)):
                return int(status.ullTotalPhys)
    except Exception:
        return None
    return None


def free_disk_bytes(path: Path) -> Optional[int]:
    """Espaço livre no volume de `path` (sobe até uma pasta existente)."""
    probe = path
    while not probe.exists() and probe.parent != probe:
        probe = probe.parent
    try:
        return shutil.disk_usage(str(probe)).free
    except OSError:
        return None


# --------------------------------------------------------------------------
# Manifest
# --------------------------------------------------------------------------

@dataclass
class Manifest:
    game_name: str
    game_version: str
    engine_name: str
    engine_version: str
    package_url: str
    package_size: Optional[int]
    package_sha256: str
    executable: str
    assets_dir: str
    cmake_windows: Optional[Dict[str, str]]  # {"url":..., "sha256":...}
    source: str                              # de onde o manifest veio
    raw: dict = field(default_factory=dict)


def _is_https_or_localhost(url: str) -> bool:
    parsed = urllib.parse.urlparse(url)
    if parsed.scheme == "https":
        return True
    if parsed.scheme == "http" and parsed.hostname in ("localhost", "127.0.0.1", "::1"):
        return True
    return False


def validate_cmake_url(url: str) -> None:
    """Só aceita CMake de fonte oficial: Kitware no GitHub ou cmake.org."""
    parsed = urllib.parse.urlparse(url)
    host = (parsed.hostname or "").lower()
    if parsed.scheme != "https" or host not in CMAKE_OFFICIAL_HOSTS:
        raise LauncherError(
            "URL do CMake recusada: %s\n"
            "O launcher só baixa o CMake de fonte oficial "
            "(github.com/Kitware/CMake/releases ou cmake.org)." % url)
    if host == "github.com" and not parsed.path.startswith("/Kitware/CMake/releases/download/"):
        raise LauncherError(
            "URL do CMake recusada: %s\n"
            "No GitHub, só aceitamos releases oficiais de Kitware/CMake." % url)
    if host in ("cmake.org", "www.cmake.org") and not parsed.path.startswith("/files/"):
        raise LauncherError(
            "URL do CMake recusada: %s\n"
            "No cmake.org, só aceitamos arquivos de cmake.org/files/." % url)


def _require_sha256(value: object, field_name: str) -> str:
    if not isinstance(value, str) or not SHA256_RE.match(value.strip()):
        raise LauncherError(
            "Manifest inválido: '%s' precisa ser um SHA-256 de 64 caracteres "
            "hexadecimais (valor atual: %r). Se você está usando o "
            "manifest.example.json, preencha-o com os dados reais da versão "
            "— veja docs/LAUNCHER.md." % (field_name, value))
    return value.strip().lower()


def parse_manifest(data: dict, source: str) -> Manifest:
    if not isinstance(data, dict):
        raise LauncherError("Manifest inválido: o JSON precisa ser um objeto.")
    game = data.get("game") or {}
    engine = data.get("engine") or {}
    package = data.get("package") or {}
    tools = data.get("tools") or {}

    # Aceita também campos planos (game_version etc.) por conveniência.
    game_version = str(game.get("version") or data.get("game_version") or "").strip()
    engine_version = str(engine.get("version") or data.get("engine_version") or "").strip()
    package_url = str(package.get("url") or data.get("package_url") or "").strip()
    if not game_version:
        raise LauncherError("Manifest inválido: falta game.version.")
    if not package_url:
        raise LauncherError("Manifest inválido: falta package.url.")
    if not (package_url.startswith("file://") or Path(package_url).suffix == ".zip"
            and "://" not in package_url or _is_https_or_localhost(package_url)):
        raise LauncherError(
            "Manifest inválido: package.url precisa ser HTTPS (ou arquivo "
            "local .zip para teste offline): %s" % package_url)

    size = package.get("size_bytes", data.get("package_size_bytes"))
    if size is not None:
        if not isinstance(size, int) or size <= 0:
            raise LauncherError(
                "Manifest inválido: package.size_bytes precisa ser um "
                "inteiro positivo ou null (valor atual: %r). Se você está "
                "usando o manifest.example.json, preencha o tamanho real."
                % (size,))

    machine = platform.machine().lower()
    arch_key = "windows_arm64" if machine in ("arm64", "aarch64") else "windows_x86_64"
    cmake_cfg = (tools.get("cmake") or {}).get(arch_key) \
        or (tools.get("cmake") or {}).get("windows")
    cmake_windows = None
    if cmake_cfg:
        url = str(cmake_cfg.get("url") or "").strip()
        if url:
            validate_cmake_url(url)
            # Sem SHA-256 não baixamos ferramenta nenhuma: é o que garante
            # que o CMake veio mesmo da fonte oficial, sem adulteração.
            sha = _require_sha256(cmake_cfg.get("sha256"),
                                  "tools.cmake.%s.sha256" % arch_key)
            cmake_windows = {"url": url, "sha256": sha}

    # Um único manifest serve para todos os sistemas: "eldoria" vira
    # "eldoria.exe" no Windows (e vice-versa).
    executable = str(package.get("executable") or "eldoria")
    if system_name() == "Windows" and not executable.lower().endswith(".exe"):
        executable += ".exe"
    elif system_name() != "Windows" and executable.lower().endswith(".exe"):
        executable = executable[:-4]
    return Manifest(
        game_name=str(game.get("name") or "Eldoria"),
        game_version=game_version,
        engine_name=str(engine.get("name") or "Next Engine"),
        engine_version=engine_version or "?",
        package_url=package_url,
        package_size=size,
        package_sha256=_require_sha256(
            package.get("sha256") or data.get("package_sha256"), "package.sha256"),
        executable=executable,
        assets_dir=str(package.get("assets_dir") or "assets"),
        cmake_windows=cmake_windows,
        source=source,
        raw=data,
    )


class _RedirectGuard(urllib.request.HTTPRedirectHandler):
    """Valida cada redirecionamento (sem downgrade p/ http, hosts ok)."""

    def __init__(self, allowed_hosts: Optional[set] = None):
        self.allowed_hosts = allowed_hosts

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        parsed = urllib.parse.urlparse(newurl)
        host = (parsed.hostname or "").lower()
        if parsed.scheme != "https" and host not in ("localhost", "127.0.0.1"):
            raise LauncherError("Redirecionamento recusado (não é HTTPS): %s" % newurl)
        if self.allowed_hosts is not None and host not in self.allowed_hosts:
            raise LauncherError(
                "Redirecionamento recusado para host não oficial: %s" % newurl)
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def fetch_bytes(url: str, max_bytes: int, allowed_hosts: Optional[set] = None) -> bytes:
    opener = urllib.request.build_opener(_RedirectGuard(allowed_hosts))
    request = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    with opener.open(request, timeout=60) as response:
        data = response.read(max_bytes + 1)
    if len(data) > max_bytes:
        raise LauncherError("Resposta grande demais (> %s): %s"
                            % (human_bytes(max_bytes), url))
    return data


def load_manifest(location: Optional[str]) -> Manifest:
    if not location:
        beside = Path(__file__).resolve().parent / "manifest.json"
        if beside.is_file():
            location = str(beside)
        else:
            raise LauncherError(
                "Nenhum manifest informado. Use --manifest <arquivo ou URL HTTPS> "
                "(veja tools/launcher/manifest.example.json e docs/LAUNCHER.md), "
                "ou coloque um manifest.json ao lado do launcher.")
    if location.startswith(("https://", "http://")):
        if not _is_https_or_localhost(location):
            raise LauncherError("Manifest por URL precisa ser HTTPS: %s" % location)
        say("Baixando manifest: %s" % location)
        raw = fetch_bytes(location, MAX_MANIFEST_BYTES)
        data = json.loads(raw.decode("utf-8"))
        return parse_manifest(data, location)
    path = Path(location).expanduser()
    if not path.is_file():
        raise LauncherError("Manifest não encontrado: %s" % path)
    if path.stat().st_size > MAX_MANIFEST_BYTES:
        raise LauncherError("Manifest grande demais: %s" % path)
    data = json.loads(path.read_text(encoding="utf-8"))
    return parse_manifest(data, str(path))


# --------------------------------------------------------------------------
# Download com progresso
# --------------------------------------------------------------------------

def download(url_or_path: str, dest: Path, expected_size: Optional[int],
             allowed_hosts: Optional[set] = None, label: str = "arquivo") -> Path:
    """Baixa (ou copia arquivo local) para `dest` via arquivo .part."""
    dest.parent.mkdir(parents=True, exist_ok=True)
    part = dest.with_suffix(dest.suffix + ".part")
    if part.exists():
        part.unlink()

    local: Optional[Path] = None
    if url_or_path.startswith("file://"):
        local = Path(urllib.request.url2pathname(urllib.parse.urlparse(url_or_path).path))
    elif "://" not in url_or_path:
        local = Path(url_or_path).expanduser()

    if local is not None:
        if not local.is_file():
            raise LauncherError("Arquivo local não encontrado: %s" % local)
        say("Copiando %s local: %s" % (label, local))
        shutil.copyfile(str(local), str(part))
    else:
        if not _is_https_or_localhost(url_or_path):
            raise LauncherError("Download recusado (precisa ser HTTPS): %s" % url_or_path)
        say("Baixando %s: %s" % (label, url_or_path))
        opener = urllib.request.build_opener(_RedirectGuard(allowed_hosts))
        request = urllib.request.Request(url_or_path,
                                         headers={"User-Agent": USER_AGENT})
        try:
            with opener.open(request, timeout=60) as response, open(part, "wb") as out:
                total = expected_size
                header_len = response.headers.get("Content-Length")
                if total is None and header_len and header_len.isdigit():
                    total = int(header_len)
                done = 0
                last_print = 0.0
                while True:
                    chunk = response.read(256 * 1024)
                    if not chunk:
                        break
                    out.write(chunk)
                    done += len(chunk)
                    if done > MAX_PACKAGE_BYTES:
                        raise LauncherError(
                            "Download passou do teto de segurança (%s) e foi "
                            "interrompido." % human_bytes(MAX_PACKAGE_BYTES))
                    now = time.monotonic()
                    if now - last_print >= 0.5:
                        last_print = now
                        if total:
                            pct = min(100.0, 100.0 * done / total)
                            say("\r  %s de %s (%.0f%%)" % (
                                human_bytes(done), human_bytes(total), pct))
                        else:
                            say("\r  %s baixados" % human_bytes(done))
                say("\r  Download concluído: %s" % human_bytes(done))
        except LauncherError:
            part.unlink(missing_ok=True)
            raise
        except (urllib.error.URLError, OSError) as exc:
            part.unlink(missing_ok=True)
            raise LauncherError("Falha ao baixar %s: %s" % (label, exc))

    actual_size = part.stat().st_size
    if expected_size is not None and actual_size != expected_size:
        part.unlink(missing_ok=True)
        raise LauncherError(
            "Tamanho não confere para %s: esperado %s, recebido %s. "
            "Arquivo recusado." % (label, human_bytes(expected_size),
                                   human_bytes(actual_size)))
    part.replace(dest)
    return dest


# --------------------------------------------------------------------------
# Extração segura (anti zip-slip / links / zip-bomb)
# --------------------------------------------------------------------------

def safe_extract_zip(zip_path: Path, dest_dir: Path) -> None:
    dest_dir.mkdir(parents=True, exist_ok=True)
    dest_root = dest_dir.resolve()
    with zipfile.ZipFile(str(zip_path)) as zf:
        infos = zf.infolist()
        if len(infos) > MAX_EXTRACT_FILES:
            raise LauncherError(
                "Pacote recusado: arquivos demais dentro do .zip (%d)." % len(infos))
        total = sum(i.file_size for i in infos)
        if total > MAX_EXTRACT_BYTES:
            raise LauncherError(
                "Pacote recusado: tamanho descompactado (%s) passa do teto "
                "de segurança (%s)." % (human_bytes(total),
                                        human_bytes(MAX_EXTRACT_BYTES)))
        for info in infos:
            name = info.filename.replace("\\", "/")
            # Rejeita caminho absoluto, drive do Windows e qualquer "..".
            if (name.startswith("/") or re.match(r"^[a-zA-Z]:", name)
                    or ".." in name.split("/")):
                raise LauncherError(
                    "Pacote recusado: caminho perigoso dentro do .zip: %r "
                    "(proteção contra zip-slip)." % info.filename)
            mode = (info.external_attr >> 16) & 0o170000
            if mode and mode not in (stat.S_IFREG, stat.S_IFDIR):
                raise LauncherError(
                    "Pacote recusado: %r não é arquivo/pasta comum "
                    "(link simbólico ou dispositivo não são aceitos)."
                    % info.filename)
            target = (dest_root / name).resolve()
            if target != dest_root and dest_root not in target.parents:
                raise LauncherError(
                    "Pacote recusado: %r tentaria sair da pasta de destino "
                    "(proteção contra zip-slip)." % info.filename)
            if name.endswith("/") or info.is_dir():
                target.mkdir(parents=True, exist_ok=True)
                continue
            target.parent.mkdir(parents=True, exist_ok=True)
            with zf.open(info, "r") as src, open(target, "wb") as out:
                shutil.copyfileobj(src, out, length=1024 * 1024)
            unix_mode = (info.external_attr >> 16) & 0o777
            if unix_mode and system_name() != "Windows":
                target.chmod(unix_mode & 0o755)


def find_source_root(extract_dir: Path) -> Path:
    """Acha a raiz do projeto (pasta com CMakeLists.txt, até 3 níveis)."""
    candidates: List[Tuple[int, Path]] = []
    for dirpath, dirnames, filenames in os.walk(str(extract_dir)):
        depth = len(Path(dirpath).relative_to(extract_dir).parts)
        if "CMakeLists.txt" in filenames:
            candidates.append((depth, Path(dirpath)))
        if depth >= 3:
            dirnames[:] = []
    if not candidates:
        raise LauncherError(
            "O pacote não contém CMakeLists.txt — ele não parece ser o "
            "código-fonte do Eldoria.")
    candidates.sort(key=lambda item: item[0])
    shallowest = [p for d, p in candidates if d == candidates[0][0]]
    if len(shallowest) > 1:
        raise LauncherError(
            "O pacote tem mais de um CMakeLists.txt no mesmo nível (%s); "
            "não dá para saber qual é a raiz do projeto."
            % ", ".join(str(p) for p in shallowest))
    return shallowest[0]


# --------------------------------------------------------------------------
# Ferramentas (CMake / compilador)
# --------------------------------------------------------------------------

@dataclass
class Tools:
    cmake: Optional[str] = None
    cmake_version: Optional[Tuple[int, ...]] = None
    compiler: Optional[str] = None
    compiler_kind: str = ""       # msvc | gcc | clang | ""
    notes: List[str] = field(default_factory=list)

    @property
    def cmake_ok(self) -> bool:
        return bool(self.cmake and self.cmake_version
                    and self.cmake_version >= MIN_CMAKE)


def cmake_version_of(cmake_path: str) -> Optional[Tuple[int, ...]]:
    try:
        out = subprocess.run([cmake_path, "--version"], capture_output=True,
                             text=True, timeout=30)
    except (OSError, subprocess.SubprocessError):
        return None
    match = re.search(r"cmake version (\d+)\.(\d+)(?:\.(\d+))?", out.stdout)
    if not match:
        return None
    return tuple(int(g) for g in match.groups() if g is not None)


def _windows_msvc_present() -> bool:
    """MSVC costuma não estar no PATH; o vswhere oficial confirma."""
    if shutil.which("cl"):
        return True
    program_files_x86 = os.environ.get("ProgramFiles(x86)", r"C:\Program Files (x86)")
    vswhere = Path(program_files_x86) / "Microsoft Visual Studio" / "Installer" / "vswhere.exe"
    if not vswhere.is_file():
        return False
    try:
        out = subprocess.run(
            [str(vswhere), "-latest", "-products", "*",
             "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64",
             "-property", "installationPath"],
            capture_output=True, text=True, timeout=30)
        return bool(out.stdout.strip())
    except (OSError, subprocess.SubprocessError):
        return False


def detect_tools(cache_dir: Path) -> Tools:
    tools = Tools()
    # CMake portátil baixado numa instalação anterior tem prioridade se o
    # do sistema não existir/for antigo — mas o do sistema vem primeiro.
    system_cmake = shutil.which("cmake")
    if system_cmake:
        tools.cmake = system_cmake
        tools.cmake_version = cmake_version_of(system_cmake)
    if not tools.cmake_ok:
        portable = sorted(cache_dir.glob("tools/cmake-*/bin/cmake*"))
        for candidate in portable:
            if candidate.is_file():
                version = cmake_version_of(str(candidate))
                if version and version >= MIN_CMAKE:
                    tools.cmake = str(candidate)
                    tools.cmake_version = version
                    tools.notes.append("CMake portátil do cache do launcher.")
                    break

    system = system_name()
    if system == "Windows":
        if _windows_msvc_present():
            tools.compiler, tools.compiler_kind = "cl (MSVC)", "msvc"
        elif shutil.which("gcc"):
            tools.compiler, tools.compiler_kind = shutil.which("gcc"), "gcc"
        elif shutil.which("clang"):
            tools.compiler, tools.compiler_kind = shutil.which("clang"), "clang"
    elif system == "Darwin":
        for name in ("clang", "cc", "gcc"):
            if shutil.which(name):
                tools.compiler = shutil.which(name)
                tools.compiler_kind = "clang" if name != "gcc" else "gcc"
                break
        # clang do macOS é um atalho: sem as Command Line Tools ele falha.
        try:
            probe = subprocess.run(["xcode-select", "-p"], capture_output=True,
                                   text=True, timeout=15)
            if probe.returncode != 0:
                tools.compiler = None
                tools.notes.append("Command Line Tools do Xcode não instaladas.")
        except (OSError, subprocess.SubprocessError):
            pass
    else:  # Linux
        for name in ("cc", "gcc", "clang"):
            if shutil.which(name):
                tools.compiler = shutil.which(name)
                tools.compiler_kind = "gcc" if name in ("cc", "gcc") else "clang"
                break
    return tools


def print_tool_guidance(tools: Tools) -> None:
    """Orienta a instalação oficial. Nunca roda sudo/instalador sozinho."""
    system = system_name()
    say("")
    say("Faltam ferramentas de desenvolvedor neste computador:")
    if not tools.cmake_ok:
        found = (".".join(str(v) for v in tools.cmake_version)
                 if tools.cmake_version else "não encontrado")
        say("  - CMake >= %s (atual: %s)" % (".".join(map(str, MIN_CMAKE)), found))
    if not tools.compiler:
        say("  - Compilador C (MSVC/MinGW no Windows, GCC/Clang no Linux/macOS)")
    say("")
    if system == "Windows":
        say("No Windows, instale SOMENTE das fontes oficiais:")
        say("  - Compilador (recomendado): Microsoft C++ Build Tools")
        say("    https://visualstudio.microsoft.com/visual-cpp-build-tools/")
        say("    (marque 'Desenvolvimento para desktop com C++')")
        say("  - Alternativa: MinGW-w64 — https://www.mingw-w64.org/downloads/")
        say("  - CMake manual: https://cmake.org/download/ "
            "(ou deixe o launcher baixar, com a sua autorização)")
    elif system == "Darwin":
        say("No macOS, rode você mesmo no Terminal (o launcher não roda por você):")
        say("  xcode-select --install        # compilador oficial da Apple")
        say("  brew install cmake            # se usar Homebrew; ou baixe de cmake.org")
    else:
        say("No Linux, rode você mesmo no terminal (o launcher NUNCA usa sudo "
            "silencioso):")
        say("  Ubuntu/Debian:")
        say("    sudo apt-get update")
        say("    sudo apt-get install -y build-essential cmake pkg-config \\")
        say("      libasound2-dev libx11-dev libxrandr-dev libxi-dev \\")
        say("      libxcursor-dev libxinerama-dev libgl1-mesa-dev libglu1-mesa-dev")
        say("  Fedora:  sudo dnf install gcc cmake pkgconf-pkg-config "
            "alsa-lib-devel libX11-devel libXrandr-devel libXi-devel "
            "libXcursor-devel libXinerama-devel mesa-libGL-devel mesa-libGLU-devel")
        say("  Arch:    sudo pacman -S base-devel cmake pkgconf alsa-lib "
            "libx11 libxrandr libxi libxcursor libxinerama mesa glu")
    say("")
    say("Depois de instalar, rode o launcher de novo.")


def ensure_windows_cmake(manifest: Manifest, cache_dir: Path,
                         assume_yes: bool, dry_run: bool) -> Optional[str]:
    """Baixa o CMake portátil oficial (Windows), com autorização + SHA-256."""
    cfg = manifest.cmake_windows
    if not cfg:
        say("O manifest não traz um CMake oficial para baixar "
            "(tools.cmake.windows_x86_64).")
        return None
    validate_cmake_url(cfg["url"])
    say("CMake oficial disponível para baixar:")
    say("  %s" % cfg["url"])
    say("  SHA-256 esperado: %s" % cfg["sha256"])
    if dry_run:
        say("  [dry-run] pediria a sua autorização e baixaria o CMake acima "
            "para %s" % (cache_dir / "tools"))
        return None
    if assume_yes:
        say("Autorização dada pela flag --yes.")
    elif not ask_yes("Você autoriza baixar essa ferramenta de desenvolvedor "
                     "(CMake) da fonte oficial acima?"):
        say("Sem autorização, não baixo nada. Instalação interrompida.")
        return None

    tools_dir = cache_dir / "tools"
    zip_name = Path(urllib.parse.urlparse(cfg["url"]).path).name or "cmake.zip"
    zip_path = download(cfg["url"], tools_dir / zip_name, None,
                        allowed_hosts=CMAKE_REDIRECT_HOSTS, label="CMake")
    try:
        verify_sha256(zip_path, cfg["sha256"], "CMake")
    except LauncherError:
        zip_path.unlink(missing_ok=True)
        raise
    say("Extraindo o CMake em %s ..." % tools_dir)
    safe_extract_zip(zip_path, tools_dir)
    zip_path.unlink(missing_ok=True)
    for candidate in sorted(tools_dir.glob("cmake-*/bin/cmake.exe")):
        if candidate.is_file() and (cmake_version_of(str(candidate)) or ()) >= MIN_CMAKE:
            say("CMake pronto: %s" % candidate)
            return str(candidate)
    raise LauncherError("O CMake baixado não contém bin/cmake.exe utilizável.")


# --------------------------------------------------------------------------
# Compilação
# --------------------------------------------------------------------------

class Logger:
    def __init__(self, log_path: Optional[Path]):
        self.log_path = log_path
        self._fh = None
        if log_path is not None:
            log_path.parent.mkdir(parents=True, exist_ok=True)
            self._fh = open(log_path, "a", encoding="utf-8", errors="replace")

    def write(self, text: str) -> None:
        if self._fh:
            self._fh.write(text)
            self._fh.flush()

    def line(self, text: str = "") -> None:
        say(text)
        self.write(text + "\n")

    def close(self) -> None:
        if self._fh:
            self._fh.close()
            self._fh = None


def run_logged(cmd: List[str], logger: Logger, cwd: Optional[Path] = None) -> int:
    """Roda sem shell, mostrando a saída e salvando no log."""
    logger.line("$ " + " ".join(cmd))
    process = subprocess.Popen(
        cmd, cwd=str(cwd) if cwd else None,
        stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
        text=True, errors="replace")
    assert process.stdout is not None
    for line in process.stdout:
        sys.stdout.write(line)
        sys.stdout.flush()
        logger.write(line)
    return process.wait()


def configure_args(manifest: Manifest, tools: Tools,
                   extra: List[str]) -> List[str]:
    args = ["-DCMAKE_BUILD_TYPE=Release"]
    system = system_name()
    machine = platform.machine().lower()
    if system == "Windows" and tools.compiler_kind == "msvc":
        args += ["-A", "ARM64" if machine in ("arm64", "aarch64") else "x64"]
    elif system == "Darwin":
        if machine in ("arm64", "aarch64"):
            args += ["-DCMAKE_OSX_ARCHITECTURES=arm64",
                     "-DCMAKE_OSX_DEPLOYMENT_TARGET=11.0"]
        else:
            args += ["-DCMAKE_OSX_ARCHITECTURES=x86_64",
                     "-DCMAKE_OSX_DEPLOYMENT_TARGET=10.13"]
    elif system == "Linux":
        args += ["-DELDORIA_BUILD_LINUX=ON"]
    args += extra
    return args


def find_built_executable(build_dir: Path, executable_name: str) -> Optional[Path]:
    candidates = [p for p in build_dir.rglob(executable_name) if p.is_file()]
    if not candidates:
        return None
    # Prefere bin/Release (MSVC), depois bin/, depois o mais raso.
    def score(p: Path) -> Tuple[int, int]:
        parts = [part.lower() for part in p.parts]
        if "bin" in parts and "release" in parts:
            return (0, len(parts))
        if "bin" in parts:
            return (1, len(parts))
        return (2, len(parts))
    return sorted(candidates, key=score)[0]


# --------------------------------------------------------------------------
# Comandos: check / install
# --------------------------------------------------------------------------

def print_system_report(cache_dir: Path, install_dir: Path) -> None:
    say("Sistema: %s %s (%s)" % (system_name(), platform.release(),
                                 platform.machine()))
    ram = total_ram_bytes()
    say("RAM total: %s (mínimo oficial: %s)%s" % (
        human_bytes(ram), human_bytes(MIN_RAM_BYTES),
        "  <-- ABAIXO do mínimo; o jogo pode ficar lento" 
        if ram is not None and ram < MIN_RAM_BYTES else ""))
    for label, path in (("Pasta oculta de compilação", cache_dir),
                        ("Pasta de instalação", install_dir)):
        free = free_disk_bytes(path)
        say("%s: %s" % (label, path))
        say("  espaço livre no volume: %s (mínimo oficial: %s livres)%s" % (
            human_bytes(free), human_bytes(MIN_DISK_BYTES),
            "  <-- ABAIXO do mínimo" if free is not None and free < MIN_DISK_BYTES else ""))
    say("Requisitos mínimos oficiais: Core i3 de 2ª geração ou equivalente, "
        "12 GB de armazenamento livre, 6 GB de RAM, 256 MB de VRAM.")


def print_tools_report(tools: Tools) -> None:
    if tools.cmake:
        version = ".".join(str(v) for v in (tools.cmake_version or ()))
        say("CMake: %s (versão %s%s)" % (
            tools.cmake, version or "?",
            "" if tools.cmake_ok else " — ANTIGO, precisa >= %s"
            % ".".join(map(str, MIN_CMAKE))))
    else:
        say("CMake: NÃO encontrado (precisa >= %s)" % ".".join(map(str, MIN_CMAKE)))
    say("Compilador C: %s" % (tools.compiler or "NÃO encontrado"))
    for note in tools.notes:
        say("  nota: %s" % note)


def cmd_check(args: argparse.Namespace) -> int:
    cache_dir = Path(args.cache_dir).expanduser() if args.cache_dir else default_cache_dir()
    install_dir = Path(args.install_dir).expanduser() if args.install_dir else default_install_dir()
    say("== Eldoria Launcher %s — verificação ==" % LAUNCHER_VERSION)
    print_system_report(cache_dir, install_dir)
    tools = detect_tools(cache_dir)
    print_tools_report(tools)
    if args.manifest:
        manifest = load_manifest(args.manifest)
        say("Manifest OK: %s %s (engine %s %s)" % (
            manifest.game_name, manifest.game_version,
            manifest.engine_name, manifest.engine_version))
        say("  pacote: %s" % manifest.package_url)
        say("  tamanho: %s | SHA-256: %s..." % (
            human_bytes(manifest.package_size), manifest.package_sha256[:16]))
        if manifest.cmake_windows:
            say("  CMake oficial p/ Windows no manifest: %s"
                % manifest.cmake_windows["url"])
    ready = tools.cmake_ok and bool(tools.compiler)
    say("")
    if ready:
        say("Tudo pronto para compilar. Rode: eldoria_launcher.py install "
            "--manifest <manifest>")
        return 0
    print_tool_guidance(tools)
    if system_name() == "Windows" and not tools.cmake_ok:
        say("No Windows, o comando install pode baixar o CMake oficial "
            "automaticamente — sempre pedindo a sua autorização antes.")
    return 1


def cmd_install(args: argparse.Namespace) -> int:
    cache_dir = Path(args.cache_dir).expanduser() if args.cache_dir else default_cache_dir()
    install_dir = Path(args.install_dir).expanduser() if args.install_dir else default_install_dir()
    manifest = load_manifest(args.manifest)
    package_source = args.package or manifest.package_url

    say("== Eldoria Launcher %s ==" % LAUNCHER_VERSION)
    say("Jogo: %s %s | Engine: %s %s" % (manifest.game_name, manifest.game_version,
                                         manifest.engine_name, manifest.engine_version))
    say("Manifest: %s" % manifest.source)
    print_system_report(cache_dir, install_dir)
    say("")

    # Espaço em disco: 12 GB livres são o mínimo oficial (ferramentas +
    # código-fonte + compilação temporária ocupam bastante; depois da
    # instalação a fonte é apagada e sobra só o jogo).
    if not args.skip_disk_check:
        for label, path in (("compilação", cache_dir), ("instalação", install_dir)):
            free = free_disk_bytes(path)
            if free is not None and free < MIN_DISK_BYTES:
                raise LauncherError(
                    "Espaço livre insuficiente para a %s: %s livres, mínimo "
                    "oficial de %s. Libere espaço e tente de novo (os 12 GB "
                    "são temporários: ferramentas + compilação; no fim sobra "
                    "só o executável + assets). Para um teste pequeno, use "
                    "--skip-disk-check." % (label, human_bytes(free),
                                            human_bytes(MIN_DISK_BYTES)))

    # --- Ferramentas -------------------------------------------------------
    say("[1/5] Conferindo ferramentas de desenvolvedor...")
    tools = detect_tools(cache_dir)
    print_tools_report(tools)
    if not tools.cmake_ok and system_name() == "Windows":
        cmake_path = ensure_windows_cmake(manifest, cache_dir,
                                          assume_yes=args.yes,
                                          dry_run=args.dry_run)
        if cmake_path:
            tools.cmake = cmake_path
            tools.cmake_version = cmake_version_of(cmake_path)
    if not tools.cmake_ok or not tools.compiler:
        print_tool_guidance(tools)
        if args.dry_run:
            say("[dry-run] Pararia aqui até as ferramentas serem instaladas.")
            _print_dry_run_plan(manifest, package_source, cache_dir, install_dir)
            return 0
        raise LauncherError(
            "Ferramentas faltando (veja acima). Nada foi baixado do jogo ainda.")

    if args.dry_run:
        _print_dry_run_plan(manifest, package_source, cache_dir, install_dir)
        say("[dry-run] Nada foi baixado, extraído ou compilado.")
        return 0

    # --- Download + verificação -------------------------------------------
    stamp = time.strftime("%Y%m%d-%H%M%S")
    log_path = cache_dir / "logs" / ("launcher-%s.log" % stamp)
    logger = Logger(log_path)
    downloads_dir = cache_dir / "downloads"
    extract_dir = cache_dir / ("source-%s" % manifest.game_version)
    build_dir = cache_dir / ("build-%s" % manifest.game_version)
    zip_path = downloads_dir / ("eldoria-%s-source.zip" % manifest.game_version)
    try:
        logger.line("[2/5] Baixando o pacote do jogo (código-fonte + assets)...")
        download(package_source, zip_path, manifest.package_size,
                 label="pacote do Eldoria %s" % manifest.game_version)
        logger.line("Conferindo SHA-256 antes de extrair/compilar...")
        try:
            verify_sha256(zip_path, manifest.package_sha256,
                          "pacote do Eldoria %s" % manifest.game_version)
        except LauncherError:
            zip_path.unlink(missing_ok=True)  # arquivo não confiável: fora
            raise

        logger.line("[3/5] Extraindo com proteção contra zip-slip em %s"
                    % extract_dir)
        if extract_dir.exists():
            shutil.rmtree(str(extract_dir))
        try:
            safe_extract_zip(zip_path, extract_dir)
        except LauncherError:
            shutil.rmtree(str(extract_dir), ignore_errors=True)
            zip_path.unlink(missing_ok=True)
            raise
        source_root = find_source_root(extract_dir)
        logger.line("  Raiz do projeto: %s" % source_root)

        # --- Compilação ----------------------------------------------------
        logger.line("[4/5] Compilando na pasta oculta %s" % build_dir)
        logger.line("  (isso pode levar alguns minutos; o log completo fica em %s)"
                    % log_path)
        if build_dir.exists():
            shutil.rmtree(str(build_dir))
        assert tools.cmake is not None
        configure_cmd = [tools.cmake, "-S", str(source_root), "-B", str(build_dir)]
        configure_cmd += configure_args(manifest, tools, args.cmake_arg or [])
        if run_logged(configure_cmd, logger) != 0:
            raise LauncherError("A configuração do CMake falhou (veja o log).")
        build_cmd = [tools.cmake, "--build", str(build_dir),
                     "--config", "Release", "--parallel"]
        if run_logged(build_cmd, logger) != 0:
            raise LauncherError("A compilação falhou (veja o log).")

        built_exe = find_built_executable(build_dir, manifest.executable)
        if built_exe is None or built_exe.stat().st_size == 0:
            raise LauncherError(
                "A compilação terminou, mas o executável '%s' não foi "
                "encontrado em %s." % (manifest.executable, build_dir))

        # --- Instalação: só executável + assets ----------------------------
        logger.line("[5/5] Instalando em %s" % install_dir)
        install_dir.mkdir(parents=True, exist_ok=True)
        installed_exe = install_dir / manifest.executable
        shutil.copy2(str(built_exe), str(installed_exe))
        if system_name() != "Windows":
            installed_exe.chmod(installed_exe.stat().st_mode | 0o755)
        assets_src = built_exe.parent / manifest.assets_dir
        if not assets_src.is_dir():
            assets_src = source_root / manifest.assets_dir
        if assets_src.is_dir():
            shutil.copytree(str(assets_src), str(install_dir / manifest.assets_dir),
                            dirs_exist_ok=True)
            logger.line("  Assets copiados de %s" % assets_src)
        else:
            logger.line("  AVISO: pasta de assets '%s' não encontrada; "
                        "só o executável foi instalado." % manifest.assets_dir)

        # --- Limpeza --------------------------------------------------------
        if args.keep_source:
            logger.line("Código-fonte mantido em %s (--keep-source)." % extract_dir)
        else:
            logger.line("Apagando o código-fonte baixado e os arquivos "
                        "temporários de compilação...")
            shutil.rmtree(str(extract_dir), ignore_errors=True)
            shutil.rmtree(str(build_dir), ignore_errors=True)
            zip_path.unlink(missing_ok=True)
        logger.line("")
        logger.line("Pronto! %s %s instalado em:" % (manifest.game_name,
                                                     manifest.game_version))
        logger.line("  %s" % installed_exe)
        logger.line("Log da instalação: %s" % log_path)
        return 0
    except LauncherError as exc:
        logger.line("")
        logger.line("ERRO: %s" % exc)
        logger.line("Log de erro salvo em: %s" % log_path)
        logger.line("Os arquivos temporários ficaram em %s para diagnóstico; "
                    "você pode apagar essa pasta quando quiser." % cache_dir)
        return 1
    except KeyboardInterrupt:
        logger.line("")
        logger.line("Interrompido por você. Log salvo em: %s" % log_path)
        return 130
    finally:
        logger.close()


def _print_dry_run_plan(manifest: Manifest, package_source: str,
                        cache_dir: Path, install_dir: Path) -> None:
    say("[dry-run] Plano de instalação (nada será executado):")
    say("  1. Baixar %s" % package_source)
    say("     tamanho esperado: %s | SHA-256: %s"
        % (human_bytes(manifest.package_size), manifest.package_sha256))
    say("  2. Conferir o SHA-256; se não conferir, parar e avisar.")
    say("  3. Extrair com proteção contra zip-slip em %s"
        % (cache_dir / ("source-%s" % manifest.game_version)))
    say("  4. Compilar com CMake em %s"
        % (cache_dir / ("build-%s" % manifest.game_version)))
    say("  5. Copiar só '%s' + '%s/' para %s e apagar o código-fonte."
        % (manifest.executable, manifest.assets_dir, install_dir))


# --------------------------------------------------------------------------
# CLI
# --------------------------------------------------------------------------

def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="eldoria_launcher.py",
        description="Eldoria Launcher: baixa o código-fonte hospedado, "
                    "confere o SHA-256, compila na pasta oculta de cache e "
                    "deixa só o executável + assets instalados.")
    parser.add_argument("--version", action="version",
                        version="Eldoria Launcher %s" % LAUNCHER_VERSION)
    sub = parser.add_subparsers(dest="command", metavar="{install,check}")

    common = argparse.ArgumentParser(add_help=False)
    common.add_argument("--manifest", metavar="ARQUIVO_OU_URL",
                        help="manifest JSON (arquivo local ou URL HTTPS) com "
                             "versão, URL do pacote, tamanho e SHA-256")
    common.add_argument("--install-dir", metavar="PASTA",
                        help="pasta de instalação (padrão: %s)" % default_install_dir())
    common.add_argument("--cache-dir", metavar="PASTA",
                        help="pasta oculta de compilação (padrão: %s)"
                             % default_cache_dir())

    install = sub.add_parser(
        "install", parents=[common],
        help="baixa, verifica, compila e instala o Eldoria")
    install.add_argument("--yes", "-y", action="store_true",
                         help="autoriza de antemão o download de ferramentas "
                              "oficiais (ex.: CMake no Windows), sem perguntar")
    install.add_argument("--keep-source", action="store_true",
                         help="mantém o código-fonte baixado após instalar "
                              "(padrão: apagar, deixando só o jogo)")
    install.add_argument("--dry-run", action="store_true",
                         help="mostra o plano e as verificações, sem baixar "
                              "nem compilar nada")
    install.add_argument("--package", metavar="ARQUIVO_OU_URL",
                         help="usa este pacote .zip em vez do package.url do "
                              "manifest (o SHA-256 do manifest continua valendo)")
    install.add_argument("--skip-disk-check", action="store_true",
                         help="pula a exigência de 12 GB livres (só para "
                              "testes pequenos; a instalação real precisa)")
    install.add_argument("--cmake-arg", action="append", metavar="ARG",
                         help="argumento extra para a configuração do CMake "
                              "(pode repetir)")

    sub.add_parser(
        "check", parents=[common],
        help="só verifica sistema, espaço e ferramentas (não baixa nada "
             "além do manifest, se uma URL for passada)")
    return parser


def main(argv: Optional[List[str]] = None) -> int:
    parser = build_parser()
    args = parser.parse_args(argv)
    if not args.command:
        parser.print_help()
        return 2
    try:
        if args.command == "check":
            return cmd_check(args)
        return cmd_install(args)
    except LauncherError as exc:
        say("")
        say("ERRO: %s" % exc)
        return 1
    except (json.JSONDecodeError, UnicodeDecodeError) as exc:
        say("")
        say("ERRO: manifest não é um JSON válido: %s" % exc)
        return 1


if __name__ == "__main__":
    sys.exit(main())
