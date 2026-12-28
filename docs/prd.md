# tDesKit – tóm tắt kế hoạch sản phẩm

Gọi tắt khi trao đổi: **tDK**. Giao diện, tài liệu, commit luôn ghi tên thật **tDesKit** (TinSoftware Desktop Kit).
Bản đặc tả đầy đủ (16 module: CONNECT · CAPTURE · SHARE · MANAGE) do chủ dự án giữ; file này ghi phạm vi từng giai đoạn và các
quyết định để phát triển.

## Định vị

Một app máy tính gộp **điều khiển từ xa** (kiểu AnyDesk / UltraViewer nhưng LAN-first, không tài khoản, không máy chủ) và **quay màn hình
chính xác từng pixel** (vùng X, Y, W, H, khung xuất 16:9 / 9:16 / 1:1 không méo). Tình huống mẫu: iMac 2012 chạy Windows (Boot Camp)
điều khiển máy khác trong mạng nhà / văn phòng; kỹ thuật viên hỗ trợ máy trong LAN; làm video hướng dẫn, Shorts / Reels.

## Phạm vi theo giai đoạn

| GĐ | Nội dung | Trạng thái |
|---|---|---|
| 0.1 | Khung tKit (tGKIT, tKit Link `tdk`, bản quyền TDK / TKS, tự cập nhật, CI, phát hành `tDesKit-releases`) · **tRemote** LAN: nhận / điều khiển, mã hóa đầu cuối, mật khẩu một lần + Chấp nhận, không người trực (mật khẩu cố định), mã nhận diện + máy đã tin, chỉ xem, đổi / thu hồi quyền giữa phiên, dải báo đang bị điều khiển, nhiều màn hình, 3 mức chất lượng, clipboard chữ, tìm máy trong LAN, gõ tiếng Việt · **tRecord** sơ bộ: màn hình / vùng, chọn vùng trên màn hình, khung xuất + Vừa / Lấp / Kéo, FPS, chất lượng, MP4 phân mảnh / MKV, micro mặc định · CLI | ✔ (Windows x64 + Linux X11) |
| 0.1.9 | **Chế độ dịch vụ Windows** (kết nối được cả khi màn hình khoá / đăng nhập / UAC, RDP ngắt, sau khởi động lại – chỉ mật khẩu cố định, dải báo Win32, Ctrl+Alt+Del qua SendSAS) · **SHARE:** truyền tệp trong phiên (gửi, duyệt, lấy về, kéo thả), **tShare** trình chiếu cho nhiều người xem (một bộ mã hoá dùng chung, mã tham gia, tìm trình chiếu trong mạng) · tKit Link: `tdk` có trong `KIT_APPS` | ✔ |
| 0.1.x | **tTVKit** – soạn màn hình chờ thương hiệu cho Android TV / Google TV: xem trước trên PC, hồ sơ `.zip` dùng chung với app **tDesKit cho Android TV** (kho riêng `tinsoftware/tTVKit`; tTVKit là một tính năng trong app đó, mở app là hiện nếu đã soạn), gửi / lấy bằng địa chỉ + mã PIN trong mạng nội bộ. Tiếp theo: cài app lên TV từ PC, quản lý nhiều TV (nhóm, gửi hàng loạt), âm thanh khi trình chiếu | soạn + gửi + **chiếu màn hình PC lên TV (tShare, chỉ hình)** xong |
| 0.1.10 | **Kết nối qua Internet bằng ID** (không cần chung LAN / VPN, không mở cổng): máy chủ chuyển tiếp Cloudflare Worker + Durable Object (`web/src/relay.js`), WebSocket WinHTTP / OpenSSL, xác minh chủ ID bằng khoá X25519, mặc định tắt; chạy được cả trong chế độ dịch vụ Windows | ✔ |
| 0.1.11 | **P2P đục NAT** cho kết nối qua Internet (`tdk_p2p`): STUN + thăm dò UDP hai chiều, hẹn gặp qua relay, luồng tin cậy trên UDP tự viết; không thông thì ở lại relay. Trang chính hiện việc đang chạy từng công cụ | ✔ |
| 0.1.14 | **Xoá chỉ trên máy này**, hộp thoại xác nhận kỹ (danh sách, số tệp / dung lượng, ô "đã kiểm tra"), luôn vào Thùng rác (Linux: chuẩn freedesktop) – không vào được thì không xoá; máy được điều khiển từ chối `M_FILE_OP` "del" | ✔ |
| 0.1.13 | Cửa sổ Tệp: **Thư mục mới · Đổi tên · Xoá** (Thùng rác trên Windows) cả hai cột, menu chuột phải, phím tắt; tin `M_FILE_OP`, khả năng `fops` | ✔ |
| 0.1.12 | Cửa sổ **Tệp hai cột** (Máy này / Máy kia), gửi / lấy **cả thư mục** vào thư mục chọn (`dir` / `rel` trong OFFER, khả năng `fdir`); phiên RDP thu nhỏ: báo rõ + nút **Giữ hình RDP** (`RemoteDesktop_SuppressWhenMinimized`) | ✔ |
| 0.1.31 | **Gia đình từ xa** (app TV 0.10.0): điện thoại bố mẹ nhắn lên TV, khóa, cho xem thêm qua 4G; mã hóa đầu cuối qua Durable Object `TvHub`; thông báo khi con xin giờ. Máy chủ chuyển tiếp: khóa đầu tiên giữ ID kể cả khi máy đang tắt | ✔ |
| web | **Tùy chỉnh TV từ xa** (app TV 0.11.0): thẻ Tùy chỉnh TV ở `/tv`, dùng chung trang tùy chỉnh trong app TV | xong |
| TV, web | **Bật, tắt TV** (app TV 0.12.0): tắt / bật ngay, tắt sau một lúc, lịch theo thứ | xong, chờ thử trên TV thật |
| 0.2 | tRemote trên **macOS** (máy Mac được điều khiển: avfoundation / ScreenCaptureKit + VideoToolbox, CGEvent + quyền Trợ năng; gói `.app`), mã hóa phần cứng (NVENC / QSV / AMF / VideoToolbox), DXGI Desktop Duplication (`ddagrab`) thay gdigrab, âm thanh máy được điều khiển, truyền file trong phiên | kế hoạch |
| 0.3 | tRecord đầy đủ: tạm dừng / tiếp tục, âm thanh hệ thống (WASAPI loopback / PulseAudio monitor), webcam PiP, vẽ chú thích, phím tắt toàn hệ thống, theo cửa sổ; **Chụp màn hình** (dùng chung `tdk_region`) + sửa ảnh, OCR | kế hoạch |
| 0.4 | Ghi âm độc lập, Thư viện bản ghi, Truyền file độc lập, Đồng bộ clipboard nâng cao | ý tưởng |
| 0.5+ | Internet: signaling (Cloudflare Worker + Durable Objects), P2P (ICE / STUN), relay có xác thực; dòng lệnh từ xa (SSH), giám sát, Remote Build; Linux Wayland (portal + PipeWire); mobile / web viewer | ý tưởng |

