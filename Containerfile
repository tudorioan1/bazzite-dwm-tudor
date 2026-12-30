# syntax=docker/dockerfile:1.7

# Base image argument must be declared before the first FROM
ARG BASE_IMAGE=ghcr.io/ublue-os/bazzite-nvidia-open:stable

# Build context containing helper scripts and configuration
FROM scratch AS ctx

COPY build_files/ /
COPY system_files/ /system_files/

# Final Bazzite image
FROM ${BASE_IMAGE} AS final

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
