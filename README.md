# FONCIER

FONCIER is a land administration system based on
[SOLA](https://github.com/SOLA-FAO) (Solutions for Open Land Administration) from
FAO. It brings the SOLA repositories together in one Maven multi-module
repository. See [docs/directory-layout.md](docs/directory-layout.md) for the
layout.

Contents:
[Quick start](#quick-start) ·
[Building from scratch](#building-from-scratch) ·
[Running the server](#running-the-server) ·
[Database](#database) ·
[Running the clients](#running-the-clients) ·
[Troubleshooting](#troubleshooting)

## Quick start

With [the prerequisites](#1-prerequisites) installed, from the repository root:

```sh
./dev-shell.sh mvn clean package -DskipTests -P Runnable   # build
docker compose up -d --build                               # database and server
./run-client.sh desktop                                    # sign in: test / test
```

On Windows use `.\dev-shell.ps1` (with `'-DskipTests'` quoted) and `.\run-client.ps1`.
The server needs a few minutes on its first start.

## Building from scratch

### 1. Prerequisites

| Requirement | Notes |
|---|---|
| **JDK 8** | Required. The build uses `tools.jar` and the endorsed-API mechanism, both removed in later JDKs. The build stops with a message on any other version. |
| **Maven 3** | Tested with Maven 3.10.2 |
| **Git** | To clone the repository |
| **Internet access** | For dependencies and container images |
| **Docker with Compose v2** | To run the server; not needed to build. About 4 GB of free disk |
| **OpenWebStart** | Only to launch the clients [through Web Start](#option-b-openwebstart) |

No database or application server is needed to compile and package.

Install JDK 8 and Maven:

```sh
# Arch / CachyOS
sudo pacman -S jdk8-openjdk maven git
# Debian / Ubuntu (if your release still packages JDK 8)
sudo apt install openjdk-8-jdk maven git
```

On other systems, use a JDK 8 build such as Eclipse Temurin.

### 2. Select JDK 8 (before building)

**`JAVA_HOME` must point to JDK 8 before you run any Maven command** in the steps
below. Use either the project shell or set it yourself.

#### Option A: the project shell (recommended)

It finds a JDK 8, sets `JAVA_HOME` and `PATH`, and opens a new shell in the
repository root with a `(foncier)` prompt. Your own settings are not changed;
type `exit` to leave.

```sh
./dev-shell.sh                  # bash or zsh (Linux, macOS)
```

```powershell
.\dev-shell.ps1                 # PowerShell (Windows)
```

If PowerShell refuses to run the script, use
`powershell -ExecutionPolicy Bypass -File .\dev-shell.ps1`.

To run a single command without opening a shell:

```sh
./dev-shell.sh mvn clean package -DskipTests
```

```powershell
.\dev-shell.ps1 mvn clean package '-DskipTests'
```

If no JDK 8 is found, or you want a particular one, set `FONCIER_JDK8` to its
directory. `FONCIER_SHELL=bash` or `zsh` overrides your default shell.

#### Option B: set `JAVA_HOME` yourself

```sh
# bash or zsh; adjust the path to your installation
export JAVA_HOME=/usr/lib/jvm/java-8-openjdk
export PATH="$JAVA_HOME/bin:$PATH"
```

```powershell
# PowerShell; adjust the path to your installation
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-8.0.442.6-hotspot'
$env:PATH = "$env:JAVA_HOME\bin;$env:PATH"
```

#### Check

```sh
mvn -version                    # must report "Java version: 1.8"
```

### 3. Check your Maven settings

No special `~/.m2/settings.xml` is needed; all repositories are declared in
`pom.xml`. A mirror in your settings overrides them, so check any `<mirror>`
entries:

- Do not mirror a repository to `https://jboss.org`. That is the JBoss web site,
  not a Maven repository. Maven saves its HTML pages as `.jar` files.
- If you built SOLA on this machine before, the cache may already hold such
  files. The symptom is `error in opening zip file`. This lists them:

  ```sh
  find ~/.m2/repository -name '*.jar' -size +0 \
    -exec sh -c 'unzip -tqq "$1" >/dev/null 2>&1 || echo "$1"' _ {} \;
  ```

  Delete the directory containing each listed file, then build again. Maven does
  not replace a file it has already cached.

### 4. Build

With JDK 8 selected (step 2), from the repository root:

```sh
git clone <repository-url> FONCIER   # or use your existing copy
cd FONCIER
mvn clean package -DskipTests
```

In PowerShell, quote arguments that start with `-D`, as in `'-DskipTests'`.

The first build downloads all dependencies and takes a while. Add `-P Runnable`
if you want to [run the clients](#running-the-clients): it puts each client's
libraries in `target/lib/`.

The `desktop-web-start` module signs every client JAR. On the first build it
creates a self-signed development certificate in
`desktop-web-start/dev-keystore.jks` (not tracked by Git). To skip the module
while developing:

```sh
mvn clean package -DskipTests -pl '!:sola-desktop-web-start'
```

The server setup needs its WAR, so build it at least once.

Use `mvn clean install -DskipTests` if you want the artifacts in `~/.m2`, for
example to build a single module on its own.

To build one module and everything it depends on:

```sh
mvn clean package -DskipTests -pl :sola-desktop -am
```

### 5. What gets built

| Output | Purpose |
|---|---|
| `services-ear/target/sola-services-ear.ear` | Server application (EJBs and web services) |
| `web-services/target/sola-web-services.war` | Web services, also inside the EAR |
| `web-services/target/wsdl/` | Generated WSDL, used to build `web-service-clients` |
| `desktop-web-start/target/sola-desktop-web-start.war` | Java Web Start distribution of the clients |
| `swing-desktop/target/`, `swing-admin/target/`, `swing-bulk-operations/target/` | Client JARs |

### 6. Tests

```sh
mvn test -Dmaven.test.failure.ignore=true -pl '!:sola-desktop-web-start'
```

Without `-Dmaven.test.failure.ignore=true` the build stops at the failure in
`messaging` and skips the modules that depend on it.

Last run (December 2026, no database or application server running): 59 tests,
1 failure, 3 errors, 10 skipped.

| Test | Result |
|---|---|
| `messaging`: `MessageUtilityTest.checkServiceMessagesExist` | Fails: the list of missing messages is not empty |
| `unit-tests`: `SourceEJBTest.testAddNew`, `testGetSourceById` | EJB access and transaction errors; these need a database |
| `swing-gis`: `AppTest.testGetMapDefinition` | Web service client error; needs a running server |

The causes given for the last two rows are inferred from the errors, not
confirmed by running the tests against a server. Integration tests (classes named
`*IT`, run by `mvn verify`) have not been tried.

Some tests write files under `~/sola`. Code under test reports some errors in
Swing dialogs, so a test can open a window and still pass. To suppress windows,
add `-DargLine=-Djava.awt.headless=true`.

### 7. Smoke test

With the [server running](#running-the-server), this checks login, reference
data, the map definition and map queries, business rule validation and the admin
services:

```sh
./smoke-test.sh                          # or: ./smoke-test.sh http://localhost:18080
```

## Running the server

| Part | Where it runs | Built from |
|---|---|---|
| Database (PostgreSQL 17, PostGIS 3.5) | `database` container | `database/` |
| Application server (Payara 5, JDK 8) | `server` container | `services-ear/`, `desktop-web-start/` |
| Registry Desktop, Admin, Bulk Operations | your machine | `swing-desktop/`, `swing-admin/`, `swing-bulk-operations/` |

**This is a development setup.** The database and server use default passwords
and development keystores, and the ports are open to this machine only. Do not
use it in production.

The server uses the public image `mcdowella/sola-registry-server`, which
provides Payara already configured with the database connection and security
realms. It is a third-party image and is not built from this repository.

[Build](#building-from-scratch) first, then:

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

The load script should end with `0 SQL error(s)`.

| URL | What |
|---|---|
| http://localhost:8080/sola/ | Web Start page |
| http://localhost:8080/sola/webservices/ | Web services |
| https://localhost:4848 | Payara administration console |

### Other ports

If something else uses port 8080, 8181 or 4848 (bash or zsh):

```sh
FONCIER_HTTP_PORT=18080 FONCIER_HTTPS_PORT=18181 FONCIER_ADMIN_PORT=14848 \
  docker compose up -d
```

In PowerShell, set `$env:FONCIER_HTTP_PORT` and the others first. Then give the
clients the new address, as shown below.

### Day-to-day commands

```sh
docker compose ps                     # state
docker compose logs -f server         # server log
docker compose stop                   # stop, keep the data
docker compose down -v                # remove containers AND the database
```

After rebuilding, make the server deploy the new files:

```sh
docker compose up -d --force-recreate server
```

The database is loaded only when its volume (`db17-data`) is empty. After changing scripts in
`database/`, run `docker compose down -v`, then `docker compose up -d --build`.
This deletes all data in it.

## Database

PostgreSQL 17 or newer with PostGIS 3. Nothing but the first, administrative
step needs more than an ordinary role:

| Step | Who | What |
|---|---|---|
| `database/database.sql` | Administrator | Creates the role `sola`, the database owned by it, and the `postgis` and `uuid-ossp` extensions. **Drops an existing database of that name.** |
| `database/schema`, `config`, test data | `sola` (not a superuser) | Creates and fills everything else |
| The running server | `sola` | Connects with its password (SCRAM) |

### Passwords

The defaults are for development. Set these before the first start, in the shell
or in a `.env` file next to `docker-compose.yml` (do not commit it):

| Variable | Default | Purpose |
|---|---|---|
| `FONCIER_DB_PASSWORD` | `foncier-dev` | Password of the role `sola`, used by the server |
| `FONCIER_DB_ADMIN_PASSWORD` | `foncier-dev-admin` | Password of the `postgres` superuser in the `database` container |
| `FONCIER_DB_HOST`, `FONCIER_DB_PORT` | `database`, `5432` | Where the server finds the database |
| `FONCIER_DB_SSLMODE` | `prefer` | TLS mode of the server's connections |
| `FONCIER_DB_SSLROOTCERT` | empty | CA certificate file, inside the `server` container |

The database name and role name are `sola`. Changing a password later does not
change it in an existing volume; use `ALTER ROLE`.

### Upgrading from the PostgreSQL 11 setup

PostgreSQL 17 cannot open a PostgreSQL 11 data directory, so the Compose volume
is now `db17-data` and is loaded afresh with the test data. The old volume
(`foncier_db-data`) is left as it is and its contents are **not** migrated.
Remove it with `docker volume rm foncier_db-data` when you no longer need it.

### Creating the database outside Docker

With `psql` 17 and 7-Zip installed:

```sh
cd database
./create_database.sh        # Windows: create_database.bat
```

Loading the test data takes many minutes, more over a slow network. The script
asks for the server, the `sola` role and its password, and, when creating the
database, the administrator. Answer `n` to "Create or replace the database?" if
the administrator has already done that step.

### Managed PostgreSQL services

The load was tested with a role that is not a superuser, against PostgreSQL in
a container. **It has not been tried on AWS RDS, Azure or Google Cloud.** The
notes below come from their documentation.

1. Create a PostgreSQL 17 instance that accepts connections from your machine
   and from the application server.
2. Allow the extensions:
   - **Azure Database for PostgreSQL (flexible server):** add `POSTGIS` and
     `UUID-OSSP` to the server parameter
     [`azure.extensions`](https://learn.microsoft.com/azure/postgresql/extensions/how-to-allow-extensions)
     first.
   - **AWS RDS** and **Google Cloud SQL:** nothing to do; create the database as
     the master user (RDS) or `postgres` (Cloud SQL), which may
     [create extensions](https://docs.cloud.google.com/sql/docs/postgres/extensions).
3. Run `create_database.sh` with that administrator, requiring TLS:

   ```sh
   cd database
   PGSSLMODE=require ./create_database.sh
   ```

4. Start only the server, pointed at the instance. The certificate authority
   file is the provider's; it is needed for `verify-full`, which also checks
   that you reach the right host.

   ```sh
   FONCIER_DB_HOST=your-instance.example.com FONCIER_DB_PASSWORD=... \
   FONCIER_DB_SSLMODE=require docker compose up -d --no-deps server
   ```

The script loads the test data, including the user `test`/`test`. For real use,
load the schema and configuration without it (`create_database.bat` can skip it)
and replace the users.

### TLS

The server image can use TLS. Its PostgreSQL JDBC driver (42.2.5) takes the
usual modes through `FONCIER_DB_SSLMODE`:

- `prefer` (default): TLS if the database offers it. The local `database`
  container does not.
- `require`: always TLS, without checking the certificate.
- `verify-ca` or `verify-full`: also check the certificate against
  `FONCIER_DB_SSLROOTCERT`. Mount the file into the `server` service, for
  example in a `docker-compose.override.yml`:

  ```yaml
  services:
    server:
      volumes:
        - ./db-ca.pem:/opt/foncier/db-ca.pem:ro
      environment:
        FONCIER_DB_SSLMODE: verify-full
        FONCIER_DB_SSLROOTCERT: /opt/foncier/db-ca.pem
  ```

RDS for PostgreSQL 15 and later
[rejects connections without TLS](https://docs.aws.amazon.com/AmazonRDS/latest/UserGuide/PostgreSQL.Concepts.General.SSL.html)
by default.

### Loading data as `sola`

Only a superuser can disable foreign key triggers. `SELECT fn_triggerall(false)`
therefore drops the foreign keys of the tables `sola` owns and disables their
triggers, and `SELECT fn_triggerall(true)` restores both, checking every row.
The load scripts and the consolidation functions use it. Run a data script that
contains `DISABLE TRIGGER ALL` between those two calls.

## Running the clients

Start the server first. Sign in with user `test`, password `test` (from the test
data). The clients keep settings, logs and a document cache in `~/sola`. The
**Orthophoto** map layer expects a GeoServer, which is not part of this setup.

| | Option A: desktop only | Option B: OpenWebStart |
|---|---|---|
| Needs | A build of this repository and JDK 8 | OpenWebStart and the server's address |
| Downloads from the server | Nothing but data | The application itself |
| Applications | Desktop, Admin, Bulk Operations | Desktop, Admin |

### Option A: desktop only

Build with `-P Runnable`, then:

```sh
./run-client.sh desktop        # or: admin, bulk
```

```powershell
.\run-client.ps1 desktop       # or: admin, bulk
```

For a server elsewhere or on another port, add its address:

```sh
./run-client.sh desktop http://localhost:18080
```

The script selects JDK 8 through `dev-shell` and tells the client where the web
services are. To copy a client to a machine without this repository, take its
JAR together with the `lib/` directory next to it, and start it with
`java -jar` on Java 8. It then connects to `localhost:8080`.

### Option B: OpenWebStart

[OpenWebStart](https://openwebstart.com/download/) replaces Java Web Start,
which newer Java versions no longer include.

#### Install OpenWebStart

These steps were written for version 1.14.1.

- **Debian or Ubuntu:** download the `.deb` from the download page, then

  ```sh
  sudo apt install ./OpenWebStart_linux_1_14_1.deb
  ```

- **Arch or CachyOS:** there is no official package. The community AUR package
  `openwebstart-bin` repackages it; review its `PKGBUILD` before installing.

  ```sh
  paru -S openwebstart-bin     # or: yay -S openwebstart-bin
  ```

- **Windows:** download and run the `.exe` installer.
- **macOS:** download the `.dmg` for your processor (Apple Silicon or Intel),
  open it and run the installer.

No separate Java is needed: OpenWebStart downloads a matching Java 8 (Eclipse
Temurin) on first launch.

Only the Debian package has been tested with this project. The AUR, Windows and
macOS routes have not.

#### Launch

Open the launch file's address with `javaws`:

```sh
javaws http://localhost:8080/sola/webstart/sola-desktop.jnlp
javaws http://localhost:8080/sola/webstart/sola-admin.jnlp
```

The Debian package installs it as `/opt/OpenWebStart/javaws` and links it into
the `PATH`. Or download the `.jnlp` file in a browser (the links are on
http://localhost:8080/sola/, which offers the `-test` variants on localhost) and
open it with OpenWebStart. The launch file takes the service addresses from the
address it was downloaded from, so other ports need no extra settings.

On the first launch:

1. It downloads Java 8 and the application, which takes a few minutes.
2. It warns that the signature cannot be verified, because the certificate is
   self-signed. Check that the publisher is **Foncier development**, tick
   **Always trust content from this publisher** and choose **Run**. Without the
   tick you may be asked twice.
3. It offers to create shortcuts.
4. The login window appears.

To clear downloaded applications, for example after rebuilding:

```sh
javaws -Xclearcache
```

`itw-settings`, installed with OpenWebStart, manages the Java versions, the
cache and trusted certificates.

#### Using your own certificate

For anything beyond development, sign with a certificate from a certificate
authority and keep it out of Git:

```sh
mvn clean package -DskipTests \
  -Dwebstart.codesigning.keystore=/path/to/keystore.jks \
  -Dwebstart.codesigning.alias=your-alias \
  -Dwebstart.codesigning.storepass=... -Dwebstart.codesigning.keypass=...
```

The development certificate is valid for three years. Delete
`desktop-web-start/dev-keystore.jks` to create a new one.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Build fails: `error in opening zip file` | A broken download in `~/.m2`, see [step 3](#3-check-your-maven-settings) |
| `bind source path does not exist` | Build the project first |
| `port is already allocated` | See [Other ports](#other-ports) |
| Server restarts again and again, log shows `waiting ... for database:5432` | The database container is not running: `docker compose ps -a` |
| `SEVERE` lines about certificates in the server log | Expired certificates in the image's trust store; the services still work |
| `run-client: not built` | Build with `-P Runnable` |
| Web Start shows an old version | `javaws -Xclearcache` |
| Web Start: `404` for `xbean.jar` in the log | Harmless; nothing lists or needs that file |

The web-based admin application (`/sola/admin`) is not among these projects.

## Security notes

The repository contains the development keystores and passwords that the web
services inherited from SOLA (the `*.jks` files). Replace them before any
production use.

## Licence

Licence headers in the source follow `licenses/BSD3-lic.txt`.
