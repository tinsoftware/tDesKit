# tDesKit

**Connect. Control. Capture.** – Kết nối. Điều khiển. Ghi lại. App máy tính của [tinsoftware](https://tinsoftware.net), thuộc bộ tKit.

| Chế độ | Làm gì |
|---|---|
| **tRemote** – Điều khiển từ xa | xem và điều khiển máy tính khác trong mạng nội bộ, hoặc **qua Internet bằng ID** (khi chủ máy cho phép – máy chủ chuyển tiếp chỉ thấy dữ liệu đã mã hóa), cho máy khác điều khiển máy này – mã hóa đầu cuối, mật khẩu một lần + Chấp nhận, không cần tài khoản |
| **tRecord** – Quay màn hình *(sơ bộ)* | quay màn hình hoặc vùng chính xác X, Y, rộng, cao; khung xuất 16:9 / 9:16 / 1:1 / 4:5 / 21:9 không méo; MP4 / MKV |
| **tShare** – Trình chiếu & chia sẻ | trình chiếu màn hình cho nhiều người cùng xem trong mạng nội bộ bằng mã tham gia (một bộ mã hoá dùng chung); xem trình chiếu của máy khác; chiếu thẳng lên Android TV / Google TV |
| **tTVKit** – Soạn màn hình TV | soạn màn hình chờ mang thương hiệu cho Android TV / Google TV (logo, nền, đồng hồ, âm lịch, thông báo, mã QR; mẫu dịp lễ, nhạc nền, video lặp lại, thực đơn, lịch phát tự động; điều khiển sự kiện trên TV: vòng quay may mắn, khách gửi lời chúc qua QR, gọi số, đếm giờ), xem trước trên PC, gửi sang TV chạy app tDesKit cho Android TV trong mạng nội bộ |

- Gõ tiếng Việt bằng bộ gõ của máy điều khiển (Unikey, EVKey…) – chữ có dấu sang máy kia nguyên vẹn.
- Máy đang bị điều khiển luôn có dải báo trên cùng màn hình và nút **Ngắt**; quyền điều khiển / clipboard thu hồi được bất cứ lúc nào.
- **Truyền tệp** trong phiên: duyệt thư mục máy kia, lấy về, gửi đi, kéo thả – đi trong kênh mã hóa đầu cuối.
- **Chế độ dịch vụ Windows**: kết nối được cả khi màn hình khoá / ở màn hình đăng nhập / UAC, sau khi Remote Desktop ngắt, sau khởi
  động lại; nút Ctrl+Alt+Del (chủ máy tự cài bằng quyền quản trị, chỉ mật khẩu cố định, luôn có dải báo).
- Bản dòng lệnh `tDesKit-cli` (`--host`, `--connect`, `--discover`, `--record-screen`, `--send`, `--present`, `--service-install`).

**Tải:** [tDesKit-releases](https://github.com/tinsoftware/tDesKit-releases/releases/latest) (Windows 10/11 64-bit portable, Linux x86_64 X11).
**Hướng dẫn:** [Tiếng Việt](docs/huong-dan-su-dung.md) · [English](docs/user-guide.md).

Phát triển: Lazarus / Free Pascal (Windows, Linux), ffmpeg chạy như chương trình riêng.
Quy ước: [`CLAUDE.md`](CLAUDE.md) · kế hoạch: [`docs/prd.md`](docs/prd.md).
