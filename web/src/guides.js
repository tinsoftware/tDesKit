// tDesKit web – Hỏi đáp & mẹo điều khiển máy tính từ xa, trình chiếu, quay màn hình (trang /hoi-dap-dieu-khien-tu-xa).
// NỘI DUNG CÔNG KHAI: chỉ viết tính năng có thật của tDesKit (đối chiếu docs/huong-dan-su-dung.md), ví dụ dùng ID / địa chỉ giả.

export const DK_FAQ = {
  vi: [
    ['Điều khiển máy tính khác trong cùng mạng LAN không cần Internet được không?', 'Được. tDesKit kết nối thẳng hai máy trong mạng nội bộ (cùng router, cùng Wi-Fi hoặc cùng VPN) bằng ID 9 số, alias hoặc địa chỉ IP – không qua máy chủ trung gian, không cần tài khoản, không cần Internet.'],
    ['Dữ liệu điều khiển từ xa có được mã hóa không?', 'Có. Mọi dữ liệu (hình, chuột, phím, clipboard, tệp, mật khẩu) được mã hóa đầu cuối bằng X25519 + ChaCha20-Poly1305, kể cả trong mạng LAN. Mật khẩu không bao giờ đi trên mạng.'],
    ['Điều khiển máy đang khoá màn hình hoặc ở màn hình đăng nhập Windows được không?', 'Được khi máy đó cài chế độ dịch vụ Windows của tDesKit (chủ máy cài bằng quyền quản trị, đặt mật khẩu cố định). Khi đó kết nối được cả lúc khoá màn hình, ở màn hình đăng nhập, hộp UAC, sau khi Remote Desktop ngắt hoặc máy vừa khởi động lại – có nút Ctrl+Alt+Del.'],
    ['Người dùng máy kia có biết đang bị điều khiển không?', 'Luôn biết. Máy được điều khiển phải bấm Chấp nhận (hoặc chủ máy tự đặt mật khẩu cố định), và trong suốt phiên luôn có dải báo nổi trên cùng màn hình kèm nút Ngắt. tDesKit không có chế độ ẩn.'],
    ['Gửi tệp giữa hai máy trong phiên điều khiển thế nào?', 'Trong cửa sổ phiên bấm Tệp: xem thư mục máy kia, chọn tệp bấm Lấy về máy này; hoặc kéo thả tệp vào cửa sổ phiên để gửi sang. Tệp lưu ở Tải về\\tDesKit, đi trong kênh đã mã hóa.'],
    ['Trình chiếu màn hình cho nhiều người trong phòng họp thế nào?', 'Mở tDesKit › tShare, bấm BẮT ĐẦU TRÌNH CHIẾU rồi gửi lời mời (ID + mã tham gia 6 số). Người xem mở tShare › Xem trình chiếu, chọn máy của bạn, nhập mã. Người xem chỉ xem, không điều khiển được; một bộ mã hoá dùng chung nên thêm người xem không làm máy nặng thêm.'],
    ['Gõ tiếng Việt khi điều khiển từ xa có bị lỗi dấu không?', 'Không. Bạn gõ bằng Unikey / EVKey trên máy điều khiển; tDesKit gửi chữ đã ghép dấu sang máy kia nguyên vẹn, không phụ thuộc bộ gõ máy kia.'],
    ['Điều khiển máy ở nơi khác (ngoài mạng nội bộ) được không?', 'Được. Trên máy cần điều khiển tích "Cho phép kết nối qua Internet bằng ID"; máy ở nơi khác gõ ID 9 số là kết nối được – không cần mở cổng router, không cần VPN. tDesKit thử nối thẳng hai máy (P2P) trước, mạng không cho thì đi qua máy chủ chuyển tiếp của tinsoftware; cả hai đường đều mã hóa đầu cuối, máy chủ không xem được màn hình, phím, tệp hay mật khẩu; vẫn cần mật khẩu và Chấp nhận.'],
  ],
  en: [
    ['Can I control another computer on the same LAN without Internet?', 'Yes. tDesKit connects two computers directly on the local network (same router, Wi-Fi or VPN) by 9-digit ID, alias or IP address – no relay server, no account, no Internet needed.'],
    ['Is the remote desktop session encrypted?', 'Yes. Everything (screen, mouse, keyboard, clipboard, files, passwords) is end-to-end encrypted with X25519 + ChaCha20-Poly1305, even inside the LAN. Passwords never travel over the network.'],
    ['Can I control a computer at the Windows lock or sign-in screen?', 'Yes, when that computer runs tDesKit’s Windows service mode (installed by its owner with administrator rights and a fixed password). It then connects even when locked, at the sign-in screen, during UAC prompts, after a Remote Desktop disconnect or a restart – with a Ctrl+Alt+Del button.'],
    ['Does the other user know they are being controlled?', 'Always. The controlled computer must click Accept (or its owner set a fixed password), and an always-on-top banner with a Disconnect button shows for the whole session. tDesKit has no hidden mode.'],
    ['How do I transfer files in a remote session?', 'In the session window click Files: browse the other computer, select files and click Download to this computer; or drag files onto the session window to send them. Files go to Downloads\\tDesKit through the encrypted channel.'],
    ['How do I present my screen to a meeting room?', 'Open tDesKit › tShare, click START PRESENTING and send the invitation (ID + 6-digit join code). Viewers open tShare › Watch a presentation, pick your computer and enter the code. Viewers can only watch; one shared encoder means more viewers do not slow your computer.'],
    ['Does Vietnamese / accented typing work remotely?', 'Yes. You type with your own input method on the controlling computer; tDesKit sends the composed text as-is, independent of the other computer’s keyboard settings.'],
    ['Can I control a computer outside my network?', 'Yes. On the computer to control, tick "Allow connections over the Internet by ID"; from anywhere, type its 9-digit ID – no port forwarding, no VPN. tDesKit first tries a direct peer-to-peer (P2P) connection and falls back to the tinsoftware relay server; both paths are end-to-end encrypted – the server cannot see the screen, keys, files or passwords. Password and Accept are still required.'],
  ],
};

