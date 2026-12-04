# Sourced by start_ckan.sh after prerun. ckanext-pages keeps its own migrations, which
# `ckan db init` does not run; apply them (idempotent) so its tables exist.
ckan -c "$CKAN_INI" db upgrade -p pages || echo "[pages] db upgrade failed" >&2
