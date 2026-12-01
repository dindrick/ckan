# Sourced by start_ckan.sh after prerun (admin user and DB exist) and before uWSGI starts.
# 1. Give XLoader an API token (kept on the storage volume so it is created once).
# 2. Run the XLoader job worker alongside the web server.
XL_TOKEN_FILE="${CKAN_STORAGE_PATH:-/var/lib/ckan}/xloader_api_token"
if [ ! -s "$XL_TOKEN_FILE" ]; then
    ckan -c "$CKAN_INI" user token add "${CKAN_SYSADMIN_NAME:-admin}" xloader | tail -n 1 | tr -d '\t\r ' > "$XL_TOKEN_FILE"
fi
if [ -s "$XL_TOKEN_FILE" ]; then
    ckan config-tool "$CKAN_INI" "ckanext.xloader.api_token=$(cat "$XL_TOKEN_FILE")"
else
    echo "[xloader] could not create an API token" >&2
fi
( while true; do ckan -c "$CKAN_INI" jobs worker; echo "[xloader] worker exited, restarting in 5s" >&2; sleep 5; done ) &
