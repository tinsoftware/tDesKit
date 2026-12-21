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
   Không giả lập Ctrl+Alt+Del / UAC / màn hình đăng nhập – đúng chính sách hệ điều hành.
6. **Quay màn hình:** vùng quay tách khung xuất; mặc định Vừa khung (không méo); chiều chẵn tự cắt 1 px lẻ (không kéo giãn); MP4
   phân mảnh để hỏng giữa chừng vẫn mở được.

## Câu hỏi còn mở

- Logo chính thức (đang dùng logo tạm `assets/brand/tdk-logo.svg`).
- Máy chủ bản quyền thêm sản phẩm **TDK**; danh sách tính năng Pro (đề xuất: nhiều phiên cùng lúc, quay không giới hạn, đặt lịch).
- Thêm `tdk` vào `KIT_APPS` (bản gốc tFolderAudit) để app tKit khác tìm / cài được tDesKit.
- Ký số bản Windows (Azure Trusted Signing / EV) – SmartScreen sẽ cảnh báo app điều khiển từ xa chưa ký mạnh hơn app thường.
- Bản web `tdeskit.tinsoftware.net` (Cloudflare Worker): trang giới thiệu + SEO như các app tKit; sau này signaling.