export const DK_TIPS = {
  vi: [
    'Hình giật trên Wi-Fi: chọn chất lượng Nhanh, hoặc cắm dây mạng – Nét chữ hợp LAN có dây khi đọc code, tài liệu.',
    'Lần đầu kết nối bằng IP / alias, so mã xác minh hiện trên máy kia trước khi bấm Có – gõ ID 9 số thì app tự kiểm.',
    'Không mở cổng 47590 ra Internet trên router; máy ở nơi khác thì bật Cho phép kết nối qua Internet bằng ID, hoặc dùng VPN.',
    'Máy chủ / máy build không ai ngồi: đặt mật khẩu cố định dài (≥ 10 ký tự) và cài chế độ dịch vụ Windows.',
    'Windows hỏi tường lửa: bấm Mở tường lửa… trong tRemote (mạng đặt là Riêng – Private).',
    'Trình chiếu: đóng tin nhắn, mật khẩu, cửa sổ riêng tư trước khi bắt đầu.',
  ],
  en: [
    'Choppy on Wi-Fi: pick Fast quality or use a cable – Sharp text suits wired LAN for code and documents.',
    'First connection by IP / alias: compare the verification code on the other screen before clicking Yes – typing the 9-digit ID checks it automatically.',
    'Never forward port 47590 to the Internet; for a computer elsewhere tick Allow connections over the Internet by ID, or use a VPN.',
    'Unattended servers / build machines: set a long fixed password (10+ characters) and install the Windows service mode.',
    'Windows firewall prompt: click Open firewall… in tRemote (network set to Private).',
    'Presenting: close chats, passwords and private windows before you start.',
  ],
};
