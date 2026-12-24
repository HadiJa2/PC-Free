#!/usr/bin/env bash
# Start the NEW Windows VM from its existing persistent qcow2 disk.
# This script is intentionally separate from start-test.sh.
set -euo pipefail

ROOT="/workspaces/PC-Free"
COMPOSE_FILE="$ROOT/windows-new.yml"
DATA_DIR="$ROOT/windows-new-data"
DISK="$DATA_DIR/data.qcow2"
CONTAINER="pc-free-windows-new"
WAIT_SECONDS="${WAIT_SECONDS:-900}"

die() { printf 'ERROR: %s\n' "$*" >&2; exit 1; }

cd "$ROOT"
[[ -f "$COMPOSE_FILE" ]] || die "$COMPOSE_FILE is missing. Do not substitute windows-test.yml."
[[ -d "$DATA_DIR" ]] || die "$DATA_DIR is missing. Refusing to create a fresh Windows data directory."
[[ -f "$DISK" ]] || die "$DISK is missing. Refusing to start a fresh Windows installation."

command -v docker >/dev/null 2>&1 || die "Docker CLI is unavailable."
docker info >/dev/null 2>&1 || die "Docker daemon is unavailable."
[[ -e /dev/kvm ]] || die "/dev/kvm is not available."

docker compose -f "$COMPOSE_FILE" config --quiet || die "windows-new.yml is invalid."

# If the named container already exists, verify that it mounts the intended
# persistent directory before starting or reusing it.
if docker inspect "$CONTAINER" >/dev/null 2>&1; then
  mount_source="$(docker inspect "$CONTAINER" --format '{{range .Mounts}}{{if eq .Destination "/storage"}}{{.Source}}{{end}}{{end}}')"
  expected_source="$(realpath "$DATA_DIR")"
  [[ -n "$mount_source" ]] || die "$CONTAINER has no /storage mount. Refusing to start it."
  [[ "$(realpath "$mount_source")" == "$expected_source" ]] || die "$CONTAINER /storage mount is not $expected_source. Refusing to start it."
  state="$(docker inspect "$CONTAINER" --format '{{.State.Status}}')"
  if [[ "$state" == "running" ]]; then
    echo "$CONTAINER is already running; leaving it untouched."
  else
    echo "Starting existing $CONTAINER with its verified persistent disk..."
    docker compose -f "$COMPOSE_FILE" up -d
  fi
else
  # The disk must exist before Compose is allowed to create the container.
  echo "Creating the container while reusing the existing $DISK..."
  docker compose -f "$COMPOSE_FILE" up -d
fi

echo "Waiting for Windows boot confirmation..."
elapsed=0
while (( elapsed < WAIT_SECONDS )); do
  state="$(docker inspect "$CONTAINER" --format '{{.State.Status}}' 2>/dev/null || true)"
  [[ "$state" == "running" ]] || die "$CONTAINER state is '$state'. Inspect: docker logs $CONTAINER --tail=100"
  logs="$(docker logs --tail=200 "$CONTAINER" 2>&1 || true)"
  if grep -Fq "Windows started successfully" <<<"$logs"; then
    break
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done
(( elapsed < WAIT_SECONDS )) || die "Timed out waiting for Windows boot. Inspect: docker logs $CONTAINER --tail=100"

echo "Waiting for RDP on Codespace port 13389..."
elapsed=0
while (( elapsed < WAIT_SECONDS )); do
  if timeout 3 bash -c ': >/dev/tcp/127.0.0.1/13389' 2>/dev/null; then
    echo "New Windows VM is ready. Web viewer: port 18006; RDP: port 13389."
    exit 0
  fi
  sleep 5
  elapsed=$((elapsed + 5))
done
die "Timed out waiting for RDP on 127.0.0.1:13389. Web viewer may still be available on port 18006."
