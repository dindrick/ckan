FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view datastore datatables_view pdf_view envvars"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view datastore datatables_view pdf_view envvars/" /srv/app/ckan.ini
RUN sed -i "s/^ckan.views.default_views = .*/ckan.views.default_views = datatables_view pdf_view geojson_view image_view/" /srv/app/ckan.ini
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start_inner.sh /srv/app/start_inner.sh
COPY --chmod=755 start.sh /srv/app/wait_and_start.sh
# Stay root: wait_and_start.sh chowns the storage volume, then drops to the ckan user.
CMD ["/srv/app/wait_and_start.sh"]
