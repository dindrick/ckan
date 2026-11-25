"""Create the datastore database and read-only role (idempotent), then apply CKAN's permissions SQL.
Runs before CKAN starts, because the datastore plugin checks its connections at load time."""
import os, urllib.parse as u
import psycopg2
from psycopg2 import sql
from ckanext.datastore.cli import permissions_sql

def parse(url):
    p = u.urlparse(url)
    return dict(user=u.unquote(p.username), password=u.unquote(p.password or ""), host=p.hostname,
                port=p.port or 5432, db=p.path.lstrip("/"))

main = parse(os.environ["CKAN_SQLALCHEMY_URL"])
write = parse(os.environ["CKAN_DATASTORE_WRITE_URL"])
read = parse(os.environ["CKAN_DATASTORE_READ_URL"])

def connect(db):
    c = psycopg2.connect(user=main["user"], password=main["password"], host=main["host"], port=main["port"], dbname=db)
    c.autocommit = True
    return c

c = connect(main["db"]); cur = c.cursor()
cur.execute("SELECT 1 FROM pg_roles WHERE rolname=%s", (read["user"],))
if not cur.fetchone():
    cur.execute(sql.SQL("CREATE ROLE {} LOGIN PASSWORD {}").format(sql.Identifier(read["user"]), sql.Literal(read["password"])))
else:
    cur.execute(sql.SQL("ALTER ROLE {} PASSWORD {}").format(sql.Identifier(read["user"]), sql.Literal(read["password"])))
if write["user"] != main["user"]:
    raise SystemExit("datastore write user must equal the CKAN database user")
cur.execute("SELECT 1 FROM pg_database WHERE datname=%s", (write["db"],))
if not cur.fetchone():
    cur.execute(sql.SQL("CREATE DATABASE {} OWNER {}").format(sql.Identifier(write["db"]), sql.Identifier(write["user"])))
c.close()

script = permissions_sql(maindb=main["db"], datastoredb=write["db"], mainuser=main["user"],
                         writeuser=write["user"], readuser=read["user"])
script = "\n".join(l for l in script.splitlines() if not l.startswith("\\connect"))
c = connect(write["db"]); c.cursor().execute(script); c.close()
print("[datastore_setup] done")
