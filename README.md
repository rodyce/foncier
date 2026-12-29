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

## Tested on Ubuntu

This branch builds and runs on both supported Ubuntu releases, unchanged, with
the packages from `apt`. The build problem that `master` had with Maven 3.8.7
does not occur here, because this branch uses an older WSDL plugin (2.3.5).

| System | Maven | JDK | Result |
|---|---|---|---|
| Ubuntu 26.04 LTS | 3.9.12 | OpenJDK 8 (1.8.0_514) | Passed |
| Ubuntu 24.04 LTS | 3.8.7 | OpenJDK 8 (1.8.0_514) | Passed |

Checked in December 2026: a full build, the server and database started with
Docker Compose, client logins and calls through the smoke test from `master`
(5 of 5), and the unit tests. The unit tests give the results listed under
[Tests](#6-tests): 59 run, 1 failure, 3 errors, 10 skipped.

These runs used Ubuntu container images, with the server containers on an
Arch-based host. The graphical clients, Web Start and installing Docker on
Ubuntu were not tested on Ubuntu.

## Building from scratch

### 1. Prerequisites

| Requirement | Notes |
|---|---|
| **JDK 8** | Required. The build uses `tools.jar` and the endorsed-API mechanism, both removed in later JDKs. The build stops with a message on any other version. |
| **Maven 3** | Tested with Maven 3.8.7, 3.9.12 and 3.10.2 |
| **Git** | To clone the repository |
| **Internet access** | For dependencies and container images |
| **Docker with Compose v2** | To run the server; not needed to build. About 4 GB of free disk |
| **OpenWebStart** | Only to launch the clients [through Web Start](#option-b-openwebstart) |

No database or application server is needed to compile and package.

Install JDK 8 and Maven:

```sh
# Arch / CachyOS
sudo pacman -S jdk8-openjdk maven git
# Ubuntu 24.04 and 26.04 (on Debian, only if your release packages JDK 8)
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

## Running the server

| Part | Where it runs | Built from |
|---|---|---|
| Database (PostgreSQL 11, PostGIS) | `database` container | `database/` |
| Application server (Payara 5, JDK 8) | `server` container | `services-ear/`, `desktop-web-start/` |
| Registry Desktop, Admin, Bulk Operations | your machine | `swing-desktop/`, `swing-admin/`, `swing-bulk-operations/` |

**This is a development setup.** The database has no password, the server uses
development keystores and default passwords, and the ports are open to this
machine only. Do not use it in production.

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

The load script ends with `1 SQL error(s)`: `database.sql` also runs a query for
PostgreSQL 9.1 and older, which fails on newer versions. That is expected.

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

The database is loaded only when its volume is empty. After changing scripts in
`database/`, run `docker compose down -v`, then `docker compose up -d --build`.
This deletes all data in it.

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
