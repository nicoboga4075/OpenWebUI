"""Backs up or restores the data of Open WebUI: the database, copied safely even while it runs, and the uploaded files.

Runs in a container that shares the data volume of Open WebUI:
    python backup.py backup /backup/open-webui-20261216-112000.tar.gz
    python backup.py check /backup/open-webui-20261216-112000.tar.gz
    python backup.py restore /backup/open-webui-20261216-112000.tar.gz
TARGET_DATA chooses another data folder, for a test.
"""
import os
import shutil
import sqlite3
import sys
import tarfile
import tempfile

DATA = os.environ.get("TARGET_DATA", "/app/backend/data")
DATABASE = "webui.db"
FOLDERS = ("uploads", "vector_db")


def backup(archive):
    work = tempfile.mkdtemp()
    try:
        source = sqlite3.connect(os.path.join(DATA, DATABASE), timeout=15)
        copy = sqlite3.connect(os.path.join(work, DATABASE))
        source.backup(copy)
        copy.close()
        source.close()
        with tarfile.open(archive, "w:gz") as tar:
            tar.add(os.path.join(work, DATABASE), DATABASE)
            for name in FOLDERS:
                path = os.path.join(DATA, name)
                if os.path.isdir(path):
                    tar.add(path, name)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print("Backup saved:", archive)


# Opens a backup and checks that it holds only the database and the folders of a backup; exits with a sentence otherwise
def open_backup(archive):
    try:
        tar = tarfile.open(archive, "r:gz")
        members = tar.getmembers()
    except (OSError, EOFError, tarfile.TarError):
        sys.exit("This file is not a backup of Open WebUI. Nothing was changed.")
    if DATABASE not in [m.name for m in members]:
        sys.exit("This file is not a backup of Open WebUI: it has no database. Nothing was changed.")
    for member in members:
        parts = member.name.split("/")
        if member.name.startswith("/") or ".." in parts or parts[0] not in (DATABASE,) + FOLDERS:
            sys.exit("This backup holds unexpected files. Nothing was changed.")
        if not (member.isfile() or member.isdir()):
            sys.exit("This backup holds unexpected links. Nothing was changed.")
    return tar


def check(archive):
    open_backup(archive).close()
    print("Backup checked:", archive)


def restore(archive):
    with open_backup(archive) as tar:
        for name in FOLDERS:
            shutil.rmtree(os.path.join(DATA, name), ignore_errors=True)
        for name in (DATABASE + "-wal", DATABASE + "-shm"):
            path = os.path.join(DATA, name)
            if os.path.exists(path):
                os.remove(path)
        options = {"filter": "data"} if hasattr(tarfile, "data_filter") else {}
        tar.extractall(DATA, **options)
    print("Backup restored:", archive)


if __name__ == "__main__":
    steps = {"backup": backup, "check": check, "restore": restore}
    if len(sys.argv) != 3 or sys.argv[1] not in steps:
        sys.exit("Use: python backup.py backup|check|restore <file.tar.gz>")
    steps[sys.argv[1]](sys.argv[2])
