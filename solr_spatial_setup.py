"""Add the bounding-box fields ckanext-spatial's default `solr-bbox` backend indexes.

The Solr core's config lives on a persistent volume, so a newer image would not
update an existing schema. Use Solr's Schema API instead; skips fields that exist.
"""
import json
import os
import sys
import urllib.error
import urllib.request

base = os.environ["CKAN_SOLR_URL"].rstrip("/")
FIELDS = ("minx", "maxx", "miny", "maxy")


def exists(name):
    try:
        urllib.request.urlopen(f"{base}/schema/fields/{name}", timeout=10).close()
        return True
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return False
        raise


missing = [n for n in FIELDS if not exists(n)]
if not missing:
    print("[spatial] solr fields already present")
    sys.exit(0)
body = json.dumps(
    {"add-field": [
        {"name": n, "type": "float", "indexed": True, "stored": True} for n in missing
    ]}
).encode()
req = urllib.request.Request(
    f"{base}/schema", body, {"Content-Type": "application/json"}, method="POST"
)
try:
    urllib.request.urlopen(req, timeout=30).close()
except urllib.error.HTTPError as e:
    print("[spatial] solr schema update failed:", e.read().decode(), file=sys.stderr)
    sys.exit(1)
print("[spatial] added solr fields:", ", ".join(missing))
