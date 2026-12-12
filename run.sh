#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

BOT_NAME="$(sed -n 's/.*"bot_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' config.json 2>/dev/null)"
BOT_NAME="${BOT_NAME:-Marin Kitagawa}"

say() { echo "[$BOT_NAME] $*"; }

here="$(pwd -P)"
home="$(cd "${HOME:-/nonexistent}" 2>/dev/null && pwd -P || true)"
if [ -z "${SKIP_FOLDER:-}" ] && { [ "$here" = "$home" ] || [ "$here" = /home/container ]; } && [ -f shard.yml ] && [ -f src/main.cr ]; then
  SLUG="$(printf '%s' "$BOT_NAME" | tr '[:upper:]' '[:lower:]' | tr -cs 'a-z0-9' '-' | sed 's/^-*//;s/-*$//')"
  SLUG="${SLUG:-marin-kitagawa}"
  say "We haven't detected a bot folder. Do you want to create one automatically?"
  echo "1) yes"
  echo "2) no"
  answer=""
  read -r -t 30 -p "> " answer || true
  case "$answer" in
    1|y|yes) ;;
    *) exec env SKIP_FOLDER=1 bash run.sh "$@" ;;
  esac
  case "$SLUG" in
    src|commands|db|assets|session|lib|tmp) SLUG="$SLUG-bot" ;;
  esac
  if [ -e "$SLUG" ]; then
    say "Folder $SLUG already exists. Nothing was moved."
    say "Rename it or run: bash $SLUG/run.sh"
    exit 1
  fi
  say "Moving the project into $SLUG/ ..."
  mkdir "$SLUG"
  for item in src commands db assets session config.json shard.yml shard.lock README.md .gitignore; do
    if [ -e "$item" ]; then mv "$item" "$SLUG/"; fi
  done
  if [ -f lib/.shards.info ]; then mv lib "$SLUG/"; fi
  mv run.sh "$SLUG/run.sh"
  printf '#!/usr/bin/env bash\nexec bash "$(dirname "$0")/%s/run.sh" "$@"\n' "$SLUG" > run.sh
  chmod +x run.sh
  exec bash "$SLUG/run.sh" "$@"
fi

OS="$(uname -s)"
if [ -n "${TERMUX_VERSION:-}" ] || [ -d /data/data/com.termux ]; then
  ENV=termux
elif [ -n "${P_SERVER_UUID:-}" ] || [ "$PWD" = /home/container ]; then
  ENV=pterodactyl
elif [ "$OS" = Darwin ]; then
  ENV=macos
else
  ENV=linux
fi

has() { command -v "$1" >/dev/null 2>&1; }

BITS="$(getconf LONG_BIT 2>/dev/null || true)"
case "$(uname -m)" in
  i?86|armv6*|armv7*|armv8l|armhf) BITS=32 ;;
esac
if [ "$BITS" = 32 ] && { ! has crystal || ! has shards; }; then
  say "32-bit system detected. Crystal cannot be installed here."
  say "Nothing was downloaded. Please use a 64-bit server or device."
  exit 1
fi

PM=""
if [ "$ENV" = termux ]; then
  PM=pkg
else
  for manager in apt-get dnf yum pacman apk zypper brew; do
    if has "$manager"; then PM="$manager"; break; fi
  done
fi

SUDO=""
if [ "$(id -u)" != "0" ] && has sudo && sudo -n true 2>/dev/null && [ "$PM" != pkg ] && [ "$PM" != brew ]; then SUDO="sudo -n"; fi
CAN_INSTALL=0
if [ "$PM" = pkg ] || [ "$PM" = brew ]; then CAN_INSTALL=1; fi
if [ -n "$PM" ] && { [ "$(id -u)" = "0" ] || [ -n "$SUDO" ]; }; then CAN_INSTALL=1; fi

case "$PM" in
  pkg) DEV_PKGS="sqlite openssl" ;;
  apt-get) DEV_PKGS="libsqlite3-dev libssl-dev" ;;
  dnf|yum) DEV_PKGS="sqlite-devel openssl-devel" ;;
  pacman|brew) DEV_PKGS="sqlite openssl" ;;
  apk) DEV_PKGS="sqlite-dev openssl-dev build-base" ;;
  zypper) DEV_PKGS="sqlite3-devel libopenssl-devel" ;;
  *) DEV_PKGS="sqlite and openssl development files" ;;
