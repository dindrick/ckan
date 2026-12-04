#!/bin/sh
# Wait for Postgres and Solr before CKAN's prerun, which gives up after a few tries.
python - <<'PY'
import os, socket, time, urllib.parse as u
for url in (os.environ["CKAN_SQLALCHEMY_URL"], os.environ["CKAN_SOLR_URL"]):
    p = u.urlparse(url); port = p.port or (5432 if p.scheme.startswith("postgres") else 8983)
    for _ in range(120):
        try: socket.create_connection((p.hostname, port), 2).close(); break
        except OSError: time.sleep(2)
PY
python /srv/app/datastore_setup.py || exit 1
python /srv/app/solr_spatial_setup.py || exit 1
exec /srv/app/start_ckan.sh
