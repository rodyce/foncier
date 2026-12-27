-- Admin step: creates the role that owns the database, the database and its
-- extensions. Everything else (schema, functions, data) is loaded as that role,
-- which is not a superuser. Run it as an administrator: a superuser, or the
-- administrator account of a managed service (it needs CREATEDB, CREATEROLE and
-- the right to create the postgis extension). The database is dropped first.
--
--   psql --dbname=postgres -v dbName=sola [-v roleName=sola] -f database.sql
--
-- The password of the role is taken from the environment variable
-- FONCIER_DB_PASSWORD. Without it the password is left as it is.

\set ON_ERROR_STOP on
\if :{?roleName}
\else
  \set roleName sola
\endif

SELECT format('CREATE ROLE %I LOGIN', :'roleName')
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = :'roleName')
\gexec

\getenv rolePassword FONCIER_DB_PASSWORD
\if :{?rolePassword}
  ALTER ROLE :"roleName" PASSWORD :'rolePassword';
\endif

-- An administrator that is not a superuser must be a member of the role to
-- create a database owned by it
SELECT format('GRANT %I TO %I', :'roleName', current_user)
WHERE NOT pg_has_role(current_user, :'roleName', 'SET')
\gexec

-- Drop and create the database
DROP DATABASE IF EXISTS :dbName WITH (FORCE);

CREATE DATABASE :dbName
  WITH OWNER = :"roleName"
       ENCODING = 'UTF8'
       CONNECTION LIMIT = -1;

ALTER DATABASE :dbName SET bytea_output = 'escape';

-- Connect to the new database and create the necessary extensions
-- Note that PostGIS must be available on the PostgreSQL server.
\connect :dbName

CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
