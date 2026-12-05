FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view pages spatial_metadata spatial_query basicgrid linechart barchart piechart navigablemap choroplethmap dashboard_preview envvars"
ENV CKAN___CKANEXT__SPATIAL__COMMON_MAP__TYPE="USGS.USImagery"
ENV CKAN___CKANEXT__SPATIAL__SEARCH_BACKEND="solr-bbox"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view pages spatial_metadata spatial_query basicgrid linechart barchart piechart navigablemap choroplethmap dashboard_preview envvars/" /srv/app/ckan.ini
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
RUN pip install --no-cache-dir --no-deps https://github.com/ckan/ckanext-basiccharts/archive/dfe2c4f5859c29f72960ed416f7f2bd77e3c3090.tar.gz https://github.com/ckan/ckanext-mapviews/archive/caf1d0f6ab4168f3ac10a75881fa537144b01d34.tar.gz https://github.com/ckan/ckanext-dashboard/archive/fa4926faa42f4c75c23edf449926ec6f7b282ff0.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/basiccharts /srv/app/src/ckan/ckanext/basiccharts \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/mapviews /srv/app/src/ckan/ckanext/mapviews \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/dashboard /srv/app/src/ckan/ckanext/dashboard
COPY patch_view_plugins.py /tmp/patch_view_plugins.py
RUN python /tmp/patch_view_plugins.py /usr/local/lib/python3.10/site-packages/ckanext && rm /tmp/patch_view_plugins.py
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys solr_spatial_setup.py /srv/app/solr_spatial_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start_inner.sh /srv/app/start_inner.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/05-pages-db.sh /docker-entrypoint.d/05-pages-db.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/10-xloader.sh /docker-entrypoint.d/10-xloader.sh
COPY --chmod=755 start.sh /srv/app/wait_and_start.sh
# Stay root: wait_and_start.sh chowns the storage volume, then drops to the ckan user.
CMD ["/srv/app/wait_and_start.sh"]
