# tDesKit user guide

tDesKit is a desktop toolkit from tinsoftware: **control another computer on your local network** and **record the screen**
with pixel-exact regions. One window, 2 modes that work today: **tRemote** remote desktop, **tRecord** screen recorder. Other parts
(screenshot, audio recorder, file transfer, remote terminal…) only appear once they are finished.

> Preview 0.1. Bugs or feature requests: tinsoftware89@gmail.com

## 1. Installation

- **Windows 10 / 11 (64-bit):** download `tDesKit-win64.zip` from
  [Releases](https://github.com/tinsoftware/tDesKit-releases/releases/latest), extract, run `tDesKit.exe`. No installer.
  SmartScreen may warn because the file is not signed yet: *More info* → *Run anyway*.
- **Linux (x86_64, X11 session):** download `tDesKit-linux-x86_64.tar.gz`, extract, install `libgtk2.0-0 ffmpeg libxtst6`
  (`sudo apt install libgtk2.0-0 ffmpeg libxtst6`), run `./tDesKit`. **Wayland** sessions are not supported yet – log in with "Ubuntu on Xorg".
- **macOS:** in development (a Mac being controlled needs the Screen Recording and Accessibility permissions).
- **First use:** the app offers to download **ffmpeg** (about 130 MB, once) – the open-source tool that captures, encodes and decodes video.
- **Portable on USB:** create an empty `portable.txt` next to `tDesKit.exe` → data is stored in the `data\` folder next to it.
- **Change the install folder (Windows):** Settings › License & updates › **Install folder** › **Move…** – pick a new folder (empty,
  or the app creates a `tDesKit` subfolder), the app copies the whole folder (settings, ffmpeg), reopens from the new place, deletes
  the old one and fixes Desktop / Start menu shortcuts. If this computer accepts connections, click **Open firewall…** in tRemote
  once more (the firewall rule is tied to the exe path).

## 2. Home screen

Click a card to open a mode; **Home** (or Esc) goes back, each mode keeps its work.
Inside a mode the **header** has buttons to jump to the other mode – or **Ctrl+1** (tRemote), **Ctrl+2** (tRecord).

**Header:** click the **logo / app name** (top left) to open **About**. On the right: **version button** · **Language** (VI / EN) ·
**Text size** (90 – 175 %) · **Guide** (F1) · **About** · **Settings** (Ctrl+,).

The **version button** always shows the version in use; its colour shows the update status:
- **green** ✓ – you have the latest version (click for About);
- **orange** – a new version is available (*Version 0.1.9 available*), downloading, or downloaded and waiting for *Restart to update*
  (click to update);
- **red** – your version is **outdated**: the new version has been out for 30 days or you are 2 or more versions behind (hover for
  the reason, click to update);
- **dark** – not checked yet (auto-check off / offline) – click to check now.

## 3. tRemote – Remote desktop

Both computers must be **on the same local network** (same router, or the same VPN). The connection is direct between the two
machines – no server, no account, no Internet needed. Everything (screen, mouse, keys, clipboard, password) is **end-to-end encrypted**
(X25519 + ChaCha20-Poly1305).

### On the computer to be controlled (e.g. a Windows / Linux build machine)

1. Open tDesKit › **tRemote**, tick **Accept connections**. Windows: if the app says the firewall may be blocking, click **Open firewall…**
   (Windows asks for administrator rights – click Yes): the app adds a rule allowing tDesKit to accept connections (TCP 47590) and answer
   discovery (UDP 47591) on **Private / Domain** networks. If the network is set to **Public**, switch it to Private in Windows Settings.
2. Click **Copy invitation** and paste it into a chat / email to the person who will connect – the message contains the computer name,
   **Computer ID** (9 digits, e.g. `432 374 671`), the **One-time password** (8 characters, **Change** makes a new one), the local address
   and the tDesKit download link.
   - The **Computer ID** is derived from this computer's own encryption key, generated randomly on first run – it is **not** based on the
     MAC address, serial number or computer name and cannot be traced back to the machine. Next to it is the full **verification code**
     (`ABCD-EFGH-JKLM-NPQR`) for a careful check when needed.
   - **Name · alias** (pencil button): a display name (e.g. "Build Mac mini") and an **alias** to type when connecting (e.g. `mac-mini-it` –
     a-z, digits, hyphens, 3–32 characters). An alias is only a convenience and others could pick the same one – the app still verifies the key.
   - Copying the data folder (`data\` of the portable version) to another computer gives both the same ID – the app notices and offers to **create a new ID**.
3. When someone asks to connect, a dialog shows the **computer name and address** – click **Accept** (choose whether to allow mouse /
   keyboard control and clipboard) or **Decline**. No answer within 55 seconds = declined.
4. While someone is connected, a **bar always on top of the screen** shows who is connected, with a **Disconnect** button. The list
   *Connected to this computer* lets you **Disconnect** a session or **Toggle control** at any time.

- **Unattended access** (always-on machine, nobody to click Accept): click **Set fixed password…** (at least 10 characters), then tick
  **Unattended access**. Anyone with the fixed password gets straight in – enable it only on your own machine and keep the password secret.
  The fixed password is stored only as a PBKDF2 hash, encrypted on this machine, and cannot be shown again.
- After 5 wrong passwords that address is locked for 1 minute (longer on repeat).
- **The controlling side sees no picture** (message *Windows does not allow capture*…): this computer is **locked**, showing a **UAC** /
  Ctrl+Alt+Del dialog, the screen is off / asleep, or the computer is used through **Windows Remote Desktop** with that window
  minimized / closed. Windows does not let normal programs capture these screens (a security limit). Unlock / answer the dialog on
  this computer – tDesKit **retries every 3 seconds** and the picture comes back as soon as Windows allows it, no reconnect needed.

### On the controlling computer

1. Got an invitation message? Copy the whole message, click **Paste invitation** – the ID and password are filled in, click **Connect**.
   Or open tDesKit › **tRemote**, in **IP address, 9-digit ID or alias** type the other computer's **Computer ID** (recommended – the app checks
   that the computer answering really owns that ID, no verification question), or its alias, or its IP address (for a port other than 47590
   write `address:port`). Or click **Find computers on the network** and pick one (name, ID, alias, address – the list also refreshes every
   10 seconds while tRemote is open). IDs and aliases are looked up on the local network (sent on every network adapter: LAN, Wi-Fi, VPN…).
2. Type the **Password**, choose the **Picture quality** (Fast for weak Wi-Fi · Balanced · Sharp text for wired LAN – easier to read code),
   tick **View only** if you only need to watch. Click **Connect**.
   - **Remember fixed password** (on by default): after you sign in to the other computer with its **fixed password** (unattended
     access) the app saves that password **encrypted** on this computer (with this computer's own key – copying the data folder to
     another computer does not reveal it). Next time pick that computer in the list or type its ID / address again; the password box
     shows *saved – leave empty* → just click **Connect**. One-time passwords are never saved; if the other computer changes its
     password, the saved one is deleted on the first failed attempt.
3. Connecting by IP or alias to a computer for the first time: the app shows its **Computer ID** and **verification code** – compare them with
   the other screen and click **Yes** if they match. It will not ask again; if the other computer's key changes (possible impersonation) it asks again.
4. Session window: the top bar shows status, latency (ms), speed (Mbps), frames per second. Choose the other computer's **screen**
   (multi-monitor), **Quality**, **1:1 / Fit window**, **Full screen** (Ctrl+Alt+Enter to leave), **Send clipboard**, **Disconnect**.
   If the connection drops → **Reconnect**.

- **Typing Vietnamese / accented text:** use the input method (Unikey, EVKey…) **on the controlling computer** – composed text is sent as is.
  Shortcuts (Ctrl+C, F5…) are sent as keys.
- You can control several computers at once – one window each.
- Windows does not allow simulating **Ctrl+Alt+Del** or the admin prompt (UAC) – a Windows security limit.

## 4. tRecord – Screen recorder (preview)

1. **Source:** a monitor, or **Region (X, Y, width, height)** then type **X, Y, Width, Height** (physical pixels; monitors left of / above the main one have
   negative coordinates), or click **Select on screen**: drag to draw, drag inside to move, drag the 8 handles to resize,
   arrow keys move 1 px (Shift 10 px, Ctrl resizes), **Enter** done, **Esc** cancel.
2. **Output frame:** *Keep the region size*, or presets 16:9 (1280×720, 1920×1080, 2560×1440, 3840×2160), 9:16 (1080×1920 – Shorts,
   TikTok, Reels), 1:1, 4:5, 4:3, 21:9. When the region's ratio differs: **Fit** (black bars), **Fill** (crop edges) or **Stretch**
   (distorted). Tick **Lock the selection ratio…** so drawing a region always matches the output ratio.
3. **Quality:** frames per second (15 – 60), Light / Balanced / Sharp, **MP4** or **MKV**, mouse cursor, default microphone.
4. Click **Start recording** (F9). A floating **● REC** box appears outside the region with a **Stop** button. **Stop** (F9) saves.
5. The **Recorded** list on the right – double-click to open; **Open folder** shows all.

- MP4 files are fragmented: if the computer shuts down suddenly, what was recorded still opens.
- Not in this preview yet: pause / resume, system audio, webcam, live annotation, global hotkeys.

## 5. Command line

`tDesKit-cli` (or `tDesKit` with arguments) runs without a window:

```
tDesKit-cli --host [--password <pw>] [--fixed-password <fixed pw>] [--port 47590] [--name <name>] [--alias <alias>]
tDesKit-cli --connect 432374671 --password <pw> --seconds 10        (9-digit ID – verified automatically)
tDesKit-cli --connect 192.168.1.20 --password <pw> --fp ABCD-EFGH-JKLM-NPQR --seconds 10
tDesKit-cli --connect 432374671 --seconds 10           (uses the saved fixed password; --no-save-pass: don't save)
tDesKit-cli --discover
tDesKit-cli --id          (print this computer's ID)   ·   tDesKit-cli --new-id   (create a new ID)
tDesKit-cli --screens     (with capture state: desktop=locked / rdp-off / rdp)
tDesKit-cli --record-screen video.mp4 --region 0,0,1920,1080 --canvas 1080x1920 --fit fill --seconds 30
tDesKit-cli --selftest-crypto
```

`--host` is for unattended machines (build machines, servers): anyone with the password gets in – run it only when you mean to allow
access; the password comes from `--password` or the `TDK_PASSWORD` environment variable (otherwise a one-time password is generated and printed).

## 6. FAQ

- **Not found / cannot connect?** Both computers must be on the same network; the other one has *Accept connections* ticked and clicked
  **Open firewall…** (if the app suggests it); the Windows network is set to Private. Try connecting by IP address and `ping` the other computer.
- **Do I need Internet / an account?** No. This version connects directly on the local network / VPN.
- **Controlling a computer elsewhere (outside the local network)?** For now, put both computers on the same network with a VPN (company VPN,
  Tailscale, ZeroTier, WireGuard…) and type the other computer's **VPN IP address** (ID / alias lookup only works within the same subnet).
  **Do not forward port 47590** on your router. Direct Internet connections by ID (rendezvous server + end-to-end encrypted relay) are on the roadmap.
- **Choppy picture?** Choose *Fast* quality, use a cable instead of Wi-Fi, or make the session window smaller.
- **Privacy:** screen, input, clipboard and recordings never go through a server and are not sent to tinsoftware. Only control /
  record computers you own or whose user agrees.
