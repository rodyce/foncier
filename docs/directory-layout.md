# FONCIER directory layout

FONCIER is a single Git repository that replaces the SOLA-FAO set of repositories
assembled with Git Slave (`gits`). Every Maven module sits one level below the root.

Only directories moved. Maven group IDs, artifact IDs, version (`1503a`) and Java
package names are the same as in SOLA.

## Top level

| Path | Contents |
|---|---|
| `pom.xml` | Parent of all modules: module list, repositories, shared dependencies and plugins |
| `.mvn/` | Marks the root so that `${maven.multiModuleProjectDirectory}` resolves |
| `database/` | PostgreSQL scripts, changesets and test data (not a Maven module) |
| `docker-compose.yml`, `docker/` | Runs the database and application server, see [README.md](../README.md#running-the-server) |
| `docs/` | This file |
| `fitnesse/` | FitNesse acceptance tests (not a Maven module) |
| `licenses/` | License header text |
| `README.md` | Build and run instructions |
| `run-client.sh`, `run-client.ps1`, `dev-shell.sh`, `dev-shell.ps1` | Start a client; open a JDK 8 shell |

## Modules and where they came from

Paths on the right are `<SOLA-FAO repository>: <path inside it>`.

### Common libraries

| Directory | Artifact | Former location |
|---|---|---|
| `common/` | `sola-common` | `common` |
| `messaging/` | `sola-messaging` | `messaging` |
| `help/` | `sola-help` | `help` |

### Services

| Directory | Artifact | Former location |
|---|---|---|
| `cache/` | `sola-cache` | `services: cache` |
| `services-common/` | `sola-services-common` | `services: services-common` |
| `test-common/` | `sola-test-common` | `services: test-common` |
| `unit-tests/` | `sola-unit-tests` | `services: unit-tests` |
| `ejb-parent/` | `sola-ejbs` (POM only) | `services: ejbs/pom.xml` |
| `ejb-<name>/` | `sola-<name>` | `services: ejbs/<name>` |
| `services-ear/` | `sola-services-ear` | `services: services-ear` |

The EJB modules are `address`, `admin`, `administrative`, `application`, `cadastre`,
`digitalarchive` (artifact `sola-digital-archive`), `party`, `refdata`, `scheduler`,
`search`, `source`, `system` and `transaction`.

### Web service boundary

| Directory | Artifact | Former location |
|---|---|---|
| `transfer-objects/` | `sola-transfer-objects` | `boundary: transfer-objects` |
| `web-services/` | `sola-web-services` (WAR) | `boundary: web-services` |
| `web-service-clients/` | `sola-web-service-clients` | `boundary: web-service-clients` |

### Desktop clients

| Directory | Artifact | Former location |
|---|---|---|
| `clients-beans/` | `clients-beans` | `clients: beans` |
| `clients-reports/` | `clients-reports` | `clients: reports` |
| `swing-common/` | `clients-swing-common` | `clients: swing/common` |
| `swing-ui/` | `clients-swing-ui` | `clients: swing/ui` |
| `swing-gis/` | `sola-gis` | `clients: swing/gis` |
| `swing-geotools-ui/` | `sola-geotools-ui` | `clients: swing/geotools-ui` |
| `swing-desktop/` | `sola-desktop` | `clients: swing/desktop` |
| `swing-admin/` | `sola-desktop-admin` | `clients: swing/admin` |
| `swing-bulk-operations/` | `sola-bulk-operations` | `clients: swing/bulk-operations` |
| `desktop-web-start/` | `sola-desktop-web-start` (WAR) | `clients: desktop-web-start` |

### Test support

| Directory | Artifact | Former location |
|---|---|---|
| `desktop-fixture/` | `sola-desktop-fixture` | `test: desktop-fixture` |
| `fitnesse/` | none | `test: FitNesse` |
| `database/` | none | `database_sola` |

## POM structure

`pom.xml` (`org.sola:sola-main`) is the parent of every module except the EJBs.
The 13 EJB modules use `ejb-parent/` (`org.sola.services:sola-ejbs`), whose parent
is `sola-main`; it holds the dependencies and compiler settings common to EJBs.

The other intermediate POMs (`sola-services`, `sola-boundary`, `sola-clients`,
`sola-clients-swing`) were removed.

Rules for new modules:

1. Create the directory at the root and add it to `<modules>` in `pom.xml`.
2. Use `sola-main` (or `sola-ejbs`) as parent, with `<relativePath>`.
3. Declare repositories only in the root `pom.xml`.

## Other changes from SOLA

- The generated WSDL files moved from `services/boundary/wsdl/` to
  `web-services/target/wsdl/`. `web-service-clients` reads them from there and
  declares a `provided` dependency on the WAR to fix the build order.
- Repository URLs were replaced: Maven Central first, then OSGeo and, for
  `org.kabeja:kabeja:0.4` only, the SourceForge-hosted LogicalDOC repository. No
  standard repository publishes that library.
- `web-service-clients/src/wsdl/www.w3.org/2005/05/xmlmime.xsd` is now tracked.
  It was excluded by the old `wsdl/` ignore rule, and its XML Schema namespace was
  wrong.
- `gits`, `gits2`, `.gitslave` and the Azure Pipelines files were removed.

## Removed as unused or broken

- `services-ear-with-admin/`: it had the same artifact ID as `services-ear` and
  needed `org.fao.sola.admin.clients.web:sola-admin-clients-web:1504a`, which is
  not among these projects.
- The per-repository `README.txt` files, which described the Git Slave setup.
- The JBoss repository (nothing was downloaded from it), commented-out repository
  blocks, the Clover and Sonar plugins, and the GlassFish plugin of
  `web-services`, which pointed to `C:\glassfish3`.
- Entries in `jax-ws-catalog.xml` whose target files do not exist.
- `rules/` (`sola-rules`, Drools 5.1.1): no module depended on it. All business
  rules in the database are SQL.

## Git history

Each repository's history was merged into this one. Use
`git log --follow -- <file>` to see a file's history from before the move.

## Changes on the way to Java 21 and Payara 7

- `javax.*` Jakarta EE packages became `jakarta.*`.
- `desktop-web-start` has its own small servlet in place of
  `webstart-jnlp-servlet`, which only runs on `javax.servlet`.
- `ejb-cadastre`'s unused `persistence.xml` was removed.
- `test-common` and `unit-tests` are no longer built (embedded EJB container).
- Key stores are no longer in the repository: `generate-keys.sh` / `.ps1` create
  them in `keys/`, and `.githooks/pre-commit` keeps them out.
