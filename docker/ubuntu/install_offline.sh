#!/bin/bash
set -euo pipefail

usage() {
    cat <<'EOF'
Usage: sudo ./install.sh [-u|--user <username>] [--skip-apt]

Options:
  -u, --user <username>  Target user to install dotfiles for (defaults to SUDO_USER or current user)
  --skip-apt             Skip apt-get install (assume APT packages from apt-packages.txt are pre-installed)
  -h, --help             Show this help message
EOF
}

TARGET_USER=""
SKIP_APT=false

while [[ "$#" -gt 0 ]]; do
    case "$1" in
        -u|--user)
            if [[ $# -lt 2 || -z "${2:-}" ]]; then
                echo "Error: $1 requires a username argument." >&2
                exit 1
            fi
            TARGET_USER="$2"
            shift 2
            ;;
        --skip-apt)
            SKIP_APT=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Error: Unknown parameter: $1" >&2
            usage >&2
            exit 1
            ;;
    esac
done

BUNDLE_DIR="$(cd "$(dirname "$0")" && pwd)"

if [[ "$(uname -m)" != "x86_64" ]]; then
    echo "Error: This offline bundle supports x86_64 (amd64) only; detected $(uname -m)." >&2
    exit 1
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "Error: This script must be run as root or with sudo." >&2
    exit 1
fi

if [[ -z "$TARGET_USER" ]]; then
    if [[ -n "${SUDO_USER:-}" ]]; then
        TARGET_USER="$SUDO_USER"
        echo ">>> Auto-detected target user from sudo context: $TARGET_USER"
    else
        TARGET_USER="$(id -un)"
        echo ">>> Auto-detected target user from current session: $TARGET_USER"
    fi
fi

if ! id "$TARGET_USER" >/dev/null 2>&1; then
    echo "Error: Target user '$TARGET_USER' does not exist." >&2
    exit 1
fi

TARGET_GROUP="$(id -gn "$TARGET_USER")"
TARGET_HOME="$(getent passwd "$TARGET_USER" | cut -d: -f6)"
if [[ -z "$TARGET_HOME" || ! -d "$TARGET_HOME" ]]; then
    echo "Error: Home directory for user '$TARGET_USER' not found at '$TARGET_HOME'." >&2
    exit 1
fi

if [[ "$BUNDLE_DIR" == "$TARGET_HOME/dotfiles" || "$BUNDLE_DIR" == "$TARGET_HOME/dotfiles/"* ]]; then
    echo "Error: Bundle directory ($BUNDLE_DIR) must not be inside $TARGET_HOME/dotfiles." >&2
    exit 1
fi

run_as_target() {
    local cmd="$1"
    if command -v sudo >/dev/null 2>&1; then
        sudo -u "$TARGET_USER" -H env HOME="$TARGET_HOME" USER="$TARGET_USER" PATH="/usr/local/bin:$PATH" bash -c "$cmd"
    else
        su - "$TARGET_USER" -c "export HOME='$TARGET_HOME' PATH='/usr/local/bin:$PATH'; $cmd"
    fi
}

echo ">>> Starting Offline Installation for user: $TARGET_USER (home: $TARGET_HOME)"
echo ">>> Bundle directory: $BUNDLE_DIR"

# 1. Verify bundle integrity
echo ">>> Verifying bundle checksums..."
(cd "$BUNDLE_DIR" && sha256sum -c --quiet SHA256SUMS)

# 2. Install Ubuntu APT packages via host's configured APT / Private Nexus
if [[ "$SKIP_APT" = false ]]; then
    echo ">>> Installing APT packages from apt-packages.txt..."
    mapfile -t APT_PKGS < <(sed '/^[[:space:]]*$/d' "$BUNDLE_DIR/apt-packages.txt")
    if [[ ${#APT_PKGS[@]} -gt 0 ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get update
        DEBIAN_FRONTEND=noninteractive apt-get install -y "${APT_PKGS[@]}"
    fi
else
    echo ">>> Skipping APT package installation (--skip-apt)."
fi

# 3. Install bundled GitHub Release .deb packages (git-delta, gh)
echo ">>> Installing bundled .deb packages..."
shopt -s nullglob
DEB_FILES=("$BUNDLE_DIR"/packages/*.deb)
shopt -u nullglob
if [[ ${#DEB_FILES[@]} -gt 0 ]]; then
    if [[ "$SKIP_APT" = false ]]; then
        DEBIAN_FRONTEND=noninteractive apt-get install -y "${DEB_FILES[@]}"
    else
        DEBIAN_FRONTEND=noninteractive dpkg -i "${DEB_FILES[@]}"
    fi
fi

# 4. Install chezmoi, Neovim, fzf, and gitleaks into /usr/local
echo ">>> Installing chezmoi binary to /usr/local/bin/chezmoi..."
install -m 0755 "$BUNDLE_DIR/bin/chezmoi" /usr/local/bin/chezmoi

echo ">>> Installing Neovim to /usr/local..."
tar --no-same-owner -C /usr/local -xzf "$BUNDLE_DIR/bin/nvim-linux-x86_64.tar.gz" --strip-components=1

echo ">>> Installing fzf binary to /usr/local/bin/fzf..."
install -m 0755 "$BUNDLE_DIR/bin/fzf" /usr/local/bin/fzf

echo ">>> Installing gitleaks binary to /usr/local/bin/gitleaks..."
install -m 0755 "$BUNDLE_DIR/bin/gitleaks" /usr/local/bin/gitleaks

# 5. Copy dotfiles source and extract stateless user assets
echo ">>> Installing dotfiles source to $TARGET_HOME/dotfiles..."
rm -rf "$TARGET_HOME/dotfiles"
cp -a "$BUNDLE_DIR/assets/dotfiles" "$TARGET_HOME/dotfiles"

echo ">>> Extracting Prezto, Spaceship, Tmux, Neovim, and Fonts assets..."
mkdir -p "$TARGET_HOME/.config" "$TARGET_HOME/.local/share"
rm -rf "$TARGET_HOME/.zprezto" "$TARGET_HOME/.tmux" "$TARGET_HOME/.config/nvim" "$TARGET_HOME/.local/share/nvim" "$TARGET_HOME/.local/share/spaceship-prompt"
tar --no-same-owner -xzf "$BUNDLE_DIR/assets/zprezto.tar.gz" -C "$TARGET_HOME"
if [[ -f "$BUNDLE_DIR/assets/spaceship.tar.gz" ]]; then
    tar --no-same-owner -xzf "$BUNDLE_DIR/assets/spaceship.tar.gz" -C "$TARGET_HOME"
fi
tar --no-same-owner -xzf "$BUNDLE_DIR/assets/tmux.tar.gz" -C "$TARGET_HOME"
tar --no-same-owner -xzf "$BUNDLE_DIR/assets/nvim.tar.gz" -C "$TARGET_HOME"
tar --no-same-owner -xzf "$BUNDLE_DIR/assets/fonts.tar.gz" -C "$TARGET_HOME"

chown "$TARGET_USER:$TARGET_GROUP" \
    "$TARGET_HOME/.config" \
    "$TARGET_HOME/.local" \
    "$TARGET_HOME/.local/share"

CHOWN_DIRS=(
    "$TARGET_HOME/dotfiles"
    "$TARGET_HOME/.zprezto"
    "$TARGET_HOME/.tmux"
    "$TARGET_HOME/.config/nvim"
    "$TARGET_HOME/.local/share/nvim"
    "$TARGET_HOME/.local/share/fonts"
)
if [[ -d "$TARGET_HOME/.local/share/spaceship-prompt" ]]; then
    CHOWN_DIRS+=("$TARGET_HOME/.local/share/spaceship-prompt")
fi
chown -R "$TARGET_USER:$TARGET_GROUP" "${CHOWN_DIRS[@]}"

# 6. Persist offline chezmoi configuration so future `chezmoi apply` stays offline
echo ">>> Writing persistent offline chezmoi config..."
mkdir -p "$TARGET_HOME/.config/chezmoi"
cat > "$TARGET_HOME/.config/chezmoi/chezmoi.toml" <<EOF
sourceDir = "$TARGET_HOME/dotfiles"

[data]
  is_offline = true
EOF
chown -R "$TARGET_USER:$TARGET_GROUP" "$TARGET_HOME/.config/chezmoi"

# 7. Apply dotfiles and run offline-safe setup scripts as target user
echo ">>> Running chezmoi apply as $TARGET_USER..."
run_as_target "/usr/local/bin/chezmoi apply --force --source '$TARGET_HOME/dotfiles'"

# 8. Refresh font cache
if command -v fc-cache >/dev/null 2>&1; then
    echo ">>> Refreshing font cache..."
    run_as_target "fc-cache -f '$TARGET_HOME/.local/share/fonts'"
fi

echo ">>> Offline Installation Complete for $TARGET_USER!"