## Quyết định kỹ thuật (ADR rút gọn)

1. **Nền tảng:** Lazarus / Free Pascal như mọi app tKit (khung tGKIT, tKit Link, bản quyền, cập nhật, i18n, CI dùng lại). Lõi không LCL
   dùng chung giao diện và `tDesKit-cli`. Không dùng Tauri / WebView (khung hình vẽ thẳng bằng LCL).
2. **Hình:** ffmpeg là **chương trình riêng** (giấy phép, cập nhật độc lập). Máy được điều khiển: gdigrab / x11grab → libx264
   `ultrafast` + `zerolatency`, CRF có trần bitrate (Nhanh 3 / Cân bằng 8 / Nét 20 Mbps), GOP 2 giây, `repeat-headers`, `-flush_packets 1`.
   Máy điều khiển: ffmpeg giải mã H.264 → BGRA, giao diện vẽ khung mới nhất. **H.264** vì mọi GPU cũ (VD Kepler của iMac 2012) giải
   mã được; HEVC / AV1 sau.
3. **Mạng:** TCP một kênh (TCP_NODELAY, bộ đệm gửi 256 KB để không dồn hình cũ), mặc định cổng 47590; tìm máy UDP 47591 (chỉ trả lời
   máy tDesKit đang bật nhận kết nối, không quét mạng). QUIC / WebRTC chỉ khi làm kết nối Internet (0.5+).
4. **Mã hóa (tDK1):** bắt tay X25519 (khoá tạm ‖ khoá định danh máy được điều khiển) → khoá 2 chiều HMAC-SHA256 trên bản ghi bắt tay →
   ChaCha20-Poly1305 mọi tin (nonce = bộ đếm, độ dài làm AAD). Mật khẩu: PBKDF2-SHA256 (30 000 vòng, muối riêng mỗi máy) → bằng chứng
   HMAC gắn với phiên – mật khẩu không đi trên mạng. **Giới hạn đã biết:** chưa phải PAKE – ai chen giữa ở **lần đầu** và được người
   dùng bấm tin mã nhận diện sai có thể dò mật khẩu ngoại tuyến; vì vậy mã nhận diện phải so ở lần đầu, mật khẩu một lần đổi sau mỗi lần
   mở app. Nâng cấp lên SPAKE2 / CPace khi làm kết nối Internet.
