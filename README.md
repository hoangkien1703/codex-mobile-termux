# Codex Mobile for Termux

Run Codex CLI on an ARM64 Android phone in a persistent `tmux` session. The
launcher uses phone-friendly TUI settings, keeps the device awake when
Termux:API is available, and lets you reconnect after switching apps or closing
Termux.

> [!IMPORTANT]
> This project installs an **unofficial community Termux port** of Codex CLI
> maintained at [`DioNanos/codex-termux`](https://github.com/DioNanos/codex-termux).
> It is not maintained or endorsed by OpenAI. OpenAI's official Codex project is
> [`openai/codex`](https://github.com/openai/codex).

## Requirements

- An ARM64 (`aarch64`) Android phone
- [Termux](https://github.com/termux/termux-app) from F-Droid or GitHub (the old
  Google Play build is not supported)
- Internet access for the initial package installation and Codex use
- An OpenAI account with Codex access, or an OpenAI API key

Optional integrations:

- [Termux:API](https://github.com/termux/termux-api) keeps the phone awake while
  Codex runs. Install its Android companion app as well as the Termux package.
- [Termux:Widget](https://github.com/termux/termux-widget) exposes the two
  installed launchers as home-screen shortcuts.

## Install

Install Node.js and Git in Termux, then run the latest version directly from
GitHub:

```bash
pkg update
pkg install -y nodejs-lts git
npx --yes github:hoangkien1703/codex-mobile-termux
```

The npm command explicitly runs the installer; installing this package as a
project dependency does not modify your Termux environment automatically.

To use the stable `v1.0.0` release instead of the latest commit on `main`:

```bash
npx --yes github:hoangkien1703/codex-mobile-termux#v1.0.0
```

For a reusable global command, install the stable release and then run it:

```bash
npm install --global github:hoangkien1703/codex-mobile-termux#v1.0.0
codex-mobile-termux
```

You can also clone the repository and run the shell installer directly:

```bash
git clone https://github.com/hoangkien1703/codex-mobile-termux.git
cd codex-mobile-termux
./install.sh
```

The installer:

- installs Node.js LTS, `tmux`, and the Termux:API command package;
- installs `@mmmbuto/codex-cli-termux@latest` under
  `~/.local/codex-termux`;
- makes `codex` launch the mobile setup, while retaining the explicit
  `codex-mobile` and `codex-mobile-resume` commands;
- adds optional Termux:Widget launchers under `~/.shortcuts`.

If a `codex` command already exists, the installer preserves it as
`$PREFIX/bin/codex.codex-mobile-backup`. The uninstaller restores that command.

To install another published version or npm tag from a Git clone:

```bash
CODEX_TERMUX_VERSION=0.145.0 ./install.sh
```

Running the installer again safely updates the package and refreshes the
launchers.

## Sign in

For a phone, device-code authentication is usually the easiest option:

```bash
codex login --device-auth
```

You can also run `codex login` for the normal ChatGPT browser sign-in.
Check the active authentication method with:

```bash
codex login status
```

For API-key authentication, avoid putting the key directly in shell history:

```bash
export OPENAI_API_KEY='your-api-key'
printenv OPENAI_API_KEY | \
  ~/.local/codex-termux/node_modules/@mmmbuto/codex-cli-termux/bin/codex \
  login --with-api-key
unset OPENAI_API_KEY
```

API-key usage is billed through the OpenAI Platform account. Some features that
depend on ChatGPT workspace access may not be available with API-key login. See
OpenAI's [Codex authentication documentation](https://developers.openai.com/codex/auth/).

Codex may store credentials in `~/.codex/auth.json`. Treat that file like a
password: never commit it, share it, or copy it into an issue.

## Use

Start a new Codex session:

```bash
cd ~/your-project
codex
```

If the `codex` tmux session is already running, the command attaches to it.
Detach without stopping Codex by pressing `Ctrl-b`, then `d`.

Every launch checks the npm registry for a newer native Termux package. If an
update is available, it is installed before Codex starts. A registry timeout or
network failure does not prevent the installed version from launching.

To temporarily skip the update check:

```bash
CODEX_SKIP_AUTO_UPDATE=1 codex
```

Use another npm release tag, or change the registry timeout in seconds:

```bash
CODEX_UPDATE_TAG=next codex
CODEX_UPDATE_TIMEOUT=20 codex
```

Resume the most recent saved Codex conversation:

```bash
codex-mobile-resume
```

You can pass normal Codex arguments when starting a new tmux session:

```bash
codex --model gpt-5.4
codex "Review this repository"
```

If you already have a `codex` tmux session, extra arguments are ignored because
the launcher reconnects to the running process. End that session first if you
want to start with different arguments:

```bash
tmux kill-session -t codex
```

### Termux:Widget

After installing the Termux:Widget Android app, add its widget to the home
screen. It will display:

- **Codex Mobile**
- **Codex Mobile Resume**

Android may require you to disable battery optimization for Termux to keep long
sessions alive reliably.

## Update

Re-run the latest GitHub installer:

```bash
npx --yes github:hoangkien1703/codex-mobile-termux
```

If you installed the npm command globally, update it and run it again:

```bash
npm install --global github:hoangkien1703/codex-mobile-termux#v1.0.0
codex-mobile-termux
```

For a Git clone, update it with:

```bash
cd ~/codex-mobile-termux
git pull --ff-only
./install.sh
```

## Uninstall

Using npm:

```bash
npx --yes github:hoangkien1703/codex-mobile-termux#v1.0.0 uninstall
```

Remove the commands and Widget shortcuts while retaining the downloaded runtime
from a Git clone:

```bash
./uninstall.sh
```

Remove the commands, shortcuts, and unofficial Termux runtime:

```bash
npx --yes github:hoangkien1703/codex-mobile-termux#v1.0.0 uninstall --purge
```

Neither command removes `~/.codex`, so your settings, saved sessions, and
credentials remain intact. Use the native launcher with `logout` before
deleting credentials if needed.

## Troubleshooting

### Native launcher not found

Run the installer again. If you installed the package somewhere else, point the
launcher to it:

```bash
CODEX_NATIVE=/path/to/codex codex-mobile
```

### A stale tmux session opens

List and remove the old session, then start again:

```bash
tmux list-sessions
tmux kill-session -t codex
codex
```

### Browser login does not return to Termux

Use device authentication instead:

```bash
codex-mobile login --device-auth
```

### Wake lock does not work

Install the Termux:API Android companion app from the same source as Termux,
then run:

```bash
pkg install -y termux-api
```

The launcher continues normally if wake-lock access is unavailable.

## Future npm Registry publishing

This package is not currently published to the npm Registry. GitHub package
specifications in the installation examples above are the supported
distribution method.

A future maintainer who chooses to publish it should first run the complete
validation and inspect the archive contents:

```bash
npm ci
npm run validate
npm pack --dry-run
```

Then sign in and publish to the registry:

```bash
npm login
npm publish
```

For later releases, increment the version first:

```bash
npm version patch
npm publish
```

## License

[MIT](LICENSE)
