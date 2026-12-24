#!/usr/bin/env bash
# Build helper for TimeQuestProbe.
#
# Nothing here runs automatically. It exists so the experiment is reproducible and the
# exact commands are recorded. A device run still requires the owner's iPhone, a signing
# team, and an approved (or development) Family Controls capability.
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$PROJECT_DIR"

TEAM="${DEVELOPMENT_TEAM:-}"
if [[ -z "$TEAM" ]]; then
  echo "DEVELOPMENT_TEAM is empty. Export your 10-character team id:"
  echo "  export DEVELOPMENT_TEAM=ABCDE12345"
  exit 2
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "xcodegen not found. Install it (brew install xcodegen) or create the project"
  echo "manually as described in README.md."
  exit 3
fi

xcodegen generate --spec project.yml

echo "--- typecheck against the iOS SDK (no signing required) ---"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"
swiftc -typecheck -sdk "$SDK" -target arm64-apple-ios17.0 \
  Sources/App.swift Sources/SharedProbeSelection.swift
swiftc -typecheck -sdk "$SDK" -target arm64-apple-ios17.0 \
  Sources/MonitorExtension.swift Sources/SharedProbeSelection.swift

echo "--- build for a connected device ---"
xcodebuild \
  -project TimeQuestProbe.xcodeproj \
  -scheme TimeQuestProbe \
  -destination 'generic/platform=iOS' \
  -allowProvisioningUpdates \
  DEVELOPMENT_TEAM="$TEAM" \
  build

echo
echo "Next: open Xcode, select the TimeQuestProbe scheme, choose the connected iPhone, Run."
echo "Then follow README.md, section 'Сценарий 2 — Screen Time (приоритет)'."
