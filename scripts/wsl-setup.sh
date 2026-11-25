#!/usr/bin/env bash
# Provisionne la distro WSL "house" (Ubuntu). Idempotent. A lancer en root DANS la distro.
# Usage (depuis Windows) : wsl -d house -u root --cd <repo> -- bash scripts/wsl-setup.sh
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
USER_NAME="${1:-house}"
ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"

echo "== apt update"
apt-get update -y

echo "== paquets de base"
grep -vE '^\s*(#|$)' "$ROOT_DIR/manifests/wsl-packages.txt" | xargs apt-get install -y

# Ubuntu nomme fd -> fdfind et bat -> batcat : on cree des alias standards
mkdir -p /usr/local/bin
command -v fdfind >/dev/null && ln -sf "$(command -v fdfind)" /usr/local/bin/fd
command -v batcat >/dev/null && ln -sf "$(command -v batcat)" /usr/local/bin/bat

echo "== Docker Engine (depot officiel)"
if ! command -v docker >/dev/null 2>&1; then
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  . /etc/os-release
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable" \
    > /etc/apt/sources.list.d/docker.list
  apt-get update -y
  apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
else
  echo "docker deja present : $(docker --version)"
fi

echo "== droits docker pour ${USER_NAME}"
getent group docker >/dev/null || groupadd docker
usermod -aG docker "$USER_NAME"
systemctl enable docker >/dev/null 2>&1 || true

echo "== termine"
