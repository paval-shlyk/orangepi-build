# Orange Pi build tasks.
#
# Usage:
#   just build        # kernel build with menuconfig (KERNEL_CONFIGURE=yes)
#   just build-cilium # kernel build with Cilium requirements (uses BRANCH=next)
#   just shell        # shell inside the build container
#
# Any extra arguments are passed straight to ./build.sh, for example:
#   just build BOARD=orangepi5 BRANCH=current BUILD_OPT=kernel KERNEL_CONFIGURE=no

set shell := ["bash", "-euo", "pipefail", "-c"]
set positional-arguments := true

src := justfile_directory()
image := "orangepi-build:ubuntu-22.04"

default: build

# Build or refresh the Ubuntu 22.04 build image.
docker-build:
    IMAGE="{{image}}" "{{src}}/docker/run.sh" --build-image

# Build a kernel interactively; KERNEL_CONFIGURE=yes opens menuconfig.
build *args:
    #!/usr/bin/env bash
    set -euo pipefail
    # Defaults first; later arguments passed by the caller win.
    set -- BOARD=orangepizero3 BRANCH=current BUILD_OPT=kernel KERNEL_CONFIGURE=yes "$@"
    IMAGE="{{image}}" "{{src}}/docker/run.sh" "$@"

# Build the kernel with Cilium requirements (BRANCH=next, Linux 6.1).
build-cilium *args:
    #!/usr/bin/env bash
    set -euo pipefail
    set -- BOARD=orangepizero3 BRANCH=next BUILD_OPT=kernel KERNEL_CONFIGURE=no "$@"
    ENABLE_EXTENSIONS=cilium IMAGE="{{image}}" "{{src}}/docker/run.sh" "$@"

# Open an interactive shell in the build container.
shell *args:
    #!/usr/bin/env bash
    set -euo pipefail
    IMAGE="{{image}}" "{{src}}/docker/run.sh" --shell "$@"
