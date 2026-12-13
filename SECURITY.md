# Security Policy

## Scope

This policy applies to the scripts of this repository. Only the last version of the `main` branch is supported.

## Not in Scope

Docker Desktop, Open WebUI and the models. Report a problem with one of them to its owner.

## How the password is handled

- It is sent to the container through the standard input of `docker exec`. It never appears in a command line and is not written to disk in clear text.
- It is stored as a bcrypt hash, as Open WebUI does.
- A backup of the database is made before each change, in the `open-webui` volume. It contains your account and conversations: delete the old ones when you no longer need them.
- Anyone who can run `docker` on this PC can change the password. Protect your Windows session.

## Good to know

- Publish the port on `127.0.0.1` only, as in the [README](README.md#requirements), unless you want to reach Open WebUI from other devices.
- `-ExecutionPolicy Bypass` applies to that one launch only. Read the scripts before you run them.

## Reporting a Vulnerability

Do not open a public issue. Use **Security > Report a vulnerability** in this repository, with the steps to reproduce the problem. This is a personal project, so there is no guaranteed delay.
