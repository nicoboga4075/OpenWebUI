# Open WebUI: guide for coding agents

## Stack

PowerShell and WPF on Windows. No build step, no package to install.

## Commands

```powershell
# Run
pwsh -NoProfile -ExecutionPolicy Bypass -File .\open-webui-app.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\open-webui-app.ps1

# Check the syntax of every script: prints nothing when all is well
Get-ChildItem *.ps1 | ForEach-Object { $e = $null; [void][Management.Automation.Language.Parser]::ParseFile($_.FullName, [ref]$null, [ref]$e); $e }
```

## Architecture

- `open-webui-app.ps1` holds the XAML, then the functions, then the events. `docker` runs in a background runspace (`Start-Work`) and answers through a queue that a timer reads on the window thread.
- `open-webui-steps.ps1` holds the slow steps. `Start-Step` runs one of them by its name in the background; each step answers with `Send-Message`, and a thrown error becomes an `error` message.
- `change_password.py` runs inside the container. It backs up the database, then updates the only account.
- `backup.py` runs in a temporary container that shares the data volume, with the image of Open WebUI: `backup`, `check` or `restore`.
- An update makes the container again with `Get-RunOptions`: the settings given at its creation, read with `docker inspect`. The old container is kept as `<name>-previous` until the new one answers.
- The container name `open-webui` and the port 3000 are the defaults. `OPEN_WEBUI_CONTAINER` and `OPEN_WEBUI_PORT` choose others, for a test.
- `Resolve-Problem` in `common.ps1` turns an error into a sentence and a kind. `Get-StatusGlyph` in `window.ps1` gives the icon of each kind.

## Rules

- Every change must work in PowerShell 7 **and** Windows PowerShell 5.1.
- Scripts are plain ASCII with CRLF line endings. PowerShell 5.1 misreads accents and symbols in a file without a BOM: write symbols as `[char]0x2026` or `&#x2026;`.
- Never block the window thread: `docker` and the network go through `Start-Work`.
- Use paths relative to `$PSScriptRoot` only, so that the folder can be moved.
- The interface is in plain English, with Poppins and an icon from Segoe Fluent Icons next to each action and status.
- An error message says what happened and what to do next.
- `common.ps1` and `window.ps1` are also in the [DockerModelRunner](https://github.com/nicoboga4075/DockerModelRunner) repository: apply a fix in both.
- The password goes through the standard input only. Never put it in a command line, a log or a file.
- Never open the browser without a click on **Open in browser**.

## Before a commit

- Start the app, open the browser, stop Open WebUI, then start it again.
- To test a password change, use a copy of the database with `TARGET_DB`, never the real account.
- To test install, update, back up and restore, use a test container, never the real one: set `OPEN_WEBUI_CONTAINER=open-webui-test` and `OPEN_WEBUI_PORT=3911`, then remove the container, its volume and its backups.
- Do it in both versions of PowerShell.
- Commit messages start with an emoji from [gitmoji.dev](https://gitmoji.dev), then an English sentence in the imperative.
