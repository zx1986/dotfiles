#!/bin/sh
set -eu

if [ "${1:-}" = "manifest" ]; then
    cat /bundle/manifest.env
    exit 0
fi

if [ -d /out ]; then
    if [ ! -w /out ]; then
        cat >&2 <<'EOF'
Error: /out is not writable by the current container UID/GID.
Create the host directory first so it is owned by your user:
  mkdir -p /tmp/dotfiles-offline
  docker run --rm --user "$(id -u):$(id -g)" -v /tmp/dotfiles-offline:/out <image>
EOF
        exit 1
    fi
    if [ -n "$(ls -A /out 2>/dev/null)" ]; then
        cat >&2 <<'EOF'
Error: /out is not empty. Refusing to merge into an existing directory (avoids stale .deb/dotfiles).
Clear or pick a fresh directory first:
  rm -rf /tmp/dotfiles-offline && mkdir -p /tmp/dotfiles-offline
  docker run --rm --user "$(id -u):$(id -g)" -v /tmp/dotfiles-offline:/out <image>
EOF
        exit 1
    fi
    echo ">>> Exporting offline bundle to /out..."
    cp -rp /bundle/. /out/
    echo ">>> Export complete."
    echo ">>> Manifest:"
    sed 's/^/    /' /bundle/manifest.env
    echo ""
    echo ">>> Next step on host:"
    echo "    sudo <out-dir>/install.sh -u <target_user>"
    exit 0
fi

cat <<'EOF'
Usage:
  Export bundle to an empty host directory:
    rm -rf /tmp/dotfiles-offline && mkdir -p /tmp/dotfiles-offline
    docker run --rm --user "$(id -u):$(id -g)" -v /tmp/dotfiles-offline:/out <image>
    sudo /tmp/dotfiles-offline/install.sh -u <target_user>

  Show bundle manifest:
    docker run --rm <image> manifest
EOF
exit 1