5. **Nhập liệu:** Windows SendInput; Linux XTest (nạp động); chữ gửi dạng Unicode đã qua bộ gõ máy điều khiển (tiếng Việt).
   Tiến trình thường không chạm được màn hình khoá / UAC / Ctrl+Alt+Del – đúng chính sách hệ điều hành. Muốn làm được thì chủ máy
   **cài chế độ dịch vụ** (quyền quản trị): dịch vụ LocalSystem mở tiến trình phụ trong phiên console, chụp / gửi phím trên desktop đang
   nhận nhập (Default / Winlogon), Ctrl+Alt+Del bằng `SendSAS` (chính sách SoftwareSASGeneration = Dịch vụ) – cùng cơ chế các phần mềm
   điều khiển từ xa thương mại dùng; dịch vụ chỉ nhận mật khẩu cố định và luôn hiện dải báo.
7. **Truyền tệp (0.1.9):** đi trong kênh tDK1 đã mã hóa (`M_FILE_*`, khung 32 KB, luồng gửi riêng), mở rộng tương thích ngược qua
   khả năng `caps` trong `M_ACCEPT` (máy cũ bỏ qua) – không tăng `TDK_PROTO_VER`. Máy được điều khiển kiểm quyền điều khiển với từng tin;
   chế độ dịch vụ chỉ cho duyệt trong `C:\Users\Public` (không vượt quyền người dùng).
8. **Trình chiếu (0.1.9):** một ffmpeg cho mọi người xem (`TSharePump`), người xem mới bắt đầu ở SPS / khung khoá kế tiếp (GOP 2 giây),
   mỗi người xem một hàng đợi gửi – chậm quá 4 MB thì bỏ bớt và bắt lại ở khung khoá sau; mã tham gia 6 số (PBKDF2 như mật khẩu),
   chỉ xem, tối đa ~60 phiên.
6. **Quay màn hình:** vùng quay tách khung xuất; mặc định Vừa khung (không méo); chiều chẵn tự cắt 1 px lẻ (không kéo giãn); MP4
   phân mảnh để hỏng giữa chừng vẫn mở được.

9. **Qua Internet (0.1.10):** relay WebSocket trên Cloudflare (Durable Object mỗi ID, ngủ khi chờ) thay vì VPS – không phí băng thông ra,
   gói Workers Paid 5$/tháng có sẵn 1 triệu lượt + 400.000 GB-giây Durable Objects (≈ vài trăm giờ chuyển tiếp). Giao thức tDK1 giữ nguyên:
   relay chỉ là "dây nối" (cặp socket nội bộ hai đầu). Giai đoạn sau: P2P đục NAT (UDP) để phần lớn phiên không qua relay; PAKE (SPAKE2 / CPace)
   thay PBKDF2 + HMAC khi chạy qua Internet nhiều.
10. **P2P (0.1.11):** UDP + luồng tin cậy tự viết (không dùng thư viện KCP / QUIC để giữ một exe, không DLL); kiểm soát tắc nghẽn kiểu NewReno
   nhẹ (×0,7) – đủ cho hình 1–10 Mbps. Chưa có: đục NAT kiểu TCP, đoán cổng NAT đối xứng, IPv6, đổi đường giữa phiên (relay ↔ P2P).

## SHARE – đề xuất tiếp theo (xếp theo giá trị / công sức)

| # | Tính năng | Ghi chú | Mức |
|---|---|---|---|
| 1 | **Gửi tệp nhanh trong LAN** (kiểu AirDrop): chọn máy tDesKit trong danh sách → máy kia hiện *Nhận / Từ chối* → tệp vào Tải về | không cần phiên điều khiển, không mật khẩu (người nhận bấm Nhận); dùng lại `tdk_xfer` + tìm máy UDP | cao |
| 2 | **Clipboard nâng cao:** ảnh, tệp (chép ở máy này → dán ở máy kia), lịch sử clipboard của phiên | mở rộng `M_CLIP` có loại; tệp đi qua `tdk_xfer` | cao |
| 3 | **Trình chiếu:** bút vẽ / con trỏ laser cho người trình chiếu, tạm dừng hình (che màn hình khi mở mật khẩu), chỉ chia sẻ một cửa sổ, người xem giơ tay / chat | vẽ lớp phủ trước khi mã hoá (dùng chung `tdk_region`); cửa sổ = gdigrab `title=` / ddagrab theo vùng | cao |
| 4 | **Ghi lại buổi trình chiếu / phiên điều khiển** ra MP4 (lưu luồng H.264 đang gửi, không mã hoá lại – gần như không tốn CPU) | nối tRecord; mở bằng tMediaKit để cắt / thêm phụ đề | cao |
| 5 | **Xem trên trình duyệt** (người xem không cần cài tDesKit): máy trình chiếu phục vụ trang + WebCodecs giải mã H.264 qua WebSocket TLS tự ký trong LAN | hợp họp nhóm đông, điện thoại / máy tính bảng xem được | trung bình |
| 6 | **Màn hình ảo** (Virtual Display): thêm màn hình thứ 2 không cần màn hình thật (dùng iPad / laptop cũ làm màn hình phụ, máy chủ không có màn hình) | Windows cần driver IddCx đã ký (EV) – làm sau khi có chứng thư ký số; Linux: `xrandr --setmonitor` / Xvfb | thấp (chi phí ký) |
| 7 | **Đồng bộ thư mục** giữa 2 máy (một chiều / hai chiều, theo lịch) | lõi so sánh dùng chung tFolderAudit (tKit Link) | thấp |
| 8 | **Wake-on-LAN** máy đã tin + ghi địa chỉ MAC lúc kết nối | gói ma thuật UDP 9 trong cùng mạng con | trung bình |

