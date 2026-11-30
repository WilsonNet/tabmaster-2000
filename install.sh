#!/usr/bin/env sh
set -eu

REPO="WilsonNet/tabmaster-2000"
VERSION="${TABMASTER_VERSION:-latest}"
DATA_DIR="${TABMASTER_DATA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/tabmaster-2000}"
SKIP_DEPS="${TABMASTER_SKIP_DEPS:-0}"

if [ -n "${TABMASTER_INSTALL_DIR:-}" ]; then
  INSTALL_DIR="$TABMASTER_INSTALL_DIR"
elif [ "$(id -u)" -eq 0 ]; then
  INSTALL_DIR="/usr/local/bin"
else
  INSTALL_DIR="$HOME/.local/bin"
fi

usage() {
  cat << 'EOF'
TabMaster 2000 Installer

Usage:
  curl -fsSL https://wilsonnet.github.io/tabmaster-2000/install.sh | sh
  sh install.sh [options]

Options:
  --version <tag>       Install a specific release tag (default: latest)
  --install-dir <dir>   Directory for the tabmaster-2000 symlink
  --data-dir <dir>      Directory for binary and bundled libraries
  --skip-deps           Skip runtime dependency checks/installation
  -h, --help            Show this help and exit

Environment overrides:
  TABMASTER_VERSION, TABMASTER_INSTALL_DIR, TABMASTER_DATA_DIR, TABMASTER_SKIP_DEPS
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --version)
      [ "$#" -ge 2 ] || { echo "error: --version requires a value" >&2; exit 1; }
      VERSION="$2"
      shift 2
      ;;
    --install-dir)
      [ "$#" -ge 2 ] || { echo "error: --install-dir requires a value" >&2; exit 1; }
      INSTALL_DIR="$2"
      shift 2
      ;;
    --data-dir)
      [ "$#" -ge 2 ] || { echo "error: --data-dir requires a value" >&2; exit 1; }
      DATA_DIR="$2"
      shift 2
      ;;
    --skip-deps)
      SKIP_DEPS="1"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "error: unknown option '$1'" >&2
      usage >&2
      exit 1
      ;;
  esac
done

log() {
  printf "==> %s\n" "$1"
}

warn() {
  printf "warning: %s\n" "$1" >&2
}

die() {
  printf "error: %s\n" "$1" >&2
  exit 1
}

uname_s="$(uname -s)"
uname_m="$(uname -m)"

case "$uname_s" in
  Darwin) OS="darwin" ;;
  Linux)  OS="linux" ;;
  *)
    die "Unsupported OS '$uname_s'. Build from source: https://github.com/${REPO}#build-from-source"
    ;;
esac

case "$uname_m" in
  arm64|aarch64) ARCH="arm64" ;;
  x86_64|amd64)  ARCH="x86_64" ;;
  *)
    die "Unsupported architecture '$uname_m'. Build from source: https://github.com/${REPO}#build-from-source"
    ;;
esac

TARGET="${OS}-${ARCH}"
case "$TARGET" in
  darwin-arm64|darwin-x86_64|linux-x86_64) ;;
  *)
    die "Prebuilt binaries are not yet published for '${TARGET}' (supported: darwin-arm64, darwin-x86_64, linux-x86_64). Build from source: https://github.com/${REPO}#build-from-source"
    ;;
esac

ASSET="tabmaster-2000-${TARGET}.tar.gz"
if [ "$VERSION" = "latest" ]; then
  BASE_URL="https://github.com/${REPO}/releases/latest/download"
else
  BASE_URL="https://github.com/${REPO}/releases/download/${VERSION}"
fi

download_file() {
  url="$1"
  dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$url" -o "$dest"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$dest" "$url"
  else
    die "Neither curl nor wget is installed. Please install curl and retry."
  fi
}

compute_sha256() {
  file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$file" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$file" | awk '{print $1}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$file" | awk '{print $NF}'
  else
    die "No SHA-256 tool found (sha256sum, shasum, or openssl)."
  fi
}

TMPDIR_DL="$(mktemp -d 2>/dev/null || mktemp -d -t tabmaster-install)"
cleanup() {
  rm -rf "$TMPDIR_DL"
}
trap cleanup EXIT INT TERM

log "Downloading TabMaster 2000 (${TARGET}, ${VERSION})..."
download_file "${BASE_URL}/${ASSET}" "${TMPDIR_DL}/${ASSET}" || die "Failed to download ${BASE_URL}/${ASSET}"
download_file "${BASE_URL}/SHA256SUMS.txt" "${TMPDIR_DL}/SHA256SUMS.txt" || die "Failed to download ${BASE_URL}/SHA256SUMS.txt"

expected_hash="$(awk -v asset="$ASSET" '$2 == asset || $2 == ("./" asset) || $2 == ("*" asset) { print $1; exit }' "${TMPDIR_DL}/SHA256SUMS.txt")"
[ -n "$expected_hash" ] || die "Checksum entry for ${ASSET} not found in SHA256SUMS.txt"

actual_hash="$(compute_sha256 "${TMPDIR_DL}/${ASSET}")"
if [ "$expected_hash" != "$actual_hash" ]; then
  die "SHA-256 mismatch for ${ASSET} (expected ${expected_hash}, got ${actual_hash})"
fi
log "Verified SHA-256 checksum (${actual_hash})"

