#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
if [[ -x build/FinderProgress && build/FinderProgress -nt main.swift && build/FinderProgress -nt Job.swift && build/FinderProgress -nt build.sh ]]; then exit 0; fi
export TMPDIR="$PWD/build/"
export CLANG_MODULE_CACHE_PATH="$PWD/build/cache"
for arch in arm64 x86_64; do
    xcrun swiftc -target "${arch}-apple-macosx14.0" Job.swift main.swift -o "build/$arch"
done
xcrun lipo -create build/arm64 build/x86_64 -output build/FinderProgress
codesign --force --sign - build/FinderProgress
