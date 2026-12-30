# FONCIER

FONCIER is a land administration system based on
[SOLA](https://github.com/SOLA-FAO) (Solutions for Open Land Administration) from
FAO. It brings the SOLA repositories together in one Maven multi-module
repository. See [docs/directory-layout.md](docs/directory-layout.md) for the
layout.

Contents:
[Quick start](#quick-start) ·
[Tested configurations](#tested-configurations) ·
[Building from scratch](#building-from-scratch) ·
[Keys and certificates](#keys-and-certificates) ·
[Running the server](#running-the-server) ·
[Database](#database) ·
[Running the clients](#running-the-clients) ·
[Troubleshooting](#troubleshooting)

> **Runs on Java 21, Payara 7 and PostgreSQL 17.** The last Java 8, Payara 5 and
> PostgreSQL 11 state is on the `release/1503a-java8` branch.

## Quick start

With [the prerequisites](#1-prerequisites) installed, from the repository root:

```sh
./dev-shell.sh mvn clean package -DskipTests -P Runnable   # build
docker compose up -d --build                               # database and server
./run-client.sh desktop                                    # sign in: test / test
```

On Windows use `.\dev-shell.ps1` (with `'-DskipTests'` quoted) and `.\run-client.ps1`.
The first command also creates the [development keys](#keys-and-certificates).
The server needs a few minutes on its first start.

## Tested configurations

One configuration works on all of these, with no per-system changes. **Ubuntu
26.04 is recommended**; 24.04, still supported by Ubuntu, works as well.

| System | Maven (from `apt`) | JDK (from `apt`) | Result |
|---|---|---|---|
| Ubuntu 26.04 LTS | 3.9.12 | 25 | Passed |
| Ubuntu 26.04 LTS | 3.9.12 | 21 | Passed |
| Ubuntu 24.04 LTS | 3.8.7 | 25 | Passed |
| Ubuntu 24.04 LTS | 3.8.7 | 21 | Passed |
| CachyOS (Arch) | 3.10.2 | 27 | Full build passed; the other checks were not repeated |

"Passed" for the Ubuntu rows (December 2026) means: unit tests (42 run, no
failures, 7 ignored in the source), a full build, the smoke test, the business
rule check (7 rules raise errors, as they do everywhere), sign-in to Desktop
(including the map), Admin and Bulk Operations, and sign-in to Desktop and Admin
through OpenWebStart 1.14.1.

The Ubuntu runs used Ubuntu container images with a virtual display, and the
database and server containers ran on an Arch-based host. Installing Docker on
Ubuntu, and a real Ubuntu desktop session, have not been tested.

**Windows client with the server in WSL** has also been confirmed by hand
(December 2026): the server and database in Docker inside WSL, and the desktop
client on Windows, started with OpenWebStart from `http://localhost:8080`. It is
smoother than running the client inside WSL, and the reports find the fonts they
were designed with.

### Why the WSDL plugin is pinned

`jaxws-maven-plugin` 4.0.4 and 4.0.5 cannot run on Maven 3.8.7, which Ubuntu
24.04 ships. The build stops at `wsgen` with:

```
An API incompatibility was encountered while executing
com.sun.xml.ws:jaxws-maven-plugin:4.0.5:wsgen: java.lang.NoSuchMethodError:
'java.nio.file.Path org.eclipse.aether.artifact.Artifact.getPath()'
```

The JDK is not the cause. The plugin is therefore pinned to 4.0.3
(`jaxws.plugin.version` in `pom.xml`), which works with every Maven above. The
WSDL and XSD files it generates are the same as those of 4.0.5, apart from a
comment naming the generator's version. Do not raise the version without
building with Maven 3.8.7.

## Building from scratch

### 1. Prerequisites

| Requirement | Notes |
|---|---|
| **JDK 21 or later** | Tested with 21 and 25. Everything is compiled for Java 21, which the server runs. |
| **Maven 3.8.7 or later** | Tested with 3.8.7, 3.9.12 and 3.10.2. The build refuses older versions. |
| **Git** | To clone the repository |
| **Internet access** | For dependencies and container images |
| **Docker with Compose v2** | To run the server; not needed to build. About 4 GB of free disk |
| **OpenWebStart** | Only to launch the clients [through Web Start](#option-b-openwebstart) |

No database or application server is needed to compile and package.

Install a JDK and Maven:

```sh
# Arch / CachyOS
sudo pacman -S jdk21-openjdk maven git
# Ubuntu 24.04 and 26.04 (openjdk-25-jdk also works)
sudo apt install openjdk-21-jdk maven git
```

On other systems, use a JDK 21 build such as Eclipse Temurin.

### 2. Select the JDK (before building)

**`JAVA_HOME` must point to JDK 21 or later before you run any Maven command.**
The project shell does this for you:

```sh
./dev-shell.sh                  # bash or zsh; or: ./dev-shell.sh mvn ...
```

```powershell
.\dev-shell.ps1                 # PowerShell
```

It prefers JDK 21, sets `JAVA_HOME` and `PATH`, creates the
[development keys](#keys-and-certificates) if they are missing, and opens a
shell with a `(foncier)` prompt. Set `FONCIER_JDK` to choose a particular installation, or
set `JAVA_HOME` yourself.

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

With the JDK selected (step 2), from the repository root:

```sh
./generate-keys.sh      # Windows: .\generate-keys.ps1. The project shell does this.
git clone <repository-url> FONCIER   # or use your existing copy
cd FONCIER
mvn clean package -DskipTests
```

In PowerShell, quote arguments that start with `-D`, as in `'-DskipTests'`.

The first build downloads all dependencies and takes a while. Add `-P Runnable`
if you want to [run the clients](#running-the-clients): it puts each client's
libraries in `target/lib/`.

The `desktop-web-start` module signs every client JAR, with a self-signed
certificate created on the first build. To skip the module while developing:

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
SOLA_OPTS=SkipIntTests mvn test -pl '!:sola-desktop-web-start'
```

`SOLA_OPTS=SkipIntTests` switches off a map test that needs a server on
`localhost:8080` (the smoke test covers the same call). Last run: 42 tests, no
failures, 7 ignored in the source.

The server-side EJB tests are **not compiled or run**. They need the embedded
EJB container, which Jakarta EE 10 removed, and a database. Their sources are
still in `ejb-*/src/test`, `unit-tests/` and `test-common/`, waiting to be
ported.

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

## Keys and certificates

No keys are stored in the repository. They are created locally under `keys/`,
which Git ignores.

| File | What | Created by | Used by |
|---|---|---|---|
| `keys/server/keystore.jks` | Server's private key, RSA 3072, alias `xws-security-server` | `generate-keys` | the server container, mounted at run time |
| `keys/client/cacerts.jks` | The matching certificate (no private key) | `generate-keys` | built into the client JARs |
| `keys/webstart.jks` | Code-signing key for Web Start | the first build | `desktop-web-start` |

```sh
./generate-keys.sh            # create what is missing (Windows: .\generate-keys.ps1)
./generate-keys.sh --force    # replace the server key and client trust store
```

The project shell (`dev-shell`), and therefore `smoke-test.sh` and
`run-client`, run this automatically. A plain `mvn` build stops with a message
if the trust store is missing.

**Clients and server must be built from the same pair.** A client only accepts
the server whose certificate was built into it. So:

- after `--force`, or after deleting `keys/`, rebuild and run
  `docker compose up -d --force-recreate server`;
- to build clients on another machine for an existing server, copy
  `keys/client/cacerts.jks` there before building. Never copy the private key to
  a client machine.

The key store password is `changeit`: these are development keys, valid for 825
days, and the file permissions protect them, not the password. For production,
use keys from your own certificate authority and keep them in a secret store.

### Keeping secrets out of Git

`generate-keys` turns on the hooks in `.githooks` (or run
`git config core.hooksPath .githooks`). Before each commit, the hook refuses key
stores and key files, then scans the staged changes with
[gitleaks](https://github.com/gitleaks/gitleaks): an installed `gitleaks`, or
else its Docker image. A commit fails if neither is available.

The hook only runs on your machine. Also turn on GitHub's own check, which
rejects a push containing a recognised secret: in the repository on GitHub,
**Settings → Advanced Security → Secret Protection → Push protection**.

Keys that SOLA kept in the repository are still in the Git history (they were
also public in SOLA-FAO). Do not use them for anything.

## Running the server

| Part | Where it runs | Built from |
|---|---|---|
| Database (PostgreSQL 17, PostGIS 3.5) | `database` container | `database/` |
| Application server (Payara 7, JDK 21) | `server` container | `services-ear/`, `desktop-web-start/` |
| Registry Desktop, Admin, Bulk Operations | your machine | `swing-desktop/`, `swing-admin/`, `swing-bulk-operations/` |

**This is a development setup.** The database and server use default passwords
and development keystores, and the ports are open to this machine only. Do not
use it in production.

The server image is built from `docker/server/` on the official
`payara/server-full` image. It adds the PostgreSQL JDBC driver, and creates the
database pool `jdbc/sola` and the login realm `SolaRealm` when it starts.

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

When the server container is restarted, its log reports that the pool, resource
and realm already exist. That is expected.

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

The server image can use TLS. Its PostgreSQL JDBC driver (42.7.15) takes the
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
| Needs | A build of this repository and JDK 21 or later | OpenWebStart and the server's address |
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

The script selects the JDK through `dev-shell` and tells the client where the web
services are. To copy a client to a machine without this repository, take its
JAR together with the `lib/` directory next to it, and start it with
`java -jar` on Java 21 or later. It then connects to `localhost:8080`.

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

No separate Java is needed: OpenWebStart downloads a matching Java 21 (Eclipse
Temurin) on first launch.

The Debian package and the Windows installer have been used with this project.
The AUR and macOS routes have not.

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

OpenWebStart may first offer to update itself. To skip that, choose **Cancel**
and then **Exit** in the update window; the application then starts. Newer
versions than 1.14.1 have not been tested with this project.

On the first launch:

1. It downloads Java 21 and the application, which takes a few minutes.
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

The development certificate is valid for three years. Delete `keys/webstart.jks`
to create a new one.

## Troubleshooting

| Symptom | Cause and fix |
|---|---|
| Build fails in `wsgen`: `NoSuchMethodError ... Artifact.getPath()` | `jaxws.plugin.version` was raised above 4.0.3, see [above](#why-the-wsdl-plugin-is-pinned) |
| Build fails: `error in opening zip file` | A broken download in `~/.m2`, see [step 3](#3-check-your-maven-settings) |
| `bind source path does not exist` | Run `./generate-keys.sh`, then build the project |
| Client: `WSS1927` or decryption errors in the server log | Client and server were built from different keys: rebuild both, see [Keys and certificates](#keys-and-certificates) |
| `pre-commit: gitleaks is not available` | Install gitleaks or start Docker |
| `port is already allocated` | See [Other ports](#other-ports) |
| Server restarts again and again, log shows `waiting ... for database:5432` | The database container is not running: `docker compose ps -a` |
| `Failed to retrieve mail session` in the server log | E-mail notifications need a `mail/sola` session, which is not configured |
| `run-client: not built` | Build with `-P Runnable` |
| Client: `WSP5004` at sign-in | The client cannot read its own web service configuration, so the password is never checked. The last `Caused by` line in the client output names the cause. A `FileNotFoundException` for a JAR under `/sola/webstart/lib/` means the server is out of date: rebuild it. A `#` in the client's folder path also causes this |
| Reports look slightly different from the Windows ones | A font such as Times New Roman, Calibri or Tahoma is not installed, so Java substitutes another. Install the fonts for the exact layout |
| Web Start shows an old version | `javaws -Xclearcache` |
| Web Start: `404` for `xbean.jar` in the log | Harmless; nothing lists or needs that file |

The web-based admin application (`/sola/admin`) is not among these projects.

## Security notes

This is a development setup: see [Keys and certificates](#keys-and-certificates).
The default passwords in the server and database configuration must be changed
before any real use.

## Licence

Licence headers in the source follow `licenses/BSD3-lic.txt`.
