FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view pages spatial_metadata spatial_query multiuploader showcase resource_indexer plain_resource_indexer pdf_resource_indexer activity edgi_theme envvars"
ENV CKAN___CKANEXT__SPATIAL__COMMON_MAP__TYPE="USGS.USImagery"
ENV CKAN___CKANEXT__SPATIAL__SEARCH_BACKEND="solr-bbox"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view pages spatial_metadata spatial_query multiuploader showcase resource_indexer plain_resource_indexer pdf_resource_indexer activity edgi_theme envvars/" /srv/app/ckan.ini
RUN sed -i "s/^ckan.views.default_views = .*/ckan.views.default_views = datatables_view image_view pdf_view geojson_view geo_view shp_view wmts_view/" /srv/app/ckan.ini
RUN pip install --no-cache-dir ckanext-xloader==2.8.0 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/xloader /srv/app/src/ckan/ckanext/xloader
RUN pip install --no-cache-dir unicodecsv openpyxl docopt ckanapi \
 && pip install --no-cache-dir --no-deps https://github.com/ckan/ckanext-excelforms/archive/42aef2e76a256f484314e9f09ce9596d1d275627.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/excelforms /srv/app/src/ckan/ckanext/excelforms
RUN pip install --no-cache-dir ckanext-pdfview==0.0.6 ckanext-geoview==0.3.2 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/pdfview /srv/app/src/ckan/ckanext/pdfview \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/geoview /srv/app/src/ckan/ckanext/geoview
RUN pip install --no-cache-dir https://github.com/ckan/ckanext-pages/archive/28eba99ad85d3b9037f5aaddad1f083300c69041.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/pages /srv/app/src/ckan/ckanext/pages
# Upstream does not package these data files; fetch them from the same pinned commit.
RUN python -c "import urllib.request as u; B='https://raw.githubusercontent.com/ckan/ckanext-pages/28eba99ad85d3b9037f5aaddad1f083300c69041/ckanext/pages/'; D='/usr/local/lib/python3.10/site-packages/ckanext/pages/'; [u.urlretrieve(B+f, D+f) for f in ('config_declaration.yaml', 'migration/pages/alembic.ini', 'migration/pages/script.py.mako')]"
RUN pip install --no-cache-dir ckanext-spatial==2.3.3 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/spatial /srv/app/src/ckan/ckanext/spatial
RUN pip install --no-cache-dir --no-deps https://github.com/TIBHannover/ckanext-multiuploader/archive/bfcb9b6170d7e387c7b60933b8d1b3e14085eed3.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/multiuploader /srv/app/src/ckan/ckanext/multiuploader
# Upstream's MANIFEST.in omits *.yml, so the webassets bundle definition is not installed; fetch it from the pinned commit.
RUN python -c "import urllib.request as u; u.urlretrieve('https://raw.githubusercontent.com/TIBHannover/ckanext-multiuploader/bfcb9b6170d7e387c7b60933b8d1b3e14085eed3/ckanext/multiuploader/public/statics/webassets.yml', '/usr/local/lib/python3.10/site-packages/ckanext/multiuploader/public/statics/webassets.yml')"
RUN pip install --no-cache-dir --no-deps https://github.com/ckan/ckanext-showcase/archive/acc266564a2e905c4b37c50306a657aac972c9e4.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/showcase /srv/app/src/ckan/ckanext/showcase
# Upstream's MANIFEST.in leaves out config_declaration.yaml and assets/ (webassets.yml, CSS, JS); fetch them from the pinned commit.
RUN mkdir -p /usr/local/lib/python3.10/site-packages/ckanext/showcase/assets/build /usr/local/lib/python3.10/site-packages/ckanext/showcase/assets/js \
 && python -c "import urllib.request as u; B='https://raw.githubusercontent.com/ckan/ckanext-showcase/acc266564a2e905c4b37c50306a657aac972c9e4/ckanext/showcase/'; D='/usr/local/lib/python3.10/site-packages/ckanext/showcase/'; [u.urlretrieve(B+f, D+f) for f in ('config_declaration.yaml', 'assets/webassets.yml', 'assets/ckanext_showcase.css', 'assets/ckeditor-content-style.css', 'assets/build/ckeditor.js', 'assets/js/showcase-ckeditor.js')]"
# Pinned theme commit; to update the theme, change this SHA in a PR.
RUN pip install --no-cache-dir --no-deps https://github.com/edgi-govdata-archiving/ckanext-edgi-theme/archive/2633de983968bd6b64e4fc55b5ab244b4432a9cd.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/edgi_theme /srv/app/src/ckan/ckanext/edgi_theme
# ckanext-pages replaces h.build_nav_main and appends every page on each call; showcase's header.html calls it a
# second time for its own link, so pages were listed twice. Build the Showcases link without that helper.
RUN F=/usr/local/lib/python3.10/site-packages/ckanext/showcase/templates/header.html \
 && grep -q "h.build_nav_main((showcase_route, _('Showcases')))" $F \
 && sed -i "s/h.build_nav_main((showcase_route, _('Showcases')))/h.build_nav_icon(showcase_route, _('Showcases'))/" $F \
 && grep -q "h.build_nav_icon(showcase_route" $F
# Index the text of PDF and .txt resources into dataset search. pdftotext builds against Poppler's C++ library.
# Only txt is indexed as plain text (the extension's default would also index every CSV/JSON/HTML resource).
ENV CKAN___CKANEXT__RESOURCE_INDEXER__MAX_SIZE="20"
ENV CKAN___CKANEXT__RESOURCE_INDEXER__MAX_TEXT_PER_DATASET="1000000"
RUN apt-get update && apt-get install -y --no-install-recommends build-essential pkg-config libpoppler-cpp-dev \
 && rm -rf /var/lib/apt/lists/* \
 && pip install --no-cache-dir pdftotext \
 && pip install --no-cache-dir --no-deps https://github.com/DataShades/ckanext-resource_indexer/archive/ea10e580101e6f2f23bab16f74c97e7b6e438fe2.tar.gz \
 && pip install --no-cache-dir ckantoolkit six \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/resource_indexer /srv/app/src/ckan/ckanext/resource_indexer
# indexable_formats has no default, so nothing is indexed until it is set.
ENV CKAN___CKANEXT__RESOURCE_INDEXER__INDEXABLE_FORMATS="txt pdf"
ENV CKAN___CKANEXT__RESOURCE_INDEXER__PLAIN__INDEXABLE_FORMATS="txt"
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys solr_spatial_setup.py /srv/app/solr_spatial_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start_inner.sh /srv/app/start_inner.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/06-showcase-db.sh /docker-entrypoint.d/06-showcase-db.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/05-pages-db.sh /docker-entrypoint.d/05-pages-db.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/10-xloader.sh /docker-entrypoint.d/10-xloader.sh
COPY --chmod=755 start.sh /srv/app/wait_and_start.sh
# Stay root: wait_and_start.sh chowns the storage volume, then drops to the ckan user.
CMD ["/srv/app/wait_and_start.sh"]
