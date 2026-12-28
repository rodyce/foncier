# Run by the Payara image's entrypoint before the server starts. Metro in Payara
# takes the private key for web service security from the domain key store.
# The key comes from keys/server/, mounted at run time: it is not in the image.
(
    source=/opt/foncier/keys/keystore.jks
    target=${PAYARA_DIR}/glassfish/domains/${DOMAIN_NAME}/config/keystore.p12
    alias=xws-security-server
    keytool -delete -keystore "$target" -storepass changeit -alias "$alias" >/dev/null 2>&1
    keytool -importkeystore -noprompt -srckeystore "$source" -srcstorepass changeit \
        -srcalias "$alias" -destalias "$alias" \
        -destkeystore "$target" -deststorepass changeit
) || { echo "Could not load the server key from keys/server/keystore.jks" >&2; exit 1; }
