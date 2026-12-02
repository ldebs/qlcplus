FROM debian:trixie

COPY debian/control /tmp/qlcplus-build-deps/debian/control

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        build-essential ca-certificates cmake fakeroot git sudo \
    && DEBIAN_FRONTEND=noninteractive apt-get build-dep -y --no-install-recommends \
        /tmp/qlcplus-build-deps \
    && rm -rf /var/lib/apt/lists /tmp/qlcplus-build-deps \
    && useradd --create-home --shell /bin/bash -u 1000 -g 1000 vscode \
    && echo 'vscode ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode

USER vscode
