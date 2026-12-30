set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
swift_flags=(-whole-module-optimization -target arm64-apple-macosx14.0 -module-cache-path "$PWD/.build/modules" -swift-version 5)
c_flags=(-target arm64-apple-macosx14.0 -Wall -Wextra -Werror -O2)
