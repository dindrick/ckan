FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view envvars"
ENV CKAN___CKANEXT__SPATIAL__COMMON_MAP__TYPE="USGS.USImagery"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view excelforms tabledesigner datatables_view datastore xloader pdf_view geo_view geojson_view shp_view wmts_view envvars/" /srv/app/ckan.ini
RUN sed -i "s/^ckan.views.default_views = .*/ckan.views.default_views = datatables_view image_view pdf_view geojson_view geo_view shp_view wmts_view/" /srv/app/ckan.ini
RUN pip install --no-cache-dir ckanext-xloader==2.8.0 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/xloader /srv/app/src/ckan/ckanext/xloader
RUN pip install --no-cache-dir unicodecsv openpyxl docopt ckanapi \
 && pip install --no-cache-dir --no-deps https://github.com/ckan/ckanext-excelforms/archive/42aef2e76a256f484314e9f09ce9596d1d275627.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/excelforms /srv/app/src/ckan/ckanext/excelforms
RUN pip install --no-cache-dir ckanext-pdfview==0.0.6 ckanext-geoview==0.3.2 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/pdfview /srv/app/src/ckan/ckanext/pdfview \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/geoview /srv/app/src/ckan/ckanext/geoview
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start_inner.sh /srv/app/start_inner.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/10-xloader.sh /docker-entrypoint.d/10-xloader.sh
COPY --chmod=755 start.sh /srv/app/wait_and_start.sh
# Stay root: wait_and_start.sh chowns the storage volume, then drops to the ckan user.
CMD ["/srv/app/wait_and_start.sh"]
