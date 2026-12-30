# tDesKit user guide

tDesKit is a desktop toolkit from tinsoftware: **control other computers by ID** (on the local network or over the Internet), **file
transfer**, **presenting**, **TV screens** and pixel-exact **screen recording**. One window, 4 modes that work today: **tRemote** remote
desktop, **tRecord** screen recorder, **tShare** presenting, **tTVKit** TV screens. Other parts (screenshot, audio recorder, remote
terminal…) only appear once they are finished.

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
Inside a mode the **header** has buttons to jump to the other mode – or **Ctrl+1** (tRemote), **Ctrl+2** (tRecord), **Ctrl+3** (tShare – presenting),
**Ctrl+4** (tTVKit – TV screens).

**Header:** click the **logo / app name** (top left) to open **About**. On the right: **version button** · **Language** (VI / EN) ·
**Text size** (90 – 175 %) · **Guide** (F1) · **About** · **Settings** (Ctrl+,). Changing the language / text size (in the header
or Settings › General) **applies instantly, no restart needed**: remote sessions, presentations, recordings in progress and anything you
typed stay as they are (remote-control windows and open chat windows keep the old wording until reopened). If a dialog is open, the
change applies as soon as it closes.

The **version button** always shows the version in use; its colour shows the update status:
- **green** ✓ – you have the latest version (click for About);
- **orange** – a new version is available (*Version 0.1.9 available*), downloading, or downloaded and waiting for *Restart to update*
  (click to update);
- **red** – your version is **outdated**: the new version has been out for 30 days or you are 2 or more versions behind (hover for
  the reason, click to update);
- **dark** – not checked yet (auto-check off / offline) – click to check now.

## 3. tRemote – Remote desktop

Two computers **on the same local network** (same router, or the same VPN) connect directly – no server, no account, no Internet needed.
Computers **in different places** can still connect **by ID over the Internet** when the controlled computer turns on *Allow connections
over the Internet* (see below). Everything (screen, mouse, keys, clipboard, files, password) is always **end-to-end encrypted**
(X25519 + ChaCha20-Poly1305).

### Connect over the Internet by ID (no shared network needed)

- On the computer to be controlled: tick **Accept connections** and **Allow connections over the Internet by ID**. The line below shows
  *Online over the Internet – others connect by typing ID …*. No port forwarding; works through 4G / NAT / company firewalls that allow HTTPS.
- On the controlling computer: type the **9-digit ID** as usual. If that computer is not on the local network, tDesKit goes over the Internet
  automatically. Password and Accept are still required, as on the LAN; the ID is checked against the other computer's key, so it cannot be faked.
- The tinsoftware server (Cloudflare) only helps the two computers **meet**: tDesKit first tries a **direct peer-to-peer (P2P) connection** through
  NAT / routers – if it works, data flows directly between the computers, faster and without the server; if the network does not allow it (symmetric
  NAT, UDP blocked) it goes through the **relay server**. The session bar shows *direct over the Internet (P2P)* or *via relay server*. Both paths
  are **end-to-end encrypted** – the server **cannot see** the screen, keys, files or passwords; it only knows the ID and IP address to pair the two
  computers and to block guessing (too many attempts → refused for a while). To learn its public address each computer asks a public STUN server
  (Cloudflare / Google) – like browser video calls.
- A computer running **Windows service mode** is online over the Internet too if this option is on before installing / updating the service –
  reachable even at the lock screen or right after a restart.

### On the computer to be controlled (e.g. a Windows / Linux build machine)

1. Open tDesKit › **tRemote**, tick **Accept connections**. Windows: if the app says the firewall may be blocking, click **Open firewall…**
   (Windows asks for administrator rights – click Yes): the app adds a rule allowing tDesKit to accept connections (TCP 47590) and answer
   discovery (UDP 47591) on **Private / Domain** networks. If the network is set to **Public**, switch it to Private in Windows Settings.
