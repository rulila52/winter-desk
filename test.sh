#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
xcrun swiftc -swift-version 5 -parse-as-library WinterDeskModel.swift CompactStatusIcon.swift CompactStatusIconTests.swift ModelTests.swift -o build/model-tests
./build/model-tests
