#!/bin/bash
# 21 Feb 2014
# Linux/MacOS Bash script to create the SOLA database 
# and load it with configuration data. The scipt also 
# de-compresses and loads the Waiheke test data.
#
# The SQL files used by this batch can be generated using the
# extract scripts from the scripts directory. The extract
# scripts will export the schema, configuration and test data
# from an existing SOLA database into the necessary SQL files. 
#
# An administrator creates the role, database and extensions (database.sql).
# Everything else is loaded as that role, which needs no superuser.
# PostgreSQL 17 or newer is required. To require TLS, set PGSSLMODE=require
# (or verify-full with PGSSLROOTCERT) before running the script.

# Configure variables to use for script:

# The current directory where this command has been executed from
current_dir=$(pwd)  
# psql from the PATH. Set the PSQL environment variable to use another one.
psql="${PSQL:-psql}"
# Default install location for p7zip on linux/Debian. This location
# may need to be modified if a custom install location is used
# and/or a different archiver (e.g. Keka on MacOS) is used to unzip 
# the data files.  Note that p7zip is also available for MacOS.
zip_exe="${ZIP_EXE:-/usr/bin/7z}"
data_path="$current_dir/data/"
BUILD_LOG="$current_dir/build.log"

# Default DB connection values
host=localhost
port=5432
dbname=sola
username=sola
adminname=postgres
createDb=n

# Prompt the user for variable override values
read -p "Host name [$host] : " input
host=${input:-$host}
read -p "Port [$port] : " input
port=${input:-$port}
read -p "Database name [$dbname] : " input
dbname=${input:-$dbname}
read -p "Role that owns the database [$username] : " input
username=${input:-$username}
read -s -p "Password of that role [?] : " pword
echo
read -p "Create or replace the database? (y/n) [$createDb] : " input
createDb=${input:-$createDb}
if [ "$createDb" == "y" ]; then
   read -p "Administrator username [$adminname] : " input
   adminname=${input:-$adminname}
   read -s -p "Administrator password [?] : " adminpword
   echo
fi

# If the 7z data archive is password protected, prompt the user for the password.
# DO NOT RECORD THE PASSWORD AS A DEFAULT VALUE IN THIS BATCH FILE!
# read -p "Test Data Archive Password [?] : " archive_password

# Start the build
echo 
echo 
echo "Starting Build at $(date)"
echo "Starting Build at $(date)" > "$BUILD_LOG" 2>&1

# Skip creating the database depending on the users choice 
if [ "$createDb" == "y" ]; then
   # Create the role, database and extensions
   echo "Creating database..."
   echo "Creating database..." >> "$BUILD_LOG"
   # An empty password leaves that of an existing role unchanged
   if [ -n "$pword" ]; then export FONCIER_DB_PASSWORD="$pword"; fi
   PGPASSWORD="$adminpword" "$psql" --host="$host" --port="$port" --username="$adminname" \
       --dbname=postgres -v dbName="$dbname" -v roleName="$username" \
       --file=database.sql >>"$BUILD_LOG" 2>&1 ||
       { echo "Could not create the database, see $BUILD_LOG"; exit 1; }
   unset FONCIER_DB_PASSWORD
fi

export PGPASSWORD="$pword"

run() {
   "$psql" --host="$host" --port="$port" --dbname="$dbname" --username="$username" "$@" \
       > /dev/null 2>> "$BUILD_LOG"
}

load() {
   echo "Running $1..."
   echo "### Running $1..." >> "$BUILD_LOG"
   run --file="$1"
}

# Run the files to create the tables, functions and views, etc, of the database
for sqlfile in schema/*.sql
do
   load "$sqlfile"
done

# Foreign keys and triggers are off while data is loaded, see fn_triggerall
run --command="SELECT fn_triggerall(false)"

# Load the configuration data from the config directory
for sqlfile in config/*.sql
do
   load "$sqlfile"
done

# Extract the test data from the 7z archive and load it into the database.
echo 
echo "Extracting data files..."
echo "### Extracting data files..." >> "$BUILD_LOG"
"$zip_exe" e -y -o"$data_path" "$data_path/waiheke.7z" >> "$BUILD_LOG" 2>&1 ||
    echo "ERROR: could not extract the test data with $zip_exe, see $BUILD_LOG" | tee -a "$BUILD_LOG"
# Use -p option if the archive is password protected as follows
# $zip_exe e -y -p$archive_password -o"$data_path" "$data_path/waiheke.7z" >> $BUILD_LOG 2>&1

# Load the SQL files containing the test data
for sqlfile in data/*.sql
do
   load "$sqlfile"
done

echo "Restoring foreign keys and triggers..."
echo "### Restoring foreign keys and triggers..." >> "$BUILD_LOG"
run --command="SELECT fn_triggerall(true)"

#Clear the pg password from the shell
unset PGPASSWORD

# Report the finish time
echo "Finished at $(date) - Check build.log for errors!"
echo "Finished at $(date)" >> "$BUILD_LOG"
read -p "Press [Enter] key to continue..."