2. Click **Copy invitation** and paste it into a chat / email to the person who will connect – the message contains the computer name,
   **Computer ID** (9 digits, e.g. `432 374 671`), the **One-time password** (8 characters, renewed each time the app starts, **Change** makes a new one now), the
   **verification code**, the local address and the tDesKit download link.
   - The **Computer ID** is derived from this computer's own encryption key, generated randomly on first run – it is **not** based on the
     MAC address, serial number or computer name and cannot be traced back to the machine. Next to it is the full **verification code**
     (`ABCD-EFGH-JKLM-NPQR`) for a careful check when needed.
   - **Name · alias** (pencil button): a display name (e.g. "Build Mac mini") and an **alias** to type when connecting (e.g. `mac-mini-it` –
     a-z, digits, hyphens, 3–32 characters). An alias is only a convenience and others could pick the same one – the app still verifies the key.
   - Copying the data folder (`data\` of the portable version) to another computer gives both the same ID – the app notices and offers to **create a new ID**.
3. When someone asks to connect, a dialog shows the **computer name and address** – click **Accept** (choose whether to allow mouse /
   keyboard control and clipboard) or **Decline**. No answer within 55 seconds = declined.
4. While someone is connected, a **bar always on top of the screen** shows who is connected, with a **Disconnect** button. The list
   *Connected to this computer* lets you **Disconnect** a session or turn **Control permission** on / off at any time.
5. **Chat:** when the controlling person sends a message, the chat window opens on this computer; to write first, select the session in
   the list and click **Chat**. Enter = send, Shift+Enter = new line. Chat content is never saved to disk.
6. **History:** every connection to this computer – time, duration, result (controlled / declined / wrong password / blocked), the other
   computer's name, address and connection type (LAN / Internet / P2P). Stored only on this computer (`history.csv` in the data folder),
   with no passwords or session content; **Clear history** removes it all.

- **Let the controlling computer hear this computer's sound** (on by default): the controlling person hears what plays from this
  computer's speakers (videos, notifications, calls) – Opus at ~64 kb/s, end-to-end encrypted, never recorded. Untick it and the sound
  stops at once, even in running sessions. Windows captures the default speakers; Linux needs PulseAudio / PipeWire. Without an output
  device the Sound button does not appear on the other side.
- **Voice talk:** when the controlling person clicks Talk, this computer shows **Answer / Decline**. The microphone of this computer turns on only
  after you click Answer – while talking a red window always says *"this computer's microphone is on"* with **End** (closing it also ends the
  talk). Service mode / nobody at the computer: declined automatically. During a talk this computer's speaker sound is not sent (no echo);
  a headset is recommended.
- **Encode video on the graphics card** (off by default): when ticked, this computer uses the H.264 encoder of an NVIDIA (NVENC), Intel
  (Quick Sync) or AMD (AMF) card – lighter on the CPU, smoother on 2K / 4K screens. With no supported card, an old driver or no picture,
  tDesKit falls back to the normal encoder (x264) automatically. Presenting (tShare) always uses the normal encoder.

- **Unattended access** (always-on machine, nobody to click Accept): click **Set fixed password…** (at least 10 characters), then tick
  **Unattended access**. Anyone with the fixed password gets straight in – enable it only on your own machine and keep the password secret.
  The fixed password is stored only as a PBKDF2 hash, encrypted on this machine, and cannot be shown again.
- Once **Accept connections** is ticked, just opening tDesKit makes the computer reachable; there is no need to open tRemote.
- After 5 wrong passwords that address is locked for 1 minute (longer on repeat).
- **Windows service mode** (always-on computers nobody sits at – servers, build machines, remote PCs): set a fixed password, then click
  **Run as a Windows service…** (Windows asks for administrator rights – click Yes). tDesKit installs a Windows service so this computer
  accepts fixed-password connections **even when the screen is locked, at the sign-in screen, during a UAC prompt, after a Remote Desktop
  session disconnects or after a restart before anyone signs in**. The controlling side gets a **Ctrl+Alt+Del** button (unlock, sign in,
  Task Manager).
  - While someone is connected this computer always shows a **banner with a Disconnect button** (also on the lock screen).
  - While the service runs, one-time passwords are paused (the service holds the connection port). Changing the fixed password offers to
    update the service.
  - Click **Windows service…** › **Remove service** to uninstall (restores the Ctrl+Alt+Del policy and firewall rules).
  - Files sent to a computer running the service are saved in `C:\Users\Public\Downloads\tDesKit`; browsing / downloading is limited to
    `C:\Users\Public`.
  - On install, tDesKit copies `tDesKit-cli.exe` and ffmpeg into the service folder (`%ProgramData%\tDesKit\service\bin`, writable only by
    SYSTEM and Administrators) and runs them from there. **After updating tDesKit, click Windows service… › Update** so the service uses
    the new version. Browsing is never allowed through junctions / folder links that point outside `C:\Users\Public`.
- **The controlling side sees no picture** (message *Windows does not allow capture*…): this computer is **locked**, showing a **UAC** /
  Ctrl+Alt+Del dialog, the screen is off / asleep, or the computer is used through **Windows Remote Desktop** with that window
  minimized / closed. Windows does not let normal programs capture these screens (a security limit). Unlock / answer the dialog on
  this computer – tDesKit **retries every 3 seconds** and the picture comes back as soon as Windows allows it, no reconnect needed.

### On the controlling computer

1. Got an invitation message? Copy the whole message, click **Paste invitation** – the ID and password are filled in, click **Connect**
   (the invitation's verification code makes the app accept only that computer). If an ID you used before now answers with a different
   key, the app disconnects and warns of a possible impostor.
   Or open tDesKit › **tRemote**, in **IP address, 9-digit ID or alias** type the other computer's **Computer ID** (recommended – the app checks
   that the computer answering really owns that ID; a computer you connect to **for the first time** still shows its ID + verification code
   to compare, unless you type that computer's **fixed password**), or its alias, or its IP address (for a port other than 47590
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
   (multi-monitor – the last item **All screens** shows the whole multi-monitor desktop in one frame), **Quality**, **1:1 / Fit window**,
   **Full screen** (Ctrl+Alt+Enter to leave), **Send clipboard**, **Sound** (hear the other computer – click to mute; it then stops sending
   to save bandwidth), **Talk** (two-way microphone – the button shows *Calling…* until the other person answers, then *End*), **Chat**
   (message the person at the other computer), **Files**,
   **Disconnect**. If the connection drops → **Reconnect**.

- **Folder sync** (button on the tRemote bar): one-way – a folder on this computer → the same folder on trusted computers with a saved fixed
  password. Pick the local folder, type the folder on the other side (e.g. `D:\Data\Quotes`; its parent must exist, the last folder is
  created if missing), tick computers, click **Preview** (compare only: how many new / updated / same / conflicting files, nothing sent) then
  **Sync**.
  - Only **new** and **changed** files are sent (different size or edited later here); modification times are kept, so they are not resent.
  - **Nothing is deleted on the other computer** – files that exist only there stay. Updated files: **the old version goes to that computer's
    Recycle Bin** (recoverable); if the Recycle Bin is unavailable the file is not replaced and an error is shown.
  - A file **edited later on the other side** with different content = **conflict**: skipped, not overwritten, listed by name.
  - The app remembers the folders and computers for next time. Command line (schedulable): `tDesKit-cli --sync <folder> --to <remote folder>
    --machines all [--dry-run]`.
- **Send files to many computers** (button on the tRemote bar): tick the computers (trusted ones **with a saved fixed password**), add files /
  folders (buttons or drag and drop), type the target folder on the other side (empty = `Downloads\tDesKit` on each), click **Send**. One
  progress row per computer; a computer that is off / unreachable shows its own error while the others still receive. Folders keep their
  subfolders; name clashes get (2), (3)… Each computer must allow control (it receives files like a normal session, notice bar included).
  Command line: `tDesKit-cli --send-many all --send <file> [--to <folder>]`.
- **Multi-computer board** (button on the tRemote bar): watch up to 16 trusted computers **with a saved fixed password** at once – one
  small tile each, view only, 5 frames / second, Fast quality, no sound (a few hundred kb/s per computer). Watched computers still show the
  notice bar as in any session. Double-click a tile to open a full control session; lost connections retry after 15 seconds; closing the
  board ends every viewing session. Computers without a saved fixed password are not shown (connect once with the fixed password and keep
  *Remember fixed password* ticked).
- **Wake computer (Wake-on-LAN):** after one successful connection to a computer on the local network, tDesKit remembers its MAC address (sent
  inside the encrypted channel, stored only on this computer). When that computer is off later, select it in the trusted list and click
  **Wake computer**. The other computer must have *Wake-on-LAN* enabled in BIOS / network adapter properties (Windows: Network adapter › Power
  Management / Advanced › Wake on Magic Packet) and a cable connection; it usually works only within the same LAN.
- **Typing Vietnamese / accented text:** use the input method (Unikey, EVKey…) **on the controlling computer** – composed text is sent as is.
  Shortcuts (Ctrl+C, F5…) are sent as keys.
- You can control several computers at once – one window each.
- **File transfer:** in the session window click **Files** – a two-pane window: left **This computer**, right **Other computer**
  (double-click to open a folder, ↑ to go up, type a path and press Enter). Select **files or whole folders** (Ctrl / Shift for several)
  and click **Send to other computer →** or **← Download to this computer**: the target is the folder open in the other pane, folders are
  copied with all subfolders. Double-click a file = transfer it right away; **drag** files / folders from Explorer onto the session or
  Files window = send to the folder open on the other computer. The bottom shows each file's progress. Name clashes get (2), (3)… –
  nothing is overwritten. Each pane has **New folder** (Ctrl+Shift+N), **Rename** (F2) and a right-click menu.
  **Delete exists only in This computer** (trash button, Del key): the dialog lists every item, the files inside each folder and the total
  size; you must tick *I have checked…* before **Move to Recycle Bin** is enabled (Esc = Cancel). Deleted items always go to this computer's
  **Recycle Bin / Trash** (Windows / Linux – restorable); if that is not possible (network drive, USB…) tDesKit deletes nothing. **Files on the
  other computer cannot be deleted** – the controlled computer refuses remote delete requests (even from older versions). Drives / root
  folders cannot be renamed; service mode only works inside `C:\Users\Public`. Only while the session has control; files travel in the end-to-end encrypted channel. Older versions on the
  other computer (before 0.1.12): sent files go to `Downloads\tDesKit` there, and only single files can be downloaded.
- A normal session cannot send **Ctrl+Alt+Del** or click the admin prompt (UAC) – a Windows security limit. If you need it, install
  **Windows service mode** on the other computer (see above).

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

## 5. tShare – Present to many viewers

Many people watch your screen on the local network / VPN – team meetings, training, talks, classes. Viewers can **only watch** – no
control, clipboard or files.

1. Open tDesKit › **tShare** (Ctrl+3). Choose the **Screen** and **Picture quality** (*Sharp text* for documents and code).
2. Click **START PRESENTING**. The app shows **this computer's ID** and a 6-digit **join code** (click **New code** before starting for
   a different code).
3. Click **Copy invitation** and send it to viewers. They open tDesKit › tShare › **Watch a presentation**, pick your computer under
   *Computers presenting on the network* (or type the ID / address), enter the join code and click **Watch**.
4. While presenting, a **"Presenting – N viewers" banner** at the bottom of the screen has a Disconnect button (stops presenting). The
   **Viewers** list lets you **Disconnect viewer** one by one.

- One shared encoder serves every viewer – more viewers do not load the presenting computer more. A viewer on a slow network catches up
  within ~2 seconds without slowing the others.
- Presenting and remote control share the connection port: you can still turn remote control on / off in tRemote while presenting.
- Close chats, passwords and private windows before presenting.

**Show on TV** (Android TV / Google TV with the tDesKit app installed):

1. Open the tDesKit app on the TV. In tShare on the PC, enter the **TV address** and the **PIN** it shows, then click **Show on TV**. No PIN is needed next time.
2. The TV shows the PC screen after a few seconds. **Stop presenting** returns the TV to tTVKit; **Back to tTVKit** only stops the TV, other viewers keep watching.
3. The TV can also join by itself: choose **Watch a presentation (tShare)** on the TV, pick the computer and enter the join code with the remote.

- Picture only, **no sound yet**. Up to 1920×1080 at 20 frames per second.
- The TV connects back to the PC on port 47590: if Windows Firewall asks the first time, choose **Allow** (Private networks).

## 6. tTVKit – Design TV screens

Design a branded screensaver for **Android TV / Google TV** on the PC, preview it, then send it to the TV. The TV needs the
**tDesKit app for Android TV** (Android 6.0 or later). Samsung (Tizen) and LG (webOS) TVs cannot install it – add a Google TV box.

**Installing the app on a TV for the first time** – click **Install app on TV** in the toolbar and follow 3 steps:

1. **Prepare the TV** (once, with the remote): Settings › System › About › press **OK 7 times** on *Android TV OS build*; go back to
   System › **Developer options** and turn on **USB debugging** (and **Wireless debugging** if present). No cable needed.
2. **Choose the TV:** the app finds TVs on the network. If yours is missing, enter its IP (TV: Settings › Network & Internet). If the TV only has
   Wireless debugging, open *Pair device with pairing code* on it and enter the 6-digit code and port shown.
   TV not found: turn the TV screen on (a sleeping TV often drops off Wi-Fi), check that the TV's IP is in the network range shown at the top, then click **Scan again**. A paired TV marked *not responding* is off, asleep or on another network.
3. **Install:** when the TV asks, tick **Always allow** and choose **Allow**. The app installs, grants permissions and pairs with the PC, no PIN needed.
   Turn debugging off afterwards.

Google's ADB tool (about 8 MB) and the TV app are downloaded only when you use this feature.

**Design and send:**

1. Open tDesKit › **tTVKit** (Ctrl+4). Settings are grouped in vertical tabs on the left: **Layout** (ready-made layouts, arrangement, video), **Occasions** (templates, greeting),
   **Brand** (logo, name, tagline), **Text, colors**, **Background** (with music), **Time, weather**, **Widgets**, **Schedule**, **Notices, QR**, **Apps on the TV**.
   In a low window the tabs show icons only; point at one to see its name.
   Layouts and occasions are picked from thumbnails drawn with your own logo, colors and content.
2. The frame on the right is a scaled-down TV screen that follows every change. Click a photo in the list to see it as the background.
3. On the TV, open the tDesKit app: it shows its **address** and a 6-digit **PIN**. Enter them under **Send to TV**, then click
   **Send to TV** – the TV shows the new screen as soon as it is received. The PIN is only needed **the first time for each TV**; leave it empty afterwards.
   The app remembers the last TV and fills it in next time; the arrow next to the address lists the TVs used before.
   If the router gives the TV a new IP, the app finds the paired TV again (TV app 0.6.1 or later, open on the TV).
   Next to the **Send to TV** title the app always shows the **selected TV** (name · address · paired or not) and checks it every
   10 seconds: **green** dot = connected, **orange** = TV ready but not paired (PIN needed), **red** = the TV is not answering (tDesKit app
   not open on the TV / different network). The **Events** and **Family** windows show the TV's name in their title bar.
4. **Get from TV** brings the profile now on the TV to the PC for editing. **Save profile** writes one `.zip` file with the settings, logo,
   photos and videos – open it here or on the TV; for several identical TVs, send the same profile to each TV in turn.

**TV events** – click **Events** in the toolbar while the tDesKit app is open on a paired TV. Everything here takes effect on the TV at once, without sending the profile again.
**Show full screen on TV** uses the whole screen; **Back to tTVKit screen** returns.

- The **Widget** tab lists the settings of every widget: the ones in use are open (click a title to fold it), the others are dimmed and turn on when clicked. The *Queue, timer, score, lucky wheel* group has buttons that open the matching controls.
- **Lucky wheel:** paste names or prizes, type the current prize, click **Spin** (or press **OK** on the remote). Turn on *Draw numbers instead of names* for a number draw.
  Winners leave the wheel and go into a list; **Copy** puts it on the clipboard for Excel.
- **Guests:** turn on *Accept messages*. Guests on the same Wi-Fi as the TV scan the QR code and send text and photos, no app needed. Messages wait until you click **Approve**.
  With *Guests scan the code on TV to join* on the Wheel tab, guests add their own names. When finished, turn it off or click **New QR code**.
- **Queue:** **Call next** (F9), **Call again** (F10). The TV chimes, and reads the number if it has a voice for the current language.
- **Timer:** count down a number of minutes, or run a stopwatch from 0; pause or add minutes. At zero it chimes and counts the overtime.
- **Score:** two team names, plus and minus points.
- **Sold out:** double-click an item of the menu now on the TV to mark it sold out or available.
- **Edit names anywhere:** the lists on the phone and the PC follow the TV, so a change on one shows on the other within seconds (TV app 0.9.1 or later). Names guests add with the QR code are kept separately: click **Names added by guests** to see and remove them.
- A phone works too: open the customization page from the QR code in the TV app and find the events section.

**Family: messages and screen time** – click **Family** in the toolbar (TV app **0.9.0** or later). Off by default: on a company TV that does not use it, nothing runs in the background. The PC must be on the same network as the TV; a phone also works from far away (see *Away from home* below).

- **First time:** **Access** tab › **Grant TV permissions** (the TV needs debugging on, as when installing the app). Without a PC, open tDesKit on the TV › **Family** and grant each permission there; some TVs have no page for this, so a PC is needed.
- **Messages:** tick **Show messages on the TV while another app is open**, pick a ready-made line or type your own, add a photo if you like, then **Send to TV**. The message fills the screen over whatever is playing; when someone presses OK, you see *read* here. Choose how long it stays, and whether the TV then keeps playing, stops, or turns its screen off. With several paired TVs, tick the others to send to all at once. If the TV is off, the message waits until it is on again.
- **Screen time:** minutes per weekday and weekend day, bedtime, and eye break reminders. The TV warns 10 and 2 minutes ahead, then shows a lock screen. The home screen, tTVKit and apps you pick are not counted.
- **The parent code** has 4 digits and is not the PIN shown on the TV. **Without a code the TV only reminds and never locks.** On the lock screen choose **Parents** and enter the code to allow more time, or to watch for 2 hours without counting.
- **Asking for more time, chores:** your child asks on the lock screen, and time is added only after you click **Allow** on the PC or phone. You set how many requests are allowed per day.
- **Test lock screen** opens by itself after 2 minutes. **Forgot code** removes the old code (through debugging), then you set a new one.
- **Away from home over 4G or 5G** (TV app **0.10.0** or later): on the TV open tDesKit › **Family**, turn on **Allow remote use over the internet**, choose **Pair a phone for remote use** and scan the QR code with your phone camera. Bookmark the page that opens: from there you can message the TV, lock it and allow more time from anywhere, with no port forwarding. Screen time still asks for the parent code once on each phone. The QR code works once, within 10 minutes.
- **Several TVs on one phone:** scan the QR code of each TV. They become buttons at the top of the page: a green dot means online, a red dot means your child is asking for time. Tick **Send to all TVs** to message them at once, or press **Lock all TVs**; the page names any TV that could not be reached. Screen time and the parent code stay separate for each TV.
- **Customize the TV remotely:** on the same page, tap **Customize TV** to change the name, logo, layout, photos, music, notices and events, just like the page at home. If a parent code is set, you need to enter it. Files sent remotely can be up to 40 MB; copy whole profiles between TVs on the home network. Needs TV app 0.11.0 or later.
- **Turn the TV on and off from your phone** (TV app **0.12.0** or later, needs the *Turn the screen off* permission under **Family**): see **Turn the TV on and off** on both the page at home and the remote page. It has **Turn on**, **Turn off** and **Turn off all TVs**; **Turn off after** 15 minutes to 1 hour 30 minutes; and **Turn on and off on a schedule** with separate times per weekday. The TV warns 1 minute before turning off, and pressing OK on the remote keeps it on. At the start time the TV opens the tTVKit screen, which suits counters and lobbies.
- **The TV does not turn on by itself?** It depends on the maker: the TV must stay plugged in, and must keep its network and timers while asleep. The *Last start* line shows whether the TV lit up on time. Look for a quick start option in the TV power settings and turn it on.
- **Notifications when your child asks for more time:** on the phone page tap **Notify me when my child asks for more time**. On iPhone and iPad, first tap Share › **Add to Home Screen**, open tDesKit TV from there, then pair with the link from **Pair another phone**.
- **Removing a phone:** on the TV, in **Family**, select the phone and choose **Remove**. When the TV is off or offline the page says so and reconnects by itself. Everything is encrypted between the phone and the TV; the tinsoftware server only passes it on and neither reads nor stores it.
- **To uninstall the TV app,** click **Turn Family off on the TV** first: while tDesKit may turn the screen off, the TV does not allow uninstalling it.
- **Not blocked:** a factory reset of the TV, or switching to a set-top box or console on HDMI (depends on the TV). Some brands stop background apps: look for an autostart setting on the TV and allow tDesKit.

**Good to know:**

- Sending **replaces everything** on that TV: settings, logo and photos. To keep the old version, click **Get from TV**, then **Save profile** first.
- The current design is saved on this PC automatically and is still there next time. The PIN is never saved; the PC keeps a separate
  pairing key for each TV (encrypted on this PC). To unpair, choose **Forget paired computers and phones** on the TV.
- Once a screen has been designed, opening tDesKit on the TV shows tTVKit right away. Press **OK** or **Back** on the remote for the menu (address, PIN, tShare).
- The PC can control the TV while the tDesKit app is **open** on it – not while the TV is in another app or showing the Android screensaver.
- **Ready-made layouts** (Layout tab) switch the arrangement in one click: minimal, reception, meeting room, office, shop, family, hotel, café,
  classroom, world clock,
  lunar almanac, moving. Your logo, text, colors and photos stay. While the TV shows tTVKit, **left / right** on the remote also switches;
  the cycle includes **Your layout**, which returns to the screen you designed.
- **Widgets:** guest welcome, month and week calendars, lunar almanac, countdown, upcoming holidays, quotes, world clock, Wi-Fi QR code, staff birthdays, meeting rooms, payment QR (VietQR, Vietnamese banks), rates and gold price,
  timer, scoreboard, wishes QR, now serving – shown in the order you turn them on. Reorder them under **Order on the TV** (**Up**, **Down**). A slightly full column shrinks to fit; if that is not enough, the app names the widgets left out.
- **Place widgets with the mouse:** drag a widget in the preview to move it, drag the square at its bottom-right corner to resize it (40–250%). Widgets snap to the margins, the center lines and each other; an orange guide shows what they snap to. Double-click a widget to return it to the column; **Return to automatic places** returns all of them. Choosing another ready-made layout clears these positions.
- **QR code** on the screen (notices and QR tab): move and resize it like a widget; its caption follows. Double-click it or click **Move the code back to the corner** to undo. Needs TV app **0.8.2** or later.
- **Two new arrangements:** *Right side* (logo and clock on the right, widgets on the left) and *Large clock* (a very large clock in the middle, a small logo below). Needs TV app **0.8.2** or later.
- **Video widget:** repeats a video file or a YouTube link, with or without sound. A file chosen for the widget no longer plays as the background. A slow TV may not play two videos at once; use photos as the background then. Both features need TV app **0.8.0** or later. Enter **own dates** one per line, day first: `24/12/2026 Opening day`, `28/12 Lan's birthday`;
  add `âm` after the date for a lunar date.
  Staff birthdays: `Nguyen Van An 15/08/1990` (day first), or paste two columns from Excel. Meeting rooms: `24/12 09:00-10:30 Room A | Weekly meeting`; use `T2`…`CN` (Monday…Sunday)
  instead of the date for a weekly booking. Test the payment QR with your own banking app before using it. Automatic rates update once a day and are for reference only; type your own shop's prices by hand.
- **Menu, price list** (Layout tab): one item per line, e.g. `Iced coffee | 25.000`; a line ending in `:` is a group name. Long menus turn pages by themselves.
- **Schedule:** turn on automatic holiday templates so Tet, Christmas and others appear and go away by themselves, or add your own rules, e.g. the menu from 06:00 to 10:00 and a video in the afternoon.
  Rules higher in the list win. A schedule only changes what is showing; the screen you designed stays as it is.
- **Turn off unused TV apps** (Apps on the TV tab › *Tidy up TV apps*): lists the apps on the TV entered under Send to TV; click one to turn it off or back on. An app that is off does not run or show up on the TV, and its data is kept. Apps the TV needs are locked. Debugging must be on, as when installing the app; some brands block turning off their own apps, and ads built into the home screen may remain.
- **Logo** (Brand tab): resize it from 50 to 200 % (TV app **0.8.1** or later), round the corners, fade it by a percentage, or put a white plate behind it when it is hard to read on a photo. Needs TV app **0.8.0** or later.
- **Company name and tagline text** (Brand tab): size each line from 50 to 200 %; turn on *Use its own font and color* to override the shared font and color from the text tab. Needs TV app **0.8.1** or later. Bold and italic for each line need TV app **0.8.5** or later.
- **Fonts and colors:** 6 font sets with full Vietnamese support, 10 color themes, or pick your own text, clock and accent colors.
- **Background patterns** (when the background type is *Gradient*): waves, hills, honeycomb, dots, rays, bokeh, starry sky, polygons, blossoms. They follow the background and accent colors.
- **Clock style:** digital, analog, LED, flip cards; turn on **Show seconds** if needed.
- **Clock and date text** (clock and weather tab; TV app **0.8.5** or later): the clock, the date and the lunar date each have their own font, size from 50 to 200 %, bold and italic. Text that is too big shrinks to fit; in the three-column board, menu and video layouts the bar holding the clock is low, so the clock and date shrink to fit it. The LED clock has no font, only its size changes.
- **Apps on the TV:** click **Get the app list from the TV**, tick the apps you use most (YouTube, Apple TV…), use **Move earlier** to reorder, then **Send to TV**. While the TV
  shows tTVKit, press **down** for the app row, left / right to choose, **OK** to open, **Back** to close.
- **Karaoke** (TV app 0.8.3 or later): in the app's menu on the TV, choose **Sing karaoke (tKaraokeList)**. The TV opens a karaoke room and shows a large QR code. Scan it with a phone camera, find a song and tap **Hàng chờ** (queue) to play it on the TV. The first person to scan runs the room and approves everyone who joins later. While a song plays, press any key on the remote to show *next*, *pause* and *replay*; **Back** returns to the list, and Back again leaves. Come back within an hour to rejoin the same room. The karaoke page is in Vietnamese and needs Internet. Songs play in the YouTube player, so YouTube may show its own ads.
- **Run events with the remote** (TV app 0.8.3 or later): in the app's menu on the TV, choose **Events**, then the one to open. A key hint shows at the bottom; pressing a key that does nothing brings it back. **Back** closes the event.
  Queue: **OK** or **right** calls the next number, **down** calls it again, **left** goes back one. Timer: **OK** starts or pauses, **up / down** adds or removes 1 minute, **left / right** while paused picks 5, 10, 15 or 30 minutes. Scoreboard: **left / right** chooses the team, **up / down** adds or takes 1 point. Guest wishes: **OK** reviews waiting wishes, **left / right** shows others. From TV app 0.8.4, **hold OK** to start over (the TV asks first): the wheel clears its winners and keeps the names, the queue goes back to the start, the timer returns to its starting time, the score returns to 0 – 0. Names, team names and counter numbers are still typed on the PC or phone.
- **Show tTVKit when the TV turns on:** turn this on in the app's menu on the TV. tTVKit then appears after the TV starts or wakes up, even if the maker does not allow changing the home screen.
  If the TV asks for *Display over other apps*, allow it. Some makers also block apps from starting by themselves – look for that option in the TV settings.
- **Occasion templates:** birthday, New Year, Lunar New Year (Tet), Mid-Autumn, Christmas, Women's Day, Teachers' Day, grand opening, wedding, guests, sale.
  Each one sets the greeting, colors, pattern and effect; edit the greeting as you like. New Year, Tet and Christmas can also count down.
  Type `{year}` to fill in the year and `{tet}` for the lunar year name. Choose **None** to go back to exactly the screen you had before.
- **Animated effect** (Background section): fireworks, petals, balloons, confetti, hearts, snow. The preview draws a still picture; the TV animates it.
- **Background music:** add MP3, M4A, AAC, OGG, OPUS, FLAC or WAV files (up to 200 MB each). The TV plays them in order, then repeats.
- **Full-screen looping video:** choose it under **Layout**. Use files from this computer (played in order, then repeated) or paste the link of one
  YouTube video. YouTube needs Internet access, may insert ads, and cannot play videos whose owner blocks embedding.
- Only use music and video you have the right to play, especially in public places.
- Events, schedules, the menu layout and the eight new widgets (birthdays, rooms, payment QR, rates, timer, score, wishes, now serving) need TV app **0.7.0** or later.
- Occasion templates, effects, music and the video layout need TV app **0.6.0** or later.
- Fonts, text colors, patterns, clock styles, the app row and showing at start-up need TV app **0.5.0** or later.
- **Scrolling text** (under Notices) joins the notices into one line that keeps moving on the TV.
- **Show PC screen** puts the computer screen on the TV – see section 5.
- **Update TV app** downloads the latest tDesKit app for Android TV and sends it to the paired TV. Without Internet access, choose an APK file you
  already have. The TV may ask for confirmation – follow it with the remote. The TV app also checks for new versions once a day.
- Photos larger than 4K are reduced and rotated upright when added. Videos and WebP photos need ffmpeg to appear in the preview; without
  it they can still be sent, and the preview only shows the file name.
- The temperature in the preview is a sample – the TV gets the real weather itself (source: MET Norway).
- The PC and the TV connect directly on the local network without encryption: send only on a network you trust, and use only a guest Wi-Fi
  in the QR code.
- **Input tool (Unikey, EVKey…) not working?** Windows blocks it when tDesKit runs as administrator. Close the app and open it normally, or run the input tool as administrator.
- The preview is close to the TV but does not show slow photo motion, transitions or the moving block of the *Moving* layout.

## 7. Command line

`tDesKit-cli` (or `tDesKit` with arguments) runs without a window:

```
tDesKit-cli --host [--password <pw>] [--fixed-password <fixed pw>] [--port 47590] [--name <name>] [--alias <alias>]
tDesKit-cli --connect 432374671 --password <pw> --seconds 10        (9-digit ID; new computer: add --trust after comparing the verification code, or --fp)
tDesKit-cli --connect 192.168.1.20 --password <pw> --fp ABCD-EFGH-JKLM-NPQR --seconds 10
tDesKit-cli --connect 432374671 --seconds 10           (uses the saved fixed password; --no-save-pass: don't save)
tDesKit-cli --discover
tDesKit-cli --id          (print this computer's ID)   ·   tDesKit-cli --new-id   (create a new ID)
tDesKit-cli --screens     (with capture state: desktop=locked / rdp-off / rdp)
tDesKit-cli --connect 432374671 --password <pw> --send a.zip --send b.pdf      (send files – saved in Downloads\tDesKit there)
tDesKit-cli --connect 432374671 --password <pw> --get "C:\Users\Public\log.txt" --ls "C:\Users\Public"
tDesKit-cli --connect 432374671 --password <pw> --screen all --chat "Hello"   (view all screens, send a message)
tDesKit-cli --connect 432374671 --password <pw> --save-audio sound.ogg    (save the other computer's sound as Opus; --no-audio: no sound)
tDesKit-cli --connect 432374671 --password <pw> --talk         (voice talk; the other side must click Answer, or run --host --talk-accept)
tDesKit-cli --wake 432374671       (wake a trusted computer with Wake-on-LAN – ID, name or MAC address)
tDesKit-cli --host --hwenc ...     (encode on the graphics card when available)   ·   tDesKit-cli --history   (connection history)
tDesKit-cli --host --present 123456 [--present-screen 0]                     (present; viewers join with code 123456)
tDesKit-cli --host --relay ...     ·     tDesKit-cli --connect <ID> [--no-relay | --relay-only] [--no-p2p]     (over the Internet by ID)
tDesKit-cli --service-install [--fixed-password <fixed pw>]  ·  --service-uninstall  ·  --service-status   (Windows, administrator)
tDesKit-cli --record-screen video.mp4 --region 0,0,1920,1080 --canvas 1080x1920 --fit fill --seconds 30
tDesKit-cli --tv-check profile.zip                                             (check a tTVKit profile)
tDesKit-cli --tv-send profile.zip --tv 192.168.1.20 --pin 123456 [--preview]   (send to the TV)
tDesKit-cli --tv-get profile.zip --tv 192.168.1.20 --pin 123456                (get the profile from the TV)
tDesKit-cli --tv-scan                                                          (find TVs on the network)
tDesKit-cli --tv-install 192.168.1.20                                          (install the app on a TV with debugging on)
tDesKit-cli --selftest-crypto
tDesKit-cli --browser-status  ·  --browser-install [chrome,edge,firefox…]  ·  --browser-uninstall   (tKit tinsoftware browser extension)
```

`--host` is for unattended machines (build machines, servers): anyone with the password gets in – run it only when you mean to allow
access; the password comes from `--password` or the `TDK_PASSWORD` environment variable (otherwise a one-time password is generated and printed).

### tKit tinsoftware browser extension

The **tKit tinsoftware** extension (Chrome, Edge, Brave, Cốc Cốc, Firefox) is shared by all tKit apps. Turn it on once: **Settings › Linked
apps › Browser – tKit tinsoftware extension › CONNECT BROWSERS** (or `tDesKit-cli --browser-install`), install the extension, then click
*Refresh* in the extension. **Disconnect** to stop.

- Select an IP address, computer name or tDesKit ID on a web page › right-click › **Connect with tDesKit**: tDesKit opens tRemote and **only
  fills in the address** – check it, then click **Connect** yourself; the other computer still asks for the password and the person there
  clicks Accept as usual.
- In the extension's tDesKit panel: buttons that open **tRemote**, **tRecord**, **tShare** directly; **Find tDesKit computers on the network**
  (name · IP · ID of computers accepting connections – click to fill in the address); a status line shows whether this computer accepts connections.
- The extension **never** connects on its own, never turns on remote control, never records / presents for you and never receives
  passwords, join codes or keys. If tDesKit is already open, the extension's command goes to the open window.

## 8. FAQ

- **Not found / cannot connect?** Both computers must be on the same network; the other one has *Accept connections* ticked and clicked
  **Open firewall…** (if the app suggests it); the Windows network is set to Private. Try connecting by IP address and `ping` the other computer.
- **Do I need Internet / an account?** No account. On a local network / VPN no Internet is needed; in different places Internet is needed
  to go through the relay server.
- **Controlling a computer elsewhere (outside the local network)?** Turn on *Allow connections over the Internet by ID* on that computer and
  type its ID (section 3). A VPN still works too (type the VPN IP). **Do not forward port 47590** on your router.
- **What if the other computer is locked / at the sign-in screen?** Install **Windows service mode** on that computer (section 3) – without
  the service Windows does not let normal programs capture or control the lock screen, UAC or Ctrl+Alt+Del.
- **Choppy picture?** Choose *Fast* quality, use a cable instead of Wi-Fi, or make the session window smaller.
- **Frozen picture / 0 fps while the other computer is open in Remote Desktop (mstsc)?** When the Remote Desktop window is **minimized**,
  Windows stops drawing that session's screen, so nothing can capture it (other tools too). Fix: restore the Remote Desktop window; or on
  **the computer running Remote Desktop** click **Keep RDP picture** (shown on the tDesKit session bar when this happens – it sets Windows'
  `RemoteDesktop_SuppressWhenMinimized`, no admin rights needed), then close and reopen Remote Desktop; or install **Windows service mode**
  on the controlled computer (the service runs on the main screen, independent of Remote Desktop). If the Remote Desktop window was
  **closed**, only service mode can connect.
- **Privacy:** screen, input, clipboard, files and recordings are always end-to-end encrypted and never sent to tinsoftware; over the
  Internet via the relay server, the server only sees encrypted data. Only control / record computers you own or whose user agrees.
