#!/bin/bash
# Builds the app's sources (without main.swift) together with Tests/*.swift and runs them.
# Then checks that the badges in README.md and on the website, and the version on the press page, match
# tools/badges.swift, and that the press kit zip matches the press page.
# Exits non-zero when any check fails.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
SOURCES=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -swift-version 5 -target arm64-apple-macos15 -o build/AgentshadeTests $SOURCES Tests/*.swift
build/AgentshadeTests
swift tools/badges.swift --check
tools/press-kit.sh --check
