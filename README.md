<p align="center">
  <img src="docs/brand/lk-mail-logo-white.png#gh-dark-mode-only" alt="LK Mail" width="420">
  <img src="docs/brand/lk-mail-logo-green.png#gh-light-mode-only" alt="LK Mail" width="420">
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0--or--later-002917?style=flat-square" alt="License: GPL-3.0-or-later"></a>
  <img src="https://img.shields.io/badge/platform-Linux%20%C2%B7%20macOS%20%C2%B7%20Windows-002917?style=flat-square" alt="Platform: Linux, macOS and Windows">
  <img src="https://img.shields.io/badge/Rust-2024-002917?style=flat-square&logo=rust&logoColor=white" alt="Rust 2024 edition">
  <img src="https://img.shields.io/badge/Qt-6%20%C2%B7%20QML-002917?style=flat-square&logo=qt&logoColor=white" alt="Qt 6 and QML">
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#features">Features</a> ·
  <a href="#screenshots">Screenshots</a> ·
  <a href="#documentation">Docs</a> ·
  <a href="#support">Support</a>
</p>

<br>

<p align="center">LK Mail is an email client for Linux, macOS and Windows, from LK IT Solutions.<br>Every account in one calm window. A calendar beside your mail.<br>Your mail stays on your computer.<br>The interface is German; start it with <code>HYPERBOX_LANGUAGE=en</code> for English.</p>

<p align="center"><sub>LK Mail is a fork of <a href="https://github.com/daedlock/hyperbox">Hyperbox</a>, with its own name and look and without the upstream online services.</sub></p> <!-- rebrand:keep -->

<table align="center">
  <tr>
    <td align="center" width="240"><a href="docs/bench/README.md"><b>17 ms</b></a><br><sub>from a click to an open mail</sub></td>
    <td align="center" width="240"><a href="docs/adr/0022-mail-pages-drawn-by-the-app.md"><b>No browser inside</b></a><br><sub>HTML mail drawn on the GPU</sub></td>
    <td align="center" width="240"><b>Offline</b><br><sub>read, write and search on a train</sub></td>
  </tr>
</table>

## Install

```sh
curl -fsSL https://github.com/LK-IT-Solutions/LK-Mail/releases/latest/download/install.sh | sh
```

<sub>Linux x86_64 and aarch64 (beta) · macOS on Apple silicon and Intel · the app updates itself · `sh -s -- --uninstall` removes it · Windows: below</sub>

<details>
<summary><b>Nix</b> · NixOS and Nix on Linux</summary>
<br>

```sh
nix profile install github:LK-IT-Solutions/LK-Mail
```

The flake builds LK Mail from source with the Qt of nixpkgs. `nix profile upgrade lk-mail` updates it. In a NixOS configuration, add the flake as an input and `inputs.lk-mail.packages.${pkgs.system}.default` to `environment.systemPackages`.

</details>

<details>
<summary><b>AppImage</b> · Ubuntu, Debian, Fedora and others</summary>
<br>