esac

install_pkgs() {
  if [ "$CAN_INSTALL" != 1 ]; then
    say "Cannot install: $* (no package manager, root or sudo)."
    return 1
  fi
  case "$PM" in
    pkg) pkg install -y "$@" ;;
    apt-get) $SUDO apt-get update -y && $SUDO apt-get install -y "$@" ;;
    dnf|yum) $SUDO "$PM" install -y "$@" ;;
    pacman) $SUDO pacman -Sy --noconfirm --needed "$@" ;;
    apk) $SUDO apk add "$@" ;;
    zypper) $SUDO zypper --non-interactive install "$@" ;;
    brew) brew install "$@" ;;
  esac
}

guide() {
  say "Install these by hand and run this script again:"
  say "  Crystal and shards: https://crystal-lang.org/install/"
  say "  git, curl, $DEV_PKGS"
  say "  Optional: ffmpeg (stickers), yt-dlp (play)"
  if [ "$ENV" = pterodactyl ]; then
    say "On Pterodactyl, set the Docker image to crystallang/crystal or ask your host."
  fi
}

has_lib() {
  if has pkg-config && pkg-config --exists "$2" 2>/dev/null; then return 0; fi
  for dir in /usr/lib /usr/lib64 /usr/lib/*-linux-gnu /usr/local/lib /lib "${PREFIX:-/nonexistent}/lib"; do
    if [ -e "$dir/lib$1.so" ] || [ -e "$dir/lib$1.dylib" ]; then return 0; fi
  done
  return 1
}

DEPS="$PWD/.deps"
ENVDIR="$DEPS/env"
CRDIR="$DEPS/crystal"
CRYSTAL_VERSION="${CRYSTAL_VERSION:-1.22.3}"
LINK_FLAGS=""

fetch() {
  if has curl; then curl -fsSL "$1" -o "$2.part" || return 1
  elif has wget; then wget -qO "$2.part" "$1" || return 1
  else say "curl or wget is required."; return 1
  fi
  mv "$2.part" "$2"
}

use_local() {
  export PATH="$CRDIR/bin:$ENVDIR/bin:$PATH"
  [ -e "$ENVDIR/bin/cc" ] || ln -s gcc "$ENVDIR/bin/cc"
  export CC="$ENVDIR/bin/cc"
  export PKG_CONFIG_PATH="$ENVDIR/lib/pkgconfig"
  export CRYSTAL_LIBRARY_PATH="$ENVDIR/lib:$CRDIR/lib/crystal"
  export CRYSTAL_CACHE_DIR="$DEPS/cache"
  export SSL_CERT_FILE="$ENVDIR/ssl/cacert.pem"
  LINK_FLAGS="-L$ENVDIR/lib -Wl,-rpath,$ENVDIR/lib"
}

setup_local() {
  if [ "$OS" != Linux ] || [ "$ENV" = termux ]; then return 1; fi
  if [ "$BITS" = 32 ]; then
    say "32-bit system: local install is not supported."
    return 1
  fi
  if ldd --version 2>&1 | grep -qi musl; then
    say "Local install needs a glibc image (Alpine/musl is not supported)."
    return 1
  fi

  local arch mamba_arch
  case "$(uname -m)" in
    x86_64|amd64) arch=x86_64; mamba_arch=linux-64 ;;
    aarch64|arm64) arch=aarch64; mamba_arch=linux-aarch64 ;;
    *) say "Unsupported CPU: $(uname -m)"; return 1 ;;
  esac

  say "Installing dependencies locally in .deps (no root needed)..."
  mkdir -p "$DEPS/tmp" || return 1
  export TMPDIR="$DEPS/tmp"

  if [ ! -x "$DEPS/micromamba" ]; then
    fetch "https://github.com/mamba-org/micromamba-releases/releases/latest/download/micromamba-$mamba_arch" "$DEPS/micromamba" || return 1
    chmod +x "$DEPS/micromamba" || return 1
  fi

  local mm=("$DEPS/micromamba" -r "$DEPS/mamba")
  local opts=(-y -p "$ENVDIR" --override-channels -c conda-forge)

  if [ ! -f "$DEPS/.env-ok" ]; then
    "${mm[@]}" create "${opts[@]}" gcc "sysroot_$mamba_arch>=2.28" make pkg-config git curl ca-certificates \
      sqlite openssl pcre2 bdw-gc libevent zlib libyaml gmp libxml2 || return 1
    touch "$DEPS/.env-ok"
  fi

  if [ ! -x "$ENVDIR/bin/ffmpeg" ]; then
    "${mm[@]}" install "${opts[@]}" ffmpeg || say "ffmpeg is missing: sticker commands will not work."
  fi
  if [ ! -x "$ENVDIR/bin/yt-dlp" ]; then
    "${mm[@]}" install "${opts[@]}" yt-dlp || say "yt-dlp is missing: the play command will not work."
  fi
  "${mm[@]}" clean -a -y >/dev/null 2>&1 || true

  if [ ! -f "$DEPS/.crystal-ok" ]; then
    fetch "https://github.com/crystal-lang/crystal/releases/download/$CRYSTAL_VERSION/crystal-$CRYSTAL_VERSION-1-linux-$arch-bundled.tar.gz" "$DEPS/crystal.tar.gz" || return 1
    rm -rf "$CRDIR"
    mkdir -p "$CRDIR"
    tar -xzf "$DEPS/crystal.tar.gz" -C "$CRDIR" --strip-components=1 || return 1
    rm -f "$DEPS/crystal.tar.gz"
    touch "$DEPS/.crystal-ok"
  fi

  use_local
}

system_ready() {
  has git && has curl && has crystal && has shards \
    && { has cc || has gcc || has clang; } \
    && has_lib sqlite3 sqlite3 && has_lib ssl libssl
}

setup_system() {
  for tool in git curl; do
    if ! has "$tool"; then install_pkgs "$tool" || return 1; fi
  done

  if ! has crystal || ! has shards; then
    case "$PM" in
      pkg|pacman|apk) install_pkgs crystal shards || true ;;
      brew) install_pkgs crystal || true ;;
      apt-get|dnf|yum|zypper)
        if [ "$CAN_INSTALL" = 1 ]; then
          say "Installing Crystal with the official installer..."
          curl -fsSL https://crystal-lang.org/install.sh | $SUDO bash || true
        fi
        ;;
    esac
  fi
  has crystal && has shards || return 1

  if ! has_lib sqlite3 sqlite3 || ! has_lib ssl libssl || ! { has cc || has gcc || has clang; }; then
    install_pkgs $DEV_PKGS || return 1
    has cc || has gcc || has clang || return 1
  fi

  if ! has ffmpeg; then
    install_pkgs ffmpeg || say "ffmpeg is missing: sticker commands will not work."
  fi
  if ! has yt-dlp; then
    install_pkgs yt-dlp || say "yt-dlp is missing: the play command will not work."
  fi
}

say "Checking dependencies ($ENV, ${PM:-no package manager})..."

if [ -f "$DEPS/.crystal-ok" ]; then
  setup_local || { guide; exit 1; }
elif [ "$CAN_INSTALL" != 1 ] && system_ready; then
  has ffmpeg || say "ffmpeg is missing: sticker commands will not work."
  has yt-dlp || say "yt-dlp is missing: the play command will not work."
  if [ "$OS" = Linux ] && [ "$ENV" != termux ] && { ! has ffmpeg || ! has yt-dlp; }; then
    setup_local || say "Continuing without optional tools."
  fi
elif [ "$CAN_INSTALL" = 1 ] && setup_system; then
  :
else
  setup_local || { guide; exit 1; }
fi

rm -rf tmp
mkdir -p session db assets tmp

FORCE=0
if [ "${1:-}" = "update" ]; then
  FORCE=1
  say "Updating crwa and sqlite3 to their latest GitHub versions..."
  shards update
else
  say "Installing shards..."
  shards install
fi

if [ "$FORCE" = 1 ] || [ ! -x ./crbot ] || [ db/store.cr -nt ./crbot ] \
   || [ -n "$(find src commands lib -type f -newer ./crbot 2>/dev/null | head -n 1)" ]; then
  say "Building crbot (this can take a few minutes on a phone)..."
  crystal build src/main.cr -o crbot --no-debug ${LINK_FLAGS:+--link-flags "$LINK_FLAGS"}
fi

if [ ! -f config.json ]; then
  say "config.json not found."
  exit 1
fi

say "Starting..."
exec ./crbot
