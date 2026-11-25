#!/bin/sh
# Runs as root only to fix ownership of the mounted storage volume, then drops to the ckan user.
chown -R ckan:ckan-sys "${CKAN_STORAGE_PATH:-/var/lib/ckan}"
exec runuser -u ckan -- /srv/app/start_inner.sh
