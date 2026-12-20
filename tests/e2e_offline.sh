#!/usr/bin/env bash
set -euo pipefail

IMAGE_TAG="${1:-dotfiles-offline:ubuntu-24.04}"
REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TMP_BUNDLE="$(mktemp -d -t dotfiles-e2e-bundle-XXXXXX)"
CONTAINER_NAME="dotfiles-e2e-install-$$"
COMMITTED_IMAGE="dotfiles-e2e-state:$$"

cleanup() {
    docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
    docker rmi -f "$COMMITTED_IMAGE" >/dev/null 2>&1 || true
    rm -rf "$TMP_BUNDLE"
}
trap cleanup EXIT

echo "============================================================"
echo "Phase 0: Bundle export & static security audit"
echo "============================================================"
docker run --rm --user "$(id -u):$(id -g)" -v "$TMP_BUNDLE:/out" "$IMAGE_TAG"

echo ">>> Verifying SHA256SUMS..."
(cd "$TMP_BUNDLE" && sha256sum -c --quiet SHA256SUMS)

echo ">>> Verifying no SSH private keys or .ssh directory leaked..."
if find "$TMP_BUNDLE" \( -name 'id_ed25519' -o -name 'id_rsa' -o -name '.ssh' \) | grep -q .; then
    echo "FAIL: SSH key material found in exported bundle!" >&2
    find "$TMP_BUNDLE" \( -name 'id_ed25519' -o -name 'id_rsa' -o -name '.ssh' \) >&2
    exit 1
fi
for archive in "$TMP_BUNDLE"/assets/*.tar.gz; do
    if tar -tzf "$archive" | grep -E '(^|/)\.ssh(/|$)|id_ed25519|id_rsa|(^|/)agy$|(^|/)\.gemini(/|$)' >/dev/null; then
        echo "FAIL: Forbidden secret or AI artifact found in $archive!" >&2
        tar -tzf "$archive" | grep -E '(^|/)\.ssh(/|$)|id_ed25519|id_rsa|(^|/)agy$|(^|/)\.gemini(/|$)' >&2
        exit 1
    fi
done
echo "PASSED: Bundle checksums valid, zero SSH keys, zero AI binaries."

echo "============================================================"
echo "Phase 1: Simulated private-Nexus install (external hosts blocked)"
echo "============================================================"
NET_ARGS=()
if [ -n "${DOCKER_RUN_NET:-}" ]; then
    case "$DOCKER_RUN_NET" in
        -*) read -r -a NET_ARGS <<< "$DOCKER_RUN_NET" ;;
        *)  NET_ARGS=(--network "$DOCKER_RUN_NET") ;;
    esac
fi
docker run ${NET_ARGS[@]+"${NET_ARGS[@]}"} --name "$CONTAINER_NAME" \
    --add-host github.com:127.0.0.1 \
    --add-host raw.githubusercontent.com:127.0.0.1 \
    --add-host api.github.com:127.0.0.1 \
    --add-host objects.githubusercontent.com:127.0.0.1 \
    --add-host codeload.github.com:127.0.0.1 \
    --add-host release-assets.githubusercontent.com:127.0.0.1 \
    --add-host cli.github.com:127.0.0.1 \
    --add-host registry.npmjs.org:127.0.0.1 \
    --add-host antigravity.google:127.0.0.1 \
    --add-host deb.nodesource.com:127.0.0.1 \
    --add-host ppa.launchpadcontent.net:127.0.0.1 \
    -v "$TMP_BUNDLE:/bundle:ro" \
    ubuntu:24.04 \
    bash -euo pipefail -c '
        useradd -m -s /bin/bash e2euser
        /bundle/install.sh -u e2euser
    '

echo ">>> Committing installed container state for air-gapped verification..."
docker commit "$CONTAINER_NAME" "$COMMITTED_IMAGE" >/dev/null
docker rm -f "$CONTAINER_NAME" >/dev/null

echo "============================================================"
echo "Phase 2: Fully air-gapped (--network none) acceptance tests"
echo "============================================================"
docker run --rm --network none \
    --user e2euser \
    -e HOME=/home/e2euser \
    -e USER=e2euser \
    -e LANG=C.UTF-8 \
    -e LC_ALL=C.UTF-8 \
    -e OFFLINE_MODE=1 \
    -e COLUMNS=80 \
    -e LINES=24 \
    -v "$REPO_ROOT/tests:/tests:ro" \
    "$COMMITTED_IMAGE" \
    bash -euo pipefail -c '
        cd "$HOME"

        echo ">>> Verifying persistent offline chezmoi apply (idempotency)..."
        chezmoi apply --force

        echo ">>> Verifying no build-time path leakage in symlinks or chezmoi config..."
        if find "$HOME" -type l \( -lname "*/tmp/nvim-home*" -o -lname "/home/user/*" \) | grep -q .; then
            echo "FAIL: Found symlink pointing to build-time path!" >&2
            find "$HOME" -type l \( -lname "*/tmp/nvim-home*" -o -lname "/home/user/*" \) >&2
            exit 1
        fi
        if grep -rn "/tmp/nvim-home" "$HOME/.config/chezmoi" "$HOME/.tmux.conf.local" 2>/dev/null; then
            echo "FAIL: Found build-time path in config!" >&2
            exit 1
        fi

        echo ">>> Verifying Neovim headless startup with zero network..."
        nvim --headless "$HOME/.config/nvim/init.lua" +qa

        echo ">>> Running OFFLINE_MODE=1 bats health checks..."
        # Pre-start ssh-agent so Prezto ssh module reuses it instead of spawning a daemon holding bats FDs open
        eval "$(ssh-agent -s)" >/dev/null
        trap "ssh-agent -k >/dev/null 2>&1 || true" EXIT
        bats --print-output-on-failure /tests/health_check.bats
    '

echo "============================================================"
echo "ALL OFFLINE E2E PHASES PASSED!"
echo "============================================================"
