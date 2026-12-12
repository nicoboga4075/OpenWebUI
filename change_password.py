import base64
import getpass
import os
import sqlite3
import sys
import time

import bcrypt

DB = os.environ.get("TARGET_DB", "/app/backend/data/webui.db")
TEST = os.environ.get("TEST_PASSWORD")

con = sqlite3.connect(DB, timeout=15)
accounts = con.execute("select id, email from auth").fetchall()
if len(accounts) != 1:
    sys.exit("Expected exactly one account, found %d. Nothing was changed." % len(accounts))
uid, email = accounts[0]
print("Account:", email)

if TEST:
    first = second = TEST
elif "--stdin" in sys.argv:
    first = second = base64.b64decode(sys.stdin.readline().strip()).decode()
else:
    first = getpass.getpass("New password (nothing is displayed, this is normal): ")
    second = getpass.getpass("Confirm the password: ")
if first != second:
    sys.exit("The two entries do not match. Nothing was changed.")
if len(first) < 8 or len(first.encode()) > 72:
    sys.exit("The password must be 8 to 72 characters long. Nothing was changed.")

backup_path = "%s.before-password-change-%s" % (DB, time.strftime("%Y%m%d-%H%M%S"))
backup = sqlite3.connect(backup_path)
con.backup(backup)
backup.close()

hashed = bcrypt.hashpw(first.encode(), bcrypt.gensalt()).decode()
with con:
    updated = con.execute("update auth set password=? where id=?", (hashed, uid)).rowcount
stored = con.execute("select password from auth where id=?", (uid,)).fetchone()[0]
if updated != 1 or not bcrypt.checkpw(first.encode(), stored.encode()):
    sys.exit("Verification failed. Backup: " + backup_path)
print("Password changed. Backup:", backup_path)
