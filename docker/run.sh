#!/usr/bin/env bash
#
# Docker runner used by the justfile.
#
# Usage:
#   docker/run.sh --build-image          build/refresh the image
#   docker/run.sh [KEY=VALUE ...]        run ./build.sh in the container
#   docker/run.sh --shell [ARGS ...]     open a shell in the container
#
# Environment:
#   IMAGE                image tag (default: orangepi-build:ubuntu-22.04)
#   DOCKERFILE           Dockerfile to build
#   ENABLE_EXTENSIONS    comma-separated build extensions (e.g. "cilium")

set -euo pipefail

SRC="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
IMAGE="${IMAGE:-orangepi-build:ubuntu-22.04}"
DOCKERFILE="${DOCKERFILE:-${SRC}/docker/Dockerfile}"
DOCKER_CONTEXT="${DOCKER_CONTEXT:-${SRC}/docker}"

build_image() {
    docker build -t "${IMAGE}" -f "${DOCKERFILE}" "${DOCKER_CONTEXT}"
}

image_is_current() {
    local created image_epoch
    created="$(docker image inspect -f '{{.Created}}' "${IMAGE}" 2>/dev/null)" || return 1
    image_epoch="$(date -d "${created}" +%s 2>/dev/null)" || return 1
    [[ "${image_epoch}" -ge "$(stat -c %Y "${DOCKERFILE}")" ]]
}

ensure_image() {
    if ! image_is_current; then
        build_image
    fi
}

if [[ "${1:-}" == "--build-image" ]]; then
    shift
    build_image
    exit 0
fi

ensure_image

DOCKER_ARGS=(
    --rm
    -i
    --init
    --cap-add=SYS_ADMIN
    --cap-add=MKNOD
    --cap-add=SYS_PTRACE
    -v "${SRC}:/root/orangepi"
    -v "orangepi-ccache:/root/.ccache"
    -e "TERM=${TERM:-xterm-256color}"
)

# menuconfig (KERNEL_CONFIGURE=yes) needs a real terminal.
if [[ -t 0 && -t 1 ]]; then
    DOCKER_ARGS+=(
        -t
        -e "COLUMNS=${COLUMNS:-120}"
        -e "LINES=${LINES:-40}"
    )
elif [[ " $* " == *" KERNEL_CONFIGURE=yes "* ]]; then
    echo "warning: KERNEL_CONFIGURE=yes needs an interactive terminal; use build-cilium or KERNEL_CONFIGURE=no" >&2
fi

# Fedora/RHEL hosts use SELinux; without this the bind-mounted repository is
# not readable from the container.
if command -v getenforce >/dev/null 2>&1 &&
        [[ "$(getenforce 2>/dev/null || echo Disabled)" != "Disabled" ]]; then
    DOCKER_ARGS+=(--security-opt label=disable)
fi

# Ubuntu/Debian hosts use AppArmor.
if [[ -d /sys/kernel/security/apparmor ]]; then
    DOCKER_ARGS+=(--security-opt apparmor:unconfined)
fi

if [[ -n "${ENABLE_EXTENSIONS:-}" ]]; then
    DOCKER_ARGS+=(-e "ENABLE_EXTENSIONS=${ENABLE_EXTENSIONS}")
fi

# Full image/rootfs builds need loop devices; kernel-only builds simply ignore
# them.
for dev in /dev/loop*; do
    [[ -e "${dev}" ]] && DOCKER_ARGS+=(--device="${dev}")
done

if docker run --help 2>/dev/null | grep -q -- '--device-cgroup-rule'; then
    DOCKER_ARGS+=(
        --device-cgroup-rule='b 7:* rmw'
        --device-cgroup-rule='b 259:* rmw'
    )
    [[ -e /dev ]] && DOCKER_ARGS+=(-v /dev:/tmp/dev:ro)
fi

if [[ "${1:-}" == "--shell" ]]; then
    shift
    exec docker run "${DOCKER_ARGS[@]}" --entrypoint /bin/bash "${IMAGE}" "$@"
fi

exec docker run "${DOCKER_ARGS[@]}" "${IMAGE}" "$@"
