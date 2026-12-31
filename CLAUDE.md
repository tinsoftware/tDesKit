# tDesKit – quy ước khi phát triển

> Gọi tắt khi trao đổi với AI: **tDK**. Giao diện, tài liệu, commit luôn ghi tên thật **tDesKit** (TinSoftware + Desk + Kit).
> Tiền tố mã: unit `tdk_*`, dự án `tdk.lpi`, khoá tKit Link `tdk`, mã bản quyền `TDK-…`, biến môi trường `TDK_*`.
> Thương hiệu & quy tắc chung hệ sinh thái tinsoftware: skill **TS-SKILL** (`.claude/skills/ts-skill/SKILL.md`, bản gốc ở repo
> `tinsoftware/tVietCalendar` – sửa bên đó trước rồi chép sang), tóm tắt `docs/BRAND.md`, `docs/DESIGN.md`.
> **Giao diện app PC theo tGKIT** – `docs/tGKIT.md` (bản gốc ở tFolderAudit, sửa ở đó rồi chép y nguyên sang).
> Liên kết giữa các app tKit: skill **tkit-link** (bản gốc ở tFolderAudit). Khuôn mã: **tCamKit** (`tinsoftware/tCamKit`, gốc tMediaKit) –
> unit `tdk_ui`, `tdk_sys`, `tdk_i18n`, `tdk_assets`, `tdk_field`, `tdk_combo`, `tdk_menu`, `tdk_view`, `tdk_update`, `tdk_license`,
> `tdk_settings`, `tdk_crypto`… chép từ `tcc_*` tương ứng (chỉ đổi tên); sửa lỗi chung thì sửa cả bên kia.

## Ghi nhớ – vai trò của Claude

- Ý tưởng là của người dùng; Claude **tư vấn** để làm đúng chuẩn, đúng thuật ngữ, đề xuất cách tốt hơn khi thấy chưa ổn.
  Tham chiếu tool cùng loại về quy trình: AnyDesk, TeamViewer, UltraViewer, RustDesk, Parsec (điều khiển từ xa) · OBS, Bandicam,
  ShareX, ScreenToGif (quay màn hình) – không ghi tên sản phẩm tham khảo trong giao diện, không chép giao diện / mã của họ.
  **RustDesk là AGPL-3.0** – chỉ học ý tưởng, không chép mã.
- Mục tiêu **ra thị trường quốc tế**: mọi chữ hiển thị dịch được (Tiếng Việt + English trước), thuật ngữ theo `docs/thuat-ngu.md`.
- Trang giới thiệu: `https://tinsoftware.net/app/tdeskit` (`AppPageUrl`). Bản phát hành: kho `tinsoftware/tDesKit-releases`.
- Bản đặc tả đầy đủ (tầm nhìn 16 module) do chủ dự án giữ – **không** đưa vào kho công khai; `docs/prd.md` ghi phạm vi từng giai đoạn
  và các quyết định kỹ thuật.
- **Bảo mật & quyền riêng tư (đã chốt):**
  - Kết nối thẳng hai máy trong LAN / VPN, **mã hóa đầu cuối kể cả trong LAN**; không tài khoản, không telemetry. **Qua Internet bằng ID**
    chỉ khi chủ máy bật (mặc định tắt) – đi qua máy chủ chuyển tiếp của tinsoftware (`web/src/relay.js`), máy chủ chỉ chuyển byte đã mã hóa
    tDK1, chỉ biết ID + IP; máy được điều khiển phải chứng minh giữ khoá của ID (không ai đăng ký giả ID), máy điều khiển kiểm khoá ↔ ID
    (`ExpectId`) nên relay không giả được máy; giới hạn lần thử / số phiên ở relay + khoá dò mật khẩu ở máy. LAN luôn được ưu tiên.
  - Mặc định **không nhận kết nối**; chủ máy bật. Mật khẩu một lần (8 ký tự, ~40 bit) + **Chấp nhận / Từ chối** (tự từ chối sau
    55 giây). Truy cập không người trực chỉ khi chủ máy đặt **mật khẩu cố định** (≥ 10 ký tự, chỉ lưu khoá PBKDF2 đã mã hóa) và tích bật.
  - Đang bị điều khiển → **dải báo luôn nổi trên cùng màn hình** có nút Ngắt (`TSessionBadge`); không có chế độ ẩn / chạy lén.
  - Quyền (điều khiển, clipboard) **kiểm ở máy được điều khiển với từng tin**, thu hồi được giữa phiên; mất kết nối → nhả mọi phím.
  - Sai mật khẩu 5 lần → khoá địa chỉ đó 1 phút, tăng gấp đôi tới ~1 giờ; mỗi lần sai trả lời chậm ~1 giây. Khoá theo IP (`FailKey` bỏ
    tiền tố "Internet " / "P2P "), hai bằng chứng (như gõ + chữ thường) tính hai lần sai, ≥ 10 lần sai / phút (mọi địa chỉ) → chậm thêm 4 giây.
    Chưa xác thực: ≤ 3 mỗi địa chỉ, tổng ≥ 6 thì cắt cái cũ nhất (`EvictPreAuth`, không từ chối người mới), khung nhận ≤ 4 KB (`MaxFrameIn`)
    tới khi vào phiên; `ReapStale` chạy cả ở luồng nghe. Gói tìm máy UDP chỉ trả lời nguồn nội bộ (`LocalSource`).
  - **ID 9 số chỉ ~30 bit** – tạo được khoá trùng ID: máy điều khiển từ chối nếu ID đã từng vào bằng khoá khác (`KnownFpOfId`); mật khẩu
    đã lưu chỉ gửi cho đúng máy đã lưu (`SavedPasswordFor(…, Fp)` → `ExpectFp`, cả bảng nhiều máy / gửi nhiều máy / đồng bộ); lời mời có
    **mã xác minh** (Dán lời mời → `ExpectFp`); relay không cho khoá khác chiếm chỗ máy đang online (4409), giới hạn lượt `host` / `status`
    theo IP, đóng kết nối máy chưa xác minh sau 15 giây (alarm), từ chối bí mật chung toàn 0. **Gõ ID máy mới → hỏi xác minh** như gõ IP
    (chủ dự án chốt 12/2026), **trừ khi đã biết mật khẩu cố định**: mật khẩu gõ ≥ `FIXED_PASS_MIN` (10) ký tự – mật khẩu một lần luôn 8 ký tự –
    hoặc mật khẩu đã lưu / lời mời có mã xác minh (`ExpectFp`). Không dựa vào cờ `fixed` máy kia trả về (máy giả cũng khai được).
  - Không log mật khẩu, khoá, nội dung clipboard / màn hình. Không vượt cơ chế cấp quyền của hệ điều hành (UAC, Ctrl+Alt+Del,
    quyền Ghi màn hình / Trợ năng của macOS). Màn hình khoá / đăng nhập / UAC / Ctrl+Alt+Del chỉ qua **chế độ dịch vụ Windows** do chủ
    máy tự cài bằng quyền quản trị (`tdk_winsvc` – cơ chế dịch vụ + `SendSAS` chính thức của Windows): chỉ mật khẩu cố định, luôn có
    dải báo `tdk_winbanner`, gỡ là trả lại chính sách / tường lửa như cũ; dịch vụ chạy LocalSystem nên **không** cho duyệt / lấy tệp ngoài
    `C:\Users\Public` (`InRoot` từ chối cả junction / symlink bên trong gốc) và **không chạy tệp trong thư mục người dùng ghi được**: cài dịch
    vụ chép `tDesKit-cli.exe` + ffmpeg (+ DLL `av*` / `sw*` / `postproc*`) vào `%ProgramData%\tDesKit\service\bin` (chỉ SYSTEM + Administrators),
    `TDK_FFMPEG_ONLY=1` (không tìm ffmpeg cạnh exe / PATH). `%ProgramData%` cho người thường tạo thư mục con → `SecureServiceDirs` trước khi cài:
    không nhận liên kết, `icacls /setowner Administrators /T` + `/reset /T` + khoá, lệnh nào lỗi là không cài; xoá tên tệp cũ trước khi chép
    (hard link đặt sẵn). Luật tường lửa dịch vụ trỏ vào `service\bin\tDesKit-cli.exe`. Cập nhật app → Dịch vụ Windows… › Cập nhật để chép lại.
  - **Cập nhật** bắt buộc có SHA-256 (GitHub `digest` / `tDesKit-update.json` `sha256`) – không có thì không cài; giải nén zip (cập nhật, ffmpeg)
    từ chối mục có `..` / ổ đĩa / `/` đầu. `--moved-from` chỉ xoá thư mục bản cũ đã ghi dấu `DataDir/moved-from.txt` (+ `--relaunch`, có exe).
    Đường dẫn chính exe: `SelfExe` (Windows `GetModuleFileNameW` – `ParamStr(0)` là ANSI, thư mục có dấu hỏng).
  - Máy điều khiển không tin máy kia mù quáng: `M_CLIP` chỉ nhận khi phiên cho clipboard (≤ 1 MB); tệp chỉ nhận khi chính mình yêu cầu
    (`TXferBook.StrictDir` + `AllowDir` / `PlainBudget` cho máy kia bản cũ). Máy được điều khiển: tối đa 3 kết nối chưa xác thực mỗi địa chỉ,
    cắt bắt tay quá 60 giây (`ReapStale`), không gửi mạng khi đang giữ `THostServer.FLock` (`TrySend`, clipboard gửi kèm khung hình).
  - **Xoá tệp chỉ do người dùng máy này** (cửa sổ Tệp, cột Máy này, hộp thoại xác nhận kỹ) và **luôn vào Thùng rác** – không vào được thì
    không xoá (Windows: `RecycleAllowed` kiểm trước – chỉ ổ cứng trong máy, Thùng rác ổ đó không đặt NukeOnDelete, mục không lớn hơn
    MaxCapacity; vì với `FOF_NOCONFIRMATION` Windows **xoá hẳn** khi không vào được Thùng rác); máy được điều khiển **từ chối** `M_FILE_OP` "del" (không có xoá từ xa, kể cả CLI / bản cũ). Không thêm lại xoá từ xa.
  - Người xem trình chiếu (tShare) **chỉ xem** – không nhập, không clipboard, không tệp; vào bằng mã tham gia khi chủ máy đang trình chiếu.
