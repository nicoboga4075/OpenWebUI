# Open WebUI

A small Windows window that installs, starts, stops, updates and backs up [Open WebUI](https://openwebui.com), the chat interface for AI models, when it runs in a Docker container. It is written in PowerShell and WPF, with nothing to build.

This is a personal project. It is not made or endorsed by Open WebUI.

![The window while Open WebUI is running](docs/screenshot.png)

## What it does

- **Start and stop** Open WebUI. Docker Desktop is started too if it is closed.
- **Install** Open WebUI when its container does not exist, with the settings of the command below.
- **Open in browser**, only when you ask for it.
- **Show details** while it runs: its version, for how long it runs and the memory it uses.
- **Update** to the newest version. Your data is backed up first and kept; if the new version does not start, the previous one comes back.
- **Back up** your account, conversations and files to `Documents\Open WebUI backups`, and **restore** one of these backups.
- **Show logs**: the last 300 lines that Open WebUI wrote, to copy when something goes wrong.
- **Start with Windows**: a shortcut in the Startup folder starts Open WebUI when you sign in, without the window.
- **Change password** of your account, with a backup of the database first.
- **Explain what went wrong** in plain words, with an icon for each kind of problem.

## Requirements

| Need | For |
|---|---|
| Windows 10 or 11 | The window |
| PowerShell 7 or Windows PowerShell 5.1 | Running the scripts, both are supported |
| [Docker Desktop](https://www.docker.com/products/docker-desktop/) | The container |
| A container named `open-webui`, on port 3000 | Open WebUI itself |

This command creates the container, connected to the models of [Docker Model Runner](https://docs.docker.com/ai/model-runner/) and reachable from this PC only:

```powershell
docker run -d --name open-webui -p 127.0.0.1:3000:8080 `
  -e OPENAI_API_BASE_URL=http://host.docker.internal:12434/engines/v1 -e OPENAI_API_KEY=unused `
  -e ENABLE_OLLAMA_API=false `
  -v open-webui:/app/backend/data ghcr.io/open-webui/open-webui:main
```

Your account and conversations are in the `open-webui` volume, so stopping the container keeps them. **Install Open WebUI** in the window runs this same command for you.

## Run

```powershell
git clone https://github.com/nicoboga4075/OpenWebUI.git
cd OpenWebUI
pwsh -NoProfile -ExecutionPolicy Bypass -File .\open-webui-app.ps1
```

With Windows PowerShell 5.1, replace `pwsh` with `powershell`. With Node.js, `npm start` (or `npm run start:ps5`) runs the same command. A second launch brings the open window to the front.

### Desktop shortcut

Run this in the folder of the project:

```powershell
$link = (New-Object -ComObject WScript.Shell).CreateShortcut("$([Environment]::GetFolderPath('Desktop'))\Open WebUI.lnk")
$link.TargetPath = (Get-Command pwsh).Source
$link.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$PWD\open-webui-app.ps1`""
$link.IconLocation = "$PWD\assets\open-webui-icon.ico,0"
$link.Save()
```

## Change the password

Use **Change password** in the window while Open WebUI is running. The app:

1. copies `change_password.py` into the container and sends it the new password through the standard input, never in a command line;
2. makes a backup of the database next to it, in the volume;
3. saves the new password, hashed with bcrypt, and checks it.

It works only if there is exactly one account, otherwise it changes nothing. The password must be 8 to 72 characters long.

## Back up and restore

**Back up** writes a file such as `open-webui-20261216-112000.tar.gz`. It holds the database, copied safely even while Open WebUI runs, and the `uploads` and `vector_db` folders. The work is done by `backup.py`, in a temporary container that shares the volume, so nothing is installed on your PC.

**Restore** asks for a file and a confirmation. It checks the file, backs up the current data first (`-before-restore`), stops Open WebUI, puts the data of the file back, then starts it again. An update also makes a backup first (`-before-update`). Delete the old files of the folder when you no longer need them.

## Files

| File | Role |
|---|---|
| `open-webui-app.ps1` | The window; `-Startup` starts Open WebUI without it |
| `open-webui-steps.ps1` | The slow steps, run in the background: install, update, back up, restore, details, logs |
| `backup.py` | Backs up and restores the data, inside a temporary container |
| `change_password.py` | Changes the password, inside the container |
| `common.ps1` | Starts Docker Desktop and turns errors into clear sentences |
| `window.ps1` | Sharp display, single window, status icons |
| `assets/` | Poppins font and icon |

## Credits

- Logo provided by [Logo.dev](https://logo.dev), set on a white tile.
- Font: [Poppins](https://fonts.google.com/specimen/Poppins) (SIL Open Font License, [license](assets/fonts/OFL.txt)).
- Logos and names are trademarks of their owners. They only identify the products.

## License

The code is under the [MIT License](LICENSE). It does not cover the font and the logos, see [Credits](#credits).

## More

[SECURITY.md](SECURITY.md) | [CONTRIBUTING.md](CONTRIBUTING.md) | [AGENTS.md](AGENTS.md)
