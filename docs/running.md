# Running FONCIER

The server side runs in Docker. The desktop clients run on your machine.

| Part | Where it runs | Built from |
|---|---|---|
| Database (PostgreSQL 11, PostGIS) | `database` container | `database/` |
| Application server (Payara 5, JDK 8) | `server` container | `services-ear/`, `desktop-web-start/` |
| Registry Desktop | your machine | `swing-desktop/` |
| Admin | your machine | `swing-admin/` |
| Bulk Operations | your machine | `swing-bulk-operations/` |

**This is a development setup.** The database has no password, the server uses
the development keystores and default passwords, and the ports are open to this
machine only. Do not use it in production.

## Prerequisites

- Everything needed to build (see the [README](../README.md)), including JDK 8
- Docker with Compose v2
- About 4 GB of free disk space for images and data
- A graphical session for the desktop clients

The server container uses the public image `mcdowella/sola-registry-server`,
which provides Payara already configured with the database connection and
security realms. It is a third-party image and is not built from this
repository.

## 1. Build

```sh
./dev-shell.sh                                    # PowerShell: .\dev-shell.ps1
mvn clean package -DskipTests -P Runnable
```

`-P Runnable` puts each client's libraries next to its JAR.

## 2. Start the server

```sh
docker compose up -d --build
docker compose logs -f
```

The first start loads the database and test data, which takes from a minute to
many minutes depending on the disk. The server then starts and deploys the
applications. It is ready when this returns `200`:

```sh
curl -s -o /dev/null -w '%{http_code}\n' \
  'http://localhost:8080/sola/webservices/search-service?wsdl'
```

The load script ends with `1 SQL error(s)`: `database.sql` also runs a query for
PostgreSQL 9.1 and older, which fails on newer versions. That is expected.

| URL | What |
|---|---|
| http://localhost:8080/sola/ | Java Web Start page |
| http://localhost:8080/sola/webservices/ | Web services |
| https://localhost:4848 | Payara administration console |

## 3. Run the desktop clients

In the project shell (JDK 8), from the repository root:

```sh
java -jar swing-desktop/target/sola-desktop.jar                       # Registry Desktop
java -jar swing-admin/target/sola-desktop-admin-1503a.jar             # Admin
java -jar swing-bulk-operations/target/sola-bulk-operations.jar       # Bulk Operations
```

Sign in with user `test`, password `test` (from the test data).

The clients keep settings, logs and a document cache in `~/sola`.

The **Orthophoto** map layer expects a GeoServer, which is not part of this
setup.

## Using other ports

If something else uses port 8080, 8181 or 4848, choose others when starting:

```sh
FONCIER_HTTP_PORT=18080 FONCIER_HTTPS_PORT=18181 FONCIER_ADMIN_PORT=14848 \
  docker compose up -d
```

The clients look for the server on `localhost:8080`. To point them elsewhere,
pass all the service addresses (bash or zsh):

```sh
base=http://localhost:18080/sola/webservices
opts=()
for s in CASE_MANAGEMENT_SERVICE:casemanagement REFERENCE_DATA_SERVICE:referencedata \
         ADMIN_SERVICE:admin CADASTRE_SERVICE:cadastre SEARCH_SERVICE:search \
         DIGITAL_ARCHIVE:digitalarchive SPATIAL_SERVICE:spatial \
         ADMINISTRATIVE_SERVICE:administrative FILE_STREAMING_SERVICE:filestreaming; do
  opts+=("-Djnlp.SOLA_WS_${s%:*}_URL=$base/${s#*:}-service?wsdl")
done
java "${opts[@]}" -jar swing-desktop/target/sola-desktop.jar
```

## Java Web Start

The page at `/sola/` offers the clients as Web Start applications. This needs a
`javaws` launcher (Oracle JDK 8 or OpenWebStart); OpenJDK does not include one.
Launching through Web Start has **not** been tested. The JARs are signed with a
self-signed development certificate, so expect security warnings or a refusal.

## Day-to-day commands

```sh
docker compose ps                     # state
docker compose logs -f server         # server log
docker compose stop                   # stop, keep the data
docker compose down -v                # remove containers AND the database
```

After rebuilding the server code, recreate the server so that it deploys the new
files:

```sh
docker compose up -d --force-recreate server
```

The database is only loaded when its volume is empty. After changing scripts in
`database/`, run `docker compose down -v`, then `docker compose up -d --build`.
This deletes all data in it.

## Troubleshooting

| Symptom | Cause |
|---|---|
| `bind source path does not exist` | Build the project first (step 1) |
| `port is already allocated` | See [Using other ports](#using-other-ports) |
| Server restarts again and again, log shows `waiting ... for database:5432` | The database container is not running: `docker compose ps -a` |
| `SEVERE` lines about certificates in the server log | Expired certificates in the image's trust store; the services still work |

## Not included

The web-based admin application (`/sola/admin`) is not among these projects.
