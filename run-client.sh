#!/usr/bin/env bash
# Starts a desktop client from the build output, without Web Start.
#
#   ./run-client.sh [desktop|admin|bulk] [server-url]
#
# The default is the desktop client against http://localhost:8080.
# Build first: mvn clean package -DskipTests -P Runnable
set -eu

root=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
app=${1:-desktop}
server=${2:-http://localhost:8080}

case $app in
desktop) jars=("$root"/swing-desktop/target/sola-desktop-[0-9]*.jar) ;;
admin) jars=("$root"/swing-admin/target/sola-desktop-admin-*.jar) ;;
bulk) jars=("$root"/swing-bulk-operations/target/sola-bulk-operations.jar) ;;
*)
    echo "usage: ${0##*/} [desktop|admin|bulk] [server-url]" >&2
    exit 2
    ;;
esac
jar=${jars[0]}

if [ ! -f "$jar" ] || [ ! -d "$(dirname "$jar")/lib" ]; then
    echo "run-client: not built. Run: mvn clean package -DskipTests -P Runnable" >&2
    exit 1
fi

opts=()
for service in CASE_MANAGEMENT_SERVICE:casemanagement REFERENCE_DATA_SERVICE:referencedata \
    ADMIN_SERVICE:admin CADASTRE_SERVICE:cadastre SEARCH_SERVICE:search \
    DIGITAL_ARCHIVE:digitalarchive SPATIAL_SERVICE:spatial \
    ADMINISTRATIVE_SERVICE:administrative FILE_STREAMING_SERVICE:filestreaming; do
    opts+=("-Djnlp.SOLA_WS_${service%:*}_URL=${server%/}/sola/webservices/${service#*:}-service?wsdl")
done

# dev-shell.sh selects the JDK
exec "$root/dev-shell.sh" java "${opts[@]}" -jar "$jar"
