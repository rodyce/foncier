# FONCIER

FONCIER is a land administration system based on
[SOLA](https://github.com/SOLA-FAO) (Solutions for Open Land Administration) from
FAO. It brings the SOLA repositories together in one Maven multi-module
repository. See [docs/directory-layout.md](docs/directory-layout.md) for the
layout.

## Building from scratch

### 1. Prerequisites

| Requirement | Notes |
|---|---|
| **JDK 8** | Required. The build uses `tools.jar` and the endorsed-API mechanism, both removed in later JDKs. The build stops with a message on any other version. |
| **Maven 3** | Tested with Maven 3.10.2 |
| **Git** | To clone the repository |
| **Internet access** | For dependencies, and for timestamping when the Web Start JARs are signed |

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

The first build downloads all dependencies and takes a while. Most of the time is
usually spent in `desktop-web-start`, which signs every client JAR and requests a
timestamp for each one.

To skip that module while developing:

```sh
mvn clean package -DskipTests -pl '!:sola-desktop-web-start'
```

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

### 6. Runnable desktop clients

The `Runnable` profile copies each client's dependencies to `target/lib/` and sets
the JAR's classpath:

```sh
mvn clean package -DskipTests -P Runnable
```

The clients need a running server.

### 7. Tests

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

## Running the system

Building does not require this section.

### Database

The scripts are in `database/`. They need PostgreSQL with the PostGIS and
`uuid-ossp` extensions, `psql`, and `7z` for the test data.

```sh
cd database
./create_database.sh
```

Before running it, edit the `psql` and `zip_exe` paths at the top of the script.
They default to Debian's PostgreSQL 9.3 locations. Errors are written to
`build.log`. `database/README.txt` describes changesets and the other scripts.

### Application server

SOLA targets Java EE 6 on GlassFish 3.1.2 (Metro 2.2). The server needs JDBC
resources for the database, mainly `jdbc/sola`. Deploy
`services-ear/target/sola-services-ear.ear`.

Deployment has not been verified for this repository. To use the
`maven-glassfish-plugin` goals in `services-ear`, define the properties
`local.glassfish.home`, `local.glassfish.user`, `local.glassfish.passfile` and
`local.glassfish.domain`, for example in a `~/.m2/settings.xml` profile.

## Security notes

The repository contains the development keystores and passwords inherited from
SOLA (`desktop-web-start/sola.jks`, and the `*.jks` files used by the web
services). Replace them before any production use.

## Licence

Licence headers in the source follow `licenses/BSD3-lic.txt`.
