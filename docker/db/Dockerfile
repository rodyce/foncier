# The test data is unpacked in a separate stage: the database image's own
# package sources are out of date and cannot install 7-Zip.
FROM alpine:3.20 AS testdata
RUN apk add --no-cache p7zip
COPY database/data/waiheke.7z /tmp/
RUN 7z e -y -o/data /tmp/waiheke.7z

# PostgreSQL with PostGIS, loaded from database/ the first time it starts
FROM postgis/postgis:17-3.5
COPY database/database.sql /opt/sola-db/
COPY database/schema /opt/sola-db/schema
COPY database/config /opt/sola-db/config
COPY --from=testdata /data /opt/sola-db/data
COPY docker/db/load-sola.sh /docker-entrypoint-initdb.d/zz-load-sola.sh
RUN chmod 755 /docker-entrypoint-initdb.d/zz-load-sola.sh