**Đã làm (12/2026):** chat trong phiên (`M_CHAT`, khả năng `chat`), lịch sử kết nối (`history.csv`, Lịch sử, `--history`), xem tất cả
màn hình (khả năng `allscr`: chọn màn hình số N = desktop ảo, chỉ gdigrab / x11grab), mã hóa bằng card đồ hoạ tuỳ chọn (NVENC / Quick
Sync / AMF, thử thật một lần, không ra hình thì quay về x264 tới khi mở lại app; trình chiếu luôn x264).

**Âm thanh máy kia (12/2026):** `tdk_audio` – Windows WASAPI loopback viết thẳng (COM), Linux PulseAudio / PipeWire monitor qua ffmpeg;
Opus 64 kb/s trong Ogg (trang 20 ms) → `M_AUDIO` (khả năng `audio`, bật bằng `M_CONFIG.audio`); máy điều khiển: ffmpeg giải → waveOut
(≤ ~200 ms chờ) / PulseAudio / audiotoolbox. Chưa có: đồng bộ chính xác với hình (chỉ giữ trễ thấp), gửi tiếng micro sang máy kia,
tiếng trong trình chiếu tShare.

**Đàm thoại + Wake-on-LAN (12/2026):** micro hai chiều chỉ khi người máy được điều khiển bấm Nghe máy; bật máy đã tin bằng magic packet.
Tham khảo phần mềm giám sát nhân viên (bảng nhiều máy, gửi tệp hàng loạt, đồng bộ thư mục → nên làm; chặn web / app → app tKit riêng;
tự chụp màn hình, lịch sử web, nhật ký USB → **không** làm trong tDesKit – trái nguyên tắc không chạy lén, rủi ro NĐ 13/2023).

**Bảng nhiều máy, gửi tệp tới nhiều máy, đồng bộ thư mục một chiều (12/2026)** – xong trong tDesKit (lõi so sánh tự làm, không cần
tFolderAudit). Chưa: đồng bộ hai chiều, đồng bộ theo lịch trong app (hiện dùng CLI + Task Scheduler / cron), lấy về (máy kia → máy này).

**Chưa làm (đã cân nhắc):** bản macOS – cần máy Mac thật để kiểm, xin quyền Ghi màn hình / Trợ năng và ký / công chứng (notarize) app.

**Phối hợp app tKit:** tNetKit tìm thiết bị đang mở cổng 47590 → *Điều khiển bằng tDesKit* (`--connect <IP>`), Wake-on-LAN dùng chung
· tFolderAudit kiểm thư mục chia sẻ / quyền trước khi gửi tệp lớn, đồng bộ thư mục · tMediaKit cắt, thêm phụ đề, xuất Shorts từ bản quay
/ bản ghi trình chiếu · tVideoAuto đăng video hướng dẫn quay bằng tRecord lên YouTube · tCleanKit dọn máy từ xa (mở qua phiên điều khiển).

## Câu hỏi còn mở

- Máy chủ bản quyền thêm sản phẩm **TDK**; danh sách tính năng Pro (đề xuất: nhiều phiên cùng lúc, quay không giới hạn, đặt lịch).
- Ký số bản Windows (Azure Trusted Signing / EV) – SmartScreen sẽ cảnh báo app điều khiển từ xa chưa ký mạnh hơn app thường.
- Bản web `tdeskit.tinsoftware.net` (Cloudflare Worker): trang giới thiệu + SEO như các app tKit; sau này signaling.