1. Download the AppImage from the [releases page](https://github.com/LK-IT-Solutions/LK-Mail/releases) (`linux-aarch64` on an ARM machine: beta, Ubuntu 24.04 or later).
2. Make it executable and start it once:

   ```sh
   mkdir -p ~/Applications && mv ~/Downloads/LKMail-*-linux-x86_64.AppImage ~/Applications/LKMail.AppImage
   chmod +x ~/Applications/LKMail.AppImage && ~/Applications/LKMail.AppImage
   ```

3. LK Mail is now in your launcher.

No start? Install `fuse3`. On a tiling window manager, start a [keyring](docs/install.md#keyring-linux) first.

</details>

<details>
<summary><b>macOS</b> · DMG</summary>
<br>

1. Download the DMG for your Mac from the [releases page](https://github.com/LK-IT-Solutions/LK-Mail/releases): `macos-arm64` for Apple silicon (M1 and later), `macos-x86_64` for an Intel Mac.
2. Drag LK Mail to Applications.
3. At the first open, macOS cannot verify LK Mail (it is signed, not notarized). Click **Done**, then **System Settings › Privacy & Security › Open Anyway**. This happens once.

</details>

<details>
<summary><b>Windows</b> · installer</summary>
<br>

In PowerShell:

```powershell
irm https://github.com/LK-IT-Solutions/LK-Mail/releases/latest/download/install.ps1 | iex
```

It takes the installer for your PC (x64, or ARM64: beta), checks it against `SHA256SUMS` and installs LK Mail for your user.

If PowerShell says that the connection was closed, it did not offer TLS 1.2 to GitHub. Run `[Net.ServicePointManager]::SecurityProtocol = 'Tls12'` first, then the line above again.

Or by hand:

1. Download `LKMail-<version>-windows-x86_64-Setup.exe` from the [releases page](https://github.com/LK-IT-Solutions/LK-Mail/releases) (`windows-arm64` for an ARM PC, such as a Snapdragon laptop: beta, not yet tested on an ARM device).
2. Open it. It installs LK Mail for your user only (no administrator) and adds it to the Start menu and the desktop.
3. Windows can say "Windows protected your PC": LK Mail does not have a code signing certificate from a known publisher yet. Click **More info**, then **Run anyway**. This happens once.

No install: download `LKMail-<version>-windows-x86_64-Portable.zip` (or `windows-arm64`), unzip it and start `lk-mail.exe`.

Windows 10 (version 1903) or later, x64; Windows 11 on ARM64 (beta).

</details>

<details>
<summary><b>Build from source</b></summary>
<br>

Rust 1.89 or later, Qt 6 (Quick, Multimedia), clang and [sccache](https://github.com/mozilla/sccache). On Arch Linux:

```sh
sudo pacman -S --needed base-devel git clang rustup sqlite \
    qt6-base qt6-declarative qt6-shadertools qt6-svg qt6-multimedia
rustup default stable && cargo install sccache --locked
git clone https://github.com/LK-IT-Solutions/LK-Mail.git && cd LK-Mail
cargo run --release -- --demo     # demo accounts first
```

More: [launcher install](docs/install.md#install-a-source-build-for-your-user) · [dev setup](CONTRIBUTING.md)

</details>

<sub>Every step and every system: [install guide](docs/install.md).</sub>

## Features

<table>
  <tr>
    <td width="50%" valign="top"><b>One inbox for every account</b><br>Gmail, Outlook, Fastmail, iCloud, Proton and any IMAP or JMAP server, each with its own color.</td>
    <td width="50%" valign="top"><b>Local-first</b><br>Every action changes your computer first and the server after. Press <kbd>Z</kbd> to undo.</td>
  </tr>
  <tr>
    <td valign="top"><b>Search as you type</b><br>Full-text search over all your mail, on your computer, with each key.</td>
    <td valign="top"><b>Calendar</b><br>Google, Microsoft 365 and CalDAV calendars beside your mail, every account in one week.</td>
  </tr>
  <tr>
    <td valign="top"><b>AI agents, on your terms</b><br>A built-in MCP server for Claude Code, Codex and Cursor, with access per account and Undo. <a href="docs/guide.md#ai-agents">Connect an agent</a></td>
    <td valign="top"><b>Private by design</b><br>No scripts in mail, remote images blocked until you allow them, tokens in the system keyring.</td>
  </tr>
  <tr>
    <td valign="top"><b>At home on your desktop</b><br>Your desktop's accent color, light and dark mode, 10 themes, native Wayland, a tray icon on Linux and Windows, a menu bar item on macOS.</td>
    <td valign="top"><b>Every action has a key</b><br><kbd>Ctrl</kbd>+<kbd>K</kbd> opens the command palette, and <kbd>?</kbd> shows every shortcut.</td>
  </tr>
</table>

## Screenshots

<table>
  <tr>
    <td width="50%">
      <img src="docs/images/dark-calendar.png#gh-dark-mode-only" alt="The calendar week view with events from three accounts.">
<img src="docs/images/light-calendar.png#gh-light-mode-only" alt="The calendar week view with events from three accounts.">
      <p align="center"><b>Calendar.</b> Every account's calendars in one week.</p>
    </td>
    <td width="50%">
      <img src="docs/images/dark-inbox.png#gh-dark-mode-only" alt="The Unified Inbox with three accounts and an open thread.">
<img src="docs/images/light-inbox.png#gh-light-mode-only" alt="The Unified Inbox with three accounts and an open thread.">
      <p align="center"><b>Unified Inbox.</b> Every account in one list.</p>
    </td>
  </tr>
  <tr>
    <td width="50%">
      <img src="docs/images/dark-palette.png#gh-dark-mode-only" alt="The command palette over an open thread, with Reply, Archive and Move to folder.">
<img src="docs/images/light-palette.png#gh-light-mode-only" alt="The command palette over an open thread, with Reply, Archive and Move to folder.">
      <p align="center"><b>Command palette.</b> Every action, one key away.</p>
    </td>
    <td width="50%">
      <img src="docs/images/dark-settings.png#gh-dark-mode-only" alt="Appearance settings: mode, layout, motion and the themes.">
<img src="docs/images/light-settings.png#gh-light-mode-only" alt="Appearance settings: mode, layout, motion and the themes.">
      <p align="center"><b>Appearance.</b> Your desktop's colors or one of 10 themes, in three layouts.</p>
    </td>
  </tr>
</table>

<sub>The screenshots come from upstream Hyperbox. LK Mail has the same screens with its own name, icon and accent color.</sub> <!-- rebrand:keep -->

## More

<details>
<summary><b>Accounts and providers</b></summary>
<br>

| Provider | Sign-in | Mail | Calendar |
| --- | --- | --- | --- |
| Gmail and Google Workspace | Google sign-in or app password | IMAP, SMTP | Google Calendar |
| Outlook.com and Microsoft 365 | Microsoft sign-in | IMAP, SMTP or Microsoft Graph | Microsoft Graph |
| Fastmail | Fastmail sign-in or app password | IMAP, SMTP | CalDAV |
| iCloud | App password | IMAP, SMTP | CalDAV |
| Yahoo, AOL, Zoho, GMX, WEB.DE, Yandex | App password | IMAP, SMTP | CalDAV |
| Proton Mail | [Proton Mail Bridge](https://proton.me/mail/bridge) password | IMAP, SMTP through Bridge | — |
| A JMAP server, such as Stalwart | Password | JMAP, found from your address, with push | CalDAV, with push when it is on the same server |
| Any other server | Password | IMAP, SMTP, found from your address | CalDAV, when the server publishes it |

Type your address, and LK Mail finds the servers. For a custom domain, it reads the domain's mail records. When a server offers JMAP (`/.well-known/jmap` or a `_jmap._tcp` record), LK Mail uses it in place of IMAP and SMTP: one connection reads, sends and pushes new mail and calendar changes, so nothing polls.

</details>

<details>
<summary><b>Keyboard shortcuts</b></summary>
<br>

| Navigate | | Act | | Write | |
| --- | --- | --- | --- | --- | --- |
| Next / previous | <kbd>J</kbd> <kbd>K</kbd> | Archive | <kbd>E</kbd> | Compose | <kbd>C</kbd> |
| Open / back | <kbd>Enter</kbd> <kbd>Esc</kbd> | Move to folder | <kbd>V</kbd> | Reply | <kbd>R</kbd> |
| Search | <kbd>/</kbd> | Star | <kbd>S</kbd> | Reply all | <kbd>Shift</kbd> <kbd>R</kbd> |
| Command palette | <kbd>Ctrl</kbd> <kbd>K</kbd> | Read or unread | <kbd>U</kbd> | Forward | <kbd>F</kbd> |
| Go to account 1–9 | <kbd>G</kbd> <kbd>1</kbd>–<kbd>9</kbd> | Delete | <kbd>#</kbd> | Send | <kbd>Ctrl</kbd> <kbd>Enter</kbd> |
| Mail / calendar | <kbd>G</kbd> <kbd>M</kbd> · <kbd>G</kbd> <kbd>C</kbd> | Undo | <kbd>Z</kbd> | Settings | <kbd>Ctrl</kbd> <kbd>,</kbd> |

Press <kbd>?</kbd> in the app to see every shortcut. Settings › Keyboard changes them: choose the Superhuman, the Gmail or the Thunderbird preset, or add keys of your own.

</details>

<a name="usage-data"></a>
<details>
<summary><b>Usage data: LK Mail sends none</b></summary>
<br>

LK Mail has no analytics service. No build sends usage data or crash reports, and the switch in Settings › General stays off. Your mail, your addresses and your search words never leave your computer, except to your own mail and calendar servers.

</details>

## Documentation

| Document | Content |
| --- | --- |
| [User guide](docs/guide.md) | Google Calendar, AI agents (MCP), sender photos, notifications, the system theme. |
| [Install](docs/install.md) | The installer, the AppImage, the macOS and Windows apps, the keyring, and a source install. |
| [Release](docs/release.md) | How a release (Linux, macOS and Windows) is built and published: the secrets and the tag. |
| [Report a bug](docs/bug-report.md) | What to put in a bug report, where the log and crash files are, and what to remove first. |
| [Security](SECURITY.md) | How to report a vulnerability in private, and what is in scope. |
| [Contributing](CONTRIBUTING.md) | The crates, the dev tools, and the rules for a good change. |
| [Decisions](docs/adr/) | Architecture decision records. |
| [Glossary](CONTEXT.md) | The words LK Mail uses in code and UI. |
| [Agent rules](CLAUDE.md) | The rules for Claude Code agents, and [lessons by area](docs/agents/). |

## Support

- **Questions and ideas:** [Discussions](https://github.com/LK-IT-Solutions/LK-Mail/discussions)
- **Report a bug:** [what to send](docs/bug-report.md)
- **Contribute:** [CONTRIBUTING.md](CONTRIBUTING.md)

## License

LK Mail is free software under the [GNU General Public License v3.0 or later](LICENSE). It is a fork of [Hyperbox](https://github.com/daedlock/hyperbox) and keeps its license and its copyright notices. <!-- rebrand:keep -->

The interface uses [Geist and Geist Mono](https://github.com/vercel/geist-font), under the SIL Open Font License 1.1. Company logos are [provided by Logo.dev](https://www.logo.dev).

<br>

<p align="center">
  <img src="crates/desktop/data/icons/hicolor/64x64/apps/io.github.lk_it_solutions.LKMail.png" width="32" height="32" alt="">
</p>
