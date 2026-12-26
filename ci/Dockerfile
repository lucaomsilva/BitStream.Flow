# Python packages of the toolchain. Both stages install the same list, with no
# other dependency (--no-deps).
ARG PYTHON_PACKAGES="apycula==0.32 fastcrc==0.3.6 msgspec==0.21.1 numpy==2.5.2"

# ==============================================================================
# Stage 0: "base" - Ubuntu and its package archive, both fixed at one date
# ==============================================================================
FROM ubuntu:noble-20260810@sha256:33ceb71981b602c1a7443a53469e4dba065f7503eab3078a2d7a57a2ab987517 AS base

# The live archive removes old versions. The snapshot keeps them.
ARG UBUNTU_SNAPSHOT=20260819T000000Z

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Etc/UTC

# The base image has no certificates. Only this step does not verify the TLS
# certificate of the server; apt still verifies the signature of the archive.
RUN sed -i -E "s|^URIs: .*|URIs: https://snapshot.ubuntu.com/ubuntu/${UBUNTU_SNAPSHOT}/|" \
        /etc/apt/sources.list.d/ubuntu.sources && \
    apt-get -o Acquire::https::Verify-Peer=false update && \
    apt-get -o Acquire::https::Verify-Peer=false install -y --no-install-recommends ca-certificates && \
    rm -rf /var/lib/apt/lists/*

# ==============================================================================
# Stage 1: "builder" - Compiles the full toolchain from source
# ==============================================================================
FROM base AS builder

ARG PYTHON_PACKAGES

RUN apt-get update && apt-get install -y \
    build-essential \
    clang=1:18.0-59~exp2 \
    cmake=3.28.3-1build7 \
    bison=2:3.8.2+dfsg-1build2 \
    flex=2.6.4-8.2build1 \
    libreadline-dev=8.2-4build1 \
    gawk=1:5.2.1-2build3 \
    tcl-dev=8.6.14build1 \
    libffi-dev=3.4.6-1build1 \
    git=1:2.43.0-1ubuntu7 \
    graphviz=2.42.2-9build1 \
    xdot=1.3-1 \
    pkg-config=1.8.1-2build1 \
    gnat=13.2ubuntu2  \
    python3=3.12.3-0ubuntu2.1 \
    python3-dev=3.12.3-0ubuntu2.1 \
    python3-pip=24.0+dfsg-1ubuntu1 \
    libboost-all-dev=1.83.0.1ubuntu2 \
    libeigen3-dev=3.4.0-4 \
    libftdi1-dev=1.5-6build5 \
    zlib1g-dev=1:1.3.dfsg-3.1ubuntu2.1 \
    wget=1.21.4-1ubuntu4 \
    curl=8.5.0-2ubuntu10.11 \
    llvm=1:18.0-59~exp2 \
    libncurses-dev=6.4+20240113-1ubuntu2.1 \
    xz-utils=5.6.1+really5.4.5-1 \
    tk-dev=8.6.14build1 \
    libxml2-dev=2.9.14+dfsg-1.3ubuntu3.8 \
    libxmlsec1-dev=1.2.39-5build2 \
    liblzma-dev=5.6.1+really5.4.5-1ubuntu0.3 \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /build

# Install Apycula v0.32 (Required by NextPNR for gowin_bba)
# An apt package brings an older numpy, which pip cannot remove. With
# --ignore-installed, pip puts the fixed version in /usr/local, which has priority.
RUN pip3 install --break-system-packages --no-deps --ignore-installed ${PYTHON_PACKAGES}

# Install Verible for Verilog/SystemVerilog Linting (Static Binary)
RUN wget https://github.com/chipsalliance/verible/releases/download/v0.0-4148-g1ea007ec/verible-v0.0-4148-g1ea007ec-linux-static-x86_64.tar.gz && \
    echo "5198d7980e5c8e039ad371fd963dfec375aacac1ea80cfa530804b945132ab10  verible-v0.0-4148-g1ea007ec-linux-static-x86_64.tar.gz" | sha256sum -c - && \
    tar -xvf verible-*.tar.gz && \
    cp -r verible-*/bin/* /usr/local/bin/ && \
    rm -rf verible-*

ENV PATH="/root/.local/bin:/usr/local/bin:${PATH}"

# Each source below has a fixed commit. For a tag, the build stops if the tag
# points to a different commit.

# Compile Yosys (static version v0.68)
RUN git clone --branch v0.68 https://github.com/YosysHQ/yosys.git && \
    cd yosys && \
    test "$(git rev-parse HEAD)" = 38e001a6ff74ca434bf4cc02c053f53619160ab0 && \
    git submodule update --init && \
    cmake -B build . && \
    cmake --build build -j$(nproc) && \
    cmake --install build

# Compile GHDL (static commit, 7.0.0-dev). The plugin for GHDL v6.1.0 does not
# compile with Yosys v0.68: change GHDL, the plugin and Yosys together.
RUN git clone https://github.com/ghdl/ghdl.git && \
    cd ghdl && \
    git checkout b6446f0f08246dd50b64d6ba12ffd0a4a5d6de3f && \
    ./configure --prefix=/usr/local --enable-synth --enable-libghdl && \
    make -j$(nproc) && \
    make install

# Compile ghdl-yosys-plugin (static commit)
RUN git clone https://github.com/ghdl/ghdl-yosys-plugin.git && \
    cd ghdl-yosys-plugin && \
    git checkout a45a8fbf19827cd9c4780b00cec9781ef9961293 && \
    make GHDL=ghdl YOSYS_CONFIG=yosys-config -j$(nproc) && \
    make install

# Compile nextpnr-himbaechel (static version nextpnr-0.10)
# PYTHONHASHSEED: without it, each build writes the chip database in another order.
RUN git clone --branch nextpnr-0.10 https://github.com/YosysHQ/nextpnr.git && \
    cd nextpnr && \
    test "$(git rev-parse HEAD)" = 84856bd6696e91e11a0974141a09458fb33f42b8 && \
    mkdir build && \
    cd build && \
    export PYTHONHASHSEED=0 && \
    cmake .. -DARCH="himbaechel" \
             -DHIMBAECHEL_UARCH="gowin" \
             -DGOWIN_BBA_EXECUTABLE=$(which gowin_bba) && \
    make -j$(nproc) && \
    make install

# ==============================================================================
# Stage 2: "runtime" - Lean image with only runtime dependencies
# ==============================================================================
FROM base AS runtime

ARG PYTHON_PACKAGES

ENV PATH="/root/.local/bin:${PATH}"

RUN apt-get update && apt-get install -y \
    libboost-program-options-dev=1.83.0.1ubuntu2 \
    libboost-filesystem-dev=1.83.0.1ubuntu2 \
    libboost-thread-dev=1.83.0.1ubuntu2 \
    libboost-iostreams-dev=1.83.0.1ubuntu2 \
    python3=3.12.3-0ubuntu2.1 \
    python3-pip=24.0+dfsg-1ubuntu1 \
    tcl=8.6.14build1 \
    make=4.3-4.1build2 \
    gnat=13.2ubuntu2 \
    iverilog=12.0-2build2 \
    && rm -rf /var/lib/apt/lists/*

# Re-install Apycula in runtime stage
RUN pip3 install --break-system-packages --no-deps ${PYTHON_PACKAGES}

COPY --from=builder /usr/local/bin/yosys* /usr/local/bin/
COPY --from=builder /usr/local/bin/nextpnr-himbaechel /usr/local/bin/
COPY --from=builder /usr/local/bin/gowin_pack /usr/local/bin/
COPY --from=builder /usr/local/bin/ghdl* /usr/local/bin/
COPY --from=builder /usr/local/bin/verible* /usr/local/bin/
COPY --from=builder /usr/local/lib/ghdl/ /usr/local/lib/ghdl/
COPY --from=builder /usr/local/share/yosys/ /usr/local/share/yosys/
COPY --from=builder /usr/local/share/nextpnr/ /usr/local/share/nextpnr/

COPY --from=builder /usr/local/lib/libghdl* /usr/local/lib/
COPY --from=builder /usr/local/share/yosys/plugins/ghdl.so /usr/local/share/yosys/plugins/
RUN ldconfig

RUN (userdel -r ubuntu || true) && \
    groupadd -g 1000 painter && \
    useradd -u 1000 -g 1000 -m -s /bin/bash painter

WORKDIR /home/painter/canvas

# ==============================================================================
# Stage 3: "synthesis" - Copies project and runs Yosys
# ==============================================================================
FROM runtime AS synthesis

COPY . /home/painter/canvas

RUN make synth

# ==============================================================================
# Stage 4: "pnr" - Runs Place & Route
# ==============================================================================
FROM synthesis AS pnr

RUN make pnr

# ==============================================================================
# Stage 5: "packing" - Generates the bitstream
# ==============================================================================
FROM pnr AS packing

RUN make pack