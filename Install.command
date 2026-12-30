#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
if [[ $(uname -m) != arm64 || $(sw_vers -productVersion | cut -d. -f1) -lt 14 ]]; then
    echo "Requires Apple silicon with macOS 14 or later." >&2
    exit 1
fi
if ! xcode-select -p >/dev/null 2>&1; then
    echo "The Apple Command Line Tools must already be installed." >&2
    exit 1
fi
echo "Building and checking AmberBar locally…"
./script/test.sh
./script/icon.sh
./script/service.sh
./script/app.sh
bash Tests/InstallTests.sh
bash Tests/RemovalTests.sh
if [[ ${1:-} == --check ]]; then
    ./script/install.sh --check
    exit
fi
./script/install.sh
