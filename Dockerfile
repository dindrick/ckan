FROM ckan/ckan-base:2.11
ENV CKAN__PLUGINS="image_view text_view datastore datatables_view envvars"
# Bake plugins into the ini: config-tool loads the app and would hit the default datastore plugin first.
USER root
RUN sed -i "s/^ckan.plugins = .*/ckan.plugins = image_view text_view datastore datatables_view envvars/" /srv/app/ckan.ini
USER ckan
COPY --chown=ckan:ckan-sys datastore_setup.py /srv/app/datastore_setup.py
COPY --chown=ckan:ckan-sys --chmod=755 start.sh /srv/app/wait_and_start.sh
CMD ["/srv/app/wait_and_start.sh"]
