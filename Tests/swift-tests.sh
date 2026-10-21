#!/bin/sh
# Test delle parti senza interfaccia (regole di navigazione, routine, statistiche).
# Si compilano per il Mac con swiftc: niente simulatore, pochi secondi.
#   sh Tests/swift-tests.sh
set -e
cd "$(dirname "$0")/.."
OUT="${TMPDIR:-/tmp}/lume-swift-tests"
xcrun swiftc -o "$OUT" \
    App/Platform.swift App/Rules.swift \
    App/Routines/Routine.swift App/Usage/UsageMath.swift \
    Tests/Swift/*.swift
"$OUT"
