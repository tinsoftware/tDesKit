// tDesKit web – BÀI VIẾT hướng dẫn (SEO). NỘI DUNG CÔNG KHAI: chỉ viết tính năng có thật (đối chiếu docs/huong-dan-su-dung.md),
// ví dụ dùng dữ liệu giả (ID 432 374 671, địa chỉ 192.168.1.20, máy "PC-KETOAN"). Không đưa dữ liệu thật, kế hoạch kinh doanh vào đây.
// Đường dẫn blog chung mọi site tinsoftware (TS-SKILL mục 5): /blog · /blog/<slug> · /blog/cat/<chuyên mục> (vi) ·
// /en/blog · /en/blog/<slug> · /en/blog/cat/<category> (en); slug ngôn ngữ kia → 301; /chuyen-muc/, /category/ → /cat/ (worker.js).
// Mỗi bài: id cố định, topic (TOPICS), icon (icons.js), date, tools (slug công cụ liên quan), related (id bài liên quan);
// vi / en: slug, name, title, desc (≤ 170), h1, lead, secs [{ h, p[], ul[], ol[], code[] }], app (làm bằng tDesKit), faq [[hỏi, đáp]].

/** chuyên mục – id = khoá nội bộ, slug = /blog/cat/<vi> · /en/blog/cat/<en>; [tên, mô tả] */
export const TOPICS = [
  { id: 'dieu-khien', slug: { vi: 'dieu-khien-tu-xa', en: 'remote-desktop' }, icon: 'screen-share',
    vi: ['Điều khiển từ xa', 'Điều khiển máy tính khác trong mạng nội bộ, máy không người trực, màn hình khoá, nhiều màn hình.'],
    en: ['Remote desktop', 'Control other computers on the local network, unattended machines, the lock screen, multiple monitors.'] },
  { id: 'chia-se', slug: { vi: 'trinh-chieu-truyen-tep', en: 'presenting-file-transfer' }, icon: 'presentation',
    vi: ['Trình chiếu & truyền tệp', 'Trình chiếu màn hình cho nhiều người, gửi tệp giữa các máy tính trong mạng.'],
    en: ['Presenting & file transfer', 'Present your screen to many viewers and move files between computers on the network.'] },
  { id: 'quay', slug: { vi: 'quay-man-hinh', en: 'screen-recording' }, icon: 'circle-dot',
    vi: ['Quay màn hình', 'Quay màn hình, quay vùng chính xác, khung dọc 9:16 cho Shorts, Reels, TikTok.'],
    en: ['Screen recording', 'Record the screen, pixel-exact regions, vertical 9:16 for Shorts, Reels, TikTok.'] },
  { id: 'an-toan', slug: { vi: 'bao-mat-mang', en: 'security-network' }, icon: 'lock-keyhole',
    vi: ['Bảo mật & mạng', 'Điều khiển từ xa an toàn: mã hóa, xác minh máy, VPN, tường lửa.'],
    en: ['Security & network', 'Safe remote access: encryption, machine verification, VPN, firewall.'] },
];

export const ARTICLE_HUB = {
  icon: 'book-open', path: { vi: '/blog', en: '/en/blog' },
  vi: { name: 'Bài viết hướng dẫn', title: 'Hướng dẫn điều khiển máy tính từ xa, trình chiếu, gửi tệp, quay màn hình | tDesKit',
    desc: 'Bài viết hướng dẫn dễ hiểu: điều khiển máy tính trong LAN không cần Internet, khi màn hình khoá, gửi tệp giữa hai máy, trình chiếu cho nhiều người, quay màn hình 9:16, điều khiển an toàn qua VPN.',
    h1: 'Bài viết hướng dẫn tDesKit', lead: 'Hướng dẫn từng bước cho văn phòng, phòng lab, trường học và gia đình – điều khiển máy khác, trình chiếu, gửi tệp và quay màn hình bằng tDesKit.',
    read: 'Đọc bài', upd: 'Cập nhật', toc: 'Nội dung bài', appH: 'Làm nhanh bằng tDesKit', relH: 'Bài viết liên quan', toolsRel: 'Công cụ liên quan', allH: 'Tất cả bài viết',
    cats: 'Chuyên mục', others: 'Chuyên mục khác', topicTitle: '{t} – bài viết hướng dẫn | tDesKit' },
  en: { name: 'Guides', title: 'Guides: LAN remote desktop, presenting, file transfer, screen recording | tDesKit',
    desc: 'Plain-language guides: control computers on a LAN without Internet, at the lock screen, send files between two PCs, present to many viewers, record 9:16 video, safe remote access over VPN.',
    h1: 'tDesKit guides', lead: 'Step-by-step guides for offices, labs, schools and homes – control other computers, present, send files and record your screen with tDesKit.',
    read: 'Read', upd: 'Updated', toc: 'In this guide', appH: 'Do it faster with tDesKit', relH: 'Related guides', toolsRel: 'Related tools', allH: 'All guides',
    cats: 'Categories', others: 'Other categories', topicTitle: '{t} – guides | tDesKit' },
};

const D = '2026-12-22';
const D2 = '2026-12-24';

