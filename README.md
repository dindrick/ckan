# ckanext-edgi-theme

`ckanext-edgi-theme` provides the theme used by the Environmental Data and Governance Initiative's (EDGI's) CKAN catalog.

This extension is presentation only.

## Compatibility

* CKAN 2.11 - working

## Deployment

Making a change here does not, by itself, deploy anything. The live EDGI CKAN is built by `edgi-govdata-archiving/ckan-docker` (Dockerfile), which installs this extension from an exact hardcoded Git commit:
``` RUN pip install --no-cache-dir --no-deps https://github.com/edgi-govdata-archiving/ckanext-edgi-theme/archive/2633de983968bd6b64e4fc55b5ab244b4432a9cd.tar.gz ```

So after merging a PR here, someone has to go update that pin by hand by updating the commit SHA in the line referenced above

## License

GNU Affero General Public License v3 or later. See ```LICENSE```.