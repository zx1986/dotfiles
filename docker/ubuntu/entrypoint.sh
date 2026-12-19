#!/bin/sh
set -eu

if [ "${1:-}" = "manifest" ]; then
    cat /bundle/manifest.env
    exit 0
fi

if [ -d /out ] && [ -w /out ]; then
    echo ">>> Exporting offline bundle to /out..."
    cp -r /bundle/. /out/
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
  Export bundle to host directory:
    docker run --rm -v /tmp/dotfiles-offline:/out <image>
    sudo /tmp/dotfiles-offline/install.sh -u <target_user>

  Show bundle manifest:
    docker run --rm <image> manifest
EOF
exit 1
