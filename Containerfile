# syntax=docker/dockerfile:1.7

# Build context: helper scripts and files are mounted only during the build.
FROM scratch AS ctx
COPY build_files/ /
COPY system_files/ /system_files/

# NVIDIA modern cards (Turing and newer) by default.
# For Maxwell/Pascal/Volta, override BASE_IMAGE with:
# ghcr.io/ublue-os/bazzite-nvidia:stable
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable
FROM ${BASE_IMAGE}

ARG DWMTUDOR_REPO=https://github.com/tudorioan1/dwm-tudor.git
ARG DWMTUDOR_REF=main
ENV DWMTUDOR_REPO=${DWMTUDOR_REPO} \
    DWMTUDOR_REF=${DWMTUDOR_REF}

RUN --mount=type=bind,from=ctx,source=/,target=/ctx \
    --mount=type=cache,dst=/var/cache \
    --mount=type=cache,dst=/var/log \
    --mount=type=tmpfs,dst=/tmp \
    /ctx/build.sh

RUN bootc container lint
