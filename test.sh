#!/bin/bash
# Builds the app's sources (without main.swift) together with Tests/*.swift and runs them.
# Exits non-zero when any check fails.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
SOURCES=$(ls Sources/*.swift | grep -v '/main.swift$')
swiftc -swift-version 5 -target arm64-apple-macos15 -o build/AgentshadeTests $SOURCES Tests/*.swift
build/AgentshadeTests
