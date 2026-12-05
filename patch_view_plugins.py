"""Make ckanext-basiccharts and ckanext-mapviews work on CKAN 2.11.

CKAN 2.11's SingletonPlugin.__new__ tests hasattr(cls, "_instance"), which is
also true for a subclass whose parent was instantiated first, so BarChart() and
ChoroplethMap() return their parent's instance and their view types vanish.
Give each class its own instance. Fails the build if the pinned source changes.
"""
import sys

NEW = '''
    def __new__(cls, *args, **kwargs):
        # One instance per class; the stock lookup would reuse a parent's.
        if "_instance" not in cls.__dict__:
            cls._instance = object.__new__(cls)
        return cls._instance
'''

ANCHORS = {
    "basiccharts/plugin.py": "    GROUP_BY_IS_REQUIRED = False\n",
    "mapviews/plugin.py": "    '''Creates a map view'''\n",
}

# basicgrid joins extra_template_paths with a trailing comma when it was empty,
# adding an '' search path that makes CKAN's ckan_extends assert on every page.
OLD_JOIN = """','.join([template_dir,
                                                  extra_template_paths])"""
NEW_JOIN = "','.join(x for x in [template_dir, extra_template_paths] if x)"

root = sys.argv[1]
path = f"{root}/basiccharts/plugin.py"
src = open(path).read()
assert src.count(OLD_JOIN) == 1, "basiccharts join changed; update patch_view_plugins.py"
open(path, "w").write(src.replace(OLD_JOIN, NEW_JOIN))
print("patched basiccharts extra_template_paths")
for rel, anchor in ANCHORS.items():
    path = f"{root}/{rel}"
    src = open(path).read()
    assert src.count(anchor) == 1, f"{rel} changed; update patch_view_plugins.py"
    open(path, "w").write(src.replace(anchor, anchor + NEW))
    print("patched", rel)

# webassets.yml of the shared bundle lists a file that only exists in the
# separate basicgrid bundle, so every chart page 500s.
path = f"{root}/basiccharts/theme/public/webassets.yml"
src = open(path).read()
line = "    - scripts/basicgrid.js\n"
assert src.count(line) == 1, "basiccharts webassets.yml changed; update patch"
open(path, "w").write(src.replace(line, ""))
print("patched basiccharts webassets.yml")

# ckanext-dashboard builds URLs with the pre-2.10 controller/action form.
path = f"{root}/dashboard/templates/snippets/dashboard_views_list.html"
src = open(path).read()
for old, new in [
    ("h.url_for(controller='package', action='resource_read', id=view.package_id, resource_id=view.resource_id)",
     "h.url_for('resource.read', id=view.package_id, resource_id=view.resource_id)"),
    ("h.url(qualified=true, controller='package', action='resource_view', id=view.package['name'], resource_id=view.resource['id'], view_id=view['id'])",
     "h.url_for('resource.view', qualified=true, id=view.package['name'], resource_id=view.resource['id'], view_id=view['id'])"),
]:
    assert src.count(old) == 1, "dashboard template changed; update patch"
    src = src.replace(old, new)
open(path, "w").write(src)
print("patched dashboard_views_list.html")

# dashboard's main_css uses the cssrewrite filter, which cannot map extension
# paths to URLs on 2.11 (and needs an output). Its CSS only has a data: URL, so
# the filter is not needed.
path = f"{root}/dashboard/resources/webassets.yml"
src = open(path).read()
old = "main_css:\n  filters: cssrewrite\n"
assert src.count(old) == 1, "dashboard webassets.yml changed; update patch"
open(path, "w").write(src.replace(old, "main_css:\n"))
print("patched dashboard webassets.yml")