export const ARTICLES = [
  {
    id: 'lan', topic: 'dieu-khien', icon: 'screen-share', date: D, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['khoa', 'internet', 'vpn'],
    vi: {
      slug: 'dieu-khien-may-tinh-trong-lan-khong-can-internet', name: 'Điều khiển máy tính trong LAN không cần Internet',
      title: 'Cách điều khiển máy tính khác trong mạng LAN không cần Internet, không tài khoản | tDesKit',
      desc: 'Điều khiển máy tính khác trong cùng mạng nội bộ bằng ID 9 số hoặc địa chỉ IP: không cần Internet, không tài khoản, mã hóa đầu cuối. Hướng dẫn từng bước với tDesKit.',
      h1: 'Điều khiển máy tính khác trong mạng LAN không cần Internet',
      lead: 'Văn phòng, phòng lab, nhà máy hay mạng nội bộ không ra Internet vẫn điều khiển máy khác được: tDesKit nối thẳng hai máy, không qua máy chủ nào.',
      secs: [
        { h: 'Vì sao nên điều khiển trực tiếp trong LAN', p: ['Phần lớn phần mềm điều khiển từ xa phổ biến đi qua máy chủ của hãng và cần tài khoản – mạng không ra Internet là không dùng được, dữ liệu lại đi vòng ra ngoài.', 'Kết nối thẳng trong mạng nội bộ nhanh hơn (độ trễ vài mili giây), không phụ thuộc Internet, và dữ liệu không rời mạng của bạn.'] },
        { h: 'Chuẩn bị trên máy cần được điều khiển', ol: ['Tải tDesKit, giải nén, chạy tDesKit.exe (Windows 10/11) hoặc ./tDesKit (Linux).', 'Mở tRemote, tích Nhận kết nối. Windows báo tường lửa thì bấm Mở tường lửa… và bấm Có.', 'Bấm Sao chép lời mời rồi gửi qua Zalo / email: tin nhắn có ID 9 số (VD 432 374 671) và mật khẩu một lần.'] },
        { h: 'Kết nối từ máy điều khiển', ol: ['Mở tDesKit › tRemote, bấm Dán lời mời (tự điền ID + mật khẩu) hoặc gõ ID / địa chỉ IP (VD 192.168.1.20).', 'Chọn chất lượng hình: Nhanh khi Wi-Fi yếu, Nét chữ khi LAN có dây.', 'Bấm Kết nối; máy kia bấm Chấp nhận là vào phiên.'], p: ['Gõ ID 9 số thì tDesKit tự kiểm khoá của máy trả lời đúng là máy có ID đó; nhập IP lần đầu thì so mã xác minh trên hai màn hình.'] },
        { h: 'Trong phiên điều khiển', ul: ['Gõ tiếng Việt bằng Unikey / EVKey trên máy của bạn – chữ có dấu sang máy kia nguyên vẹn.', 'Chọn màn hình khi máy kia có nhiều màn hình, Toàn màn hình (Ctrl+Alt+Enter để thoát).', 'Nút Tệp: duyệt thư mục máy kia, lấy tệp về, kéo thả để gửi.', 'Máy kia luôn thấy dải báo có nút Ngắt.'] },
      ],
      app: 'tDesKit kết nối thẳng hai máy bằng ID 9 số, mã hóa đầu cuối, tự tìm máy trong mạng, gõ tiếng Việt, truyền tệp – miễn phí.',
      faq: [['Cần mở cổng router không?', 'Không. Trong mạng nội bộ chỉ cần tường lửa Windows cho phép tDesKit (nút Mở tường lửa…). Không mở cổng 47590 ra Internet.'], ['Hai máy khác lớp mạng (VLAN) được không?', 'Được nếu định tuyến cho phép TCP 47590 – nhập địa chỉ IP của máy kia; tìm theo ID chỉ chạy trong cùng mạng con.']],
    },
    en: {
      slug: 'control-a-computer-on-lan-without-internet', name: 'Control a PC on your LAN without Internet',
      title: 'How to control another computer on a LAN without Internet or an account | tDesKit',
      desc: 'Control another computer on the same local network by 9-digit ID or IP address: no Internet, no account, end-to-end encrypted. Step-by-step with tDesKit.',
      h1: 'Control another computer on your LAN without Internet',
      lead: 'Offices, labs, factories or offline networks can still control other computers: tDesKit connects the two machines directly, with no server in between.',
      secs: [
        { h: 'Why connect directly on the LAN', p: ['Most popular remote desktop tools route through vendor servers and need an account – they fail on offline networks and send your data outside.', 'A direct LAN connection is faster (a few milliseconds of latency), needs no Internet and keeps data inside your network.'] },
        { h: 'Prepare the computer to be controlled', ol: ['Download tDesKit, unzip, run tDesKit.exe (Windows 10/11) or ./tDesKit (Linux).', 'Open tRemote and tick Accept connections. If Windows mentions the firewall, click Open firewall… and Yes.', 'Click Copy invitation and send it by chat / email: it contains the 9-digit ID (e.g. 432 374 671) and a one-time password.'] },
        { h: 'Connect from the controlling computer', ol: ['Open tDesKit › tRemote, click Paste invitation (fills ID + password) or type the ID / IP address (e.g. 192.168.1.20).', 'Pick the picture quality: Fast on weak Wi-Fi, Sharp text on wired LAN.', 'Click Connect; once the other side clicks Accept you are in.'], p: ['Typing the 9-digit ID makes tDesKit check that the answering computer really owns that ID; with an IP the first time, compare the verification code on both screens.'] },
        { h: 'During the session', ul: ['Type accented text with your own input method – it arrives intact.', 'Pick the screen when the other computer has several, go Full screen (Ctrl+Alt+Enter to exit).', 'Files button: browse the other computer, download files, drag and drop to send.', 'The other user always sees a banner with a Disconnect button.'] },
      ],
      app: 'tDesKit connects two computers directly by 9-digit ID, end-to-end encrypted, finds computers on the network, handles accented typing and file transfer – free.',
      faq: [['Do I need port forwarding?', 'No. On the LAN only the Windows firewall must allow tDesKit (Open firewall… button). Never expose port 47590 to the Internet.'], ['Different subnets (VLANs)?', 'Yes if routing allows TCP 47590 – type the other computer’s IP; finding by ID works within one subnet.']],
    },
  },
  {
    id: 'khoa', topic: 'dieu-khien', icon: 'key-round', date: D, tools: [], related: ['lan', 'vpn'],
    vi: {
      slug: 'dieu-khien-may-tinh-khi-khoa-man-hinh', name: 'Điều khiển máy đang khoá màn hình',
      title: 'Điều khiển máy tính từ xa khi màn hình khoá, ở màn hình đăng nhập, sau khởi động lại | tDesKit',
      desc: 'Vì sao phần mềm thường không thấy màn hình khoá / UAC, và cách cài chế độ dịch vụ Windows của tDesKit để điều khiển máy không người trực cả khi khoá, đăng nhập, gửi Ctrl+Alt+Del.',
      h1: 'Điều khiển máy tính đang khoá màn hình hoặc ở màn hình đăng nhập',
      lead: 'Máy chủ, máy build, máy ở phòng khác thường khoá màn hình hoặc vừa khởi động lại. Chế độ dịch vụ Windows của tDesKit cho phép vào được cả lúc đó – theo đúng cơ chế của Windows.',
      secs: [
        { h: 'Vì sao màn hình khoá bị chặn', p: ['Màn hình khoá, màn hình đăng nhập, hộp UAC và Ctrl+Alt+Del chạy trên một desktop bảo mật riêng. Chương trình chạy bằng tài khoản người dùng thường không được chụp hay gửi phím vào đó – Windows chặn để bảo vệ bạn.', 'Muốn điều khiển những màn hình này, phần mềm phải chạy như một dịch vụ Windows do quản trị viên cài – cách mọi phần mềm điều khiển từ xa chuyên nghiệp làm.'] },
        { h: 'Cài chế độ dịch vụ trên máy cần điều khiển', ol: ['Mở tDesKit › tRemote, bấm Đặt mật khẩu cố định… (ít nhất 10 ký tự).', 'Bấm Chạy như dịch vụ Windows…, đọc nội dung rồi bấm OK, chọn Có ở hộp quyền quản trị.', 'Dòng trạng thái hiện "Đang chạy – nhận kết nối bằng mật khẩu cố định".'] },
        { h: 'Kết nối và gửi Ctrl+Alt+Del', ol: ['Từ máy điều khiển, gõ ID của máy kia và mật khẩu cố định (tDesKit có thể nhớ mật khẩu này đã mã hóa).', 'Màn hình khoá hiện ra như bình thường; bấm nút Ctrl+Alt+Del trên thanh phiên để mở khoá hoặc đăng nhập.', 'Máy kia vẫn luôn hiện dải báo "đang điều khiển" có nút Ngắt – cả trên màn hình khoá.'] },
        { h: 'An toàn khi dùng dịch vụ', ul: ['Chỉ nhận mật khẩu cố định; mật khẩu một lần tạm không dùng khi dịch vụ chạy.', 'Dữ liệu của dịch vụ chỉ tài khoản SYSTEM và Administrators đọc được.', 'Tệp gửi tới máy lưu ở C:\\Users\\Public\\Downloads\\tDesKit; duyệt tệp chỉ trong thư mục Public.', 'Gỡ bằng nút Dịch vụ Windows… › Gỡ dịch vụ – trả lại chính sách và tường lửa như cũ.'] },
      ],
      app: 'tDesKit: một nút cài dịch vụ Windows, kết nối cả khi khoá màn hình / RDP ngắt / sau khởi động lại, nút Ctrl+Alt+Del, luôn có dải báo.',
      faq: [['Máy đang mở qua Remote Desktop rồi ngắt thì sao?', 'Dịch vụ tự chuyển sang phiên màn hình đang hiện (console) – bạn thấy màn hình đăng nhập và đăng nhập lại được.'], ['Không cài dịch vụ có được không?', 'Không với màn hình khoá / UAC – Windows không cho chương trình thường chụp những màn hình này. tDesKit sẽ báo rõ lý do và tự thử lại khi máy được mở khoá.']],
    },
    en: {
      slug: 'remote-control-a-locked-computer', name: 'Control a locked computer',
      title: 'Remote control a computer at the lock screen, sign-in screen or after a restart | tDesKit',
      desc: 'Why normal apps cannot see the lock screen / UAC, and how tDesKit’s Windows service mode controls unattended computers when locked, at sign-in, with Ctrl+Alt+Del.',
      h1: 'Control a computer at the lock or sign-in screen',
      lead: 'Servers, build machines and computers in another room are often locked or just restarted. tDesKit’s Windows service mode gets you in even then – using Windows’ own mechanism.',
      secs: [
        { h: 'Why the lock screen is blocked', p: ['The lock screen, sign-in screen, UAC prompts and Ctrl+Alt+Del run on a separate secure desktop. Programs running as a normal user cannot capture it or send keys to it – Windows blocks this to protect you.', 'To control these screens, software must run as a Windows service installed by an administrator – the way professional remote desktop tools work.'] },
        { h: 'Install service mode on the computer to control', ol: ['Open tDesKit › tRemote, click Set fixed password… (10+ characters).', 'Click Run as a Windows service…, read the notice, click OK and Yes on the administrator prompt.', 'The status shows "Running – accepts connections with the fixed password".'] },
        { h: 'Connect and send Ctrl+Alt+Del', ol: ['From the controlling computer type the other computer’s ID and the fixed password (tDesKit can remember it encrypted).', 'The lock screen appears as usual; click Ctrl+Alt+Del on the session bar to unlock or sign in.', 'The other computer always shows the “being controlled” banner with Disconnect – even on the lock screen.'] },
        { h: 'Staying safe with the service', ul: ['Only the fixed password is accepted; one-time passwords are paused while the service runs.', 'Service data is readable only by SYSTEM and Administrators.', 'Files sent to the computer go to C:\\Users\\Public\\Downloads\\tDesKit; browsing is limited to Public.', 'Remove it with Windows service… › Remove service – policy and firewall are restored.'] },
      ],
      app: 'tDesKit: one button installs the Windows service – connect at the lock screen, after RDP disconnects or a restart, Ctrl+Alt+Del button, always a banner.',
      faq: [['What if the computer was used via Remote Desktop and disconnected?', 'The service moves to the visible console session – you see the sign-in screen and can sign in again.'], ['Can it work without the service?', 'Not for the lock screen / UAC – Windows does not let normal programs capture them. tDesKit tells you why and retries once the computer is unlocked.']],
    },
  },
  {
    id: 'tep', topic: 'chia-se', icon: 'folder-open', date: D2, tools: [], related: ['quanlytep', 'lan', 'trinhchieu'],
    vi: {
      slug: 'gui-tep-giua-hai-may-tinh-trong-lan', name: 'Gửi tệp giữa hai máy tính trong LAN',
      title: 'Cách gửi tệp, lấy tệp giữa hai máy tính trong mạng LAN không cần USB, không cần chia sẻ thư mục | tDesKit',
      desc: 'Gửi và lấy tệp giữa hai máy tính trong cùng mạng: không cần USB, không mở chia sẻ thư mục Windows, mã hóa đầu cuối – kéo thả trong phiên điều khiển tDesKit.',
      h1: 'Gửi tệp giữa hai máy tính trong mạng LAN',
      lead: 'Chép tệp sang máy khác thường phải cắm USB hoặc mở chia sẻ thư mục (dễ cấu hình sai quyền). Trong phiên điều khiển tDesKit bạn kéo thả là xong.',
      secs: [
        { h: 'Gửi tệp sang máy kia', ol: ['Kết nối tới máy kia bằng tRemote (ID + mật khẩu).', 'Kéo thả tệp từ máy bạn vào cửa sổ phiên – hoặc bấm Tệp › Gửi tệp sang máy kia….', 'Tệp lưu ở thư mục Tải về\\tDesKit của máy kia; cửa sổ Tệp hiện tiến độ từng tệp.'] },
        { h: 'Lấy tệp từ máy kia về', ol: ['Trong cửa sổ phiên bấm Tệp.', 'Nhấp đúp để mở thư mục của máy kia, chọn tệp (giữ Ctrl để chọn nhiều).', 'Bấm Lấy về máy này – tệp lưu ở Tải về\\tDesKit máy bạn, bấm Mở thư mục nhận để xem.'] },
        { h: 'An toàn & giới hạn', ul: ['Tệp đi trong kênh mã hóa đầu cuối của phiên (máy chủ chuyển tiếp, nếu dùng, không đọc được).', 'Chỉ khi phiên được quyền điều khiển; người dùng máy kia thu hồi quyền là dừng.', 'Không ghi đè tệp có sẵn: trùng tên thì thêm (2), (3)…', 'Tệp tới 64 GB, kiểm tra chỗ trống ổ đĩa trước khi nhận.'] },
      ],
      app: 'tDesKit: truyền tệp trong phiên điều khiển – kéo thả, duyệt thư mục máy kia, tiến độ từng tệp, mã hóa đầu cuối.',
      faq: [['Gửi cả thư mục được không?', 'Được, từ bản 0.1.12: cửa sổ Tệp hai cột gửi / lấy cả thư mục, giữ nguyên cấu trúc – xem bài Quản lý tệp hai cột.'], ['Cần cài gì thêm không?', 'Không. Hai máy chỉ cần tDesKit và cùng mạng nội bộ / VPN.']],
    },
    en: {
      slug: 'send-files-between-two-computers-on-lan', name: 'Send files between two PCs on a LAN',
      title: 'Send and fetch files between two computers on a LAN – no USB, no shared folders | tDesKit',
      desc: 'Send and fetch files between two computers on the same network: no USB stick, no Windows folder sharing, end-to-end encrypted – drag and drop in a tDesKit session.',
      h1: 'Send files between two computers on a LAN',
      lead: 'Copying files to another computer usually means a USB stick or setting up folder sharing (easy to get permissions wrong). In a tDesKit session you just drag and drop.',
      secs: [
        { h: 'Send files to the other computer', ol: ['Connect to the other computer with tRemote (ID + password).', 'Drag files from your computer onto the session window – or click Files › Send files to the other computer….', 'Files are saved in Downloads\\tDesKit on the other computer; the Files window shows progress per file.'] },
        { h: 'Fetch files from the other computer', ol: ['Click Files in the session window.', 'Double-click to open the other computer’s folders and select files (hold Ctrl for several).', 'Click Download to this computer – files go to your Downloads\\tDesKit; Open download folder shows them.'] },
        { h: 'Safety & limits', ul: ['Files travel in the session’s end-to-end encrypted channel (a relay server, if used, cannot read them).', 'Only while the session has control; if the other user revokes control, it stops.', 'Existing files are never overwritten: duplicates get (2), (3)…', 'Files up to 64 GB; free disk space is checked before receiving.'] },
      ],
      app: 'tDesKit: file transfer inside remote sessions – drag and drop, browse the other computer, per-file progress, end-to-end encrypted.',
      faq: [['Can I send a whole folder?', 'Yes, since 0.1.12: the two-pane Files window sends / fetches whole folders, keeping their structure – see the two-pane file manager guide.'], ['Anything else to install?', 'No. Both computers just need tDesKit on the same LAN / VPN.']],
    },
  },
  {
    id: 'trinhchieu', topic: 'chia-se', icon: 'presentation', date: D, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['tep', 'lan'],
    vi: {
      slug: 'trinh-chieu-man-hinh-cho-nhieu-nguoi-trong-lan', name: 'Trình chiếu màn hình cho nhiều người',
      title: 'Trình chiếu màn hình máy tính cho nhiều người cùng xem trong mạng LAN – họp, đào tạo, lớp học | tDesKit',
      desc: 'Chia sẻ màn hình máy tính cho cả phòng họp, lớp học xem trên máy của họ qua mạng nội bộ: mã tham gia 6 số, không tài khoản, không Internet, một bộ mã hoá cho mọi người xem.',
      h1: 'Trình chiếu màn hình cho nhiều người trong mạng LAN',
      lead: 'Không có máy chiếu, hay mỗi người muốn xem rõ trên máy mình? tShare của tDesKit phát màn hình của bạn tới mọi máy trong mạng nội bộ – người xem chỉ cần mã tham gia.',
      secs: [
        { h: 'Bắt đầu trình chiếu', ol: ['Mở tDesKit › tShare (Ctrl+3).', 'Chọn màn hình và chất lượng (Nét chữ khi chiếu tài liệu, mã nguồn).', 'Bấm BẮT ĐẦU TRÌNH CHIẾU, rồi Sao chép lời mời gửi vào nhóm chat.'] },
        { h: 'Người xem tham gia', ol: ['Mở tDesKit › tShare › Xem trình chiếu.', 'Chọn máy đang trình chiếu trong danh sách (hoặc gõ ID), nhập mã tham gia 6 số.', 'Bấm Xem – hình hiện trong cửa sổ riêng, phóng to toàn màn hình được.'] },
        { h: 'Vì sao nhẹ máy', p: ['tDesKit mã hoá màn hình một lần rồi chia cho mọi người xem, nên CPU không tăng theo số người. Người xem mạng chậm tự bỏ bớt và bắt lại hình sau khoảng 2 giây, không làm chậm người khác.', 'Người xem chỉ xem – không điều khiển, không clipboard, không tệp. Dải báo mép dưới màn hình cho biết đang trình chiếu và số người xem.'] },
      ],
      app: 'tDesKit tShare: trình chiếu cho nhiều người bằng mã tham gia, tìm trình chiếu trong mạng, ngắt từng người xem, không cần Internet.',
      faq: [['Bao nhiêu người xem được?', 'Khoảng vài chục người trên LAN; băng thông tổng bằng số người × một luồng (dùng công cụ Tính băng thông để ước lượng).'], ['Người xem có cần mật khẩu điều khiển không?', 'Không – chỉ mã tham gia, và họ không điều khiển được máy bạn.']],
    },
    en: {
      slug: 'present-your-screen-to-many-viewers-on-lan', name: 'Present your screen to many viewers',
      title: 'Present your computer screen to many viewers on a LAN – meetings, training, classes | tDesKit',
      desc: 'Share your screen with a whole meeting room or class on their own computers over the local network: 6-digit join code, no account, no Internet, one encoder for all viewers.',
      h1: 'Present your screen to many viewers on a LAN',
      lead: 'No projector, or everyone wants a sharp view on their own computer? tDesKit tShare streams your screen to every computer on the LAN – viewers only need the join code.',
      secs: [
        { h: 'Start presenting', ol: ['Open tDesKit › tShare (Ctrl+3).', 'Pick the screen and quality (Sharp text for documents and code).', 'Click START PRESENTING, then Copy invitation into your group chat.'] },
        { h: 'Viewers join', ol: ['Open tDesKit › tShare › Watch a presentation.', 'Pick the presenting computer in the list (or type its ID) and enter the 6-digit join code.', 'Click Watch – the picture opens in its own window and can go full screen.'] },
        { h: 'Why it stays light', p: ['tDesKit encodes the screen once and shares it with every viewer, so CPU does not grow with viewers. A viewer on a slow network drops behind and catches up within about 2 seconds without slowing anyone else.', 'Viewers can only watch – no control, clipboard or files. A banner at the bottom of the screen shows you are presenting and how many people watch.'] },
      ],
      app: 'tDesKit tShare: present to many viewers with a join code, find presentations on the network, disconnect viewers one by one, no Internet needed.',
      faq: [['How many viewers?', 'Dozens on a LAN; total upload is viewers × one stream (use the bandwidth calculator to estimate).'], ['Do viewers need the control password?', 'No – only the join code, and they cannot control your computer.']],
    },
  },
  {
    id: 'quay', topic: 'quay', icon: 'circle-dot', date: D, tools: ['quay-man-hinh-online'], related: ['trinhchieu'],
    vi: {
      slug: 'quay-man-hinh-khung-doc-9-16-cho-shorts', name: 'Quay màn hình khung dọc 9:16',
      title: 'Quay màn hình máy tính khung dọc 9:16 cho TikTok, Shorts, Reels không méo hình | tDesKit',
      desc: 'Quay một vùng màn hình chính xác từng pixel rồi xuất khung 9:16 / 1:1 cho TikTok, YouTube Shorts, Reels – vừa khung hoặc lấp đầy, không méo, MP4 H.264. Hướng dẫn với tDesKit.',
      h1: 'Quay màn hình khung dọc 9:16 cho Shorts, Reels, TikTok',
      lead: 'Video hướng dẫn phần mềm thường quay ngang 16:9, đăng lên Shorts thì bị viền đen hoặc méo. tRecord quay đúng vùng bạn chọn và xuất thẳng khung dọc.',
      secs: [
        { h: 'Chọn vùng và khung xuất', ol: ['Mở tDesKit › tRecord (Ctrl+2).', 'Bấm Chọn vùng trên màn hình, kéo khung quanh phần cần quay (mũi tên dịch 1 px, khoá tỉ lệ được).', 'Chọn khung xuất 9:16 (1080 × 1920) và cách lắp: Vừa khung (không cắt, có nền) hoặc Lấp đầy (cắt mép).'] },
        { h: 'Quay', ol: ['Chọn FPS, chất lượng, MP4, có ghi con trỏ / micro không.', 'Bấm F9 để bắt đầu, F9 lần nữa để dừng – dải ● REC nằm ngoài vùng quay nên không lọt vào video.'] },
        { h: 'Mẹo cho video dọc', ul: ['Phóng to chữ (Ctrl + lăn chuột) trong ứng dụng đang quay để đọc rõ trên điện thoại.', 'Chọn vùng hẹp, cao (gần 9:16) để Lấp đầy không cắt mất nội dung.', 'Cần quay nhanh không cài gì: công cụ Quay màn hình online trên trang này (khung theo màn hình).'] },
      ],
      app: 'tDesKit tRecord: vùng chính xác X, Y, rộng, cao; khung 16:9 / 9:16 / 1:1 / 4:5; MP4 phân mảnh (tắt máy giữa chừng vẫn mở được); F9.',
      faq: [['Vì sao kích thước lẻ bị cắt 1 px?', 'Chuẩn nén H.264 phổ biến cần chiều chẵn; tDesKit cắt 1 px lẻ thay vì kéo giãn để hình không mờ.'], ['Quay âm thanh hệ thống được không?', 'Bản sơ bộ ghi micro; âm thanh hệ thống nằm trong lộ trình tRecord đầy đủ.']],
    },
    en: {
      slug: 'record-vertical-9-16-screen-video-for-shorts', name: 'Record vertical 9:16 screen video',
      title: 'Record your screen in vertical 9:16 for TikTok, Shorts, Reels without distortion | tDesKit',
      desc: 'Record a pixel-exact screen region and export 9:16 / 1:1 frames for TikTok, YouTube Shorts and Reels – fit or fill, no distortion, MP4 H.264. A tDesKit guide.',
      h1: 'Record vertical 9:16 screen video for Shorts, Reels, TikTok',
      lead: 'Software tutorials are usually recorded in 16:9 and end up letterboxed or stretched on Shorts. tRecord records exactly the region you pick and exports a vertical frame directly.',
      secs: [
        { h: 'Pick the region and output frame', ol: ['Open tDesKit › tRecord (Ctrl+2).', 'Click Select region on screen and drag around what you want (arrow keys move 1 px, aspect lock available).', 'Choose the 9:16 output (1080 × 1920) and fit mode: Fit (no crop, padded) or Fill (crops edges).'] },
        { h: 'Record', ol: ['Pick FPS, quality, MP4, whether to record the cursor / microphone.', 'Press F9 to start and F9 again to stop – the ● REC badge sits outside the region so it never appears in the video.'] },
        { h: 'Tips for vertical video', ul: ['Zoom text (Ctrl + mouse wheel) in the app you record so it reads well on phones.', 'Pick a tall, narrow region (close to 9:16) so Fill does not crop content.', 'Need a quick recording with no install: use the Online screen recorder on this site (frame follows your screen).'] },
      ],
      app: 'tDesKit tRecord: exact X, Y, width, height; 16:9 / 9:16 / 1:1 / 4:5 frames; fragmented MP4 (still opens after a crash); F9.',
      faq: [['Why is an odd size trimmed by 1 px?', 'Common H.264 needs even dimensions; tDesKit trims 1 px instead of stretching so the picture stays sharp.'], ['Can it record system audio?', 'The preview records the microphone; system audio is on the full tRecord roadmap.']],
    },
  },
  {
    id: 'vpn', topic: 'an-toan', icon: 'lock-keyhole', date: D, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['internet', 'lan', 'khoa'],
    vi: {
      slug: 'dieu-khien-may-tinh-tu-xa-an-toan-qua-vpn', name: 'Điều khiển từ xa an toàn qua VPN',
      title: 'Điều khiển máy tính ở nơi khác an toàn qua VPN, không mở cổng router | tDesKit',
      desc: 'Cách điều khiển máy tính ở văn phòng / nhà khác an toàn: dùng VPN (Tailscale, ZeroTier, WireGuard, VPN công ty) thay vì mở cổng router, xác minh máy bằng ID, mật khẩu mạnh.',
      h1: 'Điều khiển máy tính ở nơi khác an toàn qua VPN',
      lead: 'tDesKit kết nối thẳng trong mạng nội bộ. Khi hai máy ở hai nơi, đưa chúng vào chung một VPN – an toàn hơn nhiều so với mở cổng ra Internet.',
      secs: [
        { h: 'Đừng mở cổng router ra Internet', p: ['Mở cổng điều khiển từ xa ra Internet khiến máy của bạn bị dò mật khẩu liên tục bởi máy quét tự động. tDesKit có khoá dò mật khẩu, nhưng cách an toàn nhất là không lộ cổng ra ngoài.'] },
        { h: 'Đưa hai máy vào chung VPN', ol: ['Dùng VPN công ty, hoặc VPN dạng lưới như Tailscale, ZeroTier, WireGuard – cài trên cả hai máy, cùng một mạng.', 'Xem địa chỉ IP VPN của máy cần điều khiển (VD 100.64.12.20).', 'Trên máy điều khiển, nhập địa chỉ IP VPN đó trong tRemote và kết nối như trong LAN.'] },
        { h: 'Xác minh đúng máy, giữ mật khẩu', ul: ['Lần đầu nhập IP, so mã xác minh (XXXX-XXXX-XXXX-XXXX) trên hai màn hình trước khi bấm Có.', 'Mật khẩu một lần đổi mỗi lần mở app; mật khẩu cố định cần ≥ 10 ký tự, chỉ đặt trên máy của bạn.', 'Sai mật khẩu 5 lần, địa chỉ đó bị khoá tạm thời và tăng dần.'] },
      ],
      app: 'tDesKit: mã hóa đầu cuối kể cả trong VPN, mã xác minh máy, khoá dò mật khẩu, không tài khoản – dữ liệu không qua máy chủ nào.',
      faq: [['Không có VPN thì sao?', 'Từ bản 0.1.10 bật "Cho phép kết nối qua Internet bằng ID" trên máy cần điều khiển rồi gõ ID – qua máy chủ chuyển tiếp, vẫn mã hóa đầu cuối. VPN vẫn hợp khi công ty đã có sẵn.'], ['VPN chậm thì sao?', 'Chọn chất lượng Nhanh và giảm FPS; dùng công cụ Tính băng thông để biết đường truyền có đủ không.']],
    },
    en: {
      slug: 'secure-remote-desktop-over-vpn', name: 'Secure remote desktop over VPN',
      title: 'Control a computer in another place safely over VPN – no port forwarding | tDesKit',
      desc: 'How to control a computer at another office or home safely: use a VPN (Tailscale, ZeroTier, WireGuard, company VPN) instead of opening router ports, verify the machine by ID, use strong passwords.',
      h1: 'Control a computer in another place safely over VPN',
      lead: 'tDesKit connects directly on a local network. When the two computers are in different places, put them on one VPN – far safer than exposing a port to the Internet.',
      secs: [
        { h: 'Do not forward router ports to the Internet', p: ['Exposing a remote desktop port invites constant password guessing by automated scanners. tDesKit throttles guessing, but the safest option is not to expose the port at all.'] },
        { h: 'Put both computers on one VPN', ol: ['Use your company VPN or a mesh VPN such as Tailscale, ZeroTier or WireGuard on both computers, in the same network.', 'Find the VPN IP of the computer to control (e.g. 100.64.12.20).', 'On the controlling computer enter that VPN IP in tRemote and connect as on a LAN.'] },
        { h: 'Verify the machine, guard passwords', ul: ['The first time with an IP, compare the verification code (XXXX-XXXX-XXXX-XXXX) on both screens before clicking Yes.', 'One-time passwords change every app start; fixed passwords need 10+ characters and belong only on your own computers.', 'After 5 wrong passwords that address is locked temporarily, increasingly longer.'] },
      ],
      app: 'tDesKit: end-to-end encryption even inside the VPN, machine verification codes, password throttling, no account – data never passes a server.',
      faq: [['No VPN?', 'Since 0.1.10, turn on "Allow connections over the Internet by ID" on the computer to control and type its ID – through the relay server, still end-to-end encrypted. A VPN still suits companies that already have one.'], ['Slow VPN?', 'Pick Fast quality and lower FPS; use the bandwidth calculator to check your link.']],
    },
  },
  {
    id: 'internet', topic: 'dieu-khien', icon: 'globe', date: D2, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['lan', 'vpn', 'rdp'],
    vi: {
      slug: 'dieu-khien-may-tinh-o-noi-khac-qua-internet-bang-id', name: 'Điều khiển máy ở nơi khác qua Internet bằng ID',
      title: 'Điều khiển máy tính ở nơi khác qua Internet bằng ID – không mở cổng router, không cần VPN | tDesKit',
      desc: 'Điều khiển máy công ty từ nhà (hoặc ngược lại) chỉ bằng ID 9 số: không mở cổng router, không cài VPN, nối thẳng hai máy khi mạng cho phép, mã hóa đầu cuối.',
      h1: 'Điều khiển máy tính ở nơi khác qua Internet bằng ID',
      lead: 'Hai máy khác mạng (nhà – công ty, chi nhánh – văn phòng chính, mạng 4G) thường phải mở cổng router hoặc dựng VPN mới vào được. Từ bản 0.1.10, tDesKit cho máy ở bất kỳ đâu gõ ID là kết nối được – vẫn cần mật khẩu và Chấp nhận như trong LAN.',
      secs: [
        { h: 'Bật trên máy cần được điều khiển', ol: ['Mở tDesKit › tRemote.', 'Tích Nhận kết nối và Cho phép kết nối qua Internet bằng ID (mặc định tắt – chủ máy tự bật).', 'Dòng dưới hiện "Online qua Internet – máy khác gõ ID … là kết nối được". Gửi người kia ID và mật khẩu (nút Sao chép lời mời).'] },
        { h: 'Kết nối từ máy ở nơi khác', ol: ['Mở tDesKit › tRemote, gõ ID 9 số (ví dụ 432 374 671) và mật khẩu.', 'Bấm Kết nối. Không thấy máy đó trong mạng nội bộ thì tDesKit tự đi qua Internet.', 'Người dùng máy kia bấm Chấp nhận (hoặc dùng mật khẩu cố định nếu máy không người trực).'] },
        { h: 'Nối thẳng (P2P) hay qua máy chủ chuyển tiếp?', p: ['tDesKit thử nối thẳng hai máy trước (đục NAT, như cuộc gọi video trên trình duyệt) – nhanh hơn và không qua máy chủ. Mạng không cho (một số mạng di động, router "NAT đối xứng", tường lửa chặn UDP) thì đi qua máy chủ chuyển tiếp của tinsoftware. Thanh trên cửa sổ phiên ghi rõ "trực tiếp qua Internet (P2P)" hay "qua máy chủ chuyển tiếp".'] },
        { h: 'Có an toàn không?', ul: ['Mọi dữ liệu (hình, chuột, phím, tệp, mật khẩu) mã hóa đầu cuối X25519 + ChaCha20-Poly1305 – máy chủ chỉ chuyển dữ liệu đã mã hóa, không xem được.', 'ID được kiểm bằng khoá riêng của máy kia: không ai đăng ký giả ID của máy bạn, máy chủ cũng không giả được máy.', 'Thử sai mật khẩu nhiều lần bị khoá tạm; máy chủ giới hạn số lần thử theo địa chỉ IP.', 'Không tài khoản, không mở cổng trên router.'] },
        { h: 'Máy đang khoá màn hình hoặc không có ai ngồi', p: ['Cài Chế độ dịch vụ Windows và đặt mật khẩu cố định trên máy đó, bật kết nối qua Internet trước khi cài / cập nhật dịch vụ – máy online qua Internet cả khi đang khoá màn hình hoặc vừa khởi động lại.'] },
      ],
      app: 'tDesKit: điều khiển qua Internet bằng ID 9 số – nối thẳng P2P khi được, máy chủ chuyển tiếp khi không, luôn mã hóa đầu cuối, không tài khoản.',
      faq: [['Có phải mở cổng 47590 trên router không?', 'Không. Không mở cổng nào ra Internet – máy được điều khiển tự nối đi ra.'], ['Có cần cả hai máy cùng bản tDesKit?', 'Máy được điều khiển cần bản 0.1.10 trở lên để online qua Internet; nối thẳng P2P cần cả hai máy từ 0.1.11.'], ['Tốc độ thế nào?', 'Nối thẳng P2P gần như tốc độ mạng hai đầu; qua máy chủ chuyển tiếp chậm hơn một chút. Chọn chất lượng Nhanh nếu mạng yếu.']],
    },
    en: {
      slug: 'remote-control-a-computer-over-the-internet-by-id', name: 'Control a computer elsewhere over the Internet by ID',
      title: 'Control a computer in another place over the Internet by ID – no port forwarding, no VPN | tDesKit',
      desc: 'Reach your office PC from home (or the other way round) with just a 9-digit ID: no port forwarding, no VPN, a direct link when the network allows, end-to-end encrypted.',
      h1: 'Control a computer elsewhere over the Internet by ID',
      lead: 'Two computers on different networks (home – office, branch – head office, 4G) usually need port forwarding or a VPN. Since 0.1.10, tDesKit lets a computer anywhere connect by typing the ID – password and Accept still required, as on the LAN.',
      secs: [
        { h: 'Turn it on on the computer to control', ol: ['Open tDesKit › tRemote.', 'Tick Accept connections and Allow connections over the Internet by ID (off by default – the owner turns it on).', 'The line below shows "Online over the Internet – others connect by typing ID …". Send the ID and password (Copy invitation).'] },
        { h: 'Connect from elsewhere', ol: ['Open tDesKit › tRemote, type the 9-digit ID (e.g. 432 374 671) and the password.', 'Click Connect. If that computer is not on your local network, tDesKit goes over the Internet automatically.', 'The other user clicks Accept (or use a fixed password for unattended machines).'] },
        { h: 'Direct (P2P) or via the relay server?', p: ['tDesKit first tries a direct link between the two computers (NAT hole punching, like browser video calls) – faster and not through any server. If the network does not allow it (some mobile networks, symmetric NAT routers, firewalls blocking UDP) it goes through the tinsoftware relay server. The session bar shows "direct over the Internet (P2P)" or "via relay server".'] },
        { h: 'Is it safe?', ul: ['Everything (screen, mouse, keys, files, passwords) is end-to-end encrypted with X25519 + ChaCha20-Poly1305 – the server only forwards encrypted data.', 'The ID is checked against the other computer’s private key: nobody can register your ID, and the server cannot impersonate a computer.', 'Repeated wrong passwords are blocked for a while; the server limits attempts per IP address.', 'No account, no ports opened on your router.'] },
        { h: 'Locked or unattended computer', p: ['Install Windows service mode with a fixed password on that computer and turn on Internet connections before installing / updating the service – it stays online even at the lock screen or right after a restart.'] },
      ],
      app: 'tDesKit: remote control over the Internet by 9-digit ID – direct P2P when possible, relay when not, always end-to-end encrypted, no account.',
      faq: [['Do I need to forward port 47590?', 'No. No port is opened to the Internet – the controlled computer connects outwards.'], ['Do both computers need the same version?', 'The controlled computer needs 0.1.10 or later to be online over the Internet; a direct P2P link needs both on 0.1.11 or later.'], ['How fast is it?', 'Direct P2P is close to the speed of both connections; the relay is a little slower. Pick Fast quality on weak networks.']],
    },
  },
  {
    id: 'rdp', topic: 'dieu-khien', icon: 'monitor-up', date: D2, tools: [], related: ['khoa', 'internet'],
    vi: {
      slug: 'remote-desktop-thu-nho-bi-den-man-hinh-dung-hinh', name: 'Remote Desktop thu nhỏ thì bị đứng hình / màn đen',
      title: 'Thu nhỏ cửa sổ Remote Desktop (mstsc) thì phần mềm điều khiển từ xa bị đứng hình, màn đen – nguyên nhân và cách sửa | tDesKit',
      desc: 'Thu nhỏ cửa sổ Remote Desktop (mstsc) là phần mềm điều khiển từ xa mất hình. Vì sao, và cách sửa: giữ hình khi thu nhỏ, chế độ dịch vụ Windows.',
      h1: 'Thu nhỏ Remote Desktop thì bị đứng hình – vì sao và cách sửa',
      lead: 'Bạn mở máy văn phòng bằng Remote Desktop (mstsc), rồi điều khiển chính máy đó bằng phần mềm khác: cứ thu nhỏ cửa sổ Remote Desktop là hình đứng, 0 khung/giây. Không phải lỗi phần mềm – đây là cách Windows hoạt động.',
      secs: [
        { h: 'Vì sao bị đứng hình?', p: ['Khi máy đang chạy trong một phiên Remote Desktop, màn hình của phiên đó chỉ được vẽ cho cửa sổ mstsc. Cửa sổ thu nhỏ thì Windows ngừng vẽ để tiết kiệm, nên mọi phần mềm chụp / điều khiển màn hình (kể cả quay màn hình) đều không có hình. Mở lại cửa sổ là có hình ngay. Cửa sổ Remote Desktop đã đóng hẳn thì phiên bị ngắt, không còn màn hình để chụp.'] },
        { h: 'Cách 1 – giữ hình khi thu nhỏ (nhanh nhất)', ol: ['Trên máy đang mở cửa sổ Remote Desktop, khi tDesKit báo lỗi này sẽ hiện nút Giữ hình RDP trên thanh phiên – bấm nút đó.', 'tDesKit bật khoá chính thức RemoteDesktop_SuppressWhenMinimized = 2 của Windows cho tài khoản của bạn (không cần quyền quản trị).', 'Đóng cửa sổ Remote Desktop rồi mở lại – từ đó thu nhỏ vẫn có hình.'] },
        { h: 'Cách 2 – chế độ dịch vụ Windows', p: ['Cài Chế độ dịch vụ Windows trên máy được điều khiển (tRemote › Dịch vụ Windows…, cần quyền quản trị, mật khẩu cố định). Dịch vụ chạy ở màn hình chính của máy, không phụ thuộc cửa sổ Remote Desktop – vào được cả khi cửa sổ đó đã đóng, khi màn hình khoá hoặc ở màn hình đăng nhập.'] },
        { h: 'Biết trước để tránh', ul: ['tRemote trên máy đang chạy trong phiên Remote Desktop tự cảnh báo: thu nhỏ / đóng cửa sổ đó thì máy khác mất hình.', 'Nếu chỉ cần điều khiển, có thể bỏ hẳn Remote Desktop và vào thẳng bằng tDesKit (LAN, VPN hoặc qua Internet bằng ID).'] },
      ],
      app: 'tDesKit: báo rõ khi phiên Remote Desktop thu nhỏ, nút Giữ hình RDP một chạm, chế độ dịch vụ Windows cho máy không người trực.',
      faq: [['Bật Giữ hình RDP có ảnh hưởng gì không?', 'Cửa sổ Remote Desktop thu nhỏ vẫn vẽ màn hình nên tốn thêm một chút băng thông và CPU. Tắt bằng cách xoá giá trị RemoteDesktop_SuppressWhenMinimized trong HKEY_CURRENT_USER\\Software\\Microsoft\\Terminal Server Client.'], ['Áp dụng cho phần mềm khác không?', 'Có – đây là cài đặt của Windows, mọi phần mềm chụp / điều khiển màn hình đều có hình khi cửa sổ Remote Desktop thu nhỏ.']],
    },
    en: {
      slug: 'minimized-remote-desktop-black-screen-frozen', name: 'Minimized Remote Desktop: frozen picture / black screen',
      title: 'Minimizing Remote Desktop (mstsc) freezes remote-control software – why, and how to fix it | tDesKit',
      desc: 'Minimize Remote Desktop (mstsc) and other remote tools lose the picture. Why it happens, and the fixes: keep rendering when minimized, Windows service mode.',
      h1: 'Minimized Remote Desktop freezes the picture – why and how to fix it',
      lead: 'You open the office PC with Remote Desktop (mstsc) and also control it with another tool: minimize the Remote Desktop window and the picture freezes at 0 fps. It is not a software bug – it is how Windows works.',
      secs: [
        { h: 'Why does it freeze?', p: ['When a computer runs inside a Remote Desktop session, that session’s screen is drawn only for the mstsc window. Minimize the window and Windows stops drawing to save resources, so every screen capture / remote control tool (screen recorders too) gets no picture. Restore the window and the picture is back. If the Remote Desktop window was closed, the session is disconnected and there is no screen to capture.'] },
        { h: 'Fix 1 – keep the picture when minimized (fastest)', ol: ['On the computer running the Remote Desktop window, tDesKit shows a Keep RDP picture button on the session bar when this happens – click it.', 'tDesKit sets Windows’ official RemoteDesktop_SuppressWhenMinimized = 2 for your account (no admin rights needed).', 'Close Remote Desktop and open it again – from then on minimizing keeps the picture.'] },
        { h: 'Fix 2 – Windows service mode', p: ['Install Windows service mode on the controlled computer (tRemote › Windows service…, admin rights, fixed password). The service runs on the computer’s main screen, independent of Remote Desktop – it works even when that window is closed, at the lock screen or the sign-in screen.'] },
        { h: 'Know it in advance', ul: ['tRemote on a computer running inside a Remote Desktop session warns you: minimizing / closing that window stops the picture for others.', 'If you only need control, skip Remote Desktop and connect with tDesKit directly (LAN, VPN or over the Internet by ID).'] },
      ],
      app: 'tDesKit: clear message when the Remote Desktop session is minimized, one-click Keep RDP picture button, Windows service mode for unattended machines.',
      faq: [['Any side effect of Keep RDP picture?', 'A minimized Remote Desktop window keeps drawing, using a little more bandwidth and CPU. Turn it off by deleting RemoteDesktop_SuppressWhenMinimized under HKEY_CURRENT_USER\\Software\\Microsoft\\Terminal Server Client.'], ['Does it help other software?', 'Yes – it is a Windows setting, so every screen capture / remote tool keeps its picture while Remote Desktop is minimized.']],
    },
  },
  {
    id: 'quanlytep', topic: 'chia-se', icon: 'folder-open', date: D2, tools: [], related: ['tep', 'internet'],
    vi: {
      slug: 'quan-ly-tep-hai-cot-gui-thu-muc-giua-hai-may', name: 'Quản lý tệp hai cột: gửi cả thư mục giữa hai máy',
      title: 'Quản lý tệp hai cột khi điều khiển từ xa: gửi / lấy cả thư mục, tạo thư mục, đổi tên, xoá an toàn | tDesKit',
      desc: 'Cửa sổ Tệp hai cột như trình FTP: Máy này | Máy kia, gửi hoặc lấy cả thư mục vào đúng chỗ, tạo thư mục, đổi tên, xoá vào Thùng rác có xác nhận – mã hóa đầu cuối.',
      h1: 'Quản lý tệp hai cột: gửi, lấy cả thư mục giữa hai máy',
      lead: 'Từ bản 0.1.12, cửa sổ Tệp trong phiên điều khiển tDesKit có hai cột như trình FTP: bên trái máy bạn, bên phải máy kia. Chọn tệp hoặc cả thư mục rồi bấm một nút – tệp vào đúng thư mục đang mở ở cột bên kia.',
      secs: [
        { h: 'Mở cửa sổ Tệp', ol: ['Kết nối tới máy kia bằng tRemote.', 'Trên thanh phiên bấm Tệp.', 'Cột trái Máy này, cột phải Máy kia: nhấp đúp để mở thư mục, nút ↑ để lên cấp, gõ đường dẫn rồi Enter để nhảy tới.'] },
        { h: 'Gửi / lấy tệp và thư mục', ul: ['Chọn tệp hoặc thư mục (giữ Ctrl / Shift để chọn nhiều) rồi bấm Gửi sang máy kia → hoặc ← Lấy về máy này.', 'Đích là thư mục đang mở ở cột bên kia; thư mục đi kèm mọi cấp con, giữ nguyên cấu trúc và tên tiếng Việt.', 'Nhấp đúp một tệp để chuyển ngay; kéo thả tệp / thư mục từ Explorer để gửi vào thư mục đang mở bên máy kia.', 'Trùng tên thì thêm (2), (3)… – không ghi đè. Dưới cùng là tiến độ từng tệp.'] },
        { h: 'Tạo thư mục, đổi tên', p: ['Mỗi cột có nút Thư mục mới (Ctrl+Shift+N), Đổi tên (F2) và menu chuột phải – làm được trên cả máy bạn lẫn máy kia khi phiên có quyền điều khiển.'] },
        { h: 'Xoá an toàn – chỉ trên máy này', ul: ['Xoá chỉ có ở cột Máy này; tệp trên máy kia không xoá được từ xa (máy kia cũng tự từ chối lệnh xoá).', 'Hộp thoại liệt kê từng mục, số tệp bên trong mỗi thư mục, tổng dung lượng, cảnh báo thư mục lớn.', 'Phải tích "Tôi đã kiểm tra danh sách trên…" mới bấm được Chuyển vào Thùng rác; Esc là Huỷ.', 'Luôn vào Thùng rác (Windows, Linux) – khôi phục được. Không vào được Thùng rác (ổ mạng, USB) thì không xoá gì.'] },
        { h: 'An toàn khi chép', ul: ['Tệp đi trong kênh mã hóa đầu cuối của phiên – trong LAN, VPN hay qua Internet.', 'Máy nhận chỉ ghi vào thư mục được chọn, bỏ mọi đường dẫn có "..".', 'Chế độ dịch vụ Windows chỉ cho duyệt / ghi trong C:\\Users\\Public.'] },
      ],
      app: 'tDesKit: cửa sổ Tệp hai cột – gửi / lấy cả thư mục, tạo thư mục, đổi tên, xoá vào Thùng rác có xác nhận, mã hóa đầu cuối.',
      faq: [['Máy kia dùng bản cũ thì sao?', 'Vẫn gửi / lấy được tệp lẻ; tệp gửi đi vào Tải về\\tDesKit bên đó. Cập nhật cả hai máy lên 0.1.12 trở lên để dùng đủ tính năng.'], ['Vì sao không xoá được tệp trên máy kia?', 'Để tránh xoá nhầm dữ liệu của người khác từ xa. Cần xoá thì người dùng máy đó tự xoá, hoặc bạn điều khiển màn hình máy đó và xoá bằng trình quản lý tệp của máy.']],
    },
    en: {
      slug: 'two-pane-file-manager-send-folders-between-computers', name: 'Two-pane file manager: send whole folders',
      title: 'Two-pane file manager in remote sessions: send / fetch folders, new folder, rename, safe delete | tDesKit',
      desc: 'A two-pane Files window like an FTP client: send or fetch whole folders, new folder, rename, delete to the Recycle Bin with confirmation – end-to-end encrypted.',
      h1: 'Two-pane file manager: send and fetch whole folders',
      lead: 'Since 0.1.12, the Files window in a tDesKit session has two panes like an FTP client: your computer on the left, the other one on the right. Select files or whole folders and click one button – they land in the folder open on the other side.',
      secs: [
        { h: 'Open the Files window', ol: ['Connect to the other computer with tRemote.', 'Click Files on the session bar.', 'Left pane This computer, right pane Other computer: double-click to open a folder, ↑ to go up, type a path and press Enter to jump.'] },
        { h: 'Send / fetch files and folders', ul: ['Select files or folders (Ctrl / Shift for several), then click Send to other computer → or ← Download to this computer.', 'The target is the folder open in the other pane; folders are copied with all subfolders, keeping structure and non-English names.', 'Double-click a file to transfer it at once; drag files / folders from Explorer to send them to the folder open on the other computer.', 'Name clashes get (2), (3)… – nothing is overwritten. The bottom shows each file’s progress.'] },
        { h: 'New folder, rename', p: ['Each pane has New folder (Ctrl+Shift+N), Rename (F2) and a right-click menu – on your computer and on the other one, while the session has control.'] },
        { h: 'Safe delete – this computer only', ul: ['Delete exists only in the This computer pane; files on the other computer cannot be deleted remotely (it refuses delete requests too).', 'The dialog lists every item, the files inside each folder, the total size and warns about large folders.', 'You must tick "I have checked the list above…" before Move to Recycle Bin is enabled; Esc cancels.', 'Items always go to the Recycle Bin / Trash (Windows, Linux) – restorable. If that is not possible (network drive, USB), nothing is deleted.'] },
        { h: 'Safe copying', ul: ['Files travel in the session’s end-to-end encrypted channel – on the LAN, a VPN or over the Internet.', 'The receiver only writes into the chosen folder and drops any path containing "..".', 'Windows service mode only browses / writes inside C:\\Users\\Public.'] },
      ],
      app: 'tDesKit: two-pane Files window – send / fetch whole folders, new folder, rename, delete to the Recycle Bin with confirmation, end-to-end encrypted.',
      faq: [['What if the other computer has an older version?', 'Single files still work; sent files go to Downloads\\tDesKit there. Update both computers to 0.1.12 or later for everything.'], ['Why can’t I delete files on the other computer?', 'To avoid deleting someone else’s data by mistake. The user of that computer deletes them, or you control its screen and use its own file manager.']],
    },
  },
];

export const artPath = (lang, a) => ARTICLE_HUB.path[lang === 'en' ? 'en' : 'vi'] + (a ? '/' + a[lang === 'en' ? 'en' : 'vi'].slug : '');
export const articleById = (id) => ARTICLES.find((a) => a.id === id) || null;
export const topicById = (id) => TOPICS.find((x) => x.id === id) || null;
export const topicBySlug = (lang, slug) => TOPICS.find((x) => x.slug[lang === 'en' ? 'en' : 'vi'] === slug) || null;
export const topicPath = (lang, tp) => ARTICLE_HUB.path[lang === 'en' ? 'en' : 'vi'] + '/cat/' + tp.slug[lang === 'en' ? 'en' : 'vi'];
export const articleBySlug = (lang, slug) => ARTICLES.find((a) => a[lang === 'en' ? 'en' : 'vi'].slug === slug) || null;
/** bài từng đặt ở gốc tên miền (chưa có với tDesKit) */
export const LEGACY_ROOT = [];
