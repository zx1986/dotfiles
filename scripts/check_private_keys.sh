#!/bin/bash
set -euo pipefail

# Zero-dependency SSH/TLS private key scanner (Bash 3.2 + Linux compatible).
# Usage:
#   scripts/check_private_keys.sh --staged
#   scripts/check_private_keys.sh --tracked
#   scripts/check_private_keys.sh --file <path>

KEY_HEADER_BEGIN="-----""BEGIN"
KEY_HEADER_END="PRIVATE KEY""-----"
KEY_HEADER_REGEX="${KEY_HEADER_BEGIN} ((OPENSSH|RSA|DSA|EC|ENCRYPTED|PGP) )?${KEY_HEADER_END}"

is_forbidden_filename() {
  local path="$1"
  local base
  base="$(basename "$path")"

  case "$base" in
    *.pub) return 1 ;;
    id_rsa|id_ed25519|id_ecdsa|id_dsa) return 0 ;;
    *.pem|*.key|*.p12|*.pfx) return 0 ;;
  esac

  case "$path" in
    .ssh/id_*|*/.ssh/id_*|dot_ssh/id_*|*/dot_ssh/id_*) return 0 ;;
  esac

  return 1
}

check_staged_file() {
  local file="$1"
  local bad=0

  if is_forbidden_filename "$file"; then
    echo "ERROR: Forbidden private key filename staged: $file" >&2
    bad=1
  fi

  if git show ":$file" 2>/dev/null | grep -qE -e "$KEY_HEADER_REGEX"; then
    echo "ERROR: Private key header detected in staged file: $file" >&2
    bad=1
  fi

  return "$bad"
}

check_disk_file() {
  local file="$1"
  local bad=0

  if is_forbidden_filename "$file"; then
    echo "ERROR: Forbidden private key filename: $file" >&2
    bad=1
  fi

  if [ -f "$file" ] && grep -qE -e "$KEY_HEADER_REGEX" "$file" 2>/dev/null; then
    echo "ERROR: Private key header detected in file: $file" >&2
    bad=1
  fi

  return "$bad"
}

MODE="${1:-}"
FAILED=0

case "$MODE" in
  --staged)
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      if ! check_staged_file "$file"; then
        FAILED=1
      fi
    done <<EOF
$(git diff --cached --name-only --diff-filter=ACMR)
EOF
    ;;
  --tracked)
    while IFS= read -r file; do
      [ -n "$file" ] || continue
      if ! check_disk_file "$file"; then
        FAILED=1
      fi
    done <<EOF
$(git ls-files)
EOF
    ;;
  --file)
    TARGET="${2:-}"
    if [ -z "$TARGET" ]; then
      echo "Usage: $0 --file <path>" >&2
      exit 2
    fi
    if ! check_disk_file "$TARGET"; then
      FAILED=1
    fi
    ;;
  *)
    echo "Usage: $0 [--staged | --tracked | --file <path>]" >&2
    exit 2
    ;;
esac

if [ "$FAILED" -ne 0 ]; then
  echo "Commit/check blocked: remove private key material before proceeding." >&2
  exit 1
fi