- **Giấy phép:** ffmpeg / ffprobe chạy như **chương trình riêng**, app tự tải về `tools/` (Linux: gói hệ thống) – không đóng gói, không
  liên kết vào exe. Mã hóa (X25519, ChaCha20-Poly1305, SHA-256, PBKDF2) viết thuần Pascal theo RFC, có kiểm thử vector chuẩn.

## Sản phẩm

Một app, các chế độ đã chạy được (`tdk_modes` – không có thẻ / nút giả): **tRemote** điều khiển từ xa (+ truyền tệp, chế độ dịch vụ
Windows) · **tRecord** quay màn hình (bản sơ bộ) · **tShare** trình chiếu cho nhiều người xem · **tTVKit** soạn màn hình chờ cho Android TV / Google TV. Lộ trình, đề xuất SHARE tiếp theo và
phối hợp app tKit: `docs/prd.md`.

## Kiến trúc (src/)

| Unit | Vai trò | LCL? |
|---|---|---|
| `tdk_brand` | tên, phiên bản, màu, link, `PrivacyNote`, `RightsNote` | không |
| `tdk_modes` | chế độ: tên, mô tả, biểu tượng (`screen-share circle-dot`), `ModeOfFile` (video → tRecord) | không |
| `tdk_x25519` | X25519 (RFC 7748) thuần Pascal + `X25519SelfTest` (vector RFC) | không |
| `tdk_crypto` | ChaCha20-Poly1305 (RFC 8439), HMAC / PBKDF2-SHA256, `RandomBytes`, `SelfTest` – chép từ `tcc_crypto` | không |
| `tdk_proto` | **giao thức tDK1**: `TSecConn` (khung `[độ dài 4][AEAD(loại + nội dung)]`, nonce = bộ đếm theo chiều, độ dài làm AAD), `ClientHandshake` / `HostHandshake` (khoá tạm X25519 ‖ khoá định danh máy được điều khiển → khoá 2 chiều HMAC), `PassKey` (PBKDF2 30 000 vòng + muối của máy) / `AuthProof` (HMAC trên bản ghi bắt tay), `DeviceId` (**ID máy 9 số** = SHA-256("tdk1 id9" + khoá) mod 10⁹ – không dùng MAC / sê-ri / tên máy), `FormatId`, `ParseDeviceId`, `NormAlias` (alias a-z 0-9 '-', 3–32, có chữ cái), `Fingerprint` (mã xác minh base32 80 bit: XXXX-XXXX-XXXX-XXXX), `NewSessionPassword`, `LoadOrCreateIdentity` (`DataDir/host.key` = khoá 32 + muối 16 + băm mã máy 32, quyền 600), `IdentityMoved` / `RegenerateIdentity` / `ClaimIdentity` (thư mục dữ liệu chép sang máy khác → hỏi tạo ID mới; mã máy chỉ so cục bộ, không gửi đi), máy đã tin `known_hosts.txt` (mã xác minh, tên, địa chỉ, ID), **mật khẩu cố định đã lưu** `saved_pass.dat` (`SavePassword` / `SavedPasswordFor` – ChaCha20-Poly1305, khoá = HMAC(SHA-256(khoá riêng host.key + băm mã máy)), AAD = mã xác minh; chỉ lưu khi máy kia báo `fixed` trong `M_AUTH_RESULT`, sai mật khẩu → xoá), hằng loại tin `M_*` / sự kiện nhập `IN_*`, `TcpConnect`, `SockSetTimeout`, `TuneSocket` (TCP_NODELAY, bộ đệm gửi nhỏ) | không |
| `tdk_netif` | `LocalNets`: địa chỉ IPv4 + quảng bá từng card mạng (Windows `GetIpAddrTable` – không đọc chữ `ipconfig` theo ngôn ngữ; Linux `ip -4 -o addr`). Tìm máy gửi quảng bá riêng từng mạng con – Windows gửi 255.255.255.255 chỉ ra một card | không |
| `tdk_capture` | **Capture Engine**: `ListMonitors` (Windows EnumDisplayMonitors – nhận biết DPI per-monitor; Linux `xrandr --listmonitors`, dự phòng `xdpyinfo`), `VirtualDesktop`, `CaptureInputArgs` (gdigrab / x11grab / avfoundation theo vùng toạ độ desktop ảo, có thể âm), `CaptureSupported` (Wayland → báo chưa hỗ trợ), `DesktopReady` (Windows: phiên RDP ngắt `WTSConnectState`, màn hình khoá / UAC / Ctrl+Alt+Del = `OpenInputDesktop` khác "Default", chạy trong RDP `SM_REMOTESESSION`), `EnableDpiAwareness` | không |
| `tdk_input` | **Input Engine**: Windows `SendInput` (toạ độ tuyệt đối desktop ảo, `KEYEVENTF_UNICODE` cho chữ, phím mở rộng); Linux XTest nạp động (`libX11.so.6`, `libXtst.so.6`) – phím ảo → keysym, chữ ngoài bàn phím gán tạm vào **các mã phím trống xoay vòng** (+ làm nóng một lần lúc nạp); macOS: chưa có. Nhớ phím / nút đang giữ → `InjectReleaseAll` | không |
| `tdk_host` | **máy được điều khiển** (+ `TSharePump` / `TShareViewer`: một ffmpeg cho mọi người xem trình chiếu, người xem mới bắt đầu ở SPS / khung khoá, hàng đợi riêng – chậm > 4 MB thì bỏ bớt bắt lại; `StartPresent` / `StopPresent`, mã tham gia = PassKey; phiên người xem `Viewer`; `HandleFile` truyền tệp; `StartPresent(…, ForTv)` thu nhỏ vừa 1920×1080 cho TV; `HostCaps` → `caps` trong `M_ACCEPT`): `THostServer` (nghe TCP 47590, `TListenThread`, `TDiscoveryThread` trả lời `TDK?1` ở UDP 47591 (tên, ID, alias, mã xác minh, cổng), khoá dò mật khẩu `RecordFail` / `IsBlocked`), `TSessionThread` (bắt tay → mật khẩu một lần / cố định → chờ `Decide` hoặc vào thẳng → `M_ACCEPT` → nhận `M_INPUT` / `M_CONFIG` / `M_CLIP` / `M_PING`), `TVideoPump` (ffmpeg quay vùng → H.264 `ultrafast` + `zerolatency`, CRF có trần bitrate theo chất lượng, `repeat-headers`, `-flush_packets 1` → `M_VIDEO`; **không bỏ cuộc**: chưa chụp được / ffmpeg dừng giữa chừng → báo lý do (`DesktopReady`, "access denied") qua `M_ERROR` rồi thử lại mỗi 3 giây, chụp được thì gửi lại `M_VIDEO_START`), `HostVideoArgs`, `remote.json` (`LoadHostOpts` / `SaveHostOpts`, mật khẩu cố định = khoá PBKDF2 mã hóa bằng khoá máy), `LocalAddresses` | không |
| `tdk_client` | **máy điều khiển** (giao diện giải phóng bằng `FreeClientLater`; `Execute` kiểm `FUserStop` sau mỗi bước chờ – đóng cửa sổ lúc đang nối không gửi mật khẩu / không làm máy kia hiện hộp Chấp nhận; `TDecoder` ống 1 MB + `-loglevel quiet` – không ai đọc stderr; tệp gửi đi nhường chuột / phím qua `OutPending`): `TRemoteClient` (`ResolveTarget`: ID 9 số / alias → tìm UDP trong LAN; gõ ID mà không thấy trong LAN / không nối thẳng được → **qua máy chủ chuyển tiếp** (`FViaRelay`, `NoRelay`, `RelayOnly`); **gõ ID** → `ExpectId`, khoá máy kia phải ra đúng ID; máy mới vẫn hỏi xác minh trừ mật khẩu ≥ 10 ký tự (mật khẩu cố định); alias / IP → máy mới hỏi; luồng nhận: bắt tay → so mã xác minh với máy đã tin / `ExpectFp` / chờ `AnswerTrust` → 1–2 bằng chứng mật khẩu (như gõ / chữ thường) → chờ chấp nhận → `M_VIDEO` vào `TDecoder`), `TClientSender` (hàng đợi gửi riêng, gộp rê chuột, ping 2 giây → RTT), `TDecoder` (ffmpeg H.264 stdin → BGRA stdout, giữ khung mới nhất), `DiscoverHosts` | không |
| `tdk_recorder` | **Screen Recorder** (lõi): `RecordArgs` (vùng quay → `CanvasFilter` Vừa khung / Lấp đầy / Kéo giãn, chiều chẵn, libx264, MP4 phân mảnh / MKV, micro mặc định), `RATIO_PRESETS`, `TScreenRecorder` (dừng bằng phím `q`) | không |
| `tdk_cli` | bản dòng lệnh: `--host [--alias] --connect <IP / ID / alias> --discover --id --new-id --screens --record-screen --install-ffmpeg --selftest-crypto --capabilities --find-app --browser-status --browser-install [ds] --browser-uninstall [ds]` | không |
| `tkit_browser` | cầu nối **extension trình duyệt tKit tinsoftware** (Native Messaging `net.tinsoftware.tdk`, Chrome / Edge / Chromium / Brave / Cốc Cốc / Firefox, HKCU / home) – **chép y nguyên** từ tFolderAudit (bản gốc), không sửa ở đây; hợp đồng `PROTOCOL.md` của repo `tinsoftware/tKit-extension` | không |
| `tdk_nativehost` | chương trình nhận của extension (skill tkit-link mục 7d): `tdkcli.lpr` / `tdk.lpr` gọi `NativeHostRun` khi `KitIsNativeHostLaunch` (trước mọi xử lý khác). **Chỉ mở bản giao diện** bằng `KitNativeLaunch`: `tdk.connect` (selection · any – `NormConnectTarget`: IPv4[:cổng] / ID 9 số / tên máy, còn lại `bad_params`) → `tDesKit --mode tremote --connect <giá trị>` (**`--mode` đứng đầu** – tham số 1 là `--connect` thì chạy CLI kết nối ngầm) = chỉ điền sẵn địa chỉ (`TRemoteView.PrefillTarget`), người dùng tự bấm Kết nối; `tdk.tremote/trecord/tshare` (popup) → `--mode …`; `tdk.discover` (popup, read – `DiscoverHosts` 1,5 giây, tên · IP · ID, bỏ chính máy này, không trả mã xác minh); `tkit.status` (chỉ đọc remote.json); `tkit.open` trang = chế độ (`--page <chế độ>` = `--mode`). **Không** tự kết nối / bật nhận điều khiển / trình chiếu, không trả mật khẩu / mã tham gia / khoá. `BrowserCliExe` = tDesKit-cli cạnh exe. Kiểm thử `scripts/test_nativehost.py` (bản giao diện giả qua `TKIT_APPS_INI`) | không |
| `tdk_sys`, `tdk_i18n`, `tdk_assets`, `tdk_tools` (tải ffmpeg), `tdk_media`, `tdk_recent`, `tdk_update`, `tdk_license`, `tkit_*` | khung chung (chép từ tCamKit) | không |
| `tkit_link`, `tkit_license`, `tkit_ed25519`, `tkit_sha256` | lõi chung tKit – **chép y nguyên** từ tFolderAudit (bản gốc), không sửa ở đây | không |
| `tdk_kitlink` | tKit Link: `KitRegisterSelf('tdk', …, TDK_CAPS)`; `tdk` **đã có trong `KIT_APPS`** (bản gốc tFolderAudit sau 1.0.25) – app tKit khác tìm / mở / tự cài được tDesKit khi chép `tkit_link.pas` mới | không |
| `tdk_capproc` | `TCapProc` – chạy ffmpeg đọc stdout / stderr qua ống; chế độ dịch vụ tự gọi `CreateProcessW` với `lpDesktop` (FPC 3.2.2 TProcess bỏ qua `Desktop` trên Windows) | không |
| `tdk_winsvc` | **chế độ dịch vụ Windows**: `SvcInstall` (chép host.key + remote.json sang `%ProgramData%\tDesKit\service\` chỉ SYSTEM + Administrators, `svc.ini` thư mục ffmpeg, chính sách `SoftwareSASGeneration` = 1 – ghi giá trị cũ, luật tường lửa cho tDesKit-cli, dịch vụ tự chạy + tự khởi động lại khi lỗi), `SvcUninstall`, `SvcState`, `SvcRunDispatcher` (`--service`: theo dõi `WTSGetActiveConsoleSessionId`, mở `--service-agent` trong phiên console bằng token LocalSystem – DuplicateTokenEx + TokenSessionId + CreateProcessAsUserW, gắn Job KILL_ON_JOB_CLOSE), `SvcAgentPrepare` (`ServiceAgentMode`, TDK_DATA / TDK_FFMPEG_DIR của dịch vụ), `RunCliElevated` (giao diện gọi cài / gỡ qua UAC, kết quả qua `--result-file`) | không |
| `tdk_winbanner` | dải báo Win32 thuần của tiến trình phụ dịch vụ (luôn nổi, nút Ngắt, tự chuyển sang desktop đang nhận nhập – hiện cả trên màn hình khoá) | không |
| `tdk_ws` | WebSocket client: Windows **WinHTTP** (TLS + proxy hệ thống, không cần OpenSSL), Linux / macOS socket + OpenSSL (`opensslsockets`, tìm cả libssl.so.3) + khung RFC 6455 tự làm (một khoá đọc / ghi) | không |
| `tdk_relay` | **kết nối qua Internet bằng ID**: `TRelayHost` (máy được điều khiển: WebSocket đi ra `/relay/host`, trả lời thử thách bằng HMAC(X25519(khoá máy, khoá tạm relay), nonce), ping 25 giây, có người nối → kênh `/relay/accept` → `LoopPair` → `THostServer.AdoptSocket` như TCP thường; tự nối lại 3 → 60 giây), `RelayConnect` (máy điều khiển: `/relay/connect` → cặp socket nội bộ → TSecConn y như LAN), `TRelayPipe` (WS ↔ socket, gộp ≤ 64 KB / tin), `RelayBaseUrl` (`wss://tdeskit.tinsoftware.net/relay`, thử nghiệm `TDK_RELAY`) | không |
| `tdk_p2p` | **P2P đục NAT**: `TP2PSock` (UDP, ứng viên = IP card mạng + STUN RFC 5389 – stun.cloudflare.com / stun.l.google.com; `TDK_P2P_LOOPBACK=1` thêm 127.0.0.1 để thử), hẹn gặp bằng tin chữ trên kênh relay (`peer` → `p2p` + mã phiên 16 byte + ứng viên → `p2p-use` / `p2p-no` / `p2p-ready` / `p2p-relay`), `P2PPunchClient` / `TP2PResponder` (thăm dò hai chiều, SELECT), `TRudpConn` (luồng tin cậy trên UDP: gói 1150 byte, ACK tích luỹ + SACK 64 + cửa sổ nhận, RTO tối thiểu 150 ms, gửi lại nhanh theo SACK, NewReno ×0,7, cửa sổ ≤ 1024, hàng đợi 512 KB → điều tiết tDK1; `TDK_P2P_LOSS` bỏ % gói để thử; `TDK_P2P=0` tắt) – bên trên vẫn là TSecConn | không |
| `tdk_xfer` | **truyền tệp** trong phiên: `TXferBook` (nhận OFFER / DATA / END → `.part` → đổi tên, kiểm cỡ / chỗ trống, tên an toàn, không ghi đè; OFFER có `dir` = thư mục đích + `rel` = thư mục con khi gửi cả thư mục – `TargetDir`: máy được điều khiển `SetAnyDir` (thư mục có thật, dịch vụ chỉ trong Public), máy điều khiển chỉ nhận vào thư mục chính nó yêu cầu `AllowDir`; từng cấp `rel` làm sạch, bỏ `..`), `XferCollect` (tệp / thư mục đệ quy → `TXferJobs`), `TXferSender` (một luồng gửi lần lượt nhiều tệp, khung 32 KB), `DirListJson` (duyệt, giới hạn gốc – dùng cả cho cột Máy này), `DefaultRecvDir` (Tải về\tDesKit; dịch vụ: Public) | không |
| `tdk_share` | tShare: trình chiếu (màn hình, chất lượng, mã tham gia 6 số, lời mời, người xem, dải báo mép dưới) + **chiếu lên TV** (`CastTo`, thẻ tTVKit cũng gọi vào đây) + xem trình chiếu (tìm máy có `present` trong gói tìm máy); dùng chung `AppHost` với tRemote | có |
| `tdk_tvcore` | lõi thẻ tTVKit: hồ sơ `.zip` của app Android tTVKit (`TTvProfile` – khoá, mặc định, giới hạn khớp `Config.kt` của kho `tinsoftware/tTVKit`, **đổi một bên thì đổi cả hai**), ảnh BGRA (thu nhỏ, EXIF), âm lịch, khung giờ thông báo, mã QR, `TTvLink` gọi API của app tDesKit trên Android TV (PIN lần đầu → khóa ghép lưu trong `saved_pass.dat` khoá `tv:địa chỉ`; `PUT / GET /api/profile`, `/api/preview` = hiện tTVKit, `CastShare` → `/api/share`: gửi cổng + mã tham gia mã hóa bằng khóa X25519 của TV, TV tự nối ngược vào 47590 như một người xem tShare, hỏi trạng thái tới khi lên hình; cập nhật app TV: `FetchTvApp` tải bản mới nhất từ Release kho tTVKit theo `tDesKit-TV-update.json` + SHA-256, `PushApp` → `PUT /api/update` rồi hỏi `/api/app` tới khi đổi bản – TV tự kiểm tên gói, số bản, khóa ký); `TvSelfTest` chạy bằng `--tv-selftest` | không |
| `tdk_tvwidget` | widget tTVKit (lịch, đếm ngược, trích dẫn, giờ thế giới…) tính thành nét vẽ khung 1920×1080 + bố cục mẫu `TvPresets` – bản Pascal của `Widgets.kt` (kho tTVKit), **đổi một bên thì đổi cả hai**; `--tv-selftest tests/tv-widgets.txt` so từng nét với kết quả của app TV | không |
| `tdk_tvdecor` | kiểu đồng hồ (kim, LED, thẻ lật), họa tiết nền, tên phông, bộ màu tTVKit – bản Pascal của `Decor.kt` (kho tTVKit), **đổi một bên thì đổi cả hai**; so với `tests/tv-decor.txt` (sinh ở kho tTVKit bằng `TV_GOLDEN=write gradle testDebugUnitTest`). Phông `TDK-*.ttf` chép y nguyên từ kho tTVKit | không |
| `tdk_tvoccasion` | mẫu dịp lễ tTVKit (lời chúc, màu, họa tiết, hiệu ứng, đếm ngược), nhận mã video YouTube – bản Pascal của `Occasion.kt` (kho tTVKit), **đổi một bên thì đổi cả hai**; so với `tests/tv-occasion.txt`. `TvEffectDraw` chỉ là hình đứng yên cho khung xem trước. Màn hình trước khi dùng mẫu nằm ở `truoc.json` trong bản nháp, `before.json` trong hồ sơ .zip | không |
| `tdk_tvfind` | dò TV trong mạng nội bộ (cổng 8765 app TV, 5555 ADB, 6466 điều khiển Android TV), `/api/who`; `TvIdOf(khóa ghép)` khớp `WebServer.idOf` của kho tTVKit – dùng tìm lại TV đổi IP (`TTvLink.Relocate`). Thử: `TDK_TV_SCAN=ip,ip` | không |
| `tdk_tvadb` | `TTvInstall` cài app lên TV bằng ADB (cổng máy chủ riêng 5077): tải platform-tools của Google **khi dùng tới**, chờ Cho phép, cài, cấp quyền, lấy khóa ghép qua `PairReceiver` của app TV; CLI `--tv-scan`, `--tv-install`. Thử: `TDK_ADB`, `TDK_TV_APK` | không |
| `tdk_tvinstall` | cửa sổ "Cài app lên TV" 3 bước, hình minh họa menu TV tự vẽ (`TTvCard`) | có |
| `tdk_tvlive` | cửa sổ "Sự kiện trên TV" (vòng quay, khách gửi, gọi số, đếm giờ, tỉ số, hết món): luồng nền `TTvLive` gửi lệnh `POST /api/live {op…}` lần lượt và hỏi `GET /api/live` mỗi 1,5 giây, cửa sổ đọc bản chép (`Snap`) theo bộ đếm giờ; 404 = app TV cũ. Trạng thái nằm trên TV (`Live.kt` kho tTVKit), PC không lưu. **Không dùng `TTdkCombo` trong hộp thoại** – danh sách xổ xuống không nhận chuột trên GTK | có |
| `tdk_tvfamily` | cửa sổ "Gia đình": nhắn lên TV (nhiều TV, kèm ảnh), giờ xem TV, quyền và mã. Luồng nền `TTvFam` gửi `POST /api/family {op…}`, `POST /api/family/msg?…` (thân = JPEG), hỏi `GET /api/family` mỗi 2 giây; luật và số phút nằm trên TV (`FamilyRules.kt`, `Family.kt` kho tTVKit). Khóa của bố mẹ (`X-Family`, `TTvLink.SetFam`) lưu trong `saved_pass.dat` khoá `fam-tv:địa chỉ`; tên lỗi TV báo: `TTvLink.ErrName`. `TTvFamilyAdb` (`tdk_tvadb`) cấp quyền và xóa mã khi quên | có |
| `tdk_tv` | tTVKit: cột cài đặt chia thẻ dọc (`TSideTabs`; `FTab := Tabs.Add` trước các hàng của thẻ; hình thu nhỏ bố cục / dịp lễ: `TThumbGrid` + `ThumbTick` vẽ từng hình bằng `TTvPreview.Shot` trên `TTvProfile.CreateView`; hàng `Row…` tự gắn khoá hồ sơ), `TTvPreview` vẽ đúng tọa độ 1920 × 1080 của `SaverView.kt`, gửi / lấy hồ sơ; bản nháp `DataDir/tv`, không lưu mã PIN, không ghi mật khẩu Wi-Fi vào log. **TV đang chọn** luôn hiện cạnh tiêu đề Gửi sang TV (`LCurTv` + chấm `DotTv`: tên · địa chỉ · đã ghép; luồng `TTvPing` hỏi `/api/who` mỗi 10 giây, so `id` với `TvPairedId` – xanh kết nối / cam chưa ghép / đỏ không trả lời hoặc **TV khác ở địa chỉ này**; chỉ chạy khi tTVKit đang hiện, đọc tệp / khóa khi đổi địa chỉ hoặc 5 giây; bấm dòng = kiểm lại; địa chỉ tách bằng `TvHostPort` như `SetTarget`; đóng app không chờ luồng – `FreeOnTerminate`); `TvNameOf` / `TvLabelOf` (tvcore) – tiêu đề cửa sổ Sự kiện / Gia đình ghi tên TV. `TTvLink`: `Relocate` thấy TV vẫn ở địa chỉ cũ thì không đụng bộ nhớ (trước đây xoá mất khoá ghép), hỏi địa chỉ cũ trước khi dò cả mạng; thử lại thì xoá phần đã nhận dở; `Cancel` dừng yêu cầu đang chạy (`FCur.Terminate`), trả lời ≤ 64 MB (hồ sơ ≤ `MAX_PROFILE`); 401 từ TV khác không xoá khoá ghép của TV thật (`DropToken` so `/api/who`); khoá ghép phải 48 hex (`TvTokenOk`), tên TV làm sạch (`TvCleanName`), `tv.txt` ghi qua `SaveFileSecure` dưới `KnownFilesLock`. Có việc nền thì khoá cả khung xem trước | có |
| `tdk_sync` / `tdk_syncform` | **Đồng bộ thư mục một chiều**: `M_FILE_TREE` (25, khả năng `sync`, `TreeListJson` ≤ 50 000 tệp: r / s / m giờ sửa UTC) → so với máy này → chỉ gửi mới / đã đổi (`XferJobFor` + `Replace` + `MTime`); OFFER `replace` chỉ máy được điều khiển nhận (không `StrictDir`), bản cũ **vào Thùng rác** bên đó, không được thì không thay; bên kia mới hơn mà khác cỡ = xung đột, bỏ qua; **không xoá gì bên kia**; thư mục đích chưa có → `mkdir` cấp cuối; Xem trước = `DryRun`; nhớ `sync.ini`; CLI `--sync … --to … --machines … [--dry-run]`. So sánh ở luồng nền `TSyncScan` (bảng tra `Find`, không `Values` / `IndexOfName` – O(n²) và tách sai tên có `=`), khoá `MatchKey` = từng cấp `SafeFileNameOf` + không phân biệt hoa thường khi máy kia báo `ci` (Windows); danh sách ≤ 6 MB (một khung 8 MB) – vượt thì `more` → báo chọn thư mục nhỏ hơn; quét máy này một lần cho mọi máy đích (30 giây); `TreeErr` đọc khoá `err` (không dò chuỗi). Dịch vụ: `TargetDir` kiểm `InRoot` **cả đường đã ghép `rel`** và lại lúc thay tên (junction trong Public) | không / có |
| `tdk_batch` / `tdk_batchform` | **Gửi tệp tới nhiều máy**: `BatchTargets` (máy đã tin có `SavedPassword`), `TBatchJob` mỗi máy một `TRemoteClient` (`NoDecode`, khung nhỏ, không âm thanh) → vào phiên thì `SendItems` → xong khi mọi lượt gửi kết thúc + yên 1,5 giây (`Tick` theo bộ đếm giờ, không luồng riêng); cửa sổ chọn máy / tệp / thư mục đích + tiến độ; CLI `--send-many` | không / có |
| `tdk_wall` | **Bảng nhiều máy**: lưới ≤ 16 ô `TWallTile` (mỗi ô một `TRemoteClient` chỉ xem, 5 khung/giây, rộng ≤ 480, chất lượng 0, không âm thanh) cho máy đã tin có `SavedPassword`; nhắm bằng ID; mất kết nối thử lại sau 15 giây; bấm đúp → `TRemoteForm` đầy đủ; đóng bảng = ngắt hết. Giải phóng `TRemoteClient` từ giao diện bằng `FreeClientLater` (ngắt ngay, `Free` ở luồng nền – máy đang nối có thể chờ `TcpConnect` 6 giây) | có |
| `tdk_wol` | Wake-on-LAN: `LocalWakeSpec`, `RememberWake` / `FindWake` (`wake.txt`), `SendWake` (magic packet UDP 9 / 7 tới các địa chỉ quảng bá). Dữ liệu máy kia khai không tin: `CleanSpec` (≤ 8 mục, MAC + IPv4 đúng dạng), lúc gửi `BcastAllowed` (mạng riêng, 100.64/10 hoặc trùng quảng bá card máy này); `FindWake` theo mã / ID trước, theo tên chỉ khi đúng một máy | không |
| `tdk_audio` | âm thanh máy kia + micro đàm thoại: `TAudioPump` (thu + Opus), `TAudioPlayer` (giải + phát), `AudioCaptureAvailable`. **ffmpeg vừa ghi stdin vừa đọc stdout → đọc ở luồng riêng** (`TPipeReader`): ống `TProcess` Windows FPC 3.2.2 mặc định 1 KB, một luồng làm cả hai sẽ kẹt cứng; `PipeBufferSize` 256 KB; `StopPump` / `StopPlayer` dừng hẳn tiến trình (`KillProc`) để gỡ Read / Write đang chờ; mở bộ phát mới ≤ 1 lần / giây (`AudioRestartAllowed`) | không |
| `tdk_chat` | cửa sổ chat dùng chung (máy điều khiển + máy được điều khiển), Enter gửi, không lưu nội dung | có |
| `tdk_histform` | cửa sổ Lịch sử kết nối (`LoadHistory`, Xoá lịch sử) | có |
| `tdk_filesform` | cửa sổ **Tệp** hai cột (`TFilePane` Máy này / Máy kia: lên cấp, đường dẫn, làm mới), Gửi sang máy kia → / ← Lấy về máy này (tệp hoặc thư mục, đích = thư mục đang mở cột bên kia), bấm đúp tệp = chuyển, kéo thả từ Explorer, tiến độ từng lượt; máy kia không báo `fdir` → hành vi cũ (Tải về\tDesKit) | có |
| `tdk_view` | `TModeView` – khung chung mỗi chế độ (thanh nút, dòng trạng thái, việc nền `RunWork`, `NeedFF`) | có |
| `tdk_remote` | tRemote: trái *Cho phép điều khiển máy này* (nhận kết nối, địa chỉ, mã nhận diện, mật khẩu một lần, quyền mặc định, không người trực, phiên đang kết nối, nhật ký), phải *Điều khiển máy khác* (địa chỉ, mật khẩu, chất lượng, chỉ xem, tìm máy, máy đã tin). `TAcceptForm` (Chấp nhận / Từ chối), `TSessionBadge`; **Sao chép lời mời** (tên máy, ID, mật khẩu, địa chỉ, link tải) / **Dán lời mời** (đọc dòng `ID:` + `Mật khẩu:` / `Password:`); tự tìm máy mỗi 10 giây (`TFindThread`, bỏ chính máy này); Windows: kiểm luật tường lửa cho đúng exe (`netsh … show rule verbose`) → nút **Mở tường lửa…** (UAC, TCP 47590 + UDP 47591, mạng Riêng / Tên miền); đồng bộ clipboard khi phiên cho phép (không gửi nội dung có từ trước phiên) | có |
| `tdk_rdform` | cửa sổ một phiên: `TRemoteCanvas` vẽ khung BGRA (`LoadFromRawImage`), vừa cửa sổ / 1:1, toàn màn hình (Ctrl+Alt+Enter), đổi màn hình / chất lượng, gửi clipboard, kết nối lại; phím ký tự (không Ctrl / Alt / Win) gửi dạng **chữ** qua `UTF8KeyPress` (bộ gõ tiếng Việt máy điều khiển), phím khác gửi mã phím ảo; mất tiêu điểm → nhả phím | có |
| `tdk_record` | tRecord: nguồn (màn hình / vùng X, Y, W, H), khung xuất + cách lắp, FPS, chất lượng, MP4 / MKV, con trỏ, micro, thư mục; `TRecBadge` (● REC · Dừng) đặt ngoài vùng quay; F9 bắt đầu / dừng; `record.json` | có |
| `tdk_region` | chọn vùng trên màn hình: ảnh chụp desktop ảo (ffmpeg) làm tối ngoài vùng, kéo / di chuyển / 8 điểm neo, mũi tên 1 px, khoá tỉ lệ | có |
| `tdk_float` | hiện cửa sổ nổi không lấy tiêu điểm (Windows `SWP_NOACTIVATE`, GTK2 `accept_focus = FALSE`) | có |
| `tdk_main` | cửa sổ chính (khuôn tCamKit; thoát / khởi động lại / cập nhật hỏi **mọi** chế độ – `AllCanLeave` + `LiveWork`, tải xong bản mới mà đang có phiên / trình chiếu / quay thì không tự khởi động lại): thanh đầu + `TModeSwitch` (Ctrl+1, Ctrl+2), thẻ chế độ, Mở gần đây. Tham số mở `ApplyOpenArgs`: `--mode` / `--page <chế độ>`, `--connect <địa chỉ>` (chỉ điền sẵn vào tRemote). App đang chạy → phiên mới ghi `DataDir/open-request.txt` (`PostOpenRequest` trong `tdk.lpr`) rồi thoát, phiên đang chạy đọc mỗi giây (`TakeOpenRequest` trong `ActTick`, bỏ yêu cầu cũ > 60 giây) và đưa cửa sổ lên trước. **Chuẩn tKit 12/2026:** bấm logo = Giới thiệu (`TTdkHeader.OnLogoClick`); **nút phiên bản** `BtnVer` luôn hiện đầu dãy nút phải – xanh `bkOk` mới nhất / cam `bkWarn` có bản mới · đang tải · chờ khởi động lại / đỏ `bkErr` đã cũ (≥ 30 ngày hoặc cách ≥ 2 bản) / tối chưa kiểm tra (`UpdState`, `RememberLatest` trong `tdk_update` – update.ini `latest`, `pub`); chật thì chỉ còn số phiên bản | có |
| `tdk_services` | **giữ phần chỉ có trong bộ nhớ khi dựng lại cửa sổ** (đổi ngôn ngữ / cỡ chữ ngay): `SvcRebuilding`, `SvcPark(khoá, đối tượng)` / `SvcTake` / `SvcDropAll` – chép từ `tnk_services` (tNetKit) | không |
| `tdk_uistate` | `TUiSnap`: chụp / khôi phục thứ người dùng chọn / gõ theo **đường dẫn component** (`<lớp>#<thứ tự trong anh em cùng lớp>` từ form xuống): `TPageControl`, `TTdkCombo` (cùng số mục), `TTdkSpin`, `TEdit`, `TCheckBox` (chỉ đặt khi khác) – không đụng chữ đã dịch | có |
| `tdk_move` | Thư mục cài · **Di chuyển…** (Cài đặt › Bản quyền & cập nhật, chỉ bản tự cập nhật được): `KitCopyTree` sang thư mục mới → mở bản mới `--relaunch --moved-from <cũ>` → bản mới xoá chỗ cũ, `KitFixShortcuts`, nhắc mở lại tường lửa (luật gắn đường dẫn exe). Tự làm vì `tdk` chưa có trong `KIT_APPS` (`KitMoveSelfPrepare` cần khoá đó) | có |
| `tdk_ui`, `tdk_field`, `tdk_combo`, `tdk_menu`, `tdk_settings`, `tdk_guide`, `tdk_guideform`, `tdk_proform`, `tdk_upddlg` | bộ giao diện tGKIT, Cài đặt, Hướng dẫn (F1) | có |

- Luồng nền (máy chủ, phiên, bơm hình, giải mã, quay) **không gọi ngược** vào giao diện: giao diện hỏi trạng thái theo bộ đếm giờ
  (15 ms khung hình, 250 – 300 ms trạng thái). Không giữ khóa trong lúc chờ mạng / tiến trình con.
- **Đổi ngôn ngữ / cỡ chữ áp dụng ngay, không mở lại app** (`LangPick` / `ZoomPick` / Cài đặt › Chung → `QueueRelive` → `ReliveAsync`:
  `I18nInit` + `TranslateLclStrings` + `UiZoom` → `RebuildUI`). Dựng lại **trong cùng cửa sổ chính** (giữ vị trí / kích thước / phóng to,
  `Application.MainForm`): chụp `TUiSnap` + chế độ đang mở → `DestroyUi` (huỷ mọi component trừ `ActTimer` / `UpdTimer`, với
  `SvcRebuilding = True`; xong gán nil trường giao diện còn trỏ vào component đã huỷ – **chỉ quét khối `FUiFirst` … `FUiLast`**) → `BuildUI`
  (lần sau không đặt lại vị trí / kích thước / `OnShow`: `FBuilt`) → tạo lại đúng các chế độ đã mở (`NeedView`, cùng thứ tự) → khôi phục →
  `ReliveRepaint` (`SyncFieldFrames` trong `tdk_field`). Đổi trong Cài đặt → hộp Cài đặt đóng, dựng lại, mở lại Cài đặt (`SettingsRelive`).
  **Không đụng:** máy chủ `AppHost` (toàn cục – phiên đang điều khiển máy này, dịch vụ Windows, relay / P2P, âm thanh, đàm thoại, truyền tệp,
  đồng bộ, trình chiếu + người xem), cửa sổ phiên điều khiển máy khác `TRemoteForm` (+ cửa sổ Tệp), Bảng nhiều máy, Gửi tệp tới nhiều máy,
  Đồng bộ thư mục – Application sở hữu. **Chế độ cất phần chỉ có trong bộ nhớ** (destructor `if SvcRebuilding` → `T…Park` → `SvcPark`,
  constructor `SvcTake`): tRemote (`TRemotePark`: mật khẩu một lần – lời mời đã gửi vẫn dùng được, nhật ký, dải báo đang bị điều khiển,
  cửa sổ chat / đàm thoại, lần tìm máy, clipboard cuối, trạng thái tường lửa / dịch vụ – không chạy lại `CheckMoved`), tRecord (`TRecordPark`:
  `TScreenRecorder` đang ghi + ô ● REC), tShare (`TSharePark`: mã tham gia, cờ máy chủ do tShare bật, dải báo mép dưới, lần tìm máy),
  tTVKit (`TTvPark`: `TTvProfile` đang soạn kể cả chưa lưu, tệp đang mở, thẻ đang xem, vị trí cuộn). **Cửa sổ nổi / phụ của chế độ** (dải báo
  `TSessionBadge`, `TRecBadge`, `TChatForm`, `TTalkForm`) tạo với chủ **`Application`** và chế độ tự `Free` trong destructor – đổi chủ sở hữu
  (`RemoveComponent` / `InsertComponent`) của cửa sổ đang hiện thì GTK2 **thôi vẽ lại** nó (đã gặp với ô ● REC); dựng lại chỉ gắn lại hàm gọi
  (`OnStop`, `Rebind`, `SendFn`) và chữ nút (`Relabel`). **Hoãn** (không hỏi, không ngắt gì – `RebuildBlocker`): đang mở hộp thoại modal
  (Chấp nhận / Từ chối, Cài đặt, Sự kiện / Gia đình tTVKit…), cửa sổ chính đang khoá chờ UAC (`RunElevatedUi`), chế độ đang chạy việc nền
  (`TModeView.JobRunning` – lệnh gọi lại khi xong gắn với chế độ cũ) → thanh trạng thái báo, `ActTick` áp dụng ngay khi hết vướng. Lỗi giữa
  chừng → báo rồi `AskRelaunch` (`AllCanLeave` hỏi tiếp nếu còn phiên). `I18nInit` dựng bảng mới rồi mới thay, giữ bảng cũ một lượt (`GOldTbl`).
  **Quy tắc trường giao diện:** mọi trường của `TMainForm` trỏ tới component do `BuildUI` / `NeedView` tạo khai báo **gom một khối giữa
  `FUiFirst` / `FUiLast`**, trong khối chỉ kiểu lớp TComponent (hoặc mảng tĩnh của chúng) – không string / số / record / luồng. **Thêm chế độ /
  cửa sổ phụ giữ trạng thái chỉ ở bộ nhớ** → thêm `T…Park` như trên; chỉ là giao diện thì không cần. Cửa sổ phiên `TRemoteForm`, chat, đàm
  thoại đang mở giữ chữ ngôn ngữ cũ tới khi mở lại (không dựng lại để không đụng luồng hình / âm thanh).
- Lõi không phụ thuộc LCL để `tDesKit-cli` build bằng `fpc` thường.
- **Windows:** unit `Windows` che `GetEnvironmentVariable`, `TCriticalSection` – viết `SysUtils.…` / `SyncObjs.…` khi unit có cả hai;
  không thêm `WinSock2` (đổi kiểu `TSocket`). Kiểm bằng `bash scripts/cross-win64.sh` trước khi đẩy.

## Bản web (`web/`)

Khuôn bản web tCamKit: Cloudflare Worker **`tdeskit`**, tên miền `tdeskit.tinsoftware.net`, JS thuần, không bước build (Workers Builds nối
repo, thư mục gốc `web/`, đẩy lên main là tự lên). Trang sản phẩm tinsoftware.net `/app/tdeskit` có dòng **Web** trỏ về đây.

- `web/src/worker.js` (định tuyến: `/` vi · `/en`, trang công cụ, `/blog` · `/blog/<slug>` · `/blog/cat/<chuyên mục>` · `/en/blog/…`,
  `/robots.txt`, `/sitemap.xml` (hreflang), `/ads.txt`, `/api/v1/status`, `/privacy` `/terms` → trang tinsoftware.net), `page.js` (chữ trang,
  công cụ `TOOLS`, trang Hỏi đáp `PAGES`, chữ giao diện `UI` → `<script id="tdk-ui">`; SEO: title / description, og (`public/og.png` 1200×630),
  canonical + hreflang, JSON-LD WebApplication / SoftwareApplication / FAQPage / HowTo / BreadcrumbList / Article), `guides.js` (Hỏi đáp, mẹo),
  `articles.js` (blog – **chỉ viết tính năng có thật**, đối chiếu `docs/huong-dan-su-dung.md`), `basic.js` (Quản trị = tVietCalendar ›
  Quản trị › tDesKit › Thiết lập, `GET /api/site?id=tdk`: SEO, robots, sitemap, ads.txt, mã chèn, khu vực chèn), `icons.js` (Lucide).
- Công cụ chạy trên trình duyệt (`public/js`): **Quay màn hình online** (`recorder.js` – getDisplayMedia + micro → MediaRecorder WebM / MP4,
  không gửi đi), **Tính băng thông điều khiển từ xa** (`bandwidth.js` + lõi `bandwidth-core.js` theo trần bitrate thật của `HostVideoArgs` –
  đổi CRF / trần ở `tdk_host` thì sửa cả lõi này). Header `Permissions-Policy: microphone=(self), display-capture=(self)`.
- **Gia đình từ xa** `src/tvhub.js` (Durable Object `TvHub` – binding `TVHUB`, migration v2; `/relay/tv/host` cho TV, `/relay/tv/phone` cho điện thoại, đúng Origin): chỉ
  chuyển gói mã hóa đầu cuối, không lưu. Phòng = băm của khoá phòng do TV giữ (TV gửi khoá để chứng minh). Trang của bố mẹ là tệp tĩnh `public/tv/` (`tv.js` giao diện – phần Gia đình
  giống `web.html` kho tTVKit, sửa thì sửa cả hai; `crypt.js` kênh mã hóa – khớp `Remote.kt` kho tTVKit, có véc-tơ thử hai bên; `sw.js` nhận thông báo). Chính sách bảo mật nội dung của trang nằm ở
  `public/_headers`: không mã chèn trong HTML. **`/tv` giữ chung tên miền với trang chính (chủ dự án chốt 12/2026)**: mã chèn quản trị / quảng cáo trên `/`, `/blog` cùng nguồn gốc với `/tv` nên về lý thuyết đọc được khóa trong IndexedDB của bố mẹ – chỉ chèn mã đáng tin; `tv.js` tự dừng khi bị nhúng vào khung (trang khác không gọi được `window.tvNet`). Thông báo do TV mã hóa và gửi thẳng tới dịch vụ của trình duyệt, không qua Worker. **Tùy chỉnh TV từ xa** (app TV 0.11.0+): `setup.html` + `setup.js` sinh từ
  `assets/web.html` kho tTVKit bằng `node web/scripts/tv-setup.mjs <web.html>` – sửa bên đó rồi chạy lại, không sửa tay; chạy trong khung của trang `/tv`, gọi TV qua `window.tvNet` (kênh mã hóa, danh sách việc được phép ở
  `WebServer.REMOTE` phía TV, tệp chia khúc ≤ 40 MB). Kiểm thử: `node test/tvhub-e2e.mjs` trên `wrangler dev`, TV giả ở `test/faketv.mjs`.
- **Giữ chỗ ID** (`claimId`): khoá đầu tiên chứng minh được thì giữ ID, ghi trong Durable Object nên máy đang tắt cũng không bị chiếm (180 ngày không dùng mới nhả); khoá khác bị
  đóng 4409. Kết nối không có ai nhận bị dọn sau 15 giây.
- **Máy chủ chuyển tiếp** `src/relay.js` (Durable Object `RelayHub` – binding `RELAY`, migration `new_sqlite_classes`): `/relay/host`
  (thử thách X25519 + HMAC, kiểm DeviceId(pk) = id – cùng công thức `tdk_proto.DeviceId`), `/relay/connect` (404 chưa online · 429 quá
  30 lần / 10 phút / IP hoặc > 8 phiên), `/relay/accept` (mã một lần), `/relay/status`; WebSocket ngủ (hibernation) + tự trả "ping" → "pong"
  để máy chờ không tốn tiền. Kiểm thử: X25519 vector RFC 7748 trong `web.test.js`; `node test/relay-e2e.mjs` (chạy trên `wrangler dev` –
  giả ID bị 4403) – CI Linux & Windows chạy `wrangler dev` rồi kết nối thật `--relay-only` (`--no-p2p` → relay; mặc định → P2P, Linux kèm 3% mất gói
  + tệp 3 MB). Máy được điều khiển báo `p2p` lúc xác minh → relay gửi máy điều khiển `{t:'peer', p2p}` trước khi hẹn gặp.
- Kiểm thử: `cd web && node --test test/*.test.js` (CI job Linux); chạy thử `node web/scripts/serve.mjs 8799` hoặc `npx wrangler dev`.

## Quy ước mã

- Giao diện dựng bằng code (không .lfm); DPI: `S()`, cỡ chữ `FS()` – không viết số pixel trần.
- Màu / phông / biểu tượng: `src/tdk_ui.pas`; hằng thương hiệu `src/tdk_brand.pas`. Không dùng màu logo cho chữ / nút.
- Biểu tượng Lucide + logo (`assets/brand/tdk-logo.svg`, từ `tdeskit-light-ok.svg` đã bỏ lớp ẩn) + phông đóng gói trong
  `assets/tdk_assets.res` – **dùng biểu tượng mới phải thêm tên vào `ICONS` trong `scripts/gen_assets.py`** (W / D / B) rồi
  `bash scripts/build-assets.sh`.
- **App TV trên kho công khai:** workflow `tv-app` (chạy tay sau khi phát hành tTVKit, hoặc tự kiểm mỗi ngày) chép APK mới nhất từ `tTVKit` sang `tDesKit-releases` thẻ `tv` (prerelease, không lẫn bản PC) – `scripts/tv-release.sh`; app TV và PC tải ở đó. Release ở `tTVKit` vẫn phải tạo (TV dưới 0.6.1 còn đọc).
- **Ghi chú phát hành ("Có gì mới" trong app, Release, trang tinsoftware.net/app/tdeskit) chỉ ghi tính năng / sửa lỗi** (tGKIT mục 11): `scripts/release-notes.sh` chỉ lấy commit chạm `src/`, `lang/`, tệp dự án rồi qua `scripts/tkit-notes-filter.sh` (chép y nguyên từ tFolderAudit) – bỏ CI, bản dịch, tài nguyên, CLAUDE.md, tên unit / tệp, thông tin cá nhân. **Tiêu đề commit chạm mã app viết như một dòng Có gì mới** (lời người dùng); việc hạ tầng commit riêng.
- **Phát hành:** Actions › Run workflow › tích *Phát hành bản mới* (số tự tăng `VERSION` + `.n`) hoặc đẩy thẻ `v<VERSION>.N` → Release ở kho
  này + `tinsoftware/tDesKit-releases` (secret `RELEASES_TOKEN`), kèm `tDesKit-update.json`, README và hướng dẫn. Sửa tính năng thì sửa
  cả hai file hướng dẫn (`docs/huong-dan-su-dung.md`, `docs/user-guide.md`, cùng số mục) rồi `bash scripts/build-guide.sh`.
- **i18n:** chuỗi hiển thị viết tiếng Việt trong `_('…')` (≤ 255 byte); sửa xong chạy `python3 scripts/i18n.py` rồi **dịch mục mới trong
  `lang/en.po`** theo `docs/thuat-ngu.md`. Chuỗi kỹ thuật: `{noi18n}` cuối dòng. CI chạy `scripts/i18n.py --check`.
- **Chữ có dấu viết thẳng trong mã** (·, …, ▸, °, tiếng Việt ngoài `_()`) **không ghép với `UTF8String` / `UnicodeString`** – kể cả kết quả
  `TJSONObject.Get(…)` hay tham số `TJSONObject.Add('k', '…')`: FPC 3.2.2 đổi chuỗi theo Latin-1 lúc biên dịch → vỡ chữ ("â¸", "Ã­t").
  Gán JSON vào biến `string` trước rồi ghép; không dùng `{$codepage utf8}` (làm hỏng cả phép ghép với `string`). CI chạy `scripts/check-literals.py`.
- **Tên trùng:** Pascal không phân biệt hoa thường – biến cục bộ không trùng thuộc tính / phương thức (`Start` của TThread, `Top`, `Name`…);
  không dùng `with bản_ghi do` khi có biến cục bộ trùng tên trường (VD `Rto := rto` trong `with` gán trường cho chính nó).
- Đổi giao thức (`tdk_proto`) phải tăng `TDK_PROTO_VER` – hai máy khác phiên bản giao thức thì báo rõ, không đoán. **Ngoại lệ:** thêm
  loại tin mới mà máy cũ bỏ qua được (VD `M_FILE_*`, `IN_SAS`) thì không tăng – máy được điều khiển báo khả năng trong `caps` của `M_ACCEPT`
  (`file`, `fdir`, `fops`, `svc`, `sas`, `present`, `chat`, `allscr`), máy điều khiển chỉ dùng khi thấy (`HasCap`). `M_CHAT` (21) gửi ở luồng
  phiên (`FOutChat` – giao diện không gửi mạng); `allscr` = màn hình số N (bằng số màn hình) là cả desktop ảo, `CurMon` ánh xạ toạ độ.
  Lịch sử kết nối `DataDir/history.csv` (`AppendHistory` khi phiên đóng, `FResult` ok / viewer / denied / password / blocked) – không ghi
  mật khẩu / nội dung; tên máy kia tự khai → `PeerLabel` (bỏ ký tự điều khiển) và `CsvQ` – không cho chèn dòng giả. Chat đánh số tuyệt
  đối (`FChatBase`; tin đã bỏ bớt trả `SessId = 0`). Mã hóa card đồ hoạ: `THostOpts.HwEnc` → `GHwEnc`, `ProbeHwEncoder` thử bằng đúng
  `HwEncArgs` lúc chạy, `GHwBad` chỉ đặt khi x264 chạy được ngay sau (lỗi chụp không đổ cho card), chiều ngang ≤ 4096; tất cả màn hình không
  đổi `GCapMode`. Chưa có máy có card để thử trong CI.
  **Âm thanh** (`tdk_audio`, khả năng `audio`, `M_AUDIO` = 22): `TAudioPump` ở luồng phiên bật / tắt theo `M_CONFIG.audio` (`SetAudio`,
  chủ máy `THostOpts.AllowAudio` – bỏ tích là dừng ngay), Windows WASAPI loopback (COM) → s16le stdin ffmpeg (bù khoảng lặng theo đồng hồ),
  Linux ffmpeg `-f pulse -i @DEFAULT_MONITOR@`; Opus trong Ogg, mỗi luồng mới bắt đầu bằng trang `OpusHead` (`IsAudioStreamStart`) –
  máy điều khiển chỉ mở `TAudioPlayer` từ trang đó. CI Linux: PulseAudio + `module-null-sink` + tiếng bíp, `--save-audio`, kiểm ≥ −30 dB.
  **Đàm thoại** (khả năng `talk`, `M_VOICE` = 23 hai chiều, `M_TALK` = 24 on / declined / off): máy điều khiển xin bằng `M_CONFIG.talk`;
  máy được điều khiển **chỉ mở micro khi người dùng bấm Nghe máy** (`TTalkForm` – luôn nổi, "micro đang bật", đóng = kết thúc; `THostServer.HasUi`,
  `AnswerTalk`); CLI / dịch vụ không có người bấm → `declined` (trừ `--talk-accept` chủ máy tự chạy); trong lúc nói tắt tiếng loa (`SetAudio`)
  để không vọng. Micro: `TAudioPump(…, AMic)` – Windows dshow `FirstMicDevice`, Linux pulse `default`, Opus 32 kb/s voip.
  **Wake-on-LAN** (`tdk_wol`): máy được điều khiển gửi `"wol":"mac@quảng bá;…"` trong `M_ACCEPT` (MAC từ `tdk_netif` – Windows `GetIfEntry`,
  Linux `/sys/class/net/*/address`), máy điều khiển lưu `DataDir/wake.txt`; nút Bật máy / `--wake`; thử bằng `TDK_WOL_PORT` + `TDK_WOL_TO`.
  Kiểm thử nhiều màn hình trên Xvfb: `TDK_MONITORS="640x800+0+0,640x800+640+0"`. Lỗi chụp gắn thẻ `[rdp] ` đầu `M_ERROR` = phiên RDP
  thu nhỏ → máy điều khiển hiện nút **Giữ hình RDP** (`SetRdpKeepRender` trong `tdk_capture`).

## Kiểm tra

- Linux: `lazbuild --ws=gtk2 tdk.lpi`; dòng lệnh `fpc -O2 -dTDK_CONSOLE -Fusrc -FUlib/cli -FEbin tdkcli.lpr` (đổi tên `bin/tdkcli` → `tDesKit-cli`).
- Windows (biên dịch chéo, kiểm lỗi mã chỉ-Windows): `bash scripts/cross-win64.sh` (cần `fpc-source-3.2.2`).
- Đầu-cuối không cần hai máy: `Xvfb :99 &`, `DISPLAY=:99 TDK_DATA=/tmp/h tDesKit-cli --host --password X &` rồi
  `TDK_DATA=/tmp/c tDesKit-cli --connect 127.0.0.1 --password X --fp <mã> --save rx.h264 --click 0.25,0.5 --type 'Việt'` (mỗi máy một `TDK_DATA`).
  Kiểm chữ gõ bằng ô nhập GTK (`zenity --entry`) – `xev` bỏ sót lần đổi bảng phím đầu tiên nó thấy, không phải lỗi của tDesKit.
- Ảnh giao diện: `TDK_DATA=<thư mục tạm> TDK_LANG=vi TDK_OPEN=tremote|trecord xvfb-run ./bin/tDesKit`.
- **Thử đổi ngôn ngữ / cỡ chữ ngay** (`ReliveTestTick` trong `ActTick`, chỉ khi đặt biến): `TDK_RELANG=en,vi,en` · `TDK_REZOOM=135,100`
  (lượt thứ i dùng mục thứ i của mỗi danh sách; chỉ nhận cỡ trong `UI_ZOOMS`) · `TDK_RELIVE_EVERY=<ms>` (mặc định 2000, lượt đầu sau ~5 giây) ·
  `TDK_RELIVE_LOG=<tệp>` (mỗi lượt: thời gian dựng, RSS, `pending` (đang hoãn), số phần còn cất, `uifields=ok`, việc đang chạy) ·
  `TDK_RELIVE_QUIT=<ms>` (đóng app sau lượt cuối). Đổi khi đang có phiên: GUI `remote.json` `listen: true` + mật khẩu cố định
  (`tDesKit-cli --host --fixed-password … --seconds 1` cùng `TDK_DATA`), rồi `tDesKit-cli --connect 127.0.0.1:<cổng> --password <cố định> --fp <mã>
  --seconds 40 --save rx.h264 [--chat …]` – đếm khung bằng `ffprobe -count_frames`. Xvfb không có `xrandr` thì đặt `TDK_MONITORS=1400x1000+0+0`.
  Đang quay: `TDK_OPEN=trecord` + `xdotool key F9`. **Đừng `kill` app khi đang quay** – ffmpeg mồ côi giữ khoá một phiên, lần mở sau báo
  "tDesKit đang chạy".
- Extension trình duyệt: `python3 scripts/test_nativehost.py ./bin/tDesKit-cli <thư mục tạm>` (khung tin hello / tdk.connect / giá trị lạ →
  `bad_params` không mở app / chế độ / tdk.discover); `HOME=<tạm> ./bin/tDesKit-cli --browser-install` / `--browser-status` / `--browser-uninstall`
  (luôn dùng HOME tạm – không ghi vào trình duyệt thật). CI Linux chạy cả hai + chuyển tham số mở cho phiên đang chạy (bước *Extension trình duyệt*).
- Giao diện: thử ở **1400×1000** và **1280×620**, cỡ 90–175% (tGKIT mục 1).
- CI: `.github/workflows/build.yml` – assets, Linux (build + kiểm thử đầu-cuối Xvfb: mã hóa, sai mật khẩu, sai mã nhận diện, H.264,
  click đúng toạ độ, gõ tiếng Việt vào ô GTK, quay vùng 9:16 / 1:1), ARM64 (dòng lệnh), Windows (build, chạy thử, quay + Remote Desktop
  thử nghiệm – chỉ cảnh báo, ảnh 3 màn hình, zip, Release).
- CI Windows cài thử **chế độ dịch vụ** (`--service-install`, kết nối 127.0.0.1 bằng mật khẩu cố định, gửi tệp vào Public\Downloads, gỡ);
  màn hình khoá / UAC thật chỉ thử được trên máy thật (CI không khoá màn hình được).
- **Chưa kiểm được trong CI:** âm thanh WASAPI loopback / waveOut trên Windows (máy CI không có thiết bị phát – `--audio-check` báo
  `no render endpoint 80070490`; gói loa ảo VB-Cable không tạo thiết bị khi chưa khởi động lại), Windows ↔ máy thật (DPI hỗn hợp, nhiều màn hình, bộ gõ Unikey / EVKey, tường lửa), mạng Wi-Fi, iMac Boot Camp.
