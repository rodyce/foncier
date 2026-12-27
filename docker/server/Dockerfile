# Payara 7 with the PostgreSQL JDBC driver and the SOLA database pool and realm
FROM payara/server-full:7.2026.12

ADD --chown=payara:payara https://repo.maven.apache.org/maven2/org/postgresql/postgresql/42.7.15/postgresql-42.7.15.jar /opt/payara/appserver/glassfish/domains/domain1/lib/postgresql.jar
RUN echo "9776fca62dfc84f312d5c1aff9791f6f3cf56d518a8eca4a3a8dca7a95ef8881  /opt/payara/appserver/glassfish/domains/domain1/lib/postgresql.jar" | sha256sum -c

COPY --chown=payara:payara docker/server/post-boot-commands.asadmin /opt/payara/config/post-boot-commands.asadmin

# Metro in Payara takes the server's private key from the domain key store, not
# from the one named in the WSIT files, so add SOLA's key there.
# This is SOLA's development key (1024 bit, expired): replace it for real use.
COPY web-services/src/main/java/META-INF/keystore.jks /tmp/sola-keystore.jks
RUN keytool -importkeystore -noprompt -srckeystore /tmp/sola-keystore.jks -srcstorepass changeit \
      -srcalias xws-security-server -destalias xws-security-server \
      -destkeystore /opt/payara/appserver/glassfish/domains/domain1/config/keystore.p12 -deststorepass changeit
