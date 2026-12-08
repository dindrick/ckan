# Sourced by start_ckan.sh after prerun. ckanext-showcase keeps its own migrations, which
# `ckan db init` does not run; apply them (idempotent) so its tables exist.
ckan -c "$CKAN_INI" db upgrade -p showcase || echo "[showcase] db upgrade failed" >&2
