FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view excelforms tabledesigner datatables_view datastore xloader envvars"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view excelforms tabledesigner datatables_view datastore xloader envvars/" /srv/app/ckan.ini
RUN sed -i "s/^ckan.views.default_views = .*/ckan.views.default_views = datatables_view image_view/" /srv/app/ckan.ini
RUN pip install --no-cache-dir ckanext-xloader==2.8.0 \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/xloader /srv/app/src/ckan/ckanext/xloader
RUN pip install --no-cache-dir unicodecsv openpyxl docopt ckanapi \
 && pip install --no-cache-dir --no-deps https://github.com/ckan/ckanext-excelforms/archive/42aef2e76a256f484314e9f09ce9596d1d275627.tar.gz \
 && ln -s /usr/local/lib/python3.10/site-packages/ckanext/excelforms /srv/app/src/ckan/ckanext/excelforms
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start_inner.sh /srv/app/start_inner.sh
COPY --chown=ckan:ckan-sys docker-entrypoint.d/10-xloader.sh /docker-entrypoint.d/10-xloader.sh
COPY --chmod=755 start.sh /srv/app/wait_and_start.sh
# Stay root: wait_and_start.sh chowns the storage volume, then drops to the ckan user.
CMD ["/srv/app/wait_and_start.sh"]
