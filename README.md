# Open WebUI

A small Windows window that starts and stops [Open WebUI](https://openwebui.com), the chat interface for AI models, when it runs in a Docker container. It is written in PowerShell and WPF, with nothing to build.

This is a personal project. It is not made or endorsed by Open WebUI.

![The window while Open WebUI is running](docs/screenshot.png)

## What it does

- **Start and stop** Open WebUI. Docker Desktop is started too if it is closed.
- **Open in browser**, only when you ask for it.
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

Your account and conversations are in the `open-webui` volume, so stopping the container keeps them.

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

## Files

| File | Role |
|---|---|
| `open-webui-app.ps1` | The window |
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
