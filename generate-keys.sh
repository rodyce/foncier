#!/usr/bin/env bash
# Creates the development keys for this checkout, under keys/ (never committed):
#
#   keys/server/keystore.jks   the server's private key (web service encryption)
#   keys/client/cacerts.jks    the matching certificate, built into the clients
#
#   ./generate-keys.sh          create them if they are missing
#   ./generate-keys.sh --force  replace them; then rebuild and recreate the server
#
# It also turns on the Git pre-commit hook that keeps keys out of the repository.
set -eu

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
server="$root/keys/server/keystore.jks"
client="$root/keys/client/cacerts.jks"
# The build and the server expect these two values
alias=xws-security-server
password=changeit

if git -C "$root" rev-parse --git-dir >/dev/null 2>&1 &&
    [ -z "$(git -C "$root" config --get core.hooksPath || true)" ]; then
    git -C "$root" config core.hooksPath .githooks
    echo "generate-keys: enabled the Git hooks in .githooks"
fi

force=no
case ${1:-} in
--force) force=yes ;;
"") ;;
*) echo "usage: ${0##*/} [--force]" >&2; exit 2 ;;
esac

if [ "$force" = no ] && [ -f "$server" ] && [ -f "$client" ]; then
    exit 0
fi

keytool=keytool
[ -n "${JAVA_HOME:-}" ] && keytool="$JAVA_HOME/bin/keytool"
command -v "$keytool" >/dev/null 2>&1 || {
    echo "generate-keys: keytool not found; set JAVA_HOME to a JDK" >&2
    exit 1
}

# Both are replaced together, so that they always match
rm -f "$server" "$client"
mkdir -p "$root/keys/server" "$root/keys/client"
chmod 700 "$root/keys"
certificate=$(mktemp)
trap 'rm -f "$certificate"' EXIT

"$keytool" -genkeypair -keystore "$server" -storetype JKS -storepass "$password" -keypass "$password" \
    -alias "$alias" -keyalg RSA -keysize 3072 -sigalg SHA256withRSA -validity 825 \
    -dname "CN=localhost, O=Foncier development" >/dev/null 2>&1
"$keytool" -exportcert -keystore "$server" -storepass "$password" -alias "$alias" \
    -file "$certificate" >/dev/null 2>&1
"$keytool" -importcert -noprompt -keystore "$client" -storetype JKS -storepass "$password" \
    -alias "$alias" -file "$certificate" >/dev/null 2>&1

# The server container runs as another user and must read its key store. The
# keys/ directory itself is closed to other users of this machine.
chmod 644 "$server" "$client"
echo "generate-keys: created keys/server/keystore.jks and keys/client/cacerts.jks"
