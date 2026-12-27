#!/usr/bin/env bash
# Checks a running server loaded with the test data.
#
#   ./smoke-test.sh [server-url]      default: http://localhost:8080
set -eu
cd "$(dirname "${BASH_SOURCE[0]}")"
exec ./dev-shell.sh mvn -q clean package -DskipTests -Dsmoke.skip=false \
    "-Dsmoke.server=${1:-http://localhost:8080}"
