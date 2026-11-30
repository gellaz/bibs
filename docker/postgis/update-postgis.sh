#!/bin/sh

set -e

# Perform all actions as $POSTGRES_USER
export PGUSER="$POSTGRES_USER"

POSTGIS_VERSION="${POSTGIS_VERSION%%+*}"

# Load PostGIS into both template_database and $POSTGRES_DB
for DB in template_postgis "$POSTGRES_DB" "${@}"; do
	echo "Updating PostGIS extensions '$DB' to $POSTGIS_VERSION"
	psql --dbname="$DB" -c "
		-- Upgrade PostGIS (includes raster)
		CREATE EXTENSION IF NOT EXISTS postgis VERSION '$POSTGIS_VERSION';
		ALTER EXTENSION postgis UPDATE TO '$POSTGIS_VERSION';

		-- Upgrade Topology
		CREATE EXTENSION IF NOT EXISTS postgis_topology VERSION '$POSTGIS_VERSION';
		ALTER EXTENSION postgis_topology UPDATE TO '$POSTGIS_VERSION';

		-- PostGIS 3.7 no longer ships the US Tiger Geocoder: a volume created
		-- by the 3.6 image keeps it installed, unused and not upgradable
		DO \$\$
		BEGIN
			IF EXISTS (SELECT FROM pg_extension WHERE extname = 'postgis_tiger_geocoder') THEN
				RAISE WARNING 'postgis_tiger_geocoder is installed in database \"%\" but this image does not provide it: not upgraded', current_database();
			END IF;
		END
		\$\$;
	"
done
