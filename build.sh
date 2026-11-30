#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mode=${1:-debug}
flags="-debug"
[ "$mode" = release ] && flags="-o:speed"
VINLAND_DIR="${VINLAND_DIR:-../vinland-ui}"
mkdir -p build

extra_args=()
if [ -n "${APP_VERSION:-}" ]; then
  extra_args+=("-define:APP_VERSION=$APP_VERSION")
fi

linker_flags="${EXTRA_LINKER_FLAGS:-}"
if [ "$(uname -s)" = "Darwin" ]; then
  if command -v brew >/dev/null 2>&1; then
    BREW_PREFIX="$(brew --prefix)"
  elif [ -d /opt/homebrew ]; then
    BREW_PREFIX="/opt/homebrew"
  else
    BREW_PREFIX="/usr/local"
  fi
  darwin_flags="-L${BREW_PREFIX}/lib -Wl,-rpath,${BREW_PREFIX}/lib"
  [ "$BREW_PREFIX" != "/opt/homebrew" ] && darwin_flags="$darwin_flags -Wl,-rpath,/opt/homebrew/lib"
  [ "$BREW_PREFIX" != "/usr/local" ] && darwin_flags="$darwin_flags -Wl,-rpath,/usr/local/lib"
  darwin_flags="$darwin_flags -Wl,-rpath,@loader_path/../lib"
  if [ -n "$linker_flags" ]; then
    linker_flags="$darwin_flags $linker_flags"
  else
    linker_flags="$darwin_flags"
  fi
fi

if [ -n "$linker_flags" ]; then
  extra_args+=("-extra-linker-flags:$linker_flags")
fi

odin build src -collection:vinland="$VINLAND_DIR" -out:build/tabmaster-2000 $flags "${extra_args[@]}"
echo "built: build/tabmaster-2000 ($mode)"
