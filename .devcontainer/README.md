# Building and packaging in a devcontainer

With Docker and the VS Code Dev Containers extension installed, open this
repository and run **Dev Containers: Reopen in Container**. The container uses
Debian 13 (trixie), installs the build dependencies from `debian/control`, and
runs as a non-root user. No development packages are installed on the host.
Rebuild the container after changing `debian/control`.

Run the following commands from the repository root in the container terminal.

## Development build

Configure and build QLC+ 4 in a dedicated directory:

```sh
cmake -S . -B build-container-v4 -Dqmlui=OFF
cmake --build build-container-v4 --parallel
```

For QLC+ 5, use a separate build directory:

```sh
cmake -S . -B build-container-v5 -Dqmlui=ON
cmake --build build-container-v5 --parallel
```

These `build-container-*` directories are ignored by Git. Do not configure
with `cmake .` from the repository root: it generates CMake files throughout
the source tree. Avoid reusing a build directory configured on the host, since
its cached paths and dependencies may not be valid inside the container.

## Debian packages

To package either flavour:

```sh
dpkg-checkbuilddeps
./create-deb.sh v4
# Or: ./create-deb.sh v5
```

Packaging uses `obj-x86_64-linux-gnu` (or the equivalent directory for your
architecture), not the existing host `build/` directory. If the packaging
directory was previously used on the host, run `fakeroot debian/rules clean`
inside the container before building.

`dpkg-buildpackage` writes its output to the parent of the repository, which
is not bind-mounted by the default devcontainer configuration. Copy the
packages into the mounted repository before removing or rebuilding the
container:

```sh
mkdir -p build-deb/packages
cp ../*.deb build-deb/packages/
```

The resulting packages target the container's Debian release and native
architecture. For Raspberry Pi Debian 12 arm64 packages, use
`create-deb-arm64.sh` on the host instead.

Install the application and data packages together with `sudo apt install`
and their local `.deb` paths. Version `4.14.5-1` declares the file ownership
transitions from older Debian packages; do not use `--force-overwrite` to
work around an upgrade conflict.

Test both unpack orders against isolated old-layout package fixtures:

```sh
fakeroot python3 debian/tests/test-package-upgrade.py \
    build-deb/packages/qlcplus_4.14.5-1_amd64.deb \
    build-deb/packages/qlcplus-data_4.14.5-1_all.deb
```
