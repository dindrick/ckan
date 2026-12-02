# Sourced by start_ckan.sh after prerun (admin user and DB exist) and before uWSGI starts.
# 1. Give XLoader a fresh API token on every start. A token saved on the volume goes stale
#    when the database is recreated (its row is gone), so never reuse one.
# 2. Run the XLoader job worker alongside the web server.
XL_USER="${CKAN_SYSADMIN_NAME:-admin}"
# Revoke earlier xloader tokens so they don't pile up.
ckan -c "$CKAN_INI" user token list "$XL_USER" 2>/dev/null \
    | sed -n 's/^[[:space:]]*\[\([^]]*\)\] xloader - .*/\1/p' \
    | while read -r tid; do ckan -c "$CKAN_INI" user token revoke "$tid" >/dev/null 2>&1; done
XL_TOKEN="$(ckan -c "$CKAN_INI" user token add "$XL_USER" xloader | tail -n 1 | tr -d '\t\r ')"
if [ -n "$XL_TOKEN" ]; then
    ckan config-tool "$CKAN_INI" "ckanext.xloader.api_token=$XL_TOKEN"
else
    echo "[xloader] could not create an API token" >&2
fi
rm -f "${CKAN_STORAGE_PATH:-/var/lib/ckan}/xloader_api_token"
( while true; do ckan -c "$CKAN_INI" jobs worker; echo "[xloader] worker exited, restarting in 5s" >&2; sleep 5; done ) &
