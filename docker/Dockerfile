# Build environment for orangepi-build.
#
# The build scripts expect Ubuntu 22.04 (see README.md). The package list is
# kept in sync with the host dependencies in scripts/general.sh so a normal
# build does not have to install them again at runtime.

FROM ubuntu:22.04

ARG DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        joe \
        software-properties-common \
    && rm -rf /var/lib/apt/lists/*

# 32-bit toolchain bits are needed by some Allwinner/Rockchip build steps on amd64.
RUN if [ "$(dpkg --print-architecture)" = amd64 ]; then \
        apt-get update \
        && apt-get install -y --no-install-recommends \
            lib32ncurses-dev \
            lib32ncurses6 \
            lib32stdc++6 \
            lib32tinfo6 \
            libc6-i386 \
        && rm -rf /var/lib/apt/lists/*; \
    fi

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        acl \
        aptly \
        aria2 \
        bc \
        binfmt-support \
        binutils \
        bison \
        btrfs-progs \
        build-essential \
        ccache \
        cpio \
        cryptsetup \
        cryptsetup-bin \
        debian-archive-keyring \
        debian-keyring \
        debootstrap \
        device-tree-compiler \
        dialog \
        dirmngr \
        distcc \
        dosfstools \
        dwarves \
        f2fs-tools \
        fakeroot \
        fatattr \
        fdisk \
        flex \
        gawk \
        gcc-arm-linux-gnueabi \
        gcc-arm-linux-gnueabihf \
        gcc-arm-none-eabi \
        gcc-riscv64-linux-gnu \
        gdisk \
        git \
        git-lfs \
        imagemagick \
        jq \
        kmod \
        libbison-dev \
        libc6-amd64-cross \
        libc6-dev-armhf-cross \
        libelf-dev \
        libfdt-dev \
        libfile-fcntllock-perl \
        libfl-dev \
        liblz4-tool \
        libncurses5-dev \
        libpython2.7-dev \
        libpython3-dev \
        libssl-dev \
        libusb-1.0-0-dev \
        linux-base \
        locales \
        lsb-release \
        lzop \
        mtools \
        ncurses-base \
        ncurses-term \
        nfs-kernel-server \
        ntpdate \
        openssh-client \
        p7zip-full \
        parted \
        patchutils \
        pahole \
        pigz \
        pixz \
        pkg-config \
        psmisc \
        pv \
        python2 \
        python3 \
        python3-dev \
        python3-distutils \
        python3-pkg-resources \
        python3-setuptools \
        qemu \
        qemu-utils \
        qemu-user-static \
        rsync \
        scons \
        swig \
        sudo \
        systemd-container \
        tzdata \
        u-boot-tools \
        udev \
        unzip \
        uuid \
        uuid-dev \
        uuid-runtime \
        wget \
        whiptail \
        xfsprogs \
        xxd \
        zip \
        zlib1g-dev \
    && rm -rf /var/lib/apt/lists/*

RUN locale-gen en_US.UTF-8

# The repository is bind-mounted at this path and is owned by the host user.
RUN git config --system --add safe.directory /root/orangepi

# Static ports for the NFSv3 server used by USB FEL boot.
RUN sed -i 's/\(^STATDOPTS=\).*/\1"--port 32765 --outgoing-port 32766"/' /etc/default/nfs-common \
    && sed -i 's/\(^RPCMOUNTDOPTS=\).*/\1"--port 32767"/' /etc/default/nfs-kernel-server

ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8 \
    TERM=xterm-256color \
    DEBIAN_FRONTEND=noninteractive

WORKDIR /root/orangepi

ENTRYPOINT ["/bin/bash", "/root/orangepi/build.sh"]
