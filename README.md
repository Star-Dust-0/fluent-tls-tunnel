<div align="center">

<img src="3-AppIcon.png" alt="Fluent TLS Tunnel icon" width="96" height="96">

# Fluent TLS Tunnel

**A private path. One simple connection.**

![Platform](https://img.shields.io/badge/platform-Windows%2011%20x64-blue)
![Version](https://img.shields.io/badge/version-0.2.1-orange)
![License](https://img.shields.io/badge/license-MIT-green)

[Download](https://github.com/Star-Dust-0/fluent-tls-tunnel/releases/latest) · [Features](#features) · [Screenshots](#screenshots) · [Install](#download-and-install)

</div>

Fluent TLS Tunnel puts an SSH connection inside a TLS connection with your chosen SNI hostname. A local SOCKS5 listener lets compatible apps use that connection. No stunnel, PuTTY or Docker installation is needed.

## Features

| Feature | What it does |
| --- | --- |
| **Native Fluent interface** | WinUI 3 with a Mica backdrop, and light, dark or system themes. |
| **English and Arabic** | Formal Arabic with a mirrored right-to-left layout. |
| **One place for the connection** | Server, port, SNI and SSH credentials on a single screen. |
| **One button** | Connect, cancel or disconnect. |
| **Automatic Windows routing** | TCP routing through a signed Wintun virtual adapter, with IPv4/IPv6 routes and DNS over SSH. |
| **Tray menu** | Connect, disconnect, settings, about and close. Closing the window disconnects, restores routing and exits; the tray stays available while it runs. |
| **Saved credentials** | Passwords kept in Windows Credential Manager. |
| **Local SOCKS5** | A proxy on `127.0.0.1:1080`, on a port you can change. |
| **Custom DNS** | Optional DNS for a Windows network adapter you pick. |
| **Profiles** | Saved locally, with `.ftlsc` import and export that never carries passwords or trusted host keys. |
| **Verification** | TLS certificate validation and SSH SHA-256 host-key checks. |
| **Encrypted exports** | Optional password-protected export with AES-256-GCM, PBKDF2-SHA256 at 600,000 iterations, and a random salt and nonce. |
| **Status and log** | The connection state and an in-memory log of what happened. |

## Screenshots

<div align="center">

<img src="docs/screenshots/connection.png" alt="The connection window: server, port, SNI and SSH credentials in one place." width="760"><br><br>
The connection window: server, port, SNI and SSH credentials in one place.

</div>

## Download and install

The current version is **0.2.1**. Three Windows x64 downloads are on the [releases page](https://github.com/Star-Dust-0/fluent-tls-tunnel/releases/latest):

| File | Use it when |
| --- | --- |
| Portable ZIP | You want to unzip and run the app without installing anything. |
| Installer | You want it installed, with .NET, Windows App SDK and VC runtime included. |
| Full offline ZIP | You want the same installer, named `Install.exe`, plus Microsoft's own offline runtime installers. |

No separate runtime download is needed. Keep every extracted portable file together.

## Requirements

- Windows 11 x64.
- An SSH-over-TLS server that supports SNI.
- Administrator approval for the first automatic routing setup.

## How it connects

1. Enter the SSH-over-TLS server address, the port, the SNI hostname, and the SSH user name and password.
2. Leave TLS certificate validation on where the provider supports it. Some tunnel providers use mismatched certificates and ask you to turn it off, which weakens TLS: verify the SSH host-key fingerprint with the provider.
3. Press **Connect**. The first time, check the SSH host-key fingerprint before trusting it. A changed key needs a new decision.
4. Automatic Windows routing is on by default. Approve the administrator request. No browser proxy setup is needed; turn it off in Settings if you prefer manual SOCKS5.
5. Press **Disconnect** when you are done.

**TCP routing, not a UDP VPN.** The automatic mode routes Windows TCP connections (IPv4 and IPv6) through a temporary virtual adapter, and DNS runs over TCP inside the SSH tunnel. Apps that only use UDP are not covered, and browsers that use QUIC fall back to TCP. Local network routes and the TLS server endpoint stay direct. There is no permanent kill switch: when the tunnel drops, the normal network comes back.

## Custom DNS

Pick a network adapter, enter comma-separated DNS addresses, and turn custom DNS on before connecting. Windows asks for administrator approval. Static or DHCP-assigned settings are copied before the change and restored on disconnect or a clean exit. If the app crashes or you refuse the restore prompt, use **Restore DNS** on the next run.

## Privacy and security

Passwords live in Windows Credential Manager for the server and user name you chose, and are never written to the settings JSON, an export, the logs or a process command line. Settings files hold server addresses, user names and DNS settings: treat an export as private. Importing never connects automatically and never imports trust records. There is no tracking in the app.

## Project structure

```
fluent-tls-tunnel/
├── App.xaml, MainWindow.xaml     the WinUI 3 shell
├── ConfigCrypto.cs               the encrypted export format
├── DnsManager.cs                 custom DNS and its restore
├── CoreTests.csproj              unit tests
├── Installer.iss                 the Inno Setup installer script
├── docs/screenshots/             the screenshot above
├── 1-AppIcon.ico … 6-Square310Logo.png   the app icon set
└── .dockur-test/                 the real Windows 11 VM test
```

## Branches and releases

`main` is the only branch, and every change lands on it. Releases are cut from `main` as signed packages published on the [releases page](https://github.com/Star-Dust-0/fluent-tls-tunnel/releases), and the notes for each one live in `RELEASE_NOTES.md`, not in this file.

## Credits and license

Developed by Mohamed Elnaggar. The SSH transport uses [SSH.NET](https://github.com/sshnet/SSH.NET) (MIT); TLS uses .NET's SslStream. Third-party notices are included with the app.

MIT. See [LICENSE](LICENSE).

<div align="center">

**brought to you by [Instinct](https://instinct.com)**

</div>