mkdir -p "${TMPDIR_DL}/extract"
tar -xzf "${TMPDIR_DL}/${ASSET}" -C "${TMPDIR_DL}/extract"
[ -f "${TMPDIR_DL}/extract/bin/tabmaster-2000" ] || die "Release archive is missing bin/tabmaster-2000"

rm -rf "${DATA_DIR}/bin" "${DATA_DIR}/lib"
mkdir -p "${DATA_DIR}/bin"
cp "${TMPDIR_DL}/extract/bin/tabmaster-2000" "${DATA_DIR}/bin/tabmaster-2000"
chmod +x "${DATA_DIR}/bin/tabmaster-2000"

if [ -d "${TMPDIR_DL}/extract/lib" ]; then
  mkdir -p "${DATA_DIR}/lib"
  cp -R "${TMPDIR_DL}/extract/lib/." "${DATA_DIR}/lib/"
fi
[ -f "${TMPDIR_DL}/extract/LICENSE" ] && cp "${TMPDIR_DL}/extract/LICENSE" "${DATA_DIR}/LICENSE"
[ -f "${TMPDIR_DL}/extract/README.md" ] && cp "${TMPDIR_DL}/extract/README.md" "${DATA_DIR}/README.md"

mkdir -p "$INSTALL_DIR"
ln -sf "${DATA_DIR}/bin/tabmaster-2000" "${INSTALL_DIR}/tabmaster-2000"
log "Installed binary to ${DATA_DIR}/bin/tabmaster-2000"
log "Linked ${INSTALL_DIR}/tabmaster-2000"

missing_linux_deps=""

if [ "$SKIP_DEPS" != "1" ]; then
  if [ "$OS" = "darwin" ]; then
    if command -v brew >/dev/null 2>&1; then
      missing_brew=""
      brew list --formula mpv >/dev/null 2>&1 || missing_brew="$missing_brew mpv"
      brew list --formula sdl3 >/dev/null 2>&1 || missing_brew="$missing_brew sdl3"
      command -v yt-dlp >/dev/null 2>&1 || missing_brew="$missing_brew yt-dlp"
      command -v ffmpeg >/dev/null 2>&1 || missing_brew="$missing_brew ffmpeg"
      if [ -n "$missing_brew" ]; then
        log "Installing missing macOS runtime dependencies via Homebrew:${missing_brew}"
        # shellcheck disable=SC2086
        brew install $missing_brew
      else
        log "macOS runtime dependencies already installed (mpv, sdl3, yt-dlp, ffmpeg)"
      fi
    else
      warn "Homebrew not found. Install Homebrew from https://brew.sh and run:"
      printf "  brew install mpv sdl3 yt-dlp ffmpeg\n"
    fi
  elif [ "$OS" = "linux" ]; then
    has_libmpv=0
    if command -v ldconfig >/dev/null 2>&1 && ldconfig -p 2>/dev/null | grep -q 'libmpv\.so\.2'; then
      has_libmpv=1
    elif [ -e /usr/lib/libmpv.so.2 ] || [ -e /usr/lib64/libmpv.so.2 ] || [ -e /usr/lib/x86_64-linux-gnu/libmpv.so.2 ] || [ -e /lib/x86_64-linux-gnu/libmpv.so.2 ]; then
      has_libmpv=1
    fi
    [ "$has_libmpv" -eq 1 ] || missing_linux_deps="$missing_linux_deps libmpv"
    command -v yt-dlp >/dev/null 2>&1 || missing_linux_deps="$missing_linux_deps yt-dlp"
    command -v ffmpeg >/dev/null 2>&1 || missing_linux_deps="$missing_linux_deps ffmpeg"

    if [ -n "$missing_linux_deps" ]; then
      warn "Missing Linux runtime dependencies:${missing_linux_deps} (SDL3 is bundled)."
      if command -v apt-get >/dev/null 2>&1; then
        printf "  Install them with:\n    sudo apt update && sudo apt install -y libmpv2 yt-dlp ffmpeg\n"
      elif command -v pacman >/dev/null 2>&1; then
        printf "  Install them with:\n    sudo pacman -S mpv yt-dlp ffmpeg\n"
      elif command -v dnf >/dev/null 2>&1; then
        printf "  Install them with:\n    sudo dnf install -y mpv-libs yt-dlp ffmpeg\n"
      elif command -v zypper >/dev/null 2>&1; then
        printf "  Install them with:\n    sudo zypper install -y libmpv2 yt-dlp ffmpeg\n"
      else
        printf "  Install libmpv, yt-dlp, and ffmpeg using your distro's package manager.\n"
      fi
    else
      log "Linux runtime dependencies present (libmpv, yt-dlp, ffmpeg; SDL3 bundled)"
    fi
  fi
fi

if version_out="$("${INSTALL_DIR}/tabmaster-2000" --version 2>/dev/null)"; then
  log "Verified: ${version_out}"
else
  warn "Could not execute '${INSTALL_DIR}/tabmaster-2000 --version' yet (install missing shared libraries above first)."
fi

case ":${PATH}:" in
  *":${INSTALL_DIR}:"*) ;;
  *)
    rc_file="~/.bashrc"
    [ "$OS" = "darwin" ] && rc_file="~/.zshrc"
    printf "\nAdd %s to your PATH:\n  export PATH=\"%s:\$PATH\"\n  # To persist: echo 'export PATH=\"%s:\$PATH\"' >> %s\n" \
      "$INSTALL_DIR" "$INSTALL_DIR" "$INSTALL_DIR" "$rc_file"
    ;;
esac

printf "\nRun 'tabmaster-2000' to start practicing.\n"
