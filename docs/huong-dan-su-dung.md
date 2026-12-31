# Hướng dẫn sử dụng tDesKit

tDesKit là bộ công cụ máy tính của tinsoftware: **điều khiển máy tính khác bằng ID** (trong mạng nội bộ hoặc qua Internet), **truyền tệp**,
**trình chiếu**, **soạn màn hình TV** và **quay màn hình** chính xác từng pixel. Một cửa sổ, 4 chế độ đã chạy được: **tRemote** điều khiển
từ xa, **tRecord** quay màn hình, **tShare** trình chiếu, **tTVKit** màn hình TV. Các phần khác (chụp màn hình, ghi âm, dòng lệnh từ xa…)
chỉ hiện khi đã làm xong.

> Bản thử nghiệm 0.1. Gặp lỗi hoặc cần thêm tính năng: tinsoftware89@gmail.com

## 1. Cài đặt

- **Windows 10 / 11 (64-bit):** tải `tDesKit-win64.zip` ở trang
  [Releases](https://github.com/tinsoftware/tDesKit-releases/releases/latest), giải nén, chạy `tDesKit.exe`. Không cần cài.
  SmartScreen có thể hỏi vì file chưa ký số: *More info* → *Run anyway*.
- **Linux (x86_64, phiên X11):** tải `tDesKit-linux-x86_64.tar.gz`, giải nén, cài `libgtk2.0-0 ffmpeg libxtst6`
  (`sudo apt install libgtk2.0-0 ffmpeg libxtst6`), chạy `./tDesKit`. Phiên **Wayland** chưa hỗ trợ – đăng nhập bằng "Ubuntu on Xorg".
- **macOS:** đang phát triển (máy Mac làm máy được điều khiển cần quyền Ghi màn hình và Trợ năng).
- **Lần đầu dùng** app hỏi tải **ffmpeg** (khoảng 130 MB, một lần) – công cụ mã nguồn mở để quay màn hình, nén và giải mã hình.
- **Mang theo USB:** tạo file trống `portable.txt` cạnh `tDesKit.exe` → dữ liệu lưu ở thư mục `data\` bên cạnh.
- **Đổi chỗ cài (Windows):** Cài đặt › Bản quyền & cập nhật › **Thư mục cài** › **Di chuyển…** – chọn thư mục mới (trống, hoặc app
  tự tạo thư mục con `tDesKit`), app chép cả thư mục (cấu hình, ffmpeg) sang, mở lại ở chỗ mới, xoá chỗ cũ và sửa lối tắt Desktop /
  Start menu. Máy đang nhận kết nối thì vào tRemote bấm **Mở tường lửa…** một lần nữa (luật tường lửa gắn với đường dẫn exe).

## 2. Màn hình chính

Bấm một thẻ để mở chế độ; nút **Trang chính** (hoặc Esc) để quay lại, mỗi chế độ giữ nguyên việc đang làm.
Khi đang ở một chế độ, **thanh đầu** có nút chuyển thẳng sang chế độ khác – hoặc **Ctrl+1** (tRemote), **Ctrl+2** (tRecord),
**Ctrl+3** (tShare – trình chiếu), **Ctrl+4** (tTVKit – soạn màn hình TV).

**Thanh đầu:** bấm **logo / tên app** (góc trái) để mở **Giới thiệu**. Bên phải: **nút phiên bản** · **Ngôn ngữ** (VI / EN) ·
**Cỡ chữ** (90 – 175 %) · **Hướng dẫn** (F1) · **Giới thiệu** · **Cài đặt** (Ctrl+,). Đổi ngôn ngữ / cỡ chữ (ở thanh đầu hoặc
Cài đặt › Chung) **áp dụng ngay, không cần mở lại app**: phiên điều khiển, trình chiếu, bản đang quay, chữ đã gõ vẫn giữ nguyên
(cửa sổ phiên điều khiển máy khác, cửa sổ chat đang mở giữ chữ cũ tới khi mở lại). Đang mở hộp thoại thì áp dụng ngay khi hộp thoại đóng.

**Nút phiên bản** luôn hiện số bản đang dùng, màu cho biết tình trạng cập nhật:
- **xanh lá** ✓ – đang dùng bản mới nhất (bấm để xem Giới thiệu);
- **cam** – có bản mới (*Có bản 0.1.9*), đang tải, hoặc đã tải xong chờ *Khởi động lại để cập nhật* (bấm để cập nhật);
- **đỏ** – bản đang dùng **đã cũ**: bản mới đã ra từ 30 ngày hoặc cách từ 2 bản trở lên (rê chuột xem lý do, bấm để cập nhật);
- **tối** – chưa kiểm tra (tắt tự kiểm tra / chưa có mạng) – bấm để kiểm tra ngay.

## 3. tRemote – Điều khiển từ xa

Hai máy **cùng mạng nội bộ** (cùng router, hoặc cùng VPN) kết nối thẳng với nhau, không qua máy chủ nào, không cần tài khoản, không
cần Internet. Hai máy **ở hai nơi khác nhau** vẫn kết nối được **bằng ID qua Internet** khi máy được điều khiển bật *Cho phép kết nối qua
Internet* (xem dưới). Mọi dữ liệu (hình, chuột, phím, clipboard, tệp, mật khẩu) luôn được **mã hóa đầu cuối** (X25519 + ChaCha20-Poly1305).

### Kết nối qua Internet bằng ID (không cần chung mạng)

- Trên máy cần được điều khiển: tích **Nhận kết nối** và **Cho phép kết nối qua Internet bằng ID**. Dòng dưới hiện *Online qua Internet –
  máy khác gõ ID … là kết nối được*. Không cần mở cổng router, đi được qua mạng 4G / NAT / tường lửa công ty cho phép HTTPS.
- Trên máy điều khiển: gõ **ID 9 số** như bình thường. Không thấy máy đó trong mạng nội bộ thì tDesKit tự đi qua Internet (thanh phiên vẫn
  như cũ). Vẫn cần mật khẩu và Chấp nhận như trong LAN; ID được kiểm bằng khoá của máy kia nên không ai giả được.
- Máy chủ của tinsoftware (Cloudflare) chỉ giúp hai máy **hẹn gặp**: tDesKit thử **nối thẳng hai máy (P2P)** qua NAT / router trước – được
  thì dữ liệu đi thẳng giữa hai máy, nhanh hơn và không qua máy chủ; mạng không cho (NAT đối xứng, chặn UDP) thì đi qua **máy chủ chuyển tiếp**.
  Thanh trên cửa sổ phiên ghi rõ *trực tiếp qua Internet (P2P)* hay *qua máy chủ chuyển tiếp*. Cả hai đường đều **mã hóa đầu cuối** – máy chủ
  **không xem được** màn hình, phím, tệp hay mật khẩu; chỉ biết ID và địa chỉ IP để ghép hai máy, chặn dò (thử quá nhiều lần → tạm từ chối).
  Để biết địa chỉ công khai, mỗi máy hỏi một máy chủ STUN công cộng (Cloudflare / Google) – như cuộc gọi video trên trình duyệt.
- Máy chạy **chế độ dịch vụ Windows** cũng online qua Internet nếu bật lựa chọn này trước khi cài / cập nhật dịch vụ – kết nối được cả khi
  máy khoá màn hình hoặc vừa khởi động lại.

### Trên máy cần được điều khiển (VD máy Windows / Linux làm máy build)

1. Mở tDesKit › **tRemote**, tích **Nhận kết nối**. Windows: nếu app báo tường lửa có thể đang chặn, bấm **Mở tường lửa…** (Windows hỏi
   quyền quản trị – bấm Có): app thêm luật cho phép tDesKit nhận kết nối (TCP 47590) và trả lời tìm máy (UDP 47591) trong mạng
   **Riêng / Tên miền**. Mạng đang đặt là **Công cộng** thì đổi sang Riêng (Cài đặt Windows › Mạng › thuộc tính mạng).
2. Bấm **Sao chép lời mời** rồi dán vào Zalo / email gửi người cần điều khiển – tin nhắn gồm tên máy, **ID máy** (9 chữ số,
   VD `432 374 671`), **Mật khẩu một lần** (8 ký tự, tự đổi mỗi lần mở app, đổi ngay bằng nút **Đổi**), **mã xác minh**, địa chỉ trong mạng nội bộ và link tải tDesKit.
   - **ID máy** tính từ khoá mã hóa riêng của máy, sinh ngẫu nhiên lần đầu chạy – **không** lấy từ địa chỉ MAC, số sê-ri hay tên máy,
     không tra ngược ra thông tin máy được. Bên cạnh là **mã xác minh** đầy đủ (`ABCD-EFGH-JKLM-NPQR`) để kiểm kỹ khi cần.
   - **Tên · alias** (nút bút chì): tên hiển thị (VD "Mac mini phòng IT") và **alias** để gõ kết nối (VD `mac-mini-it` – chữ a-z,
     số, dấu gạch ngang, 3–32 ký tự). Alias chỉ để dễ nhớ, máy khác đặt trùng được – app vẫn xác minh máy bằng khoá.
   - Chép thư mục dữ liệu (`data\` của bản portable) sang máy khác thì hai máy trùng ID – app phát hiện và hỏi **tạo ID mới**.
3. Khi có người xin vào, hộp thoại hiện **tên máy, địa chỉ** – bấm **Chấp nhận** (chọn có cho điều khiển chuột / bàn phím, clipboard
   không) hoặc **Từ chối**. Không trả lời trong 55 giây thì tự từ chối.
4. Khi đang có người kết nối, **dải báo luôn nổi trên cùng màn hình** ghi ai đang kết nối, có nút **Ngắt**. Danh sách
   *Đang kết nối tới máy này* cho phép **Ngắt phiên** hoặc bật / tắt **Quyền điều khiển** bất cứ lúc nào.
5. **Chat:** người điều khiển nhắn tin thì cửa sổ chat tự hiện trên máy này; muốn nhắn trước thì chọn phiên trong danh sách rồi bấm **Chat**.
   Enter = gửi, Shift+Enter = xuống dòng. Nội dung chat không lưu ra đĩa.
6. **Lịch sử:** danh sách mọi lần kết nối tới máy này – thời điểm, thời lượng, kết quả (đã điều khiển / bị từ chối / sai mật khẩu / bị
   khoá), tên máy kia, địa chỉ và cách nối (LAN / Internet / P2P). Chỉ lưu trên máy này (`history.csv` trong thư mục dữ liệu), không
   có mật khẩu hay nội dung phiên; nút **Xoá lịch sử** xoá hết.

- **Cho máy điều khiển nghe âm thanh máy này** (mặc định bật): người điều khiển nghe được tiếng đang phát ra loa máy này (video, thông
  báo, cuộc gọi) – nén Opus ~64 kb/s, đi trong kênh mã hóa đầu cuối, không lưu lại. Bỏ tích thì tiếng dừng ngay, kể cả phiên đang chạy.
  Windows thu tiếng loa mặc định; Linux cần PulseAudio / PipeWire. Không có loa / thiết bị phát thì nút Âm thanh không hiện ở máy kia.
- **Đàm thoại:** người điều khiển bấm Đàm thoại thì máy này hiện hộp **Nghe máy / Từ chối**. Chỉ khi bấm Nghe máy, micro máy này mới bật cho
  người kia nghe – trong lúc nói luôn có cửa sổ đỏ *"micro máy này đang bật"* với nút **Kết thúc** (đóng cửa sổ cũng là kết thúc). Máy chạy chế
  độ dịch vụ / không có ai ở máy thì tự từ chối. Trong lúc đàm thoại, tiếng loa máy này tạm không gửi đi (tránh vọng tiếng); nên dùng tai nghe.
- **Mã hóa hình bằng card đồ hoạ** (mặc định tắt): tích ô này thì máy được điều khiển dùng bộ mã hóa H.264 của card NVIDIA (NVENC),
  Intel (Quick Sync) hoặc AMD (AMF) – nhẹ CPU, mượt hơn ở màn hình 2K / 4K. Máy không có card hỗ trợ, driver cũ hoặc card không ra hình
  thì tDesKit tự dùng lại cách thường (x264) – không cần làm gì. Trình chiếu (tShare) luôn dùng cách thường.

- **Truy cập không người trực** (máy luôn bật, không ai ngồi bấm Chấp nhận): bấm **Đặt mật khẩu cố định…** (ít nhất 10 ký tự),
  rồi tích **Truy cập không người trực**. Ai có mật khẩu cố định là vào thẳng – chỉ bật trên máy của bạn và giữ kín mật khẩu.
  Mật khẩu cố định chỉ lưu dạng đã băm (PBKDF2) và mã hóa trên máy này, không xem lại được.
- Đã tích **Nhận kết nối** thì lần sau chỉ cần mở tDesKit là máy sẵn sàng, không phải vào tRemote.
- Nhập sai mật khẩu 5 lần, địa chỉ đó bị khoá 1 phút (lần sau lâu hơn).
- **Chế độ dịch vụ Windows** (máy luôn bật, không ai ngồi – máy chủ, máy build, máy ở xa): đặt mật khẩu cố định rồi bấm
  **Chạy như dịch vụ Windows…** (Windows hỏi quyền quản trị – bấm Có). tDesKit cài một dịch vụ Windows để máy này nhận kết nối bằng
  mật khẩu cố định **cả khi màn hình khoá, ở màn hình đăng nhập, đang hiện hộp UAC, sau khi phiên Remote Desktop ngắt hoặc máy vừa
  khởi động lại chưa ai đăng nhập**. Người điều khiển có thêm nút **Ctrl+Alt+Del** (mở khoá, đăng nhập, Trình quản lý tác vụ).
  - Khi có người kết nối, màn hình máy này vẫn luôn hiện **dải báo có nút Ngắt** (kể cả trên màn hình khoá).
  - Khi dịch vụ đang chạy, mật khẩu một lần tạm không dùng (dịch vụ giữ cổng nhận kết nối). Đổi mật khẩu cố định thì app hỏi cập nhật dịch vụ.
  - Bấm lại nút **Dịch vụ Windows…** › **Gỡ dịch vụ** để gỡ (trả lại chính sách Ctrl+Alt+Del, luật tường lửa như cũ).
  - Tệp gửi tới máy chạy dịch vụ lưu ở `C:\Users\Public\Downloads\tDesKit`; duyệt / lấy tệp chỉ trong `C:\Users\Public` (không đi qua
    junction / lối tắt thư mục trỏ ra ngoài).
  - Khi cài, tDesKit chép `tDesKit-cli.exe` và ffmpeg vào thư mục của dịch vụ (`%ProgramData%\tDesKit\service\bin`, chỉ SYSTEM và
    Administrators ghi được) rồi chạy từ đó. **Cập nhật tDesKit xong thì bấm Dịch vụ Windows… › Cập nhật** để dịch vụ dùng bản mới.
- **Máy điều khiển không thấy hình** (báo *Windows không cho chụp*…): máy này đang **khoá màn hình**, đang hiện hộp thoại **UAC** /
  Ctrl+Alt+Del, màn hình tắt / ngủ, hoặc máy đang được mở qua **Remote Desktop của Windows** mà cửa sổ đó bị thu nhỏ / đã đóng.
  Windows không cho chương trình thường chụp những màn hình này (giới hạn bảo mật). Mở khoá / trả lời hộp thoại trên máy này –
  tDesKit **tự thử lại mỗi 3 giây**, hình hiện lại ngay khi Windows cho chụp, không cần kết nối lại.

### Trên máy điều khiển

1. Nhận được tin nhắn lời mời: sao chép cả tin nhắn, bấm **Dán lời mời** – app tự điền ID và mật khẩu, bấm **Kết nối** (lời mời có
   mã xác minh → app chỉ vào đúng máy đó). Máy đã từng vào bằng ID mà nay ID đó trả lời bằng khoá khác → app ngắt và báo có thể bị giả mạo.
   Hoặc mở tDesKit › **tRemote**, ô **Địa chỉ IP, ID 9 số hoặc alias**: nhập **ID máy** kia (khuyên dùng – app kiểm máy trả lời đúng là
   máy có ID đó; máy **lần đầu** kết nối vẫn hiện ID + mã xác minh để so, trừ khi bạn gõ **mật khẩu cố định** của máy đó), hoặc alias, hoặc địa chỉ IP (cổng khác 47590 thì ghi `địa chỉ:cổng`). Có thể bấm
   **Tìm máy trong mạng** rồi chọn trong danh sách (hiện tên, ID, alias, địa chỉ – app cũng tự tìm lại mỗi 10 giây khi đang mở
   tRemote). ID và alias được tìm trong mạng nội bộ (gửi riêng ra từng card mạng: LAN, Wi-Fi, VPN…).
2. Nhập **Mật khẩu**, chọn **Chất lượng hình** (Nhanh khi Wi-Fi yếu · Cân bằng · Nét chữ khi LAN có dây – đọc code dễ hơn),
   tích **Chỉ xem** nếu chỉ cần xem. Bấm **Kết nối**.
   - **Nhớ mật khẩu cố định** (mặc định bật): vào được máy kia bằng **mật khẩu cố định** (truy cập không người trực) thì app lưu mật
     khẩu đó **đã mã hóa** trên máy này (khoá riêng của máy – chép thư mục dữ liệu sang máy khác cũng không mở được). Lần sau chọn
     máy đó trong danh sách hoặc gõ lại ID / địa chỉ, ô mật khẩu ghi *đã lưu – để trống* → bấm **Kết nối** luôn. Mật khẩu một lần
     không bao giờ lưu; máy kia đổi mật khẩu thì lần sai đầu tiên app tự xoá mật khẩu đã lưu.
3. Kết nối bằng IP hoặc alias lần đầu tới một máy: app hiện **ID máy** và **mã xác minh** của máy kia – so với màn hình máy kia,
   khớp thì bấm **Có**. Lần sau không hỏi lại; nếu khoá máy kia đổi (có thể bị giả mạo) app sẽ hỏi lại.
4. Cửa sổ phiên: thanh trên ghi trạng thái, độ trễ (ms), tốc độ (Mbps), khung hình / giây. Chọn **màn hình** của máy kia (khi có
   nhiều màn hình – mục cuối **Tất cả màn hình** xem cả bàn làm việc nhiều màn hình trong một khung), **Chất lượng**, **1:1 / Vừa cửa sổ**,
   **Toàn màn hình** (Ctrl+Alt+Enter để thoát), **Gửi clipboard**, **Âm thanh** (nghe tiếng máy kia – bấm để tắt, máy kia thôi gửi cho đỡ tốn
   mạng), **Đàm thoại** (nói chuyện bằng micro hai chiều – nút thành *Đang gọi…* tới khi người kia nghe máy, rồi *Kết thúc*), **Chat** (nhắn tin
   với người ngồi máy kia), **Tệp**, **Ngắt**.
   Mất kết nối → nút **Kết nối lại**.

- **Đồng bộ thư mục** (nút trên thanh tRemote): một chiều – thư mục máy này → cùng thư mục trên các máy đã tin có lưu mật khẩu cố định.
  Chọn thư mục máy này, nhập thư mục trên máy kia (VD `D:\Data\BaoGia`; thư mục cha phải có sẵn, thư mục cuối chưa có thì tự tạo), tích
  các máy, bấm **Xem trước** (chỉ so sánh: bao nhiêu tệp mới / cập nhật / giống / xung đột, chưa gửi gì) rồi **Đồng bộ**.
  - Chỉ gửi tệp **mới** và tệp **đã đổi** (khác cỡ hoặc máy này sửa sau); giờ sửa được giữ nguyên nên lần sau không gửi lại.
  - **Không xoá gì bên máy kia** – tệp chỉ có bên kia giữ nguyên. Tệp được cập nhật: **bản cũ vào Thùng rác máy kia** (khôi phục được);
    không vào được Thùng rác thì không thay tệp đó và báo lỗi.
  - Tệp bên kia **sửa sau** máy này mà khác nội dung = **xung đột**: bỏ qua, không đè, báo tên tệp.
  - App nhớ thư mục và máy đã chọn cho lần sau. Dòng lệnh (đặt lịch được): `tDesKit-cli --sync <thư mục> --to <thư mục máy kia>
    --machines all [--dry-run]`.
- **Gửi tệp tới nhiều máy** (nút trên thanh tRemote): tích các máy cần gửi (máy đã tin **có lưu mật khẩu cố định**), thêm tệp / thư mục
  (nút hoặc kéo thả), ghi thư mục đích bên máy kia (để trống = `Tải về\tDesKit` trên từng máy), bấm **Gửi**. Mỗi máy một dòng tiến độ;
  máy tắt / ngoài mạng báo lỗi riêng, máy khác vẫn nhận. Thư mục gửi đi giữ nguyên cấp con, trùng tên thì thêm (2), (3)… Mỗi máy cần cho
  quyền điều khiển (máy nhận tệp như phiên bình thường, vẫn hiện dải báo). Dòng lệnh: `tDesKit-cli --send-many all --send <tệp> [--to <thư mục>]`.
- **Bảng nhiều máy** (nút trên thanh tRemote): xem cùng lúc tối đa 16 máy đã tin **có lưu mật khẩu cố định** – mỗi máy một ô hình nhỏ,
  chỉ xem, 5 khung / giây, chất lượng Nhanh, không âm thanh (mỗi máy chỉ vài trăm kb/s). Máy được xem vẫn hiện dải báo như mọi phiên. Bấm đúp
  một ô để mở phiên điều khiển đầy đủ; máy mất kết nối tự nối lại sau 15 giây; đóng bảng là ngắt mọi phiên xem. Máy chưa lưu mật khẩu cố
  định không hiện trên bảng (kết nối một lần bằng mật khẩu cố định, để tích *Nhớ mật khẩu cố định*).
- **Bật máy (Wake-on-LAN):** kết nối thành công tới một máy trong mạng nội bộ một lần thì tDesKit nhớ địa chỉ MAC của máy đó (gửi trong kênh mã
  hóa, chỉ lưu trên máy này). Lần sau máy đó tắt: chọn trong danh sách máy đã tin rồi bấm **Bật máy**. Máy kia phải bật *Wake-on-LAN* trong BIOS
  / thuộc tính card mạng (Windows: Card mạng › Power Management / Advanced › Wake on Magic Packet) và cắm dây mạng; thường chỉ chạy trong cùng
  mạng LAN.
- **Gõ tiếng Việt:** dùng bộ gõ (Unikey, EVKey…) **trên máy điều khiển** – chữ đã ghép dấu được gửi sang máy kia nguyên vẹn.
  Phím tắt (Ctrl+C, Alt+Tab trong cửa sổ, F5…) gửi dạng phím.
- Điều khiển được nhiều máy cùng lúc – mỗi máy một cửa sổ.
- **Truyền tệp:** trong cửa sổ phiên bấm **Tệp** – cửa sổ hai cột: trái **Máy này**, phải **Máy kia** (nhấp đúp để mở thư mục, nút ↑ lên
  cấp, gõ đường dẫn rồi Enter). Chọn **tệp hoặc cả thư mục** (giữ Ctrl / Shift để chọn nhiều) rồi bấm **Gửi sang máy kia →** hoặc
  **← Lấy về máy này**: đích là thư mục đang mở ở cột bên kia, thư mục đi kèm mọi cấp con. Nhấp đúp một tệp = chuyển ngay sang cột kia;
  **kéo thả** tệp / thư mục từ Explorer vào cửa sổ phiên hoặc cửa sổ Tệp = gửi vào thư mục đang mở bên máy kia. Dưới là tiến độ từng tệp.
  Trùng tên thì thêm (2), (3)… – không ghi đè. Mỗi cột có nút **Thư mục mới** (Ctrl+Shift+N), **Đổi tên** (F2) và menu chuột phải.
  **Xoá chỉ có ở cột Máy này** (nút thùng rác, phím Delete): hộp thoại liệt kê từng mục, số tệp bên trong mỗi thư mục, tổng dung lượng;
  phải tích *Tôi đã kiểm tra…* mới bấm được **Chuyển vào Thùng rác** (Esc = Huỷ). Mục bị xoá luôn vào **Thùng rác** của máy này
  (Windows / Linux – khôi phục được); không vào được Thùng rác (ổ mạng, USB…) thì tDesKit không xoá. **Không xoá được tệp trên máy kia** –
  máy được điều khiển tự từ chối lệnh xoá từ xa (kể cả từ bản cũ). Không đổi tên được ổ đĩa / thư mục gốc; chế độ dịch vụ chỉ thao tác
  trong `C:\Users\Public`. Chỉ có khi phiên được quyền điều khiển; tệp đi trong kênh đã mã hóa đầu cuối. Máy kia bản
  cũ (trước 0.1.12): tệp gửi đi vào `Tải về\tDesKit` bên đó, chỉ lấy về được tệp lẻ.
- Phiên thường không gửi được **Ctrl+Alt+Del** và không bấm được hộp quyền quản trị (UAC) – giới hạn bảo mật của Windows. Cần thì cài
  **chế độ dịch vụ Windows** trên máy kia (xem trên).

## 4. tRecord – Quay màn hình (bản sơ bộ)

1. **Nguồn:** chọn một màn hình, hoặc **Vùng chọn** rồi nhập **X, Y, Rộng, Cao** (pixel thật của màn hình, màn hình bên trái / trên
   màn hình chính có toạ độ âm), hoặc bấm **Chọn trên màn hình**: kéo để vẽ vùng, kéo bên trong để di chuyển, kéo 8 điểm neo
   để đổi cỡ, phím mũi tên dịch 1 px (Shift 10 px, Ctrl đổi cỡ), **Enter** xong, **Esc** huỷ.
2. **Khung xuất:** *Giữ kích thước vùng quay*, hoặc chọn sẵn 16:9 (1280×720, 1920×1080, 2560×1440, 3840×2160), 9:16 (1080×1920 –
   Shorts, TikTok, Reels), 1:1, 4:5, 4:3, 21:9. Khi tỉ lệ vùng khác tỉ lệ khung: **Vừa khung** (thêm viền đen), **Lấp đầy** (cắt mép)
   hoặc **Kéo giãn** (méo hình). Tích **Khoá tỉ lệ…** để khi kéo chọn vùng luôn đúng tỉ lệ khung xuất.
3. **Chất lượng:** khung hình / giây (15 – 60), Nhẹ / Cân bằng / Nét, **MP4** hoặc **MKV**, con trỏ chuột, micro mặc định.
4. Bấm **Bắt đầu quay** (F9). Ô nổi **● REC** hiện bên ngoài vùng quay, có nút **Dừng**. Bấm **Dừng** (F9) để lưu.
5. Danh sách **Đã quay** ở bên phải – bấm đúp để mở; **Mở thư mục** để xem tất cả.

- Tệp MP4 ghi theo kiểu phân mảnh: máy tắt đột ngột vẫn mở được phần đã quay.
- Chưa có ở bản sơ bộ: tạm dừng / tiếp tục, âm thanh hệ thống, webcam, vẽ chú thích, phím tắt toàn hệ thống.

## 5. tShare – Trình chiếu cho nhiều người xem

Nhiều người cùng xem màn hình của bạn trong mạng nội bộ / VPN – họp nhóm, đào tạo, thuyết trình, lớp học. Người xem **chỉ xem**, không
điều khiển, không clipboard, không tệp.

1. Mở tDesKit › **tShare** (Ctrl+3). Chọn **Màn hình** và **Chất lượng hình** (*Nét chữ* khi trình chiếu tài liệu, mã nguồn).
2. Bấm **BẮT ĐẦU TRÌNH CHIẾU**. App hiện **ID máy** và **mã tham gia** 6 số (bấm **Đổi mã** trước khi bắt đầu nếu muốn mã khác).
3. Bấm **Sao chép lời mời** rồi gửi cho người xem. Họ mở tDesKit › tShare › **Xem trình chiếu**: chọn máy của bạn trong danh sách
   *Máy đang trình chiếu trong mạng* (hoặc nhập ID / địa chỉ), nhập mã tham gia, bấm **Xem**.
4. Khi đang trình chiếu, mép dưới màn hình có **dải báo "Đang trình chiếu – N người xem"** với nút Ngắt (dừng trình chiếu). Danh sách
   **Người xem** cho phép **Ngắt người xem** từng người.

- Một bộ mã hoá dùng chung cho mọi người xem – thêm người xem không làm máy trình chiếu nặng thêm. Người xem mạng chậm tự bắt lại hình
  sau ~2 giây, không làm chậm người khác.
- Trình chiếu và điều khiển từ xa dùng chung cổng nhận kết nối: đang trình chiếu vẫn bật / tắt nhận điều khiển ở tRemote được.
- Đóng tin nhắn, mật khẩu, cửa sổ riêng tư trước khi trình chiếu.

**Chiếu lên TV** (Android TV / Google TV đã cài app tDesKit):

1. Mở app tDesKit trên TV. Trong tShare trên máy tính, nhập **địa chỉ TV** và **mã PIN** đang hiện, bấm **Chiếu lên TV**. Lần sau không cần PIN.
2. TV hiện màn hình máy tính sau vài giây. Bấm **Dừng trình chiếu** thì TV tự về tTVKit; bấm **Về tTVKit** thì chỉ TV thôi xem, người khác vẫn xem.
3. TV cũng tự vào xem được: trên TV chọn **Xem trình chiếu (tShare)**, chọn máy tính, nhập mã tham gia bằng remote.

- Chỉ có hình, **chưa có tiếng**. Hình tối đa 1920×1080, 20 hình/giây.
- TV nối ngược về máy tính ở cổng 47590: lần đầu Windows hỏi tường lửa thì chọn **Cho phép** (mạng Riêng tư).

## 6. tTVKit – Soạn màn hình TV

Soạn màn hình chờ mang thương hiệu cho **Android TV / Google TV** ngay trên máy tính, xem trước rồi gửi sang TV. TV cần cài app
**tDesKit cho Android TV** (từ Android 6.0). TV Samsung (Tizen) và LG (webOS) không cài được app này – dùng thêm một hộp Google TV.

**Cài app lên TV lần đầu** – bấm **Cài app lên TV** trên thanh công cụ, làm theo 3 bước:

1. **Chuẩn bị TV** (một lần, bằng remote): Cài đặt › Hệ thống › Giới thiệu › bấm **OK 7 lần** ở dòng *Bản dựng hệ điều hành Android TV*; quay lại
   Hệ thống › **Tùy chọn cho nhà phát triển**, bật **Gỡ lỗi qua USB** (có **Gỡ lỗi không dây** thì bật luôn). Không cần dây cáp.
2. **Chọn TV:** app tự dò TV trong mạng. Không thấy thì nhập IP (TV: Cài đặt › Mạng và Internet). TV chỉ có Gỡ lỗi không dây thì mở
   *Ghép nối thiết bị bằng mã ghép nối* trên TV, nhập mã 6 số và cổng đang hiện.
   Dò không thấy TV: bật màn hình TV (TV ngủ thường ngắt Wi-Fi), xem IP trên TV có cùng dải mạng app ghi ở dòng đầu không, rồi bấm **Dò lại**. TV đã ghép mà ghi *không trả lời* là TV đang tắt, ngủ hoặc khác mạng.
3. **Cài:** TV hỏi thì tích **Luôn cho phép** rồi chọn **Cho phép**. App tự cài, cấp quyền và ghép với máy tính, không cần PIN. Xong nên tắt Gỡ lỗi.

Công cụ ADB của Google (khoảng 8 MB) và app TV chỉ được tải khi bạn dùng tính năng này.

**Soạn và gửi:**

1. Mở tDesKit › **tTVKit** (Ctrl+4). Cài đặt chia thành các thẻ dọc bên trái: **Bố cục** (bố cục mẫu, cách bày, video), **Dịp lễ** (mẫu dịp lễ, lời chúc),
   **Thương hiệu** (logo, tên, câu giới thiệu), **Chữ, màu**, **Nền, nhạc**, **Giờ, thời tiết**, **Widget**, **Lịch phát**, **Thông báo, QR**, **App trên TV**.
   Cửa sổ thấp thì thẻ chỉ còn biểu tượng, rê chuột để xem tên.
   Bố cục và mẫu dịp lễ chọn bằng hình thu nhỏ, vẽ sẵn với logo, màu và nội dung của bạn.
2. Khung bên phải là màn hình TV thu nhỏ, đổi ngay theo từng thay đổi. Bấm một ảnh trong danh sách để xem ảnh đó trên nền.
3. Trên TV, mở app tDesKit: màn hình hiện **địa chỉ** và **mã PIN** 6 số. Nhập vào khung **Gửi sang TV** rồi bấm **Gửi sang TV** – TV nhận
   xong sẽ hiện luôn. PIN chỉ cần nhập **lần đầu cho mỗi TV**; sau đó để trống ô PIN. App nhớ TV dùng gần nhất và điền sẵn khi mở lại;
   mũi tên cạnh ô địa chỉ mở danh sách các TV đã dùng. Bộ phát mạng đổi IP của TV thì app tự tìm lại TV đã ghép
   (app trên TV từ 0.6.1, đang mở). Cạnh tiêu đề **Gửi sang TV** luôn ghi **TV đang chọn** (tên · địa chỉ · đã ghép hay chưa), app hỏi
   lại TV mỗi 10 giây: chấm **xanh** = đang kết nối, **cam** = TV sẵn sàng nhưng chưa ghép (cần PIN), **đỏ** = TV không trả lời (chưa mở
   app tDesKit trên TV / khác mạng). Cửa sổ **Sự kiện** và **Gia đình** ghi tên TV trên thanh tiêu đề.
4. **Lấy từ TV** đưa hồ sơ đang dùng trên TV về máy tính để sửa. **Lưu hồ sơ** ghi ra một file `.zip` gồm cài đặt, logo, ảnh, video – mở
   lại được ở đây hoặc trên TV; muốn nhiều TV giống nhau thì gửi cùng hồ sơ đó lần lượt cho từng TV.

**Sự kiện trên TV** – bấm **Sự kiện** trên thanh công cụ khi app tDesKit đang mở trên TV đã ghép. Mọi thứ bấm ở đây TV đổi ngay, không cần gửi lại hồ sơ.
**Chiếu kín màn hình TV** cho cả màn hình; **Về màn hình tTVKit** để quay lại.

- Thẻ **Widget** liệt kê tùy chỉnh của mọi widget: đang bật thì mở sẵn (bấm tiêu đề để thu gọn), chưa bật thì chữ mờ, bấm vào là bật. Nhóm *Gọi số, đếm giờ, tỉ số, vòng quay* có nút mở thẳng phần điều khiển tương ứng.
- **Vòng quay may mắn:** dán danh sách tên hoặc phần thưởng, ghi giải đang quay, bấm **Quay** (hoặc **OK** trên remote). Bật *Quay số thay cho tên* để quay số.
  Người trúng được bỏ khỏi vòng quay và lưu vào danh sách; **Chép** để dán sang Excel.
- **Khách gửi:** bật *Nhận lời chúc*, khách vào cùng Wi-Fi với TV, quét mã QR rồi gửi chữ và ảnh, không cần cài app. Lời chúc chờ bạn bấm **Cho hiện**.
  Bật *Khách quét mã trên TV để tự ghi tên* ở thẻ Vòng quay thì khách tự thêm tên mình. Xong việc nên tắt nhận, hoặc bấm **Đổi mã QR**.
- **Gọi số:** **Gọi số tiếp** (F9), **Gọi lại** (F10). TV có chuông và đọc số nếu TV có giọng đọc cho ngôn ngữ đang dùng.
- **Đếm giờ:** đếm ngược số phút đã đặt, hoặc bấm giờ từ 0; tạm dừng, thêm phút. Hết giờ thì có chuông và đếm phần quá giờ.
- **Tỉ số:** tên hai đội, thêm, bớt điểm.
- **Hết món:** bấm đúp vào món trong thực đơn đang có trên TV để báo hết hoặc còn.
- **Sửa tên ở đâu cũng được:** danh sách trên điện thoại và máy tính luôn theo TV, sửa một bên thì bên kia đổi theo sau vài giây (cần app TV từ 0.9.1). Tên khách tự quét mã ghi vào nằm riêng: bấm **Tên khách tự ghi** để xem và xóa.
- Điện thoại cũng điều khiển được: mở trang tùy chỉnh bằng mã QR trong app trên TV, phần **Sự kiện**.

**Gia đình: nhắn lên TV và giờ xem TV** – bấm **Gia đình** trên thanh công cụ (app TV từ **0.9.0**). Tắt sẵn: TV công ty không bật thì không có gì chạy nền. PC phải cùng mạng với TV; điện thoại dùng được cả khi ở xa (xem *Dùng từ xa* bên dưới).

- **Bật lần đầu:** thẻ **Quyền và mã** › **Cấp quyền cho TV** (TV cần bật Gỡ lỗi như lúc cài app). Không có PC thì trên TV mở app tDesKit › **Gia đình** rồi cấp từng quyền; một số TV không có trang cấp quyền, khi đó phải dùng PC.
- **Nhắn lên TV:** tích **TV nhận tin nhắn khi đang mở app khác**, chọn câu có sẵn hoặc tự nhập, kèm ảnh nếu muốn, rồi **Gửi lên TV**. Tin chiếu kín màn hình, đè lên phim đang xem; con bấm OK thì bên này báo *đã đọc*. Chọn được hiện bao lâu, và sau đó xem tiếp, dừng phim hay tắt màn hình. Có nhiều TV đã ghép thì tích thêm TV để gửi cùng lúc. TV đang tắt thì tin chờ tới lúc mở lại.
- **Giờ xem TV:** số phút mỗi ngày trong tuần và cuối tuần, giờ ngủ, nhắc nghỉ mắt. TV báo trước 10 phút và 2 phút, hết giờ thì hiện màn khóa. Màn hình chính, tTVKit và app bạn chọn không bị tính giờ.
- **Mã của bố mẹ** gồm 4 số, khác mã PIN hiện trên TV. **Chưa đặt mã thì TV chỉ nhắc, không khóa.** Ở màn khóa, chọn **Bố mẹ** rồi nhập mã để cho xem thêm, hoặc bật *Bố mẹ xem* 2 giờ không tính.
- **Xin thêm giờ, việc nhà:** con bấm trên màn khóa, bố mẹ bấm **Đồng ý** ở PC hoặc điện thoại thì mới được thêm. Số lần xin mỗi ngày do bạn đặt.
- **Thử màn khóa** tự mở sau 2 phút. **Quên mã:** bấm **Quên mã** (qua Gỡ lỗi) rồi đặt mã mới.
- **Dùng từ xa qua 4G, 5G** (app TV từ **0.10.0**): trên TV mở tDesKit › **Gia đình**, bật **Cho phép dùng từ xa qua Internet**, bấm **Ghép điện thoại từ xa** rồi quét mã QR bằng máy ảnh của điện thoại. Lưu lại dấu trang vừa mở: từ đó nhắn lên TV, khóa TV, cho xem thêm ở bất cứ đâu, không phải mở cổng router. Giờ xem vẫn đòi mã của bố mẹ một lần trên mỗi điện thoại. Mã QR chỉ dùng một lần, trong 10 phút.
- **Nhiều TV trên một điện thoại:** quét mã QR của từng TV. Các TV thành hàng nút ở đầu trang: chấm xanh là đang nối mạng, chấm đỏ là con đang xin giờ. Tích **Gửi tới tất cả TV** để nhắn một lần, bấm **Khóa tất cả TV** để khóa cùng lúc; TV nào chưa được thì trang nói rõ. Giờ xem và mã của mỗi TV vẫn riêng.
- **Tùy chỉnh TV từ xa:** cũng ở trang đó, bấm **Tùy chỉnh TV** để đổi tên, logo, bố cục, ảnh, nhạc, thông báo, sự kiện như trang trong nhà. Đã đặt mã của bố mẹ thì phải nhập mã. Tệp gửi từ xa tối đa 40 MB; chép cả hồ sơ sang TV khác thì làm khi cùng mạng. Cần app TV 0.11.0 trở lên.
- **Bật, tắt TV từ điện thoại** (app TV từ **0.12.0**, cần quyền *Tắt màn hình TV* trong **Gia đình**): phần **Bật, tắt TV** ở cả trang trong nhà và trang từ xa. Có nút **Bật TV**, **Tắt TV**, **Tắt tất cả TV**; **Tắt sau** 15 phút đến 1 giờ 30 phút; và **Bật, tắt theo lịch** với giờ riêng cho từng thứ. Trước khi tự tắt 1 phút TV nhắc, bấm OK trên remote để xem tiếp. Tới giờ bật thì TV mở luôn màn hình tTVKit, hợp với TV ở quầy, sảnh.
- **TV không tự bật?** Bật được hay không tùy hãng: TV phải còn cắm điện, và khi ngủ vẫn giữ mạng, giữ giờ hẹn. Dòng *Lần bật gần nhất* cho biết TV có sáng đúng giờ không. Hãy tìm mục khởi động nhanh trong Cài đặt nguồn của TV và bật lên.
- **Thông báo khi con xin xem thêm:** ở trang trên điện thoại bấm **Bật thông báo khi con xin xem thêm**. iPhone, iPad phải bấm Chia sẻ › **Thêm vào MH chính** trước, mở tDesKit TV từ đó rồi ghép bằng liên kết từ nút **Ghép thêm máy**.
- **Bỏ một điện thoại:** trên TV, trong **Gia đình**, bấm vào tên máy rồi chọn **Bỏ**. TV tắt hoặc mất mạng thì trang báo và tự nối lại khi TV có mạng. Nội dung mã hóa giữa điện thoại và TV, máy chủ của tinsoftware chỉ chuyển tiếp, không đọc và không lưu.
- **Muốn gỡ app trên TV:** bấm **Tắt Gia đình trên TV** trước, vì khi đã cấp quyền tắt màn hình thì TV không cho gỡ tDesKit.
- **Chưa chặn được:** khôi phục cài đặt gốc TV, hoặc chuyển sang đầu thu, máy chơi game cắm cổng HDMI (tùy TV). Một số hãng tự dừng app chạy nền: tìm mục tự khởi chạy trong Cài đặt TV và bật cho tDesKit.

**Cần biết thêm:**

- Gửi sang TV **thay toàn bộ** cài đặt, logo và ảnh đang có trên TV đó. Muốn giữ bản cũ thì bấm **Lấy từ TV** rồi **Lưu hồ sơ** trước.
- Bản đang soạn tự lưu trên máy; đóng app mở lại vẫn còn. Mã PIN không được lưu; máy tính giữ một khóa ghép riêng cho từng TV (mã hóa trên máy này). Muốn hủy ghép: trên TV chọn
  **Quên máy tính, điện thoại đã ghép**.
- Đã soạn màn hình rồi thì mở app tDesKit trên TV là hiện tTVKit ngay. Bấm **OK** hoặc **Back** trên remote để ra bảng chọn (địa chỉ, mã PIN, tShare).
- PC điều khiển được TV khi app tDesKit **đang mở** trên TV. Khi TV đang ở app khác, hoặc đang hiện màn hình chờ của Android, TV không nhận lệnh.
- **Bố cục mẫu** (thẻ Bố cục) đổi nhanh cách bày: tối giản, lễ tân, phòng họp, văn phòng, cửa hàng, gia đình, khách sạn,
  quán cà phê, lớp học, giờ thế giới, lịch vạn niên, di chuyển.
  Logo, chữ, màu, ảnh giữ nguyên. Trên TV, đang xem tTVKit thì bấm **trái / phải** trên remote cũng chuyển được; vòng chuyển có mục
  **Bản của bạn** để quay về đúng màn hình bạn đã soạn.
- **Widget:** lời chào khách, lịch tháng, lịch tuần, lịch vạn niên, đếm ngược, ngày lễ sắp tới, trích dẫn, giờ thế giới, QR kết nối Wi-Fi, sinh nhật nhân viên, lịch phòng họp, QR chuyển khoản (VietQR), tỷ giá và giá vàng, đếm giờ, bảng tỉ số, QR gửi lời chúc, số đang gọi – hiện theo thứ tự bạn bật.
  Đổi thứ tự ở **Thứ tự hiện trên TV** (nút **Lên**, **Xuống**). Hơi thiếu chỗ thì cả cột tự thu nhỏ cho vừa; vẫn không đủ thì app báo tên widget không hiện.
- **Đặt chỗ widget bằng chuột:** kéo widget ngay trong khung xem trước để đổi chỗ, kéo ô vuông ở góc dưới bên phải để đổi cỡ (40–250%). Khi kéo, widget tự hít vào lề, đường giữa màn hình và mép widget khác, có đường gióng màu cam báo chỗ đang hít. Bấm đúp vào widget để trả về cột; **Đưa về chỗ tự động** trả về tất cả. Chọn bố cục mẫu khác thì chỗ đã đặt bị bỏ.
- **Mã QR** trên màn hình (thẻ Thông báo, QR): kéo và đổi cỡ y như widget, chữ dưới mã đi theo. Bấm đúp hoặc bấm **Đưa mã về góc màn hình** để trả về góc. Cần app trên TV từ bản **0.8.2**.
- **Hai cách bày mới:** *Góc phải* (logo và giờ bên phải, widget bên trái) và *Đồng hồ lớn* (giờ thật to ở giữa, logo nhỏ bên dưới). Cần app trên TV từ bản **0.8.2**.
- **Widget Video:** phát lặp lại một tệp video hoặc link YouTube, có tiếng hoặc không. Tệp chọn riêng cho widget không chiếu làm nền nữa. TV yếu có thể không phát nổi hai video cùng lúc, khi đó nên dùng ảnh làm nền. Hai tính năng này cần app trên TV từ bản **0.8.0**. **Ngày riêng** ghi mỗi dòng một ngày: `24/12/2026 Khai trương`, `15/8 âm Giỗ ông`, `28/12 Sinh nhật Lan`.
  Sinh nhật nhân viên: `Nguyễn Văn An 15/08/1990`, chép hai cột từ Excel cũng được. Phòng họp: `24/12 09:00-10:30 Phòng A | Họp giao ban`; thay ngày bằng `T2`…`CN` là lặp hằng tuần.
  QR chuyển khoản: quét thử bằng app ngân hàng trước khi treo lên TV. Tỷ giá tự cập nhật mỗi ngày chỉ để tham khảo; giá của tiệm vàng, ngân hàng thì tự nhập.
- **Thực đơn, bảng giá** (thẻ Bố cục, cách bày *Thực đơn, bảng giá*): mỗi dòng một món, VD `Cà phê sữa | 25.000`; dòng kết thúc bằng dấu `:` là tên nhóm. Nhiều món thì TV tự lật trang.
- **Lịch phát:** bật **Tới dịp lễ thì tự đổi mẫu** để Tết, Giáng sinh… tự hiện rồi tự về; hoặc thêm lịch riêng, VD 06:00–10:00 hiện thực đơn, chiều hiện video. Dòng trên được ưu tiên.
  Lịch chỉ đổi thứ đang hiện, màn hình bạn đã soạn vẫn giữ nguyên.
- **Tắt app không dùng trên TV** (thẻ App trên TV › *Dọn app trên TV*): app liệt kê app trên TV đang nhập ở khung Gửi sang TV; bấm vào một app để tắt hoặc bật lại. App tắt không chạy và không hiện trên TV, dữ liệu còn nguyên. App TV cần để hoạt động thì bị khóa sẵn. TV phải đang bật Gỡ lỗi như lúc cài app; hãng TV có thể chặn tắt app của họ, và quảng cáo gắn sẵn trong màn hình chính có thể vẫn còn.
- **Logo** (thẻ Thương hiệu): tăng giảm cỡ từ 50 đến 200 % (app trên TV từ bản **0.8.1**), bo tròn góc, làm mờ theo %, thêm nền trắng phía sau khi logo khó đọc trên ảnh nền. Cần app trên TV từ bản **0.8.0**.
- **Chữ của tên công ty và câu giới thiệu** (thẻ Thương hiệu): mỗi dòng chỉnh cỡ từ 50 đến 200 %; bật *Dùng phông, màu riêng* để chọn phông và màu khác bộ chung ở thẻ Chữ, màu. Cần app trên TV từ bản **0.8.1**. Thêm *Đậm*, *Nghiêng* cho từng dòng: app trên TV từ bản **0.8.5**.
- **Phông chữ, màu sắc:** 6 bộ phông có đủ dấu tiếng Việt, 10 bộ màu có sẵn, hoặc tự chọn màu chữ, màu đồng hồ, màu nhấn.
- **Họa tiết nền** (khi Loại nền là *Màu chuyển*): sóng, đồi núi, tổ ong, chấm bi, tia sáng, đốm sáng, trời sao, khối đa giác, hoa mai – hoa đào. Màu theo màu nền và màu nhấn.
- **Kiểu đồng hồ:** số, kim, đèn LED, thẻ lật; bật **Hiện giây** nếu cần.
- **Chữ của giờ và ngày** (thẻ Giờ, thời tiết; app trên TV từ bản **0.8.5**): đồng hồ, ngày dương lịch, ngày âm lịch chỉnh riêng phông, cỡ từ 50 đến 200 %, đậm, nghiêng. Chữ to quá chỗ trống thì tự co lại cho vừa; ở *Bảng tin ba cột*, *Thực đơn* và *Video*, dải chứa giờ thấp nên giờ và ngày tự co cho vừa dải. Đồng hồ LED không dùng phông chữ, chỉ đổi được cỡ.
- **App trên TV:** bấm **Lấy danh sách app từ TV**, đánh dấu app hay dùng (YouTube, Apple TV…), **Đưa lên trước** để đổi thứ tự, rồi **Gửi sang TV**. Trên TV, đang xem
  tTVKit thì bấm **mũi tên xuống** để hiện hàng app, trái / phải để chọn, **OK** để mở, **Back** để đóng.
- **Hát karaoke** (app TV từ 0.8.3): trong bảng chọn của app trên TV, chọn **Hát karaoke (tKaraokeList)**. TV tự mở một phòng hát và hiện mã QR lớn. Mở camera điện thoại quét mã, tìm bài rồi bấm **Hàng chờ** là bài hát trên TV; người quét đầu tiên làm trưởng phòng, người vào sau thì trưởng phòng duyệt. Đang hát, bấm phím bất kỳ trên remote để hiện nút *Bài tiếp*, *Tạm dừng*, *Hát lại*; **Back** để về danh sách, bấm thêm lần nữa để thoát. Mở lại trong vòng một giờ thì vẫn vào phòng cũ. Cần Internet; video phát bằng trình phát của YouTube nên có thể có quảng cáo của YouTube.
- **Điều khiển sự kiện bằng remote** (app TV từ 0.8.3): trong bảng chọn của app trên TV, chọn **Sự kiện** rồi chọn loại cần mở. Dòng nhắc phím hiện ở mép dưới; bấm phím không có tác dụng thì dòng này hiện lại. **Back** để đóng.
  Gọi số: **OK** hoặc **phải** gọi số kế, **xuống** gọi lại, **trái** lùi một số. Đếm giờ: **OK** chạy hoặc tạm dừng, **lên / xuống** thêm hoặc bớt 1 phút, **trái / phải** lúc đang dừng để chọn 5, 10, 15, 30 phút. Tỉ số: **trái / phải** chọn đội, **lên / xuống** cộng hoặc trừ 1 điểm. Khách gửi: **OK** duyệt lời đang chờ, **trái / phải** xem lời khác. Từ app TV 0.8.4, **giữ OK** để đặt lại từ đầu (TV hỏi lại trước khi làm): vòng quay xóa danh sách người trúng và giữ danh sách tên, gọi số về đầu, đếm giờ về số giờ đã đặt, tỉ số về 0 – 0. Danh sách tên, tên đội, số quầy vẫn nhập trên PC hoặc điện thoại.
- **Hiện tTVKit khi mở TV:** bật mục này trong bảng chọn của app trên TV. TV khởi động hoặc ngủ rồi bật lại là tTVKit tự hiện, kể cả khi hãng không cho đổi màn hình chính.
  TV hỏi quyền *Hiện trên ứng dụng khác* thì chọn cho phép. Một số hãng còn chặn app tự khởi chạy – tìm mục đó trong Cài đặt của TV.
- **Mẫu dịp lễ:** sinh nhật, năm mới, Tết Nguyên đán, Trung thu, Giáng sinh, Phụ nữ 8/3 và 20/10, Nhà giáo 20/11, khai trương, đám cưới, đón khách,
  khuyến mãi. Mỗi mẫu đặt sẵn lời chúc, màu, họa tiết và hiệu ứng; sửa lại lời chúc tùy ý. Năm mới, Tết và Giáng sinh có thêm đếm ngược.
  Gõ `{year}` để tự điền năm, `{tet}` để tự điền tên năm âm lịch. Chọn **Không dùng** là về đúng màn hình trước khi dùng mẫu.
- **Hiệu ứng động** (thẻ Nền, nhạc): pháo hoa, cánh hoa, bong bóng, pháo giấy, trái tim, tuyết. Khung xem trước chỉ vẽ hình đứng yên, trên TV thì chuyển động.
- **Nhạc nền:** thêm file MP3, M4A, AAC, OGG, OPUS, FLAC hoặc WAV (tối đa 200 MB mỗi file), TV phát lần lượt rồi lặp lại.
- **Video kín màn hình:** chọn ở **Bố cục**. Lấy video từ tệp trên máy (phát lần lượt, lặp lại) hoặc dán link một video YouTube. YouTube cần mạng,
  có thể chèn quảng cáo, và không phát được video bị chủ kênh chặn nhúng.
- Chỉ dùng nhạc và video bạn có quyền phát, nhất là ở nơi công cộng.
- Sự kiện, lịch phát, thực đơn và tám widget mới (sinh nhật, phòng họp, chuyển khoản, tỷ giá, đếm giờ, tỉ số, lời chúc, số đang gọi) cần app trên TV từ bản **0.7.0**.
- Mẫu dịp lễ, hiệu ứng, nhạc nền và bố cục video cần app trên TV từ bản **0.6.0**.
- Phông, màu chữ, họa tiết, kiểu đồng hồ, hàng app và tự hiện khi mở TV cần app trên TV từ bản **0.5.0**.
- **Chữ chạy** (mục Thông báo) nối các thông báo thành một dòng trôi liên tục trên TV.
- **Chiếu màn hình PC** đưa màn hình máy tính lên TV – xem mục 5.
- **Cập nhật app TV** tải bản mới nhất của app tDesKit cho Android TV rồi gửi sang TV đã ghép. Không vào được Internet thì chọn tệp APK có sẵn.
  TV có thể hỏi xác nhận – dùng remote làm theo. App trên TV cũng tự kiểm tra bản mới mỗi ngày.
- Ảnh lớn hơn 4K được thu nhỏ và xoay đúng chiều khi thêm. Video và ảnh WebP cần ffmpeg để hiện trong khung xem trước; không có ffmpeg
  vẫn gửi được, khung xem trước chỉ ghi tên file.
- Nhiệt độ trong khung xem trước là số minh họa – TV tự lấy thời tiết thật (nguồn MET Norway).
- Máy tính và TV nối thẳng với nhau trong mạng nội bộ, không mã hóa đường truyền: chỉ gửi trong mạng bạn tin cậy, và chỉ dùng Wi-Fi dành
  cho khách trong mã QR.
- **Không gõ được tiếng Việt?** Nếu tDesKit chạy bằng quyền quản trị thì Windows chặn Unikey, EVKey. Đóng app rồi mở lại bình thường, hoặc chạy bộ gõ bằng quyền quản trị.
- Hiện vẽ gần giống TV, chưa có: ảnh trôi chậm, chuyển cảnh, khối di chuyển của bố cục *Di chuyển*.

## 7. Dòng lệnh

`tDesKit-cli` (hoặc `tDesKit` kèm tham số) chạy không cần cửa sổ:

```
tDesKit-cli --host [--password <mk>] [--fixed-password <mk cố định>] [--port 47590] [--name <tên>] [--alias <alias>]
tDesKit-cli --connect 432374671 --password <mk> --seconds 10        (ID 9 số; máy mới: thêm --trust sau khi so mã xác minh, hoặc --fp)
tDesKit-cli --connect 192.168.1.20 --password <mk> --fp ABCD-EFGH-JKLM-NPQR --seconds 10
tDesKit-cli --connect 432374671 --seconds 10           (dùng mật khẩu cố định đã lưu; --no-save-pass: không lưu)
tDesKit-cli --discover
tDesKit-cli --id          (in ID máy này)   ·   tDesKit-cli --new-id   (tạo ID mới)
tDesKit-cli --screens     (kèm trạng thái chụp: desktop=locked / rdp-off / rdp)
tDesKit-cli --connect 432374671 --password <mk> --send a.zip --send b.pdf      (gửi tệp – lưu ở Tải về\tDesKit máy kia)
tDesKit-cli --connect 432374671 --password <mk> --get "C:\Users\Public\log.txt" --ls "C:\Users\Public"
tDesKit-cli --connect 432374671 --password <mk> --screen all --chat "Chào bạn"   (xem tất cả màn hình, nhắn tin)
tDesKit-cli --connect 432374671 --password <mk> --save-audio tieng.ogg    (ghi tiếng máy kia ra tệp Opus; --no-audio: không nhận tiếng)
tDesKit-cli --connect 432374671 --password <mk> --talk         (đàm thoại; máy kia phải bấm Nghe máy, hoặc chạy --host --talk-accept)
tDesKit-cli --wake 432374671       (bật máy đã tin bằng Wake-on-LAN – ID, tên hoặc địa chỉ MAC)
tDesKit-cli --host --hwenc ...     (mã hóa hình bằng card đồ hoạ khi có)   ·   tDesKit-cli --history   (lịch sử kết nối tới máy này)
tDesKit-cli --host --present 123456 [--present-screen 0]                    (trình chiếu, người xem vào bằng mã 123456)
tDesKit-cli --host --relay ...     ·     tDesKit-cli --connect <ID> [--no-relay | --relay-only] [--no-p2p]     (qua Internet bằng ID)
tDesKit-cli --service-install [--fixed-password <mk cố định>]  ·  --service-uninstall  ·  --service-status   (Windows, quyền quản trị)
tDesKit-cli --record-screen video.mp4 --region 0,0,1920,1080 --canvas 1080x1920 --fit fill --seconds 30
tDesKit-cli --tv-check hoso.zip                                             (kiểm tra hồ sơ tTVKit)
tDesKit-cli --tv-send hoso.zip --tv 192.168.1.20 --pin 123456 [--preview]   (gửi sang TV)
tDesKit-cli --tv-get hoso.zip --tv 192.168.1.20 --pin 123456                (lấy hồ sơ từ TV)
tDesKit-cli --tv-scan                                                       (dò TV trong mạng)
tDesKit-cli --tv-install 192.168.1.20                                       (cài app lên TV đã bật Gỡ lỗi)
tDesKit-cli --selftest-crypto
tDesKit-cli --browser-status  ·  --browser-install [chrome,edge,firefox…]  ·  --browser-uninstall   (extension trình duyệt tKit tinsoftware)
```

`--host` dành cho máy không có ai ngồi (máy build, máy chủ): ai có mật khẩu là vào – chỉ chạy khi bạn chủ động cho phép;
mật khẩu lấy từ `--password` hoặc biến môi trường `TDK_PASSWORD` (không có thì app tạo mật khẩu một lần và in ra).

### Extension trình duyệt tKit tinsoftware

Extension **tKit tinsoftware** (Chrome, Edge, Brave, Cốc Cốc, Firefox) dùng chung cho các app tKit. Bật một lần: **Cài đặt › Ứng dụng liên
kết › Trình duyệt – extension tKit tinsoftware › KẾT NỐI TRÌNH DUYỆT** (hoặc `tDesKit-cli --browser-install`), cài extension rồi bấm
*Làm mới* trong extension. **Gỡ kết nối** để thôi.

- Bôi đen một địa chỉ IP, tên máy hoặc ID tDesKit trên trang web › chuột phải › **Kết nối bằng tDesKit**: tDesKit mở tRemote và **chỉ điền
  sẵn địa chỉ** – bạn kiểm tra rồi tự bấm **Kết nối**; máy kia vẫn hỏi mật khẩu và người bên đó bấm Chấp nhận như bình thường.
- Trong khung tDesKit của extension: nút mở thẳng **tRemote**, **tRecord**, **tShare**; **Tìm máy tDesKit trong mạng** (tên · IP · ID của các
  máy đang bật nhận kết nối, bấm để điền sẵn địa chỉ); dòng trạng thái cho biết máy này có đang nhận kết nối không.
- Extension **không** tự kết nối, không bật nhận điều khiển, không quay / trình chiếu thay bạn và không bao giờ nhận mật khẩu, mã tham gia
  hay khoá. tDesKit đang mở thì lệnh từ extension chuyển sang cửa sổ đang mở.

## 8. Hỏi đáp

- **Không tìm thấy / không kết nối được?** Hai máy phải cùng mạng; máy kia đã tích *Nhận kết nối* và bấm **Mở tường lửa…** (nếu app
  báo); mạng Windows đặt là Riêng (Private). Thử kết nối thẳng bằng địa chỉ IP và `ping` địa chỉ máy kia.
- **Có cần Internet / tài khoản không?** Không cần tài khoản. Trong mạng nội bộ / VPN không cần Internet; ở hai nơi khác nhau thì cần
  Internet để đi qua máy chủ chuyển tiếp.
- **Điều khiển máy ở nơi khác (ngoài mạng nội bộ)?** Bật *Cho phép kết nối qua Internet bằng ID* trên máy đó rồi gõ ID (mục 3). Vẫn dùng
  được VPN (nhập địa chỉ IP VPN). **Không mở cổng 47590 ra Internet** trên router.
- **Máy kia đang khoá màn hình / ở màn hình đăng nhập thì sao?** Cài **chế độ dịch vụ Windows** trên máy đó (mục 3) – không có dịch vụ thì
  Windows không cho chương trình thường chụp / điều khiển màn hình khoá, UAC, Ctrl+Alt+Del.
- **Hình bị giật?** Chọn chất lượng *Nhanh*, dùng dây mạng thay Wi-Fi, hoặc thu nhỏ cửa sổ phiên.
- **Máy kia đang được mở qua Remote Desktop (mstsc) thì hình đứng / 0 khung?** Khi cửa sổ Remote Desktop **thu nhỏ**, Windows ngừng vẽ
  màn hình của phiên đó nên không ai chụp được (kể cả phần mềm khác). Cách xử lý: mở lại cửa sổ Remote Desktop; hoặc trên **máy đang mở
  Remote Desktop** bấm **Giữ hình RDP** (hiện trên thanh phiên tDesKit khi gặp lỗi này – bật khoá `RemoteDesktop_SuppressWhenMinimized`
  của Windows, không cần quyền quản trị) rồi đóng và mở lại cửa sổ Remote Desktop; hoặc cài **Chế độ dịch vụ Windows** trên máy được
  điều khiển (dịch vụ chạy ở màn hình chính, không phụ thuộc cửa sổ Remote Desktop). Cửa sổ Remote Desktop **đã đóng** thì chỉ chế độ
  dịch vụ vào được.
- **Quyền riêng tư:** hình, thao tác, clipboard, tệp, bản quay luôn mã hóa đầu cuối và không gửi về tinsoftware; khi kết nối qua Internet
  đi qua máy chủ chuyển tiếp thì máy chủ chỉ thấy dữ liệu đã mã hóa. Chỉ điều khiển / ghi hình máy bạn sở hữu hoặc được người dùng máy đó đồng ý.
