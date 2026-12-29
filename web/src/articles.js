// tDesKit web – BÀI VIẾT hướng dẫn (SEO). NỘI DUNG CÔNG KHAI: chỉ viết tính năng có thật (đối chiếu docs/huong-dan-su-dung.md),
// ví dụ dùng dữ liệu giả (ID 432 374 671, địa chỉ 192.168.1.20, máy "PC-KETOAN"). Không đưa dữ liệu thật, kế hoạch kinh doanh vào đây.
// Đường dẫn blog chung mọi site tinsoftware (TS-SKILL mục 5): /blog · /blog/<slug> · /blog/cat/<chuyên mục> (vi) ·
// /en/blog · /en/blog/<slug> · /en/blog/cat/<category> (en); slug ngôn ngữ kia → 301; /chuyen-muc/, /category/ → /cat/ (worker.js).
// Mỗi bài: id cố định, topic (TOPICS), icon (icons.js), date, tools (slug công cụ liên quan), related (id bài liên quan);
// vi / en: slug, name, title, desc (≤ 170), h1, lead, secs [{ h, p[], ul[], ol[], code[] }], app (làm bằng tDesKit), faq [[hỏi, đáp]].

// Bài bổ sung ở articles-more.js (gộp vào ARTICLES ở cuối tệp này). Tiêu đề ≤ 70 ký tự.
import { MORE_ARTICLES } from './articles-more.js';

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
  { id: 'tv', slug: { vi: 'man-hinh-tv', en: 'tv-screens' }, icon: 'monitor-play',
    vi: ['Màn hình TV', 'Màn hình chờ, thực đơn, sự kiện trên Android TV / Google TV, chiếu màn hình máy tính lên TV.'],
    en: ['TV screens', 'Idle screens, menus and events on Android TV / Google TV, casting your computer screen to a TV.'] },
];

export const ARTICLE_HUB = {
  icon: 'book-open', path: { vi: '/blog', en: '/en/blog' },
  vi: { name: 'Bài viết hướng dẫn', title: 'Hướng dẫn điều khiển từ xa, trình chiếu, màn hình TV | tDesKit',
    desc: 'Bài viết hướng dẫn dễ hiểu: điều khiển máy tính trong LAN không cần Internet, khi màn hình khoá, gửi tệp giữa hai máy, trình chiếu cho nhiều người, quay màn hình 9:16, điều khiển an toàn qua VPN.',
    h1: 'Bài viết hướng dẫn tDesKit', lead: 'Hướng dẫn từng bước cho văn phòng, phòng lab, trường học và gia đình – điều khiển máy khác, trình chiếu, gửi tệp và quay màn hình bằng tDesKit.',
    read: 'Đọc bài', upd: 'Cập nhật', tldr: 'Trả lời nhanh', toc: 'Nội dung bài', appH: 'Làm nhanh bằng tDesKit', relH: 'Bài viết liên quan', toolsRel: 'Công cụ liên quan', allH: 'Tất cả bài viết',
    cats: 'Chuyên mục', others: 'Chuyên mục khác', topicTitle: '{t} – bài viết hướng dẫn | tDesKit' },
  en: { name: 'Guides', title: 'Remote desktop, presenting and TV screen guides | tDesKit',
    desc: 'Plain-language guides: control computers on a LAN without Internet, at the lock screen, send files between two PCs, present to many viewers, record 9:16 video, safe remote access over VPN.',
    h1: 'tDesKit guides', lead: 'Step-by-step guides for offices, labs, schools and homes – control other computers, present, send files and record your screen with tDesKit.',
    read: 'Read', upd: 'Updated', tldr: 'Quick answer', toc: 'In this guide', appH: 'Do it faster with tDesKit', relH: 'Related guides', toolsRel: 'Related tools', allH: 'All guides',
    cats: 'Categories', others: 'Other categories', topicTitle: '{t} – guides | tDesKit' },
};

const D = '2026-12-22';
const D2 = '2026-12-24';
const D3 = '2026-12-25';

export const ARTICLES = [
  {
    id: 'lan', topic: 'dieu-khien', icon: 'screen-share', date: D, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['khoa', 'internet', 'vpn', 'tiengviet'],
    vi: {
      slug: 'dieu-khien-may-tinh-trong-lan-khong-can-internet', name: 'Điều khiển máy tính trong LAN không cần Internet',
      title: 'Điều khiển máy tính trong LAN không cần Internet | tDesKit',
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
      title: 'Control another computer on a LAN without Internet | tDesKit',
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
      title: 'Điều khiển máy tính từ xa khi màn hình đang khoá | tDesKit',
      desc: 'Vì sao phần mềm thường không thấy màn hình khoá / UAC, và cách dùng chế độ dịch vụ Windows của tDesKit để điều khiển cả khi khoá, đăng nhập, gửi Ctrl+Alt+Del.',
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
      title: 'Remote control a locked or restarted computer | tDesKit',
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
    id: 'tep', topic: 'chia-se', icon: 'folder-open', date: D2, tools: [], related: ['quanlytep', 'lan', 'trinhchieu', 'teplon'],
    vi: {
      slug: 'gui-tep-giua-hai-may-tinh-trong-lan', name: 'Gửi tệp giữa hai máy tính trong LAN',
      title: 'Gửi tệp giữa hai máy tính trong LAN, không cần USB | tDesKit',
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
      title: 'Send files between two computers on a LAN, no USB | tDesKit',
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
      title: 'Trình chiếu màn hình cho nhiều người trong LAN | tDesKit',
      desc: 'Chia sẻ màn hình cho cả phòng họp, lớp học xem trên máy của họ qua mạng nội bộ: mã tham gia 6 số, không tài khoản, không Internet, một bộ mã hoá cho mọi người.',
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
      title: 'Present your screen to many viewers on a LAN | tDesKit',
      desc: 'Share your screen with a whole meeting room or class on their own computers over the LAN: 6-digit join code, no account, no Internet, one encoder for all viewers.',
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
      title: 'Quay màn hình khung dọc 9:16 cho TikTok, Shorts | tDesKit',
      desc: 'Quay một vùng màn hình chính xác từng pixel rồi xuất khung 9:16 / 1:1 cho TikTok, YouTube Shorts, Reels – vừa khung hoặc lấp đầy, không méo, MP4 H.264.',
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
      title: 'Record your screen in 9:16 for TikTok and Shorts | tDesKit',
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
    id: 'vpn', topic: 'an-toan', icon: 'lock-keyhole', date: D, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['internet', 'lan', 'khoa', 'congrdp'],
    vi: {
      slug: 'dieu-khien-may-tinh-tu-xa-an-toan-qua-vpn', name: 'Điều khiển từ xa an toàn qua VPN',
      title: 'Điều khiển máy tính từ xa an toàn qua VPN | tDesKit',
      desc: 'Điều khiển máy ở nhà, chi nhánh qua VPN bằng địa chỉ IP: không mở cổng router, có mật khẩu và mã xác minh, mã hóa đầu cuối thêm một lớp bên trong VPN.',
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
      title: 'Secure remote desktop over VPN, no open ports | tDesKit',
      desc: 'Reach a home or branch computer over VPN by IP address: no port forwarding, password and verification code, end-to-end encryption inside the VPN.',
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
    id: 'internet', topic: 'dieu-khien', icon: 'globe', date: D2, tools: ['tinh-bang-thong-dieu-khien-tu-xa'], related: ['lan', 'vpn', 'rdp', 'lamtainha'],
    vi: {
      slug: 'dieu-khien-may-tinh-o-noi-khac-qua-internet-bang-id', name: 'Điều khiển máy ở nơi khác qua Internet bằng ID',
      title: 'Điều khiển máy tính qua Internet bằng ID, không VPN | tDesKit',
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
      title: 'Control a computer over the Internet by ID, no VPN | tDesKit',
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
    id: 'rdp', topic: 'dieu-khien', icon: 'monitor-up', date: D2, tools: [], related: ['khoa', 'internet', 'winhome'],
    vi: {
      slug: 'remote-desktop-thu-nho-bi-den-man-hinh-dung-hinh', name: 'Remote Desktop thu nhỏ thì bị đứng hình / màn đen',
      title: 'Remote Desktop thu nhỏ bị đứng hình, màn đen: cách sửa | tDesKit',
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
      title: 'Minimized Remote Desktop freezes the screen: the fix | tDesKit',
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
    id: 'quanlytep', topic: 'chia-se', icon: 'folder-open', date: D2, tools: [], related: ['tep', 'internet', 'teplon', 'khongxoatuxa'],
    vi: {
      slug: 'quan-ly-tep-hai-cot-gui-thu-muc-giua-hai-may', name: 'Quản lý tệp hai cột: gửi cả thư mục giữa hai máy',
      title: 'Gửi cả thư mục giữa hai máy bằng cửa sổ tệp hai cột | tDesKit',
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
      title: 'Send whole folders with a two-pane file manager | tDesKit',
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
  {
    "id": "idmay",
    "topic": "dieu-khien",
    "icon": "key-round",
    "date": D3,
    "tools": [],
    "related": [
      "lan",
      "maxacminh",
      "internet", "khongtaikhoan"],
    "vi": {
      "slug": "id-may-9-so-la-gi-alias-ma-xac-minh",
      "name": "ID máy 9 số, alias và mã xác minh",
      "title": "ID máy 9 số, alias và mã xác minh là gì? | tDesKit",
      "desc": "ID máy 9 số của tDesKit sinh từ khoá mã hóa riêng, không lấy từ MAC hay tên máy. Cách đặt alias dễ nhớ, xem mã xác minh và tạo ID mới khi cần.",
      "h1": "ID máy 9 số, alias và mã xác minh trong tDesKit",
      "lead": "Mỗi máy cài tDesKit có một ID 9 chữ số (ví dụ 432 374 671) để người khác gõ kết nối. Bài này giải thích ID lấy từ đâu, alias dùng làm gì và khi nào cần tạo ID mới.",
      "secs": [
        {
          "h": "ID máy lấy từ đâu?",
          "p": [
            "ID tính từ khoá mã hóa riêng của máy, sinh ngẫu nhiên lần đầu chạy tDesKit. ID không lấy từ địa chỉ MAC, số sê-ri hay tên máy nên không ai tra ngược ra thông tin máy bạn được. Gõ ID để kết nối là cách an toàn nhất: tDesKit tự kiểm máy trả lời đúng là máy giữ khoá của ID đó."
          ]
        },
        {
          "h": "Alias – tên dễ nhớ để gõ",
          "ol": [
            "Mở tRemote, bấm nút bút chì cạnh dòng Tên · alias.",
            "Đặt tên hiển thị (VD \"Máy kế toán\") và alias (VD pc-ketoan: chữ a-z, số, dấu gạch ngang, 3–32 ký tự).",
            "Máy khác trong mạng gõ pc-ketoan thay cho ID. Alias chỉ để dễ nhớ – lần đầu kết nối bằng alias app vẫn hỏi xác minh."
          ]
        },
        {
          "h": "Mã xác minh",
          "p": [
            "Cạnh ID là mã xác minh đầy đủ dạng ABCD-EFGH-JKLM-NPQR. Khi kết nối bằng địa chỉ IP hoặc alias lần đầu, so mã này với màn hình máy kia rồi mới bấm Có."
          ]
        },
        {
          "h": "Khi nào cần ID mới?",
          "ul": [
            "Chép thư mục dữ liệu (bản portable) sang máy khác: hai máy trùng ID – tDesKit phát hiện và hỏi tạo ID mới.",
            "Muốn đổi ID vì đã chia sẻ quá rộng: dòng lệnh tDesKit-cli --new-id.",
            "Đổi ID thì những người đã lưu máy bạn cần dùng ID mới."
          ]
        }
      ],
      "app": "tDesKit: ID 9 số từ khoá riêng của máy, alias dễ gõ, mã xác minh chống giả mạo – không tài khoản.",
      "faq": [
        [
          "ID có đổi khi cài lại Windows không?",
          "Có, nếu xoá thư mục dữ liệu của tDesKit. Giữ thư mục dữ liệu (hoặc bản portable) thì ID giữ nguyên."
        ],
        [
          "Hai máy đặt trùng alias thì sao?",
          "Tìm thấy nhiều máy cùng alias, app liệt kê và đề nghị kết nối bằng ID hoặc địa chỉ IP."
        ]
      ]
    },
    "en": {
      "slug": "9-digit-computer-id-alias-verification-code",
      "name": "9-digit computer ID, alias and verification code",
      "title": "What is the 9-digit computer ID? Alias and codes | tDesKit",
      "desc": "tDesKit’s 9-digit ID comes from the computer’s own encryption key, not its MAC address or name. Set an alias, check the verification code, get a new ID.",
      "h1": "9-digit computer ID, alias and verification code in tDesKit",
      "lead": "Every computer running tDesKit has a 9-digit ID (e.g. 432 374 671) that others type to connect. Here is where the ID comes from, what the alias is for and when to create a new ID.",
      "secs": [
        {
          "h": "Where does the ID come from?",
          "p": [
            "The ID is derived from the computer’s own encryption key, generated randomly the first time tDesKit runs. It is not taken from the MAC address, serial number or computer name, so nobody can trace it back to your machine. Typing the ID is the safest way to connect: tDesKit checks that the answering computer really holds that ID’s key."
          ]
        },
        {
          "h": "Alias – an easy name to type",
          "ol": [
            "Open tRemote and click the pencil next to Name · alias.",
            "Set a display name (e.g. \"Accounting PC\") and an alias (e.g. pc-accounting: a-z, digits, hyphen, 3–32 characters).",
            "Others on the network type pc-accounting instead of the ID. The alias is only a convenience – the first connection by alias still asks you to verify."
          ]
        },
        {
          "h": "Verification code",
          "p": [
            "Next to the ID is the full verification code, like ABCD-EFGH-JKLM-NPQR. When connecting by IP address or alias for the first time, compare it with the other screen before clicking Yes."
          ]
        },
        {
          "h": "When do you need a new ID?",
          "ul": [
            "You copied the data folder (portable version) to another computer: both have the same ID – tDesKit notices and offers a new one.",
            "You shared the ID too widely: run tDesKit-cli --new-id.",
            "After a new ID, people who saved your computer need the new one."
          ]
        }
      ],
      "app": "tDesKit: a 9-digit ID from the computer’s own key, easy aliases, a verification code against impersonation – no account.",
      "faq": [
        [
          "Does the ID change after reinstalling Windows?",
          "Yes, if tDesKit’s data folder is deleted. Keep the data folder (or the portable copy) and the ID stays."
        ],
        [
          "Two computers with the same alias?",
          "If several match, tDesKit lists them and asks you to connect by ID or IP address."
        ]
      ]
    }
  },
  {
    "id": "khongnguoitruc",
    "topic": "dieu-khien",
    "icon": "server",
    "date": D3,
    "tools": [],
    "related": [
      "khoa",
      "matkhau",
      "internet",
      "maykhongngu"
    ],
    "vi": {
      "slug": "truy-cap-khong-nguoi-truc-mat-khau-co-dinh",
      "name": "Truy cập máy không người trực bằng mật khẩu cố định",
      "title": "Truy cập máy tính không người trực an toàn | tDesKit",
      "desc": "Điều khiển máy chủ, máy build, máy ở chi nhánh không cần ai bấm Chấp nhận: đặt mật khẩu cố định, bật truy cập không người trực, nhớ mật khẩu đã mã hóa ở máy điều khiển.",
      "h1": "Truy cập máy không người trực bằng mật khẩu cố định",
      "lead": "Máy chủ, máy build hay máy ở chi nhánh thường không có ai ngồi để bấm Chấp nhận. tDesKit cho phép vào thẳng bằng một mật khẩu cố định do chủ máy đặt – vẫn có dải báo đang bị điều khiển và ngắt được bất cứ lúc nào.",
      "secs": [
        {
          "h": "Bật trên máy cần điều khiển",
          "ol": [
            "Mở tRemote, tích Nhận kết nối.",
            "Bấm Đặt mật khẩu cố định… – ít nhất 10 ký tự, nên dài và khó đoán.",
            "Tích Truy cập không người trực. Ai có mật khẩu cố định là vào thẳng, không cần bấm Chấp nhận."
          ]
        },
        {
          "h": "Mật khẩu được lưu thế nào?",
          "p": [
            "Máy được điều khiển chỉ lưu mật khẩu dạng đã băm (PBKDF2) và mã hóa bằng khoá của máy – không xem lại được. Ở máy điều khiển, tuỳ chọn Nhớ mật khẩu cố định lưu mật khẩu đã mã hóa bằng khoá riêng của máy đó: chép thư mục dữ liệu sang máy khác cũng không mở được."
          ]
        },
        {
          "h": "Máy khoá màn hình, vừa khởi động lại",
          "p": [
            "Mật khẩu cố định của ứng dụng thường chỉ dùng khi đã có người đăng nhập. Muốn vào cả màn hình khoá, màn hình đăng nhập và sau khi khởi động lại, cài thêm Chế độ dịch vụ Windows (cần quyền quản trị)."
          ]
        },
        {
          "h": "Giữ an toàn",
          "ul": [
            "Chỉ bật trên máy của bạn, giữ kín mật khẩu, đổi khi có người nghỉ việc.",
            "Sai mật khẩu 5 lần, địa chỉ đó bị khoá 1 phút, lần sau lâu hơn.",
            "Muốn tạm khoá: bỏ tích Truy cập không người trực."
          ]
        }
      ],
      "app": "tDesKit: truy cập không người trực bằng mật khẩu cố định ≥ 10 ký tự, lưu đã băm và mã hóa, khoá dò mật khẩu, dải báo luôn hiện.",
      "faq": [
        [
          "Có cần mở máy chủ suốt?",
          "Máy phải bật và tDesKit (hoặc dịch vụ Windows) đang chạy. Dùng chế độ dịch vụ để tự chạy sau khởi động lại."
        ],
        [
          "Điều khiển qua Internet được không?",
          "Được – bật thêm Cho phép kết nối qua Internet bằng ID."
        ]
      ]
    },
    "en": {
      "slug": "unattended-access-with-a-fixed-password",
      "name": "Unattended access with a fixed password",
      "title": "Unattended remote access with a fixed password | tDesKit",
      "desc": "Control servers, build machines and branch PCs with nobody there to click Accept: set a fixed password, turn on unattended access, remember it encrypted on your computer.",
      "h1": "Unattended access with a fixed password",
      "lead": "Servers, build machines and branch PCs often have nobody to click Accept. tDesKit lets you connect directly with a fixed password the owner sets – the \"being controlled\" banner still shows and the session can be ended at any time.",
      "secs": [
        {
          "h": "Turn it on on the computer to control",
          "ol": [
            "Open tRemote and tick Accept connections.",
            "Click Set fixed password… – at least 10 characters, long and hard to guess.",
            "Tick Unattended access. Anyone with the fixed password connects directly, without Accept."
          ]
        },
        {
          "h": "How is the password stored?",
          "p": [
            "The controlled computer only stores the password hashed (PBKDF2) and encrypted with its own key – it cannot be read back. On the controlling computer, Remember fixed password keeps it encrypted with that computer’s own key: copying the data folder elsewhere does not unlock it."
          ]
        },
        {
          "h": "Locked screen, just restarted",
          "p": [
            "An app-level fixed password works once someone is signed in. To reach the lock screen, sign-in screen and a freshly restarted PC, also install Windows service mode (admin rights)."
          ]
        },
        {
          "h": "Stay safe",
          "ul": [
            "Only enable it on your own computers, keep the password private, change it when staff leave.",
            "5 wrong passwords block that address for 1 minute, longer the next time.",
            "To pause it, untick Unattended access."
          ]
        }
      ],
      "app": "tDesKit: unattended access with a ≥ 10-character fixed password, stored hashed and encrypted, password-guessing lockout, always-visible banner.",
      "faq": [
        [
          "Must the computer stay on?",
          "Yes, with tDesKit (or the Windows service) running. Service mode starts it again after a restart."
        ],
        [
          "Over the Internet?",
          "Yes – also turn on Allow connections over the Internet by ID."
        ]
      ]
    }
  },
  {
    "id": "nhieumanhinh",
    "topic": "dieu-khien",
    "icon": "monitor",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "lan",
      "chatluong"
    ],
    "vi": {
      "slug": "dieu-khien-may-tinh-nhieu-man-hinh",
      "name": "Điều khiển máy tính có nhiều màn hình",
      "title": "Điều khiển từ xa máy tính có nhiều màn hình | tDesKit",
      "desc": "Máy kia có 2–3 màn hình? Chọn từng màn hình trong cửa sổ phiên, xem vừa cửa sổ hoặc 1:1 nét chữ, toàn màn hình Ctrl+Alt+Enter, màn hình DPI khác nhau vẫn đúng toạ độ.",
      "h1": "Điều khiển máy tính có nhiều màn hình",
      "lead": "Máy văn phòng, máy lập trình thường có hai, ba màn hình. Trong phiên tDesKit bạn chọn xem màn hình nào, phóng 1:1 để đọc chữ nhỏ và điều khiển đúng vị trí kể cả khi các màn hình có tỉ lệ phóng to khác nhau.",
      "secs": [
        {
          "h": "Chọn màn hình",
          "ol": [
            "Kết nối tới máy kia bằng tRemote.",
            "Trên thanh phiên, ô màn hình liệt kê từng màn hình của máy kia (hiện khi có từ 2 màn hình).",
            "Chọn màn hình cần xem – hình chuyển ngay, không cần kết nối lại."
          ]
        },
        {
          "h": "Vừa cửa sổ, 1:1 và toàn màn hình",
          "ul": [
            "Vừa cửa sổ: thấy cả màn hình máy kia trong cửa sổ của bạn.",
            "1:1: mỗi điểm ảnh máy kia đúng một điểm ảnh màn hình bạn – đọc code, bảng tính rõ nhất.",
            "Toàn màn hình: Ctrl+Alt+Enter để bật / tắt."
          ]
        },
        {
          "h": "DPI khác nhau, toạ độ vẫn đúng",
          "p": [
            "tDesKit đọc vị trí và tỉ lệ phóng to (DPI) của từng màn hình, chụp theo pixel thật và gửi chuột theo toạ độ của cả màn hình ảo – màn hình đặt bên trái hay phía trên màn hình chính vẫn bấm đúng chỗ."
          ]
        },
        {
          "h": "Mẹo",
          "ul": [
            "Chọn chất lượng Nét chữ khi LAN có dây để đọc chữ nhỏ.",
            "Màn hình lớn (2K, 4K) tốn băng thông hơn – dùng công cụ Tính băng thông để ước lượng."
          ]
        }
      ],
      "app": "tDesKit: chọn từng màn hình máy kia, 1:1 nét chữ, toàn màn hình, nhận biết DPI từng màn hình.",
      "faq": [
        [
          "Xem tất cả màn hình cùng lúc được không?",
          "Bản hiện tại xem từng màn hình một và chuyển nhanh trong ô màn hình."
        ],
        [
          "Mở nhiều máy cùng lúc?",
          "Được – mỗi máy một cửa sổ phiên riêng."
        ]
      ]
    },
    "en": {
      "slug": "remote-control-a-multi-monitor-computer",
      "name": "Remote control a multi-monitor computer",
      "title": "Remote control a computer with several monitors | tDesKit",
      "desc": "Other computer has 2–3 monitors? Pick each screen, fit to window or 1:1 for sharp text, full screen with Ctrl+Alt+Enter, correct clicks across mixed DPI.",
      "h1": "Remote control a multi-monitor computer",
      "lead": "Office and developer PCs often have two or three monitors. In a tDesKit session you pick which screen to view, zoom 1:1 for small text and click exactly where you mean, even when the monitors use different scaling.",
      "secs": [
        {
          "h": "Pick a screen",
          "ol": [
            "Connect to the other computer with tRemote.",
            "On the session bar, the screen box lists each of its monitors (shown when there are 2 or more).",
            "Pick one – the picture switches at once, no reconnect."
          ]
        },
        {
          "h": "Fit, 1:1 and full screen",
          "ul": [
            "Fit to window: the whole remote screen inside your window.",
            "1:1: one remote pixel per screen pixel – best for code and spreadsheets.",
            "Full screen: Ctrl+Alt+Enter toggles it."
          ]
        },
        {
          "h": "Mixed DPI, correct clicks",
          "p": [
            "tDesKit reads each monitor’s position and scaling (DPI), captures real pixels and sends mouse positions in virtual-desktop coordinates – monitors left of or above the main one still click in the right place."
          ]
        },
        {
          "h": "Tips",
          "ul": [
            "Pick Sharp text quality on a wired LAN for small fonts.",
            "Large screens (2K, 4K) use more bandwidth – estimate it with the bandwidth calculator."
          ]
        }
      ],
      "app": "tDesKit: pick each remote monitor, 1:1 sharp view, full screen, per-monitor DPI awareness.",
      "faq": [
        [
          "See all monitors at once?",
          "This version shows one monitor at a time with fast switching."
        ],
        [
          "Several computers at once?",
          "Yes – each computer gets its own session window."
        ]
      ]
    }
  },
  {
    "id": "tiengviet",
    "topic": "dieu-khien",
    "icon": "languages",
    "date": D3,
    "tools": [],
    "related": [
      "lan",
      "hotro", "clipboard"],
    "vi": {
      "slug": "go-tieng-viet-khi-dieu-khien-may-tinh-tu-xa",
      "name": "Gõ tiếng Việt khi điều khiển máy tính từ xa",
      "title": "Gõ tiếng Việt khi điều khiển từ xa không lỗi dấu | tDesKit",
      "desc": "Điều khiển từ xa hay bị mất dấu, nhảy chữ khi gõ tiếng Việt? Với tDesKit chỉ cần bật Unikey / EVKey trên máy bạn – chữ đã ghép dấu được gửi nguyên vẹn sang máy kia.",
      "h1": "Gõ tiếng Việt khi điều khiển máy tính từ xa",
      "lead": "Lỗi quen thuộc khi điều khiển từ xa: gõ \"Việt\" ra \"Vieejt\" hoặc dấu nhảy lung tung, vì hai bộ gõ ở hai máy cùng xử lý phím. tDesKit gửi chữ đã ghép dấu nên chỉ cần một bộ gõ – ở máy của bạn.",
      "secs": [
        {
          "h": "Cách gõ đúng",
          "ol": [
            "Bật Unikey, EVKey hoặc bộ gõ quen dùng trên máy điều khiển (máy bạn đang ngồi).",
            "Kết nối và bấm vào ô cần gõ trong cửa sổ phiên.",
            "Gõ bình thường – chữ đã có dấu được gửi sang máy kia nguyên vẹn. Không cần bật bộ gõ ở máy kia."
          ]
        },
        {
          "h": "Phím tắt vẫn là phím",
          "p": [
            "Các tổ hợp như Ctrl+C, Ctrl+V, Alt+Tab (trong cửa sổ phiên), F5 được gửi dạng phím. Chỉ các phím chữ được gửi dạng chữ – vì vậy phím tắt và gõ dấu không lẫn nhau."
          ]
        },
        {
          "h": "Không gõ được tiếng Việt?",
          "ul": [
            "tDesKit chạy bằng quyền quản trị thì Windows chặn Unikey / EVKey gửi chữ vào nó – đóng rồi mở tDesKit bình thường, hoặc chạy bộ gõ bằng quyền quản trị.",
            "Máy kia cũng bật bộ gõ kiểu Telex: tắt bớt một bên để tránh ghép dấu hai lần.",
            "Máy Linux được điều khiển nhận cả chữ ngoài bàn phím (tDesKit gán tạm mã phím trống)."
          ]
        }
      ],
      "app": "tDesKit: gửi chữ đã ghép dấu từ bộ gõ của máy điều khiển – tiếng Việt chuẩn, không cần bộ gõ ở máy kia.",
      "faq": [
        [
          "Gõ được tiếng Trung, Nhật không?",
          "Được – mọi chữ bộ gõ máy bạn tạo ra đều gửi dạng Unicode."
        ],
        [
          "Dán chữ dài thì sao?",
          "Dùng Gửi clipboard trên thanh phiên rồi Ctrl+V ở máy kia (khi phiên cho phép clipboard)."
        ]
      ]
    },
    "en": {
      "slug": "typing-accented-text-in-remote-desktop",
      "name": "Typing accented text in remote desktop",
      "title": "Type accented text in remote desktop correctly | tDesKit",
      "desc": "Remote desktop scrambling accents? Keep your input method (Unikey, EVKey, IME) on your own computer – tDesKit sends finished characters unchanged.",
      "h1": "Typing accented text in a remote session",
      "lead": "A classic remote-desktop problem: typing \"Việt\" gives \"Vieejt\" because input methods on both computers process the keys. tDesKit sends finished characters, so you only need one input method – on your own computer.",
      "secs": [
        {
          "h": "How to type correctly",
          "ol": [
            "Turn on Unikey, EVKey or your usual input method on the controlling computer.",
            "Connect and click into the field in the session window.",
            "Type normally – finished characters arrive unchanged. No input method needed on the other computer."
          ]
        },
        {
          "h": "Shortcuts stay shortcuts",
          "p": [
            "Combinations like Ctrl+C, Ctrl+V, Alt+Tab (inside the session window) and F5 are sent as keys. Only character keys are sent as text – so shortcuts and accents never mix."
          ]
        },
        {
          "h": "Still not working?",
          "ul": [
            "If tDesKit runs as administrator, Windows blocks Unikey / EVKey from typing into it – reopen tDesKit normally, or run the input method as administrator.",
            "Input method also on the other computer: turn one off to avoid double accents.",
            "A controlled Linux computer also receives characters missing from its keyboard layout (tDesKit maps spare key codes)."
          ]
        }
      ],
      "app": "tDesKit: sends finished text from your own input method – correct accents, no input method needed on the other side.",
      "faq": [
        [
          "Chinese, Japanese?",
          "Yes – anything your input method produces is sent as Unicode."
        ],
        [
          "Pasting long text?",
          "Use Send clipboard on the session bar, then Ctrl+V on the other side (when clipboard is allowed)."
        ]
      ]
    }
  },
  {
    "id": "hotro",
    "topic": "dieu-khien",
    "icon": "users",
    "date": D3,
    "tools": [],
    "related": [
      "internet",
      "tiengviet",
      "luadao",
      "nhieumay"
    ],
    "vi": {
      "slug": "ho-tro-may-tinh-tu-xa-cho-nguoi-than",
      "name": "Hỗ trợ máy tính từ xa cho người thân, đồng nghiệp",
      "title": "Hỗ trợ máy tính từ xa cho bố mẹ, người thân | tDesKit",
      "desc": "Hướng dẫn người thân gửi lời mời qua Zalo, bạn dán lời mời là vào máy – không tài khoản, mật khẩu một lần, người kia bấm Chấp nhận và ngắt được bất cứ lúc nào.",
      "h1": "Hỗ trợ máy tính từ xa cho người thân, đồng nghiệp",
      "lead": "Bố mẹ không in được, đồng nghiệp kẹt cài đặt phần mềm – vào máy họ sửa nhanh hơn hướng dẫn qua điện thoại. Với tDesKit chỉ cần một tin nhắn lời mời, không tài khoản, không đọc số cho nhau.",
      "secs": [
        {
          "h": "Người cần hỗ trợ làm",
          "ol": [
            "Tải tDesKit (bản portable, giải nén là chạy), mở tRemote, tích Nhận kết nối.",
            "Bấm Sao chép lời mời, dán vào Zalo / Messenger / email gửi bạn. Lời mời có tên máy, ID, mật khẩu một lần và link tải.",
            "Khi bạn kết nối, bấm Chấp nhận."
          ]
        },
        {
          "h": "Bạn làm",
          "ol": [
            "Sao chép cả tin nhắn lời mời.",
            "Mở tDesKit › tRemote, bấm Dán lời mời – ID và mật khẩu tự điền.",
            "Bấm Kết nối. Khác mạng thì người kia cần bật thêm Cho phép kết nối qua Internet bằng ID."
          ]
        },
        {
          "h": "Người được hỗ trợ luôn nắm quyền",
          "ul": [
            "Mật khẩu một lần, bấm Đổi là mật khẩu cũ hết tác dụng.",
            "Dải báo luôn nổi trên màn hình khi có người điều khiển, có nút Ngắt.",
            "Có thể cho chỉ xem, tắt quyền điều khiển giữa chừng.",
            "Không trả lời trong 55 giây thì tự từ chối."
          ]
        },
        {
          "h": "Mẹo hỗ trợ nhanh",
          "ul": [
            "Bật Unikey trên máy bạn để gõ tiếng Việt vào máy kia.",
            "Dùng Tệp để gửi bộ cài, tài liệu sang máy kia.",
            "Xong việc bấm Ngắt và nhắc người kia bỏ tích Nhận kết nối."
          ]
        }
      ],
      "app": "tDesKit: lời mời một chạm qua Zalo, mật khẩu một lần, người được hỗ trợ bấm Chấp nhận và ngắt bất cứ lúc nào.",
      "faq": [
        [
          "Người lớn tuổi có tự làm được không?",
          "Chỉ cần mở app, tích một ô và bấm Sao chép lời mời – có thể hướng dẫn qua điện thoại trong một phút."
        ],
        [
          "Có mất phí không?",
          "Không tài khoản, không thuê bao để kết nối."
        ]
      ]
    },
    "en": {
      "slug": "remote-support-for-family-and-colleagues",
      "name": "Remote support for family and colleagues",
      "title": "Help family with their computer remotely | tDesKit",
      "desc": "They send an invitation by chat, you paste it and connect – no account, a one-time password, they click Accept and can end the session at any time.",
      "h1": "Remote support for family and colleagues",
      "lead": "Parents can’t print, a colleague is stuck installing software – fixing it on their computer is faster than explaining by phone. With tDesKit one invitation message is enough: no account, no reading numbers aloud.",
      "secs": [
        {
          "h": "The person who needs help",
          "ol": [
            "Download tDesKit (portable, unzip and run), open tRemote, tick Accept connections.",
            "Click Copy invitation and paste it into a chat or email to you. It contains the computer name, ID, one-time password and a download link.",
            "When you connect, click Accept."
          ]
        },
        {
          "h": "You",
          "ol": [
            "Copy the whole invitation message.",
            "Open tDesKit › tRemote and click Paste invitation – ID and password fill in.",
            "Click Connect. On different networks, they also turn on Allow connections over the Internet by ID."
          ]
        },
        {
          "h": "They stay in control",
          "ul": [
            "One-time password – click Change and the old one stops working.",
            "An always-on-top banner shows while someone is connected, with an End button.",
            "They can allow view-only or revoke control mid-session.",
            "No answer within 55 seconds means Deny."
          ]
        },
        {
          "h": "Faster support",
          "ul": [
            "Use your own input method to type into their computer.",
            "Use Files to send installers and documents.",
            "End the session when done and remind them to untick Accept connections."
          ]
        }
      ],
      "app": "tDesKit: one-tap invitations by chat, one-time passwords, Accept / End always with the person being helped.",
      "faq": [
        [
          "Can older people manage it?",
          "They open the app, tick one box and click Copy invitation – easy to guide by phone in a minute."
        ],
        [
          "Any fees?",
          "No account and no subscription to connect."
        ]
      ]
    }
  },
  {
    "id": "linux",
    "topic": "dieu-khien",
    "icon": "laptop",
    "date": D3,
    "tools": [],
    "related": [
      "cli",
      "lan"
    ],
    "vi": {
      "slug": "dieu-khien-may-linux-ubuntu-raspberry-pi-tu-xa",
      "name": "Điều khiển máy Linux, Ubuntu, Raspberry Pi từ xa",
      "title": "Điều khiển máy Linux, Raspberry Pi từ xa | tDesKit",
      "desc": "Điều khiển máy Ubuntu / Debian (phiên X11) bằng tDesKit, cài thư viện cần thiết, dùng tDesKit-cli trên Raspberry Pi ARM64 làm máy không giao diện, lưu ý Wayland.",
      "h1": "Điều khiển máy Linux, Ubuntu, Raspberry Pi từ xa",
      "lead": "tDesKit chạy trên Linux x86_64 cả hai vai: điều khiển máy khác hoặc cho máy khác điều khiển. Máy ARM như Raspberry Pi 4/5 dùng bản dòng lệnh tDesKit-cli.",
      "secs": [
        {
          "h": "Cài trên Ubuntu / Debian",
          "ol": [
            "Tải tDesKit-linux-x86_64.tar.gz ở trang phát hành, giải nén.",
            "Cài thư viện: sudo apt install libgtk2.0-0 ffmpeg libxtst6.",
            "Chạy ./tDesKit, mở tRemote, tích Nhận kết nối."
          ]
        },
        {
          "h": "Phiên X11, chưa hỗ trợ Wayland",
          "p": [
            "tDesKit chụp màn hình bằng X11 và giả lập phím chuột bằng XTest. Ubuntu mới mặc định Wayland – ở màn hình đăng nhập chọn \"Ubuntu on Xorg\". Đang ở Wayland thì tDesKit báo rõ chưa hỗ trợ."
          ]
        },
        {
          "h": "Raspberry Pi, máy ARM",
          "ul": [
            "Bản tDesKit-cli-linux-arm64 chạy được trên Raspberry Pi 4/5, mini PC ARM.",
            "Làm máy được điều khiển: tDesKit-cli --host --password <mật khẩu> (cần phiên đồ hoạ X11 đang chạy).",
            "Quay màn hình bằng dòng lệnh: tDesKit-cli --record-screen video.mp4 --seconds 30."
          ]
        },
        {
          "h": "Gõ chữ trên Linux",
          "p": [
            "Máy Linux được điều khiển nhận cả chữ không có trên bàn phím (tiếng Việt, ký hiệu): tDesKit gán tạm vào mã phím trống rồi trả lại."
          ]
        }
      ],
      "app": "tDesKit: điều khiển máy Linux X11 bằng giao diện hoặc dòng lệnh, có bản ARM64 cho Raspberry Pi.",
      "faq": [
        [
          "Có bản .deb không?",
          "Hiện là bản .tar.gz giải nén là chạy."
        ],
        [
          "Điều khiển Windows từ Linux được không?",
          "Được – hai chiều Windows ↔ Linux đều dùng chung giao thức."
        ]
      ]
    },
    "en": {
      "slug": "remote-control-linux-ubuntu-raspberry-pi",
      "name": "Remote control Linux, Ubuntu and Raspberry Pi",
      "title": "Remote control Linux and Raspberry Pi on a LAN | tDesKit",
      "desc": "Control Ubuntu / Debian (X11 session) with tDesKit, install the needed libraries, run tDesKit-cli on a Raspberry Pi ARM64 as a headless host, and the Wayland caveat.",
      "h1": "Remote control Linux, Ubuntu and Raspberry Pi",
      "lead": "tDesKit runs on Linux x86_64 in both roles: control other computers or be controlled. ARM boards such as Raspberry Pi 4/5 use the command-line tDesKit-cli.",
      "secs": [
        {
          "h": "Install on Ubuntu / Debian",
          "ol": [
            "Download tDesKit-linux-x86_64.tar.gz from the releases page and unpack it.",
            "Install libraries: sudo apt install libgtk2.0-0 ffmpeg libxtst6.",
            "Run ./tDesKit, open tRemote, tick Accept connections."
          ]
        },
        {
          "h": "X11 sessions, not Wayland yet",
          "p": [
            "tDesKit captures the screen through X11 and injects input with XTest. Recent Ubuntu defaults to Wayland – choose \"Ubuntu on Xorg\" at the sign-in screen. Under Wayland tDesKit says clearly that it is not supported yet."
          ]
        },
        {
          "h": "Raspberry Pi and ARM",
          "ul": [
            "tDesKit-cli-linux-arm64 runs on Raspberry Pi 4/5 and ARM mini PCs.",
            "As a controlled computer: tDesKit-cli --host --password <password> (an X11 desktop session must be running).",
            "Command-line screen recording: tDesKit-cli --record-screen video.mp4 --seconds 30."
          ]
        },
        {
          "h": "Typing on Linux",
          "p": [
            "A controlled Linux computer also receives characters missing from its keyboard (accents, symbols): tDesKit temporarily maps them to spare key codes."
          ]
        }
      ],
      "app": "tDesKit: control Linux X11 computers from the GUI or the command line, with an ARM64 build for Raspberry Pi.",
      "faq": [
        [
          "Is there a .deb?",
          "Currently a .tar.gz you unpack and run."
        ],
        [
          "Control Windows from Linux?",
          "Yes – Windows ↔ Linux both ways use the same protocol."
        ]
      ]
    }
  },
  {
    "id": "cli",
    "topic": "dieu-khien",
    "icon": "file-text",
    "date": D3,
    "tools": [],
    "related": [
      "linux",
      "khongnguoitruc"
    ],
    "vi": {
      "slug": "dieu-khien-tu-xa-bang-dong-lenh-tdeskit-cli",
      "name": "Tự động hoá điều khiển từ xa bằng dòng lệnh",
      "title": "Điều khiển từ xa bằng dòng lệnh tDesKit-cli | tDesKit",
      "desc": "tDesKit-cli chạy không cần cửa sổ: biến máy build thành máy được điều khiển, gửi / lấy tệp, liệt kê thư mục, tìm máy trong mạng, quay màn hình theo lịch bằng script.",
      "h1": "Tự động hoá bằng dòng lệnh tDesKit-cli",
      "lead": "Quản trị viên và lập trình viên thường cần làm việc không có giao diện: máy build trong tủ rack, script chép log hằng đêm, quay màn hình kiểm thử. tDesKit-cli làm được cả.",
      "secs": [
        {
          "h": "Máy được điều khiển không giao diện",
          "p": [
            "tDesKit-cli --host --password <mật khẩu> [--fixed-password <mk cố định>] [--alias may-build]. Mật khẩu có thể lấy từ biến môi trường TDK_PASSWORD; không có thì app tạo mật khẩu một lần và in ra. Chỉ chạy khi bạn chủ động cho phép."
          ]
        },
        {
          "h": "Gửi, lấy tệp bằng script",
          "ul": [
            "Gửi: tDesKit-cli --connect 432374671 --password <mk> --send a.zip --send b.pdf (gửi được cả thư mục, --to chọn thư mục đích).",
            "Lấy: --get \"C:\\Users\\Public\\log.txt\" --into D:\\logs.",
            "Xem thư mục máy kia: --ls \"C:\\Users\\Public\"."
          ]
        },
        {
          "h": "Tìm máy, kiểm tra",
          "ul": [
            "tDesKit-cli --discover liệt kê máy tDesKit trong mạng.",
            "tDesKit-cli --id in ID máy này; --screens in màn hình và trạng thái chụp.",
            "tDesKit-cli --selftest-crypto chạy kiểm thử mã hóa theo vector chuẩn RFC."
          ]
        },
        {
          "h": "Quay màn hình theo lịch",
          "p": [
            "tDesKit-cli --record-screen video.mp4 --region 0,0,1920,1080 --canvas 1080x1920 --fit fill --seconds 30 – ghép với Task Scheduler / cron để quay tự động."
          ]
        }
      ],
      "app": "tDesKit-cli: máy không giao diện, gửi / lấy tệp, tìm máy, quay màn hình – dùng được trong script và lịch chạy.",
      "faq": [
        [
          "Có chạy trên Linux không?",
          "Có – x86_64 và ARM64."
        ],
        [
          "Kết nối bằng ID có cần --fp không?",
          "Không – gõ ID là tự xác minh. Kết nối bằng IP thì thêm --fp <mã xác minh>."
        ]
      ]
    },
    "en": {
      "slug": "remote-control-from-the-command-line-tdeskit-cli",
      "name": "Automate remote control from the command line",
      "title": "Remote control from the command line | tDesKit",
      "desc": "tDesKit-cli runs without a window: turn a build machine into a controlled host, send / fetch files, list folders, find computers and record the screen from scripts.",
      "h1": "Automate with the tDesKit-cli command line",
      "lead": "Admins and developers often work without a GUI: build machines in a rack, nightly log collection, recorded test runs. tDesKit-cli handles all of it.",
      "secs": [
        {
          "h": "Headless controlled computer",
          "p": [
            "tDesKit-cli --host --password <password> [--fixed-password <fixed>] [--alias build-box]. The password can come from the TDK_PASSWORD environment variable; otherwise a one-time password is generated and printed. Only run it when you mean to allow access."
          ]
        },
        {
          "h": "Scripted file transfer",
          "ul": [
            "Send: tDesKit-cli --connect 432374671 --password <pw> --send a.zip --send b.pdf (folders too, --to picks the target folder).",
            "Fetch: --get \"C:\\Users\\Public\\log.txt\" --into D:\\logs.",
            "List a remote folder: --ls \"C:\\Users\\Public\"."
          ]
        },
        {
          "h": "Discover and check",
          "ul": [
            "tDesKit-cli --discover lists tDesKit computers on the network.",
            "tDesKit-cli --id prints this computer’s ID; --screens prints monitors and capture state.",
            "tDesKit-cli --selftest-crypto runs the encryption tests against RFC vectors."
          ]
        },
        {
          "h": "Scheduled screen recording",
          "p": [
            "tDesKit-cli --record-screen video.mp4 --region 0,0,1920,1080 --canvas 1080x1920 --fit fill --seconds 30 – combine with Task Scheduler / cron."
          ]
        }
      ],
      "app": "tDesKit-cli: headless host, file transfer, discovery, screen recording – ready for scripts and schedules.",
      "faq": [
        [
          "Linux too?",
          "Yes – x86_64 and ARM64."
        ],
        [
          "Do I need --fp when connecting by ID?",
          "No – the ID verifies itself. When connecting by IP, add --fp <verification code>."
        ]
      ]
    }
  },
  {
    "id": "chatluong",
    "topic": "dieu-khien",
    "icon": "gauge",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "nhieumanhinh",
      "loiketnoi"
    ],
    "vi": {
      "slug": "dieu-khien-tu-xa-bi-giat-lag-cach-khac-phuc",
      "name": "Điều khiển từ xa bị giật, lag – cách khắc phục",
      "title": "Điều khiển từ xa bị giật, lag: cách khắc phục | tDesKit",
      "desc": "Hình giật, trễ hay chữ mờ khi điều khiển từ xa? Chọn chất lượng Nhanh / Cân bằng / Nét chữ, xem độ trễ và Mbps trên thanh phiên, dùng dây mạng, ước lượng băng thông.",
      "h1": "Điều khiển từ xa bị giật, lag – cách khắc phục",
      "lead": "Độ mượt của phiên điều khiển phụ thuộc mạng, độ phân giải màn hình và chất lượng hình bạn chọn. tDesKit hiện số liệu ngay trên thanh phiên để biết chỗ nghẽn.",
      "secs": [
        {
          "h": "Đọc thanh phiên",
          "p": [
            "Thanh trên cửa sổ phiên ghi kiểu kết nối (LAN, P2P, máy chủ chuyển tiếp), độ trễ (ms), tốc độ (Mbps) và khung hình / giây. Độ trễ cao là do mạng; khung hình thấp mà tốc độ thấp là máy kia đang ít thay đổi hoặc bị giới hạn."
          ]
        },
        {
          "h": "Chọn chất lượng",
          "ul": [
            "Nhanh: Wi-Fi yếu, mạng di động – ít tốn băng thông nhất.",
            "Cân bằng: dùng hằng ngày.",
            "Nét chữ: LAN có dây, đọc code, bảng tính.",
            "Đổi được ngay trong phiên, không cần kết nối lại."
          ]
        },
        {
          "h": "Mạng tốt hơn",
          "ul": [
            "Cắm dây mạng thay Wi-Fi ở một hoặc cả hai đầu.",
            "Qua Internet: nối thẳng P2P nhanh hơn đi qua máy chủ chuyển tiếp.",
            "Thu nhỏ cửa sổ phiên hoặc chọn màn hình độ phân giải thấp hơn.",
            "Dùng công cụ Tính băng thông trên web để ước lượng trước."
          ]
        },
        {
          "h": "Máy kia không có hình",
          "p": [
            "Máy kia khoá màn hình, đang hiện UAC hoặc chạy trong phiên Remote Desktop bị thu nhỏ thì Windows không cho chụp – tDesKit báo lý do và tự thử lại mỗi 3 giây."
          ]
        }
      ],
      "app": "tDesKit: H.264 độ trễ thấp, ba mức chất lượng đổi ngay trong phiên, số liệu độ trễ / Mbps / FPS trên thanh phiên.",
      "faq": [
        [
          "Cần mạng bao nhiêu?",
          "Màn hình Full HD thường vài Mbps ở mức Cân bằng; dùng công cụ Tính băng thông để có con số theo màn hình và chất lượng của bạn."
        ],
        [
          "Có nghe được tiếng máy kia không?",
          "Bản hiện tại chỉ truyền hình, chưa truyền âm thanh."
        ]
      ]
    },
    "en": {
      "slug": "laggy-remote-desktop-how-to-fix",
      "name": "Laggy remote desktop – how to fix it",
      "title": "Laggy or blurry remote desktop: how to fix it | tDesKit",
      "desc": "Choppy picture, delay or blurry text? Choose Fast / Balanced / Sharp text, read latency and Mbps on the session bar, use a cable, estimate bandwidth.",
      "h1": "Laggy remote desktop – how to fix it",
      "lead": "How smooth a session feels depends on the network, the screen resolution and the quality you choose. tDesKit shows the numbers on the session bar so you can see the bottleneck.",
      "secs": [
        {
          "h": "Read the session bar",
          "p": [
            "The bar at the top of the session window shows the connection type (LAN, P2P, relay), latency (ms), speed (Mbps) and frames per second. High latency comes from the network; low FPS with low speed means little is changing or the link is limited."
          ]
        },
        {
          "h": "Choose a quality",
          "ul": [
            "Fast: weak Wi-Fi, mobile data – least bandwidth.",
            "Balanced: everyday use.",
            "Sharp text: wired LAN, code, spreadsheets.",
            "Switch during the session, no reconnect."
          ]
        },
        {
          "h": "Improve the network",
          "ul": [
            "Use a cable instead of Wi-Fi on one or both ends.",
            "Over the Internet, a direct P2P link is faster than the relay.",
            "Make the session window smaller or pick a lower-resolution monitor.",
            "Use the web bandwidth calculator to estimate first."
          ]
        },
        {
          "h": "No picture at all",
          "p": [
            "If the other computer is locked, shows UAC or runs in a minimized Remote Desktop session, Windows blocks capture – tDesKit tells you why and retries every 3 seconds."
          ]
        }
      ],
      "app": "tDesKit: low-latency H.264, three quality levels switchable mid-session, latency / Mbps / FPS on the session bar.",
      "faq": [
        [
          "How much bandwidth?",
          "Full HD usually needs a few Mbps at Balanced; the bandwidth calculator gives numbers for your screen and quality."
        ],
        [
          "Can I hear the other computer?",
          "This version streams video only, no audio yet."
        ]
      ]
    }
  },
  {
    "id": "loiketnoi",
    "topic": "dieu-khien",
    "icon": "circle-help",
    "date": D3,
    "tools": [],
    "related": [
      "tuonglua",
      "lan",
      "internet",
      "xemip"
    ],
    "vi": {
      "slug": "khong-ket-noi-duoc-phan-mem-dieu-khien-tu-xa",
      "name": "Không kết nối được máy kia – kiểm tra từng bước",
      "title": "Không kết nối được khi điều khiển từ xa: cách sửa | tDesKit",
      "desc": "Kiểm tra khi không kết nối được: Nhận kết nối, tường lửa, mạng Riêng / Công cộng, cùng dải mạng, sai mật khẩu, mã xác minh khác, khác mạng thì bật Internet.",
      "h1": "Không kết nối được máy kia – kiểm tra từng bước",
      "lead": "Phần lớn lỗi kết nối nằm ở vài chỗ quen thuộc. Làm lần lượt danh sách dưới đây, thường chỉ vài phút là xong.",
      "secs": [
        {
          "h": "1. Máy kia đã sẵn sàng chưa?",
          "ul": [
            "Đã mở tDesKit › tRemote và tích Nhận kết nối.",
            "Đang dùng chế độ dịch vụ Windows thì mật khẩu một lần tạm không dùng – dùng mật khẩu cố định."
          ]
        },
        {
          "h": "2. Tường lửa và loại mạng (Windows)",
          "ul": [
            "tRemote báo tường lửa có thể chặn thì bấm Mở tường lửa… (cần quyền quản trị).",
            "Mạng Windows đang là Công cộng thì đổi sang Riêng (Private).",
            "Đổi chỗ cài tDesKit thì bấm Mở tường lửa… lại – luật gắn với đường dẫn file chạy."
          ]
        },
        {
          "h": "3. Có cùng mạng không?",
          "ul": [
            "Tìm máy trong mạng chỉ thấy máy cùng mạng nội bộ / VPN.",
            "Thử kết nối thẳng bằng địa chỉ IP và ping địa chỉ đó.",
            "Khác mạng (nhà – công ty): bật Cho phép kết nối qua Internet bằng ID trên máy kia rồi gõ ID."
          ]
        },
        {
          "h": "4. Thông báo thường gặp",
          "ul": [
            "Sai mật khẩu: mật khẩu một lần đổi mỗi lần bấm Đổi; sai 5 lần bị khoá tạm 1 phút.",
            "Mã xác minh khác lần trước: khoá máy kia đã đổi (cài lại, tạo ID mới) hoặc có thể bị giả mạo – kiểm tra với người dùng máy kia.",
            "Máy kia chưa online qua Internet: chưa bật tuỳ chọn Internet hoặc chưa mở tDesKit / dịch vụ."
          ]
        }
      ],
      "app": "tDesKit: nút Mở tường lửa…, tự tìm máy từng card mạng, tự chuyển sang Internet khi gõ ID, thông báo lỗi rõ nguyên nhân.",
      "faq": [
        [
          "Có phải mở cổng router không?",
          "Không – trong LAN không cần, qua Internet dùng tuỳ chọn kết nối bằng ID."
        ],
        [
          "Máy dùng VPN có tìm thấy không?",
          "tDesKit gửi tìm máy riêng ra từng card mạng (LAN, Wi-Fi, VPN); không thấy thì nhập địa chỉ IP VPN."
        ]
      ]
    },
    "en": {
      "slug": "cannot-connect-remote-desktop-checklist",
      "name": "Cannot connect – a step-by-step checklist",
      "title": "Remote desktop cannot connect: a checklist | tDesKit",
      "desc": "Checklist when the connection fails: Accept connections, firewall, Private / Public network, same subnet, wrong password, changed code, Internet option.",
      "h1": "Cannot connect – a step-by-step checklist",
      "lead": "Most connection problems come down to a few usual suspects. Go through this list in order – it usually takes a few minutes.",
      "secs": [
        {
          "h": "1. Is the other computer ready?",
          "ul": [
            "tDesKit › tRemote is open with Accept connections ticked.",
            "With Windows service mode running, the one-time password is paused – use the fixed password."
          ]
        },
        {
          "h": "2. Firewall and network type (Windows)",
          "ul": [
            "If tRemote warns about the firewall, click Open firewall… (admin rights).",
            "If Windows treats the network as Public, switch it to Private.",
            "After moving tDesKit, click Open firewall… again – the rule is tied to the program path."
          ]
        },
        {
          "h": "3. Same network?",
          "ul": [
            "Find computers only sees machines on the same LAN / VPN.",
            "Try connecting directly by IP address and ping it.",
            "Different networks (home – office): turn on Allow connections over the Internet by ID on the other computer and type its ID."
          ]
        },
        {
          "h": "4. Common messages",
          "ul": [
            "Wrong password: the one-time password changes with every Change click; 5 mistakes lock it for a minute.",
            "Verification code changed: the other computer’s key changed (reinstall, new ID) or it may be an impersonator – check with its user.",
            "Not online over the Internet: the Internet option is off or tDesKit / the service is not running."
          ]
        }
      ],
      "app": "tDesKit: Open firewall… button, discovery on every network adapter, automatic Internet fallback by ID, clear error messages.",
      "faq": [
        [
          "Do I need port forwarding?",
          "No – not on a LAN, and over the Internet use the connect-by-ID option."
        ],
        [
          "Computers on a VPN?",
          "tDesKit sends discovery on each adapter (LAN, Wi-Fi, VPN); if not found, enter the VPN IP address."
        ]
      ]
    }
  },
  {
    "id": "tuonglua",
    "topic": "an-toan",
    "icon": "shield-alert",
    "date": D3,
    "tools": [],
    "related": [
      "loiketnoi",
      "lan"
    ],
    "vi": {
      "slug": "mo-tuong-lua-windows-cho-phan-mem-dieu-khien-tu-xa",
      "name": "Mở tường lửa Windows cho phần mềm điều khiển từ xa",
      "title": "Mở tường lửa Windows cho điều khiển từ xa | tDesKit",
      "desc": "Tường lửa Windows chặn kết nối đến? Nút Mở tường lửa… của tDesKit thêm luật chỉ cho mạng Riêng / Tên miền, đúng file chạy – không mở cổng ra Internet, không cần sửa tay.",
      "h1": "Mở tường lửa Windows cho phần mềm điều khiển từ xa",
      "lead": "Máy nhận kết nối cần cho phép kết nối đến qua tường lửa. Mở sai (mở hết cho mạng Công cộng, mở cổng trên router) là rủi ro. tDesKit làm đúng phạm vi bằng một nút.",
      "secs": [
        {
          "h": "Làm bằng một nút",
          "ol": [
            "Mở tRemote, tích Nhận kết nối.",
            "tDesKit kiểm luật tường lửa cho đúng file đang chạy; nếu có thể bị chặn sẽ hiện nút Mở tường lửa….",
            "Bấm nút, Windows hỏi quyền quản trị – bấm Có."
          ]
        },
        {
          "h": "tDesKit mở những gì?",
          "ul": [
            "TCP 47590 – nhận kết nối điều khiển.",
            "UDP 47591 – trả lời khi máy khác bấm Tìm máy trong mạng.",
            "Chỉ cho mạng Riêng / Tên miền, không cho mạng Công cộng (quán cà phê, sân bay).",
            "Gắn với đường dẫn file chạy của tDesKit."
          ]
        },
        {
          "h": "Mạng đang là Công cộng?",
          "p": [
            "Vào Cài đặt Windows › Mạng › thuộc tính mạng đang dùng, chọn Riêng (Private). Chỉ làm với mạng bạn tin cậy như mạng công ty, mạng nhà."
          ]
        },
        {
          "h": "Không mở cổng ra Internet",
          "p": [
            "Đừng chuyển tiếp cổng 47590 trên router. Cần điều khiển từ nơi khác thì bật Cho phép kết nối qua Internet bằng ID – máy tự nối đi ra, không mở cổng nào."
          ]
        }
      ],
      "app": "tDesKit: kiểm và mở tường lửa đúng file, đúng cổng, chỉ mạng Riêng / Tên miền – một nút, có hỏi quyền quản trị.",
      "faq": [
        [
          "Chế độ dịch vụ có tự mở tường lửa không?",
          "Có – cài dịch vụ thêm luật cho tDesKit-cli và gỡ dịch vụ thì xoá luật."
        ],
        [
          "Dùng phần mềm diệt virus có tường lửa riêng?",
          "Cho phép tDesKit trong tường lửa đó với cùng cổng TCP 47590, UDP 47591."
        ]
      ]
    },
    "en": {
      "slug": "open-windows-firewall-for-remote-desktop-software",
      "name": "Open Windows Firewall for remote desktop software",
      "title": "Open Windows Firewall for remote desktop safely | tDesKit",
      "desc": "Windows Firewall blocking incoming connections? tDesKit’s Open firewall… button adds rules only for Private / Domain networks and the exact program – no Internet ports.",
      "h1": "Open Windows Firewall for remote desktop software",
      "lead": "A computer that accepts connections must let them through the firewall. Opening too much (all Public networks, router port forwarding) is risky. tDesKit opens exactly what is needed with one button.",
      "secs": [
        {
          "h": "One button",
          "ol": [
            "Open tRemote and tick Accept connections.",
            "tDesKit checks the firewall rules for the exact program; if it may be blocked, an Open firewall… button appears.",
            "Click it; Windows asks for admin rights – click Yes."
          ]
        },
        {
          "h": "What does tDesKit open?",
          "ul": [
            "TCP 47590 – incoming control connections.",
            "UDP 47591 – answers when others click Find computers.",
            "Only Private / Domain networks, never Public ones (cafés, airports).",
            "Tied to tDesKit’s program path."
          ]
        },
        {
          "h": "Network set to Public?",
          "p": [
            "Go to Windows Settings › Network › properties of the current network and choose Private. Only for networks you trust, such as office or home."
          ]
        },
        {
          "h": "No Internet ports",
          "p": [
            "Do not forward port 47590 on your router. To reach the computer from elsewhere, turn on Allow connections over the Internet by ID – it connects outwards, no ports opened."
          ]
        }
      ],
      "app": "tDesKit: checks and opens the firewall for the exact program and ports, Private / Domain only – one button, with an admin prompt.",
      "faq": [
        [
          "Does service mode open the firewall too?",
          "Yes – installing the service adds rules for tDesKit-cli and uninstalling removes them."
        ],
        [
          "Antivirus with its own firewall?",
          "Allow tDesKit there with the same ports, TCP 47590 and UDP 47591."
        ]
      ]
    }
  },
  {
    "id": "maxacminh",
    "topic": "an-toan",
    "icon": "shield-check",
    "date": D3,
    "tools": [],
    "related": [
      "idmay",
      "matkhau"
    ],
    "vi": {
      "slug": "ma-xac-minh-may-chong-gia-mao-khi-dieu-khien-tu-xa",
      "name": "Mã xác minh máy – chống giả mạo khi điều khiển từ xa",
      "title": "Mã xác minh máy: chống giả mạo khi điều khiển từ xa | tDesKit",
      "desc": "Làm sao biết bạn đang kết nối đúng máy? tDesKit kiểm khoá máy kia bằng ID và mã xác minh, nhớ máy đã tin và cảnh báo khi khoá đổi – chống kẻ đứng giữa.",
      "h1": "Mã xác minh máy – chống giả mạo khi điều khiển từ xa",
      "lead": "Mã hóa chỉ an toàn khi bạn đang nói chuyện đúng máy. Nếu kẻ xấu chen giữa và giả làm máy kia, bạn sẽ gõ mật khẩu cho hắn. tDesKit kiểm danh tính máy bằng khoá mã hóa trước khi gửi bất cứ thứ gì.",
      "secs": [
        {
          "h": "Kết nối bằng ID – tự kiểm",
          "p": [
            "ID 9 số tính từ khoá của máy kia. Gõ ID để kết nối thì tDesKit kiểm máy trả lời có đúng khoá đó không; sai là dừng ngay. Không cần làm gì thêm – kể cả khi đi qua máy chủ chuyển tiếp, máy chủ cũng không giả được."
          ]
        },
        {
          "h": "Kết nối bằng IP hoặc alias lần đầu",
          "ol": [
            "App hiện ID và mã xác minh của máy kia (dạng ABCD-EFGH-JKLM-NPQR).",
            "So với màn hình máy kia (gọi điện, nhắn tin cho người dùng máy đó).",
            "Khớp thì bấm Có – máy được ghi vào danh sách máy đã tin."
          ]
        },
        {
          "h": "Cảnh báo khi khoá đổi",
          "p": [
            "Lần sau kết nối, tDesKit so khoá với lần trước. Khoá đổi (cài lại, tạo ID mới – hoặc bị giả mạo) thì app hỏi lại thay vì tự vào. Không chắc thì hỏi người dùng máy kia trước khi bấm Có."
          ]
        },
        {
          "h": "Mật khẩu không lộ",
          "p": [
            "Mật khẩu không gửi đi dạng chữ: hai máy chứng minh biết mật khẩu bằng HMAC trên bản ghi bắt tay đã mã hóa, nên kẻ nghe lén không lấy được mật khẩu."
          ]
        }
      ],
      "app": "tDesKit: ID gắn với khoá máy, mã xác minh 80 bit, danh sách máy đã tin, cảnh báo khi khoá đổi, mật khẩu không đi dạng chữ.",
      "faq": [
        [
          "Mã xác minh có bí mật không?",
          "Không – đó là dấu vân tay của khoá công khai, chia sẻ thoải mái. Bí mật là khoá riêng nằm trên máy."
        ],
        [
          "Xoá máy đã tin thế nào?",
          "Danh sách máy đã tin nằm trong tRemote; xoá máy khỏi danh sách thì lần sau app hỏi xác minh lại."
        ]
      ]
    },
    "en": {
      "slug": "computer-verification-code-against-impersonation",
      "name": "Verification codes against impersonation",
      "title": "Computer verification codes stop impersonation | tDesKit",
      "desc": "How do you know you reached the right computer? tDesKit checks the other key by ID and verification code, remembers trusted computers and warns when a key changes.",
      "h1": "Verification codes – stopping impersonation in remote control",
      "lead": "Encryption only protects you if you are talking to the right computer. If an attacker sits in the middle pretending to be it, you would type your password to them. tDesKit verifies the computer’s identity by its key before sending anything.",
      "secs": [
        {
          "h": "Connect by ID – self-verifying",
          "p": [
            "The 9-digit ID is derived from the other computer’s key. Connect by ID and tDesKit checks the answering computer holds that key; if not, it stops. Nothing else to do – even through the relay server, the server cannot impersonate it."
          ]
        },
        {
          "h": "First connection by IP or alias",
          "ol": [
            "tDesKit shows the other ID and verification code (like ABCD-EFGH-JKLM-NPQR).",
            "Compare with the other screen (call or message its user).",
            "If they match, click Yes – it is added to trusted computers."
          ]
        },
        {
          "h": "Warning when a key changes",
          "p": [
            "Next time, tDesKit compares the key with the previous one. If it changed (reinstall, new ID – or impersonation), it asks again instead of connecting. When unsure, check with the other user before clicking Yes."
          ]
        },
        {
          "h": "Passwords never travel in plain text",
          "p": [
            "The password is never sent as text: both sides prove they know it with an HMAC over the encrypted handshake transcript, so eavesdroppers cannot capture it."
          ]
        }
      ],
      "app": "tDesKit: IDs bound to keys, 80-bit verification codes, trusted computers, warnings on key change, no plain-text passwords.",
      "faq": [
        [
          "Is the verification code secret?",
          "No – it is the fingerprint of the public key, safe to share. The secret is the private key on the computer."
        ],
        [
          "How do I forget a trusted computer?",
          "Trusted computers are listed in tRemote; remove one and the next connection asks for verification again."
        ]
      ]
    }
  },
  {
    "id": "luadao",
    "topic": "an-toan",
    "icon": "triangle-alert",
    "date": D3,
    "tools": [],
    "related": [
      "matkhau",
      "hotro"
    ],
    "vi": {
      "slug": "canh-giac-lua-dao-dieu-khien-may-tinh-tu-xa",
      "name": "Cảnh giác lừa đảo điều khiển máy tính từ xa",
      "title": "Cảnh giác lừa đảo cài phần mềm điều khiển từ xa | tDesKit",
      "desc": "Kẻ gian giả ngân hàng, công an, kỹ thuật viên để xin điều khiển máy tính. Dấu hiệu nhận biết, điều không bao giờ làm, và cách tDesKit giúp bạn nắm quyền.",
      "h1": "Cảnh giác lừa đảo điều khiển máy tính từ xa",
      "lead": "Phần mềm điều khiển từ xa là công cụ hữu ích – và cũng là thứ kẻ lừa đảo hay dụ nạn nhân cài. Không phần mềm nào chống được nếu bạn tự đưa mật khẩu cho người lạ, nên hiểu dấu hiệu là quan trọng nhất.",
      "secs": [
        {
          "h": "Dấu hiệu lừa đảo",
          "ul": [
            "Người lạ gọi điện tự xưng ngân hàng, công an, nhà mạng, \"kỹ thuật viên Microsoft\" và giục cài phần mềm điều khiển.",
            "Đe doạ: tài khoản bị khoá, máy nhiễm virus, có lệnh bắt – phải làm ngay.",
            "Đòi bạn mở app ngân hàng, đọc mã OTP hoặc để họ \"kiểm tra\" khi họ đang điều khiển."
          ]
        },
        {
          "h": "Những điều không bao giờ làm",
          "ul": [
            "Không gửi ID + mật khẩu cho người bạn không tự liên hệ trước.",
            "Không mở app ngân hàng, ví điện tử khi người khác đang điều khiển máy.",
            "Không bật truy cập không người trực theo lời người lạ.",
            "Nghi ngờ: bấm Ngắt ngay, gọi lại số tổng đài chính thức."
          ]
        },
        {
          "h": "tDesKit giúp bạn nắm quyền",
          "ul": [
            "Mặc định không nhận kết nối – bạn tự tích mới mở.",
            "Mỗi lần có người xin vào đều phải bấm Chấp nhận; không trả lời thì tự từ chối sau 55 giây.",
            "Đang bị điều khiển thì dải báo luôn nổi trên màn hình, có nút Ngắt – không có chế độ chạy ẩn.",
            "Tắt quyền điều khiển (chỉ cho xem) giữa phiên; xoá tệp từ xa bị từ chối."
          ]
        },
        {
          "h": "Lỡ cho người lạ vào máy",
          "ol": [
            "Bấm Ngắt, bỏ tích Nhận kết nối, rút mạng nếu cần.",
            "Gọi ngân hàng khoá thẻ / tài khoản, đổi mật khẩu email, ngân hàng từ một máy khác.",
            "Kiểm tra máy bằng phần mềm diệt virus, báo cơ quan chức năng."
          ]
        }
      ],
      "app": "tDesKit: mặc định không nhận kết nối, luôn hỏi Chấp nhận, dải báo không thể ẩn, ngắt và thu hồi quyền bất cứ lúc nào.",
      "faq": [
        [
          "Ngân hàng có bao giờ yêu cầu điều khiển máy tính?",
          "Không. Ngân hàng, công an không yêu cầu cài phần mềm điều khiển hay đọc mã OTP qua điện thoại."
        ],
        [
          "tDesKit có chạy ẩn được không?",
          "Không. Khi có người điều khiển, dải báo luôn hiện – kể cả ở chế độ dịch vụ trên màn hình khoá."
        ]
      ]
    },
    "en": {
      "slug": "remote-desktop-scams-warning-signs",
      "name": "Remote desktop scams – warning signs",
      "title": "Remote desktop scams: signs and self-defence | tDesKit",
      "desc": "Scammers pose as banks, police or tech support to get remote control of your computer. Warning signs, things never to do, and tDesKit features that keep you in control.",
      "h1": "Beware of remote desktop scams",
      "lead": "Remote desktop software is a useful tool – and a favourite of scammers. No software can protect you if you hand a stranger your password, so recognising the signs matters most.",
      "secs": [
        {
          "h": "Warning signs",
          "ul": [
            "A stranger calls claiming to be your bank, the police, your carrier or \"Microsoft support\" and urges you to install remote control software.",
            "Threats: your account is frozen, your PC is infected, there is a warrant – act now.",
            "They ask you to open your banking app, read an OTP or let them \"check\" while they control the PC."
          ]
        },
        {
          "h": "Never do this",
          "ul": [
            "Never send your ID and password to someone you did not contact first.",
            "Never open banking or wallet apps while someone else controls the computer.",
            "Never enable unattended access because a stranger asks.",
            "In doubt: click End now and call the official hotline yourself."
          ]
        },
        {
          "h": "tDesKit keeps you in control",
          "ul": [
            "Off by default – you have to tick Accept connections.",
            "Every request needs your Accept; no answer means Deny after 55 seconds.",
            "While controlled, an always-on-top banner with an End button shows – there is no hidden mode.",
            "Revoke control (view only) mid-session; remote file deletion is refused."
          ]
        },
        {
          "h": "If a stranger already got in",
          "ol": [
            "Click End, untick Accept connections, unplug the network if needed.",
            "Call your bank to freeze cards / accounts, change email and banking passwords from another device.",
            "Scan the computer with antivirus software and report it to the authorities."
          ]
        }
      ],
      "app": "tDesKit: off by default, always asks to Accept, a banner that cannot be hidden, end and revoke at any time.",
      "faq": [
        [
          "Do banks ever ask to control your computer?",
          "No. Banks and police do not ask you to install remote control software or read OTP codes over the phone."
        ],
        [
          "Can tDesKit run hidden?",
          "No. While someone is connected the banner always shows – even in service mode at the lock screen."
        ]
      ]
    }
  },
  {
    "id": "matkhau",
    "topic": "an-toan",
    "icon": "lock-keyhole",
    "date": D3,
    "tools": [],
    "related": [
      "maxacminh",
      "khongnguoitruc",
      "luadao"
    ],
    "vi": {
      "slug": "mat-khau-mot-lan-chap-nhan-tu-choi-dieu-khien-tu-xa",
      "name": "Mật khẩu một lần, Chấp nhận / Từ chối và quyền từng phiên",
      "title": "Mật khẩu một lần và quyền trong phiên từ xa | tDesKit",
      "desc": "tDesKit bảo vệ máy được điều khiển: mật khẩu một lần, Chấp nhận / Từ chối tự hết hạn, khoá dò mật khẩu, chỉ xem, tắt quyền điều khiển giữa phiên.",
      "h1": "Mật khẩu một lần, Chấp nhận và quyền từng phiên",
      "lead": "Một phiên điều khiển an toàn cần ba lớp: biết mật khẩu, được người dùng máy đồng ý, và chỉ có đúng quyền cần thiết. tDesKit có đủ cả ba, mặc định bật.",
      "secs": [
        {
          "h": "Mật khẩu một lần",
          "ul": [
            "8 ký tự ngẫu nhiên, hiện trên tRemote; bấm Đổi là mật khẩu cũ hết tác dụng.",
            "Không bao giờ được lưu ở máy điều khiển.",
            "Sai 5 lần: địa chỉ đó bị khoá 1 phút, lần sau lâu hơn; mỗi lần sai trả lời chậm lại."
          ]
        },
        {
          "h": "Chấp nhận / Từ chối",
          "p": [
            "Có người xin vào, hộp thoại hiện tên máy và địa chỉ (cả \"Internet <IP>\" khi qua mạng ngoài). Bạn chọn cho điều khiển chuột – bàn phím hay chỉ xem, có cho clipboard không, rồi bấm Chấp nhận. Không trả lời trong 55 giây thì tự từ chối."
          ]
        },
        {
          "h": "Đổi quyền giữa phiên",
          "ul": [
            "Danh sách Đang kết nối tới máy này: Ngắt phiên hoặc Bật / tắt quyền điều khiển bất cứ lúc nào.",
            "Quyền được kiểm ở máy bạn với từng thao tác – tắt là có hiệu lực ngay.",
            "Mất kết nối: mọi phím, nút chuột đang giữ được nhả ra."
          ]
        },
        {
          "h": "Clipboard an toàn",
          "p": [
            "Đồng bộ clipboard chỉ khi phiên cho phép, và không gửi nội dung đã có trong clipboard từ trước khi phiên bắt đầu – tránh lộ mật khẩu vừa chép."
          ]
        }
      ],
      "app": "tDesKit: mật khẩu một lần, Chấp nhận tự hết hạn, khoá dò mật khẩu, quyền điều khiển / clipboard bật tắt giữa phiên.",
      "faq": [
        [
          "Muốn máy luôn vào được không cần bấm Chấp nhận?",
          "Đặt mật khẩu cố định và bật Truy cập không người trực – chỉ trên máy của bạn."
        ],
        [
          "Mật khẩu một lần có lưu lại không?",
          "Không – máy điều khiển chỉ có thể nhớ mật khẩu cố định (đã mã hóa)."
        ]
      ]
    },
    "en": {
      "slug": "one-time-password-accept-deny-session-permissions",
      "name": "One-time password, Accept / Deny and session permissions",
      "title": "One-time passwords and session permissions | tDesKit",
      "desc": "How tDesKit protects the controlled computer: one-time password, expiring Accept / Deny, guessing lockout, view-only, revoke control mid-session.",
      "h1": "One-time password, Accept and session permissions",
      "lead": "A safe session needs three layers: knowing the password, the user’s consent, and only the permissions needed. tDesKit has all three, on by default.",
      "secs": [
        {
          "h": "One-time password",
          "ul": [
            "8 random characters shown in tRemote; click Change and the old one stops working.",
            "Never stored on the controlling computer.",
            "5 wrong tries lock that address for 1 minute, longer next time; each wrong try is answered slowly."
          ]
        },
        {
          "h": "Accept / Deny",
          "p": [
            "When someone asks to connect, a dialog shows the computer name and address (including \"Internet <IP>\" from outside). Choose mouse-and-keyboard control or view only, clipboard or not, then click Accept. No answer within 55 seconds means Deny."
          ]
        },
        {
          "h": "Change permissions mid-session",
          "ul": [
            "Connected to this computer list: End the session or toggle control at any time.",
            "Permissions are checked on your computer for every action – revoking takes effect immediately.",
            "If the connection drops, every held key and mouse button is released."
          ]
        },
        {
          "h": "Safe clipboard",
          "p": [
            "Clipboard sync only works when the session allows it, and content already on the clipboard before the session started is never sent – so a password you just copied stays private."
          ]
        }
      ],
      "app": "tDesKit: one-time passwords, expiring Accept prompt, guessing lockout, control / clipboard permissions you can toggle mid-session.",
      "faq": [
        [
          "Connect without clicking Accept?",
          "Set a fixed password and enable Unattended access – only on your own computers."
        ],
        [
          "Is the one-time password saved?",
          "No – the controlling computer can only remember fixed passwords (encrypted)."
        ]
      ]
    }
  },
  {
    "id": "lophoc",
    "topic": "chia-se",
    "icon": "presentation",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "trinhchieu",
      "chieutv"
    ],
    "vi": {
      "slug": "trinh-chieu-man-hinh-cho-lop-hoc-phong-hop-qua-lan",
      "name": "Trình chiếu màn hình cho lớp học, phòng họp qua LAN",
      "title": "Trình chiếu cho lớp học, phòng họp qua LAN | tDesKit",
      "desc": "Giáo viên, người thuyết trình chiếu màn hình lên máy của học viên qua LAN: mã tham gia 6 số, người xem chỉ xem, thêm người xem không làm máy chậm, ngắt từng người.",
      "h1": "Trình chiếu màn hình cho lớp học, phòng họp qua LAN",
      "lead": "Phòng máy, lớp đào tạo, buổi họp nhóm: mỗi người nhìn màn hình của mình rõ hơn nhìn máy chiếu ở cuối phòng. tShare trong tDesKit chiếu màn hình của bạn tới nhiều máy cùng lúc qua mạng nội bộ.",
      "secs": [
        {
          "h": "Người trình chiếu",
          "ol": [
            "Mở tDesKit › tShare (Ctrl+3), chọn màn hình và chất lượng (Nét chữ cho tài liệu, mã nguồn).",
            "Bấm BẮT ĐẦU TRÌNH CHIẾU – app hiện ID máy và mã tham gia 6 số.",
            "Bấm Sao chép lời mời, gửi vào nhóm lớp / nhóm họp."
          ]
        },
        {
          "h": "Người xem",
          "ol": [
            "Mở tDesKit › tShare › Xem trình chiếu.",
            "Chọn máy đang trình chiếu trong danh sách (hoặc nhập ID / địa chỉ), nhập mã tham gia.",
            "Bấm Xem. Người xem chỉ xem – không điều khiển, không clipboard, không tệp."
          ]
        },
        {
          "h": "Vì sao không làm máy chậm",
          "p": [
            "tShare dùng một bộ mã hoá chung cho mọi người xem: thêm 5 hay 30 người xem thì máy trình chiếu cũng chỉ nén hình một lần. Người xem mạng chậm tự bắt lại hình sau khoảng 2 giây mà không kéo chậm người khác."
          ]
        },
        {
          "h": "Kiểm soát buổi chiếu",
          "ul": [
            "Dải báo \"Đang trình chiếu – N người xem\" ở mép dưới màn hình, có nút dừng.",
            "Danh sách Người xem: ngắt từng người.",
            "Đóng tin nhắn, mật khẩu, cửa sổ riêng tư trước khi chiếu."
          ]
        }
      ],
      "app": "tDesKit tShare: trình chiếu một – nhiều qua LAN, mã tham gia, người xem chỉ xem, một bộ mã hoá cho mọi người xem.",
      "faq": [
        [
          "Có giới hạn số người xem không?",
          "Máy nhận tới 60 phiên khi đang trình chiếu; thực tế phụ thuộc băng thông mạng."
        ],
        [
          "Chiếu lên TV phòng họp được không?",
          "Được với Android TV / Google TV cài app tDesKit – xem bài chiếu màn hình lên TV."
        ]
      ]
    },
    "en": {
      "slug": "present-your-screen-to-a-classroom-over-lan",
      "name": "Present your screen to a classroom over LAN",
      "title": "Present to a classroom or meeting room over LAN | tDesKit",
      "desc": "Stream your screen to every attendee’s computer over the LAN: 6-digit join code, view-only viewers, more viewers without slowing down, remove anyone.",
      "h1": "Present your screen to a classroom or meeting room over LAN",
      "lead": "Computer labs, training rooms, team meetings: everyone reads their own screen better than a projector at the back. tShare in tDesKit streams your screen to many computers at once over the local network.",
      "secs": [
        {
          "h": "The presenter",
          "ol": [
            "Open tDesKit › tShare (Ctrl+3), pick a screen and a quality (Sharp text for documents and code).",
            "Click START PRESENTING – the computer ID and a 6-digit join code appear.",
            "Click Copy invitation and post it to the class or meeting chat."
          ]
        },
        {
          "h": "Viewers",
          "ol": [
            "Open tDesKit › tShare › Watch a presentation.",
            "Pick the presenting computer in the list (or enter its ID / address) and type the join code.",
            "Click Watch. Viewers only watch – no control, clipboard or files."
          ]
        },
        {
          "h": "Why it stays fast",
          "p": [
            "tShare uses one shared encoder for all viewers: with 5 or 30 viewers the presenting computer still compresses the picture once. A viewer on a slow network catches up in about 2 seconds without slowing anyone else."
          ]
        },
        {
          "h": "Stay in control",
          "ul": [
            "A \"Presenting – N viewers\" banner at the bottom of the screen, with a stop button.",
            "Viewers list: remove anyone individually.",
            "Close chats, passwords and private windows before you start."
          ]
        }
      ],
      "app": "tDesKit tShare: one-to-many presenting over LAN, join codes, view-only viewers, one encoder for everyone.",
      "faq": [
        [
          "Any limit on viewers?",
          "Up to 60 sessions while presenting; in practice it depends on network bandwidth."
        ],
        [
          "Show it on the meeting-room TV?",
          "Yes, on Android TV / Google TV with the tDesKit app – see the guide on casting to a TV."
        ]
      ]
    }
  },
  {
    "id": "chieutv",
    "topic": "tv",
    "icon": "monitor-play",
    "date": D3,
    "tools": [],
    "related": [
      "lophoc",
      "manhinhcho",
      "trinhchieu"
    ],
    "vi": {
      "slug": "chieu-man-hinh-may-tinh-len-android-tv-google-tv",
      "name": "Chiếu màn hình máy tính lên Android TV, Google TV",
      "title": "Chiếu màn hình máy tính lên Android TV không dây | tDesKit",
      "desc": "Chiếu màn hình PC lên TV phòng họp, lớp học qua mạng nội bộ: nhập địa chỉ TV và mã PIN một lần, TV tự nối về máy tính, nhiều người vẫn xem cùng lúc trên máy của họ.",
      "h1": "Chiếu màn hình máy tính lên Android TV, Google TV",
      "lead": "TV phòng họp ở xa bàn, dây HDMI không đủ dài, mỗi người một laptop – chiếu qua Wi-Fi tiện hơn nhiều. tDesKit chiếu màn hình máy tính lên Android TV / Google TV đã cài app tDesKit, trong mạng nội bộ.",
      "secs": [
        {
          "h": "Lần đầu",
          "ol": [
            "Cài app tDesKit cho Android TV (trên máy tính: tTVKit › Cài app lên TV, làm theo 3 bước).",
            "Mở app tDesKit trên TV – màn hình hiện địa chỉ và mã PIN.",
            "Trên máy tính mở tShare, nhập địa chỉ TV và mã PIN, bấm Chiếu lên TV. Lần sau không cần PIN."
          ]
        },
        {
          "h": "Khi đang chiếu",
          "ul": [
            "TV hiện màn hình máy tính sau vài giây.",
            "Dừng trình chiếu: TV tự về màn hình tTVKit.",
            "Về tTVKit: chỉ TV thôi xem, người xem khác trên máy tính vẫn xem tiếp.",
            "TV cũng tự vào xem được: trên TV chọn Xem trình chiếu (tShare), chọn máy tính, nhập mã tham gia bằng remote."
          ]
        },
        {
          "h": "Giới hạn hiện tại",
          "ul": [
            "Chỉ có hình, chưa có tiếng.",
            "Hình tối đa 1920×1080, 20 hình / giây – hợp với slide, tài liệu, bảng tính.",
            "TV nối ngược về máy tính ở cổng 47590: lần đầu Windows hỏi tường lửa thì chọn Cho phép (mạng Riêng tư)."
          ]
        },
        {
          "h": "TV nào dùng được?",
          "p": [
            "Android TV, Google TV (từ Android 6.0) và hộp Google TV. TV Samsung (Tizen), LG (webOS) không cài được app – cắm thêm một hộp Google TV."
          ]
        }
      ],
      "app": "tDesKit: chiếu màn hình PC lên Android TV qua mạng nội bộ, ghép một lần bằng PIN, xem chung với người xem tShare.",
      "faq": [
        [
          "Có cần Internet không?",
          "Không – máy tính và TV chỉ cần cùng mạng nội bộ."
        ],
        [
          "Chiếu video có tiếng được không?",
          "Chưa – bản hiện tại chỉ chiếu hình."
        ]
      ]
    },
    "en": {
      "slug": "cast-computer-screen-to-android-tv-google-tv",
      "name": "Cast your computer screen to Android TV / Google TV",
      "title": "Cast your PC screen to Android TV without HDMI | tDesKit",
      "desc": "Show your PC screen on the meeting-room or classroom TV over the local network: enter the TV address and PIN once, other viewers keep watching on PCs.",
      "h1": "Cast your computer screen to Android TV / Google TV",
      "lead": "The meeting-room TV is far from the desk, the HDMI cable is too short, everyone has a laptop – casting over Wi-Fi is easier. tDesKit casts your screen to an Android TV / Google TV with the tDesKit app, on the local network.",
      "secs": [
        {
          "h": "First time",
          "ol": [
            "Install the tDesKit app for Android TV (on the PC: tTVKit › Install app on TV, 3 steps).",
            "Open the tDesKit app on the TV – it shows its address and a PIN.",
            "On the PC open tShare, enter the TV address and PIN, click Cast to TV. No PIN needed next time."
          ]
        },
        {
          "h": "While casting",
          "ul": [
            "The TV shows the PC screen after a few seconds.",
            "Stop presenting: the TV returns to its tTVKit screen.",
            "Back to tTVKit: only the TV stops watching; viewers on PCs continue.",
            "The TV can also join by itself: Watch a presentation (tShare) on the TV, pick the PC, enter the join code with the remote."
          ]
        },
        {
          "h": "Current limits",
          "ul": [
            "Picture only, no sound yet.",
            "Up to 1920×1080 at 20 frames per second – fine for slides, documents, spreadsheets.",
            "The TV connects back to the PC on port 47590: allow it when Windows asks the first time (Private network)."
          ]
        },
        {
          "h": "Which TVs?",
          "p": [
            "Android TV, Google TV (Android 6.0 or later) and Google TV boxes. Samsung (Tizen) and LG (webOS) TVs cannot install the app – add a Google TV box."
          ]
        }
      ],
      "app": "tDesKit: cast your PC screen to Android TV on the local network, pair once with a PIN, share with tShare viewers.",
      "faq": [
        [
          "Internet needed?",
          "No – the PC and TV only need the same local network."
        ],
        [
          "Video with sound?",
          "Not yet – this version casts the picture only."
        ]
      ]
    }
  },
  {
    "id": "manhinhcho",
    "topic": "tv",
    "icon": "layout-grid",
    "date": D3,
    "tools": [],
    "related": [
      "menutv",
      "vongquay",
      "chieutv"
    ],
    "vi": {
      "slug": "man-hinh-cho-tv-cua-hang-le-tan-logo-dong-ho",
      "name": "Làm màn hình chờ TV cho cửa hàng, quầy lễ tân",
      "title": "Làm màn hình chờ TV có logo cho cửa hàng, lễ tân | tDesKit",
      "desc": "Biến Android TV thành màn hình thương hiệu: logo, giờ, thời tiết, thông báo chữ chạy, QR Wi-Fi, chuyển khoản VietQR, lịch phòng họp – soạn và xem trước trên máy tính.",
      "h1": "Làm màn hình chờ TV cho cửa hàng, quầy lễ tân",
      "lead": "TV ở sảnh, quầy lễ tân hay cửa hàng thường để màn hình đen hoặc quảng cáo của hãng. tTVKit trong tDesKit soạn màn hình chờ mang thương hiệu của bạn trên máy tính rồi gửi sang Android TV.",
      "secs": [
        {
          "h": "Soạn trên máy tính",
          "ol": [
            "Mở tDesKit › tTVKit (Ctrl+4). Chọn bố cục mẫu: lễ tân, phòng họp, văn phòng, cửa hàng, quán cà phê, khách sạn, lớp học…",
            "Thẻ Thương hiệu: logo, tên, câu giới thiệu. Thẻ Chữ, màu: 6 bộ phông có đủ dấu tiếng Việt, 10 bộ màu.",
            "Khung bên phải là TV thu nhỏ, đổi ngay theo từng thay đổi."
          ]
        },
        {
          "h": "Gửi sang TV",
          "ol": [
            "Mở app tDesKit trên TV – màn hình hiện địa chỉ và mã PIN.",
            "Nhập vào khung Gửi sang TV, bấm Gửi sang TV. PIN chỉ cần lần đầu cho mỗi TV.",
            "Lưu hồ sơ ra file .zip để dùng lại cho nhiều TV giống nhau."
          ]
        },
        {
          "h": "Widget hay dùng",
          "ul": [
            "Đồng hồ (số, kim, LED, thẻ lật), thời tiết tự cập nhật.",
            "QR kết nối Wi-Fi cho khách, QR chuyển khoản VietQR (quét thử trước khi treo).",
            "Lời chào khách, sinh nhật nhân viên, lịch phòng họp, đếm ngược, ngày lễ sắp tới.",
            "Thông báo chữ chạy liên tục ở mép màn hình."
          ]
        },
        {
          "h": "Tự hiện khi mở TV",
          "p": [
            "Trong bảng chọn của app trên TV, bật Hiện tTVKit khi mở TV – TV khởi động hay thức dậy là màn hình chờ tự hiện."
          ]
        }
      ],
      "app": "tDesKit tTVKit: màn hình chờ thương hiệu cho Android TV – bố cục mẫu, widget, chữ chạy, QR, soạn và xem trước trên PC.",
      "faq": [
        [
          "TV Samsung, LG dùng được không?",
          "Không cài được app; cắm thêm một hộp Google TV."
        ],
        [
          "Có cần Internet không?",
          "Gửi hồ sơ chỉ cần mạng nội bộ; thời tiết, tỷ giá cần Internet trên TV."
        ]
      ]
    },
    "en": {
      "slug": "tv-screen-saver-for-shops-and-reception-logo-clock",
      "name": "Branded TV screen for shops and reception",
      "title": "Branded TV screen for shops and reception | tDesKit",
      "desc": "Turn an Android TV into a branded screen: logo, clock, weather, scrolling notices, Wi-Fi QR, VietQR payment, meeting-room schedule – designed and previewed on your PC.",
      "h1": "A branded TV screen for shops and reception desks",
      "lead": "TVs in lobbies, reception desks and shops usually show a black screen or the maker’s ads. tTVKit in tDesKit designs a branded idle screen on your PC and sends it to an Android TV.",
      "secs": [
        {
          "h": "Design on the PC",
          "ol": [
            "Open tDesKit › tTVKit (Ctrl+4). Pick a layout preset: reception, meeting room, office, shop, café, hotel, classroom…",
            "Brand tab: logo, name, tagline. Text & colours: 6 font sets with full Vietnamese accents, 10 colour themes.",
            "The right pane is a miniature TV that updates as you edit."
          ]
        },
        {
          "h": "Send to the TV",
          "ol": [
            "Open the tDesKit app on the TV – it shows an address and a PIN.",
            "Enter them under Send to TV and click Send to TV. The PIN is only needed the first time per TV.",
            "Save the profile as a .zip to reuse it on several TVs."
          ]
        },
        {
          "h": "Popular widgets",
          "ul": [
            "Clock (digital, analogue, LED, flip) and live weather.",
            "Guest Wi-Fi QR and VietQR bank-transfer QR (test-scan before going live).",
            "Welcome message, staff birthdays, meeting-room schedule, countdown, upcoming holidays.",
            "A scrolling notice along the edge of the screen."
          ]
        },
        {
          "h": "Show it when the TV turns on",
          "p": [
            "In the TV app’s menu, enable Show tTVKit when the TV starts – after boot or wake-up the screen appears by itself."
          ]
        }
      ],
      "app": "tDesKit tTVKit: branded idle screens for Android TV – layout presets, widgets, scrolling notices, QR codes, designed and previewed on the PC.",
      "faq": [
        [
          "Samsung or LG TVs?",
          "They cannot install the app; add a Google TV box."
        ],
        [
          "Internet needed?",
          "Sending profiles needs only the local network; weather and exchange rates need Internet on the TV."
        ]
      ]
    }
  },
  {
    "id": "vongquay",
    "topic": "tv",
    "icon": "rotate-cw",
    "date": D3,
    "tools": [],
    "related": [
      "manhinhcho",
      "menutv",
      "tv-goiso"
    ],
    "vi": {
      "slug": "vong-quay-may-man-goi-so-dem-gio-tren-tv-su-kien",
      "name": "Vòng quay may mắn, gọi số, đếm giờ trên TV sự kiện",
      "title": "Vòng quay may mắn, đếm giờ trên TV cho sự kiện | tDesKit",
      "desc": "TV thành màn hình sự kiện: vòng quay may mắn, gọi số có chuông, đếm giờ, tỉ số, khách quét QR gửi lời chúc – điều khiển từ PC, điện thoại, remote.",
      "h1": "Vòng quay may mắn, gọi số, đếm giờ trên TV sự kiện",
      "lead": "Tiệc tất niên cần bốc thăm, quầy dịch vụ cần gọi số, cuộc thi cần đồng hồ và tỉ số. Cửa sổ Sự kiện của tTVKit điều khiển những thứ này trên Android TV ngay lập tức, không cần gửi lại hồ sơ.",
      "secs": [
        {
          "h": "Vòng quay may mắn",
          "ul": [
            "Dán danh sách tên hoặc phần thưởng, ghi giải đang quay, bấm Quay (hoặc OK trên remote).",
            "Người trúng được bỏ khỏi vòng quay và lưu danh sách; Chép để dán sang Excel.",
            "Bật Quay số thay cho tên để quay số; bật để khách quét mã trên TV tự ghi tên."
          ]
        },
        {
          "h": "Gọi số, đếm giờ, tỉ số",
          "ul": [
            "Gọi số tiếp (F9), Gọi lại (F10); TV có chuông và đọc số nếu có giọng đọc cho ngôn ngữ đang dùng.",
            "Đếm ngược số phút đã đặt hoặc bấm giờ từ 0; hết giờ có chuông và đếm phần quá giờ.",
            "Bảng tỉ số hai đội, thêm bớt điểm."
          ]
        },
        {
          "h": "Khách gửi lời chúc",
          "p": [
            "Bật Nhận lời chúc: khách cùng Wi-Fi với TV quét mã QR rồi gửi chữ và ảnh, không cần cài app. Lời chúc chờ bạn bấm Cho hiện. Xong việc nên tắt nhận hoặc bấm Đổi mã QR."
          ]
        },
        {
          "h": "Điều khiển bằng gì?",
          "ul": [
            "Cửa sổ Sự kiện trên PC (khi app tDesKit đang mở trên TV đã ghép).",
            "Điện thoại: mở trang tùy chỉnh bằng mã QR trong app trên TV.",
            "Remote TV (app TV từ 0.8.3): OK gọi số, lên / xuống thêm bớt phút, trái / phải chọn đội."
          ]
        }
      ],
      "app": "tDesKit tTVKit: vòng quay, gọi số, đếm giờ, tỉ số, lời chúc của khách – điều khiển trực tiếp trên Android TV.",
      "faq": [
        [
          "Có cần Internet không?",
          "Không – PC, điện thoại và TV chỉ cần cùng mạng nội bộ."
        ],
        [
          "Dữ liệu sự kiện lưu ở đâu?",
          "Trên TV; PC không lưu. Danh sách người trúng chép ra Excel được."
        ]
      ]
    },
    "en": {
      "slug": "lucky-wheel-queue-numbers-timer-on-event-tv",
      "name": "Lucky wheel, queue numbers and timer on an event TV",
      "title": "Lucky wheel, timer and scoreboard on a TV | tDesKit",
      "desc": "Turn a TV into an event screen: lucky-wheel draws, queue numbers with a chime, timer, scoreboard, guest wishes by QR – from a PC, phone or remote.",
      "h1": "Lucky wheel, queue numbers and timer on an event TV",
      "lead": "Year-end parties need prize draws, service desks need queue numbers, contests need a timer and scores. tTVKit’s Event window controls these on an Android TV instantly, without resending the profile.",
      "secs": [
        {
          "h": "Lucky wheel",
          "ul": [
            "Paste a list of names or prizes, note the current prize, click Spin (or OK on the remote).",
            "Winners are removed from the wheel and listed; Copy pastes them into Excel.",
            "Turn on numbers instead of names, or let guests scan the TV code to add their own names."
          ]
        },
        {
          "h": "Queue numbers, timer, scores",
          "ul": [
            "Next number (F9), Call again (F10); the TV chimes and reads the number aloud if it has a voice for the language.",
            "Count down the set minutes or count up from 0; at zero it chimes and counts overtime.",
            "Two-team scoreboard with plus / minus."
          ]
        },
        {
          "h": "Guest wishes",
          "p": [
            "Turn on Receive wishes: guests on the TV’s Wi-Fi scan the QR code and send text and photos, no app needed. Wishes wait for your Show. Turn receiving off afterwards or click Change QR code."
          ]
        },
        {
          "h": "Control it from",
          "ul": [
            "The Event window on the PC (with the tDesKit app open on a paired TV).",
            "A phone: open the settings page via the QR code in the TV app.",
            "The TV remote (TV app 0.8.3+): OK calls the next number, up / down adjust minutes, left / right pick a team."
          ]
        }
      ],
      "app": "tDesKit tTVKit: lucky wheel, queue numbers, timer, scoreboard and guest wishes – controlled live on an Android TV.",
      "faq": [
        [
          "Internet needed?",
          "No – PC, phone and TV only need the same local network."
        ],
        [
          "Where is event data stored?",
          "On the TV; the PC stores nothing. Winner lists can be copied to Excel."
        ]
      ]
    }
  },
  {
    "id": "menutv",
    "topic": "tv",
    "icon": "list",
    "date": D3,
    "tools": [],
    "related": [
      "manhinhcho",
      "vongquay",
      "tv-chontv"
    ],
    "vi": {
      "slug": "thuc-don-bang-gia-tren-tv-quan-ca-phe-nha-hang",
      "name": "Thực đơn, bảng giá trên TV cho quán cà phê, nhà hàng",
      "title": "Làm thực đơn điện tử trên TV cho quán cà phê | tDesKit",
      "desc": "Thực đơn điện tử trên Android TV: gõ mỗi dòng một món, nhóm món, tự lật trang, báo hết món một chạm, lịch phát sáng thực đơn chiều video – soạn trên máy tính.",
      "h1": "Thực đơn, bảng giá trên TV cho quán cà phê, nhà hàng",
      "lead": "In lại bảng giá mỗi lần đổi món rất tốn công. Với tTVKit, thực đơn hiện trên Android TV, đổi giá hay báo hết món chỉ cần vài cú bấm trên máy tính.",
      "secs": [
        {
          "h": "Nhập thực đơn",
          "ol": [
            "Mở tDesKit › tTVKit, thẻ Bố cục, chọn cách bày Thực đơn, bảng giá.",
            "Gõ mỗi dòng một món, VD: Cà phê sữa | 25.000.",
            "Dòng kết thúc bằng dấu hai chấm là tên nhóm, VD: Đồ uống nóng:. Nhiều món thì TV tự lật trang."
          ]
        },
        {
          "h": "Báo hết món",
          "p": [
            "Trong cửa sổ Sự kiện, bấm đúp vào món trong thực đơn đang có trên TV để báo hết hoặc còn – TV đổi ngay, không cần gửi lại hồ sơ."
          ]
        },
        {
          "h": "Lịch phát theo giờ",
          "ul": [
            "Thẻ Lịch phát: VD 06:00–10:00 hiện thực đơn bữa sáng, buổi chiều hiện video quảng cáo.",
            "Bật Tới dịp lễ thì tự đổi mẫu để Tết, Giáng sinh tự hiện rồi tự về.",
            "Dòng trên được ưu tiên; màn hình bạn đã soạn vẫn giữ nguyên."
          ]
        },
        {
          "h": "Thêm cho đẹp",
          "ul": [
            "Ảnh nền món ăn, logo quán, 10 bộ màu có sẵn.",
            "QR Wi-Fi cho khách, QR chuyển khoản VietQR.",
            "Nhạc nền MP3 / M4A (chỉ dùng nhạc bạn có quyền phát nơi công cộng)."
          ]
        }
      ],
      "app": "tDesKit tTVKit: thực đơn điện tử trên Android TV – nhập theo dòng, tự lật trang, báo hết món, lịch phát theo giờ.",
      "faq": [
        [
          "Nhiều TV cùng một thực đơn?",
          "Lưu hồ sơ .zip rồi gửi lần lượt cho từng TV."
        ],
        [
          "Đổi giá có phải gửi lại không?",
          "Đổi món, đổi giá thì gửi lại hồ sơ; báo hết món thì đổi ngay trong cửa sổ Sự kiện."
        ]
      ]
    },
    "en": {
      "slug": "digital-menu-board-on-tv-for-cafes-restaurants",
      "name": "Digital menu board on a TV for cafés and restaurants",
      "title": "Digital menu board on a TV for cafés | tDesKit",
      "desc": "A digital menu on Android TV: one line per item, groups, automatic paging, one-tap sold-out, schedules like breakfast menu mornings, video afternoons.",
      "h1": "A digital menu board on a TV for cafés and restaurants",
      "lead": "Reprinting the price list every time the menu changes is tedious. With tTVKit the menu shows on an Android TV, and changing a price or marking an item sold out takes a few clicks on the PC.",
      "secs": [
        {
          "h": "Enter the menu",
          "ol": [
            "Open tDesKit › tTVKit, Layout tab, choose the Menu, price list arrangement.",
            "Type one item per line, e.g. Latte | 25.000.",
            "A line ending in a colon is a group name, e.g. Hot drinks:. Long menus flip pages automatically."
          ]
        },
        {
          "h": "Sold out",
          "p": [
            "In the Event window, double-click an item of the menu currently on the TV to mark it sold out or available – the TV updates instantly, no resend needed."
          ]
        },
        {
          "h": "Schedules",
          "ul": [
            "Schedule tab: e.g. 06:00–10:00 shows the breakfast menu, afternoons show a promo video.",
            "Turn on automatic holiday templates so Tết or Christmas appear and then return.",
            "Lines higher up win; your designed screen stays untouched."
          ]
        },
        {
          "h": "Make it look good",
          "ul": [
            "Food background photos, your logo, 10 colour themes.",
            "Guest Wi-Fi QR and VietQR payment QR.",
            "Background music MP3 / M4A (only music you are licensed to play in public)."
          ]
        }
      ],
      "app": "tDesKit tTVKit: digital menus on Android TV – line-by-line entry, auto paging, sold-out marking, time schedules.",
      "faq": [
        [
          "Same menu on several TVs?",
          "Save the .zip profile and send it to each TV in turn."
        ],
        [
          "Do price changes need a resend?",
          "Item and price changes need a resend; sold-out marks change instantly from the Event window."
        ]
      ]
    }
  },
  {
    "id": "quayvung",
    "topic": "quay",
    "icon": "scissors",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quay",
      "quaymicro",
      "dungluong", "quaybaoloi"],
    "vi": {
      "slug": "quay-mot-vung-man-hinh-chinh-xac-tung-pixel",
      "name": "Quay một vùng màn hình chính xác từng pixel",
      "title": "Quay một vùng màn hình chính xác từng pixel | tDesKit",
      "desc": "Quay đúng một cửa sổ, một phần màn hình: kéo chọn vùng, 8 điểm neo, phím mũi tên dịch 1 px, khoá tỉ lệ 16:9 / 9:16 / 1:1, nhập toạ độ X Y Rộng Cao – hình không mờ.",
      "h1": "Quay một vùng màn hình chính xác từng pixel",
      "lead": "Quay cả màn hình rồi cắt lại thì mất thời gian và hình bị phóng mờ. tRecord cho chọn đúng vùng cần quay đến từng điểm ảnh, kể cả trên màn hình phụ.",
      "secs": [
        {
          "h": "Chọn vùng bằng chuột",
          "ol": [
            "Mở tDesKit › tRecord, nguồn chọn Vùng chọn, bấm Chọn trên màn hình.",
            "Kéo để vẽ vùng, kéo bên trong để di chuyển, kéo 8 điểm neo để đổi cỡ.",
            "Phím mũi tên dịch 1 px (Shift 10 px, Ctrl đổi cỡ), Enter xong, Esc huỷ."
          ]
        },
        {
          "h": "Nhập toạ độ chính xác",
          "p": [
            "Nhập X, Y, Rộng, Cao theo pixel thật của màn hình. Màn hình đặt bên trái hoặc phía trên màn hình chính có toạ độ âm – tRecord vẫn quay đúng."
          ]
        },
        {
          "h": "Khung xuất và tỉ lệ",
          "ul": [
            "Giữ kích thước vùng quay, hoặc khung sẵn 16:9, 9:16 (Shorts, TikTok, Reels), 1:1, 4:5, 4:3, 21:9.",
            "Khác tỉ lệ: Vừa khung (viền đen), Lấp đầy (cắt mép) hoặc Kéo giãn.",
            "Tích Khoá tỉ lệ để khi kéo chọn vùng luôn đúng tỉ lệ khung xuất."
          ]
        },
        {
          "h": "Vì sao hình không mờ",
          "p": [
            "Vùng quay được chụp theo pixel thật (nhận biết DPI) và giữ nguyên kích thước khi không cần đổi khung. Kích thước lẻ được cắt bớt 1 px thay vì kéo giãn, vì chuẩn H.264 phổ biến cần chiều chẵn."
          ]
        }
      ],
      "app": "tDesKit tRecord: chọn vùng bằng chuột hoặc toạ độ, dịch 1 px, khoá tỉ lệ, khung dọc 9:16 – hình nét như gốc.",
      "faq": [
        [
          "Ô REC có lọt vào video không?",
          "Không – ô nổi ● REC đặt bên ngoài vùng quay."
        ],
        [
          "Quay một cửa sổ đang di chuyển?",
          "tRecord quay theo vùng cố định trên màn hình; đặt cửa sổ đứng yên trong vùng đã chọn."
        ]
      ]
    },
    "en": {
      "slug": "record-a-screen-region-pixel-exact",
      "name": "Record a screen region pixel-exact",
      "title": "Record an exact region of your screen | tDesKit",
      "desc": "Record exactly one window or part of the screen: drag a region, 8 handles, arrow keys move 1 px, lock 16:9 / 9:16 / 1:1, or type X Y Width Height – no blurry scaling.",
      "h1": "Record a screen region pixel-exact",
      "lead": "Recording the full screen and cropping later wastes time and blurs the picture. tRecord lets you select the exact region down to the pixel, on secondary monitors too.",
      "secs": [
        {
          "h": "Select with the mouse",
          "ol": [
            "Open tDesKit › tRecord, choose Region as the source, click Select on screen.",
            "Drag to draw, drag inside to move, drag the 8 handles to resize.",
            "Arrow keys move 1 px (Shift 10 px, Ctrl resizes), Enter confirms, Esc cancels."
          ]
        },
        {
          "h": "Type exact coordinates",
          "p": [
            "Enter X, Y, Width, Height in real screen pixels. Monitors left of or above the main one have negative coordinates – tRecord still records the right place."
          ]
        },
        {
          "h": "Output frame and ratio",
          "ul": [
            "Keep the region size, or a preset 16:9, 9:16 (Shorts, TikTok, Reels), 1:1, 4:5, 4:3, 21:9.",
            "Different ratio: Fit (black bars), Fill (crop edges) or Stretch.",
            "Tick Lock ratio so the region you drag always matches the output frame."
          ]
        },
        {
          "h": "Why it stays sharp",
          "p": [
            "The region is captured in real pixels (DPI aware) and kept at its size when no reframing is needed. Odd sizes are trimmed by 1 px instead of stretched, because common H.264 needs even dimensions."
          ]
        }
      ],
      "app": "tDesKit tRecord: region by mouse or coordinates, 1-px nudging, locked ratios, vertical 9:16 – as sharp as the original.",
      "faq": [
        [
          "Does the REC badge show in the video?",
          "No – the ● REC badge sits outside the recorded region."
        ],
        [
          "Recording a moving window?",
          "tRecord records a fixed screen region; keep the window inside it."
        ]
      ]
    }
  },
  {
    "id": "quaymicro",
    "topic": "quay",
    "icon": "mic-vocal",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quay",
      "quayvung",
      "dungluong"
    ],
    "vi": {
      "slug": "quay-man-hinh-co-tieng-micro-mp4-mkv",
      "name": "Quay màn hình có tiếng micro, chọn MP4 hay MKV",
      "title": "Quay màn hình có tiếng micro: MP4 hay MKV? | tDesKit",
      "desc": "Quay video hướng dẫn có lời nói: bật micro mặc định, chọn 15–60 khung / giây, Nhẹ / Cân bằng / Nét, MP4 hay MKV, F9 bắt đầu – dừng, tệp không hỏng khi máy tắt đột ngột.",
      "h1": "Quay màn hình có tiếng micro, chọn MP4 hay MKV",
      "lead": "Video hướng dẫn phần mềm, bài giảng, báo lỗi cho đồng nghiệp đều cần hình rõ và lời nói. tRecord quay màn hình kèm micro với vài lựa chọn đơn giản.",
      "secs": [
        {
          "h": "Quay nhanh",
          "ol": [
            "Mở tDesKit › tRecord, chọn màn hình hoặc vùng.",
            "Tích Micro (micro mặc định của máy) và Con trỏ chuột nếu cần.",
            "Bấm Bắt đầu quay hoặc F9; bấm Dừng hoặc F9 để lưu. Danh sách Đã quay bên phải, bấm đúp để mở."
          ]
        },
        {
          "h": "Chọn thông số",
          "ul": [
            "15–30 khung / giây cho hướng dẫn phần mềm; 60 cho thao tác nhanh, trò chơi.",
            "Nhẹ cho tệp nhỏ gửi qua chat; Nét cho chữ nhỏ, mã nguồn.",
            "Khung dọc 9:16 cho Shorts, TikTok, Reels."
          ]
        },
        {
          "h": "MP4 hay MKV?",
          "ul": [
            "MP4: mở được ở hầu hết điện thoại, trình duyệt, mạng xã hội – chọn khi cần chia sẻ.",
            "MKV: hợp để lưu trữ, chỉnh sửa tiếp bằng phần mềm dựng phim.",
            "tDesKit ghi MP4 kiểu phân mảnh: máy tắt đột ngột vẫn mở được phần đã quay."
          ]
        },
        {
          "h": "Chưa có ở bản sơ bộ",
          "p": [
            "Tạm dừng / tiếp tục, âm thanh hệ thống (tiếng phát ra từ loa), webcam, vẽ chú thích. Cần quay nhanh trên trình duyệt thì dùng công cụ Quay màn hình online trên trang này."
          ]
        }
      ],
      "app": "tDesKit tRecord: quay màn hình kèm micro, 15–60 FPS, MP4 phân mảnh an toàn hoặc MKV, F9 bắt đầu – dừng.",
      "faq": [
        [
          "Có ghi được tiếng phát ra từ máy tính không?",
          "Bản sơ bộ ghi micro; âm thanh hệ thống nằm trong lộ trình tRecord đầy đủ."
        ],
        [
          "Quay được bao lâu?",
          "Không giới hạn thời gian – chỉ phụ thuộc chỗ trống ổ đĩa."
        ]
      ]
    },
    "en": {
      "slug": "screen-recording-with-microphone-mp4-or-mkv",
      "name": "Screen recording with microphone – MP4 or MKV",
      "title": "Record your screen with a microphone: MP4 or MKV? | tDesKit",
      "desc": "Record tutorials with your voice: default microphone, 15–60 FPS, Light / Balanced / Sharp, MP4 or MKV, F9 start / stop, files survive a sudden power-off.",
      "h1": "Screen recording with microphone – MP4 or MKV",
      "lead": "Software tutorials, lectures and bug reports need a clear picture and narration. tRecord records your screen with the microphone using a few simple choices.",
      "secs": [
        {
          "h": "Quick recording",
          "ol": [
            "Open tDesKit › tRecord, pick a monitor or a region.",
            "Tick Microphone (the default mic) and Mouse cursor if needed.",
            "Click Start recording or press F9; Stop or F9 again saves. The Recorded list on the right opens files with a double-click."
          ]
        },
        {
          "h": "Choose settings",
          "ul": [
            "15–30 FPS for software tutorials; 60 for fast actions and games.",
            "Light for small files to share in chat; Sharp for small text and code.",
            "Vertical 9:16 for Shorts, TikTok, Reels."
          ]
        },
        {
          "h": "MP4 or MKV?",
          "ul": [
            "MP4: plays on almost every phone, browser and social network – choose it for sharing.",
            "MKV: good for archiving and further editing.",
            "tDesKit writes fragmented MP4: after a sudden power-off the recorded part still opens."
          ]
        },
        {
          "h": "Not in the preview yet",
          "p": [
            "Pause / resume, system audio (sound from the speakers), webcam, annotations. For a quick in-browser recording, use the online screen recorder on this site."
          ]
        }
      ],
      "app": "tDesKit tRecord: screen recording with microphone, 15–60 FPS, crash-safe fragmented MP4 or MKV, F9 start / stop.",
      "faq": [
        [
          "Can it record computer sound?",
          "The preview records the microphone; system audio is on the tRecord roadmap."
        ],
        [
          "How long can I record?",
          "No time limit – only free disk space."
        ]
      ]
    }
  },
  {
    "id": "chat",
    "topic": "dieu-khien",
    "icon": "message-circle",
    "date": D3,
    "tools": [],
    "related": [
      "hotro",
      "hotrovanphong",
      "lichsu",
      "amthanh"
    ],
    "vi": {
      "slug": "nhan-tin-chat-khi-dieu-khien-may-tinh-tu-xa",
      "name": "Nhắn tin (chat) khi đang điều khiển máy tính từ xa",
      "title": "Chat với người ngồi máy kia khi điều khiển từ xa | tDesKit",
      "desc": "Hỏi han, dặn dò người ngồi máy kia ngay trong phiên điều khiển: nút Chat ở cả hai máy, cửa sổ tự hiện khi có tin, nội dung mã hóa đầu cuối và không lưu ra đĩa.",
      "h1": "Nhắn tin (chat) khi đang điều khiển máy tính từ xa",
      "lead": "Đang sửa máy giúp đồng nghiệp mà phải gọi điện thoại để hỏi \"mật khẩu Wi-Fi là gì\", \"anh lưu file ở đâu\"? tDesKit có sẵn chat trong phiên: hai bên nhắn qua lại ngay trên màn hình, không cần app khác.",
      "secs": [
        {
          "h": "Người điều khiển",
          "ol": [
            "Trong cửa sổ phiên, bấm Chat trên thanh trên cùng.",
            "Gõ tin rồi Enter để gửi (Shift+Enter xuống dòng).",
            "Tin trả lời hiện ngay trong cửa sổ chat – cửa sổ tự hiện lên khi có tin mới."
          ]
        },
        {
          "h": "Người ngồi máy được điều khiển",
          "ol": [
            "Có tin nhắn, cửa sổ chat tự hiện trên màn hình máy này.",
            "Muốn nhắn trước: tRemote › danh sách Đang kết nối tới máy này › chọn phiên › bấm Chat.",
            "Phiên kết thúc thì cửa sổ ghi Phiên đã kết thúc – vẫn đọc được tin cũ đến khi đóng."
          ]
        },
        {
          "h": "Riêng tư",
          "ul": [
            "Tin nhắn đi trong cùng kênh mã hóa đầu cuối với hình và thao tác – kể cả khi nối qua Internet.",
            "Không lưu nội dung chat ra đĩa, không ghi vào nhật ký.",
            "Người xem trình chiếu (tShare) không chat được – họ chỉ xem."
          ]
        },
        {
          "h": "Khi nào dùng chat thay vì gọi điện?",
          "ul": [
            "Người kia đang họp, không nghe máy được.",
            "Cần gửi chính xác một đường dẫn, mã lỗi, tên tệp – chép từ chat dán vào máy luôn.",
            "Hỗ trợ nhiều người cùng lúc: mỗi phiên một cửa sổ chat riêng."
          ]
        }
      ],
      "app": "tDesKit: chat hai chiều trong phiên điều khiển, mã hóa đầu cuối, không lưu nội dung – không cần app nhắn tin khác.",
      "faq": [
        [
          "Máy kia dùng bản tDesKit cũ thì sao?",
          "Nút Chat chỉ hiện khi máy kia hỗ trợ; bản cũ thì cập nhật tDesKit ở máy đó."
        ],
        [
          "Chat bằng dòng lệnh được không?",
          "Được: tDesKit-cli --connect <ID> --chat \"nội dung\"; tin máy kia gửi in ra dạng chat …."
        ]
      ]
    },
    "en": {
      "slug": "chat-while-controlling-a-computer-remotely",
      "name": "Chat while controlling a computer remotely",
      "title": "Chat during a remote desktop session | tDesKit",
      "desc": "Ask and explain without a phone call: a Chat button on both computers, the window pops up on new messages, end-to-end encrypted and never saved to disk.",
      "h1": "Chat while controlling a computer remotely",
      "lead": "Fixing a colleague’s PC and phoning to ask \"what is the Wi-Fi password?\" or \"where did you save the file?\" tDesKit has chat built into the session: both sides message each other right on screen, no other app needed.",
      "secs": [
        {
          "h": "The person controlling",
          "ol": [
            "In the session window, click Chat on the top bar.",
            "Type and press Enter to send (Shift+Enter for a new line).",
            "Replies show up immediately – the chat window pops up on new messages."
          ]
        },
        {
          "h": "The person at the controlled computer",
          "ol": [
            "When a message arrives, the chat window opens on this computer.",
            "To write first: tRemote › Connected to this computer › select the session › Chat.",
            "When the session ends the window says The session has ended – old messages stay until you close it."
          ]
        },
        {
          "h": "Privacy",
          "ul": [
            "Messages travel in the same end-to-end encrypted channel as the picture and input – also over the Internet.",
            "Chat content is never written to disk or to the log.",
            "Presentation viewers (tShare) cannot chat – they only watch."
          ]
        },
        {
          "h": "When is chat better than a call?",
          "ul": [
            "The other person is in a meeting and cannot talk.",
            "You need an exact path, error code or file name – copy it from the chat.",
            "Supporting several people at once: one chat window per session."
          ]
        }
      ],
      "app": "tDesKit: two-way chat inside the remote session, end-to-end encrypted, nothing stored – no separate messenger needed.",
      "faq": [
        [
          "What if the other computer runs an older tDesKit?",
          "The Chat button only appears when the other side supports it; update tDesKit there."
        ],
        [
          "Can I chat from the command line?",
          "Yes: tDesKit-cli --connect <ID> --chat \"text\"; messages from the other side are printed as chat …."
        ]
      ]
    }
  },
  {
    "id": "lichsu",
    "topic": "an-toan",
    "icon": "history",
    "date": D3,
    "tools": [],
    "related": [
      "khongnguoitruc",
      "matkhau",
      "luadao"
    ],
    "vi": {
      "slug": "kiem-tra-ai-da-truy-cap-may-tinh-lich-su-ket-noi",
      "name": "Kiểm tra ai đã truy cập máy tính: lịch sử kết nối",
      "title": "Xem ai đã truy cập máy tính của bạn từ xa | tDesKit",
      "desc": "Xem mọi lần kết nối tới máy: thời điểm, thời lượng, ai vào, qua LAN hay Internet, lần sai mật khẩu và bị khoá. Lưu trên máy, không có mật khẩu hay nội dung phiên.",
      "h1": "Kiểm tra ai đã truy cập máy tính: lịch sử kết nối",
      "lead": "Bật truy cập không người trực cho máy ở văn phòng, cuối tuần muốn biết có ai vào không? Màn hình Lịch sử của tDesKit ghi lại mọi lần kết nối tới máy này – kể cả lần sai mật khẩu.",
      "secs": [
        {
          "h": "Xem lịch sử",
          "ol": [
            "Mở tDesKit › tRemote, cột Cho phép điều khiển máy này.",
            "Bấm Lịch sử dưới danh sách Đang kết nối tới máy này.",
            "Mỗi dòng: thời điểm, thời lượng, kết quả, tên máy kia, địa chỉ và cách nối."
          ]
        },
        {
          "h": "Các kết quả",
          "ul": [
            "Đã điều khiển / xem – phiên được vào.",
            "Xem trình chiếu – người xem tShare bằng mã tham gia.",
            "Bị từ chối – bạn bấm Từ chối hoặc không trả lời trong 55 giây.",
            "Sai mật khẩu – có người thử mật khẩu không đúng.",
            "Bị khoá – địa chỉ đó sai quá nhiều lần nên đang bị chặn."
          ]
        },
        {
          "h": "Cách nối cho biết điều gì?",
          "ul": [
            "Địa chỉ trong mạng nội bộ (192.168…, 10…) – máy cùng LAN / VPN.",
            "Internet + địa chỉ – qua máy chủ chuyển tiếp bằng ID.",
            "P2P + địa chỉ – qua Internet nhưng nối thẳng hai máy."
          ]
        },
        {
          "h": "Thấy điều bất thường thì làm gì?",
          "ul": [
            "Nhiều dòng Sai mật khẩu từ một địa chỉ lạ: đổi mật khẩu cố định sang mật khẩu dài hơn.",
            "Có phiên bạn không nhớ: đổi mật khẩu cố định, tắt Cho phép kết nối qua Internet nếu không cần.",
            "Lịch sử chỉ lưu trên máy này (history.csv trong thư mục dữ liệu); bấm Xoá lịch sử để xoá."
          ]
        }
      ],
      "app": "tDesKit: lịch sử kết nối tới máy – ai vào, bao lâu, qua đường nào, lần sai mật khẩu – lưu tại máy, không có nội dung phiên.",
      "faq": [
        [
          "Lịch sử có ghi mật khẩu hay nội dung màn hình không?",
          "Không. Chỉ thời điểm, thời lượng, kết quả, tên máy và địa chỉ."
        ],
        [
          "Xem lịch sử bằng dòng lệnh?",
          "tDesKit-cli --history (thêm --limit N để giới hạn số dòng)."
        ]
      ]
    },
    "en": {
      "slug": "check-who-accessed-your-computer-connection-history",
      "name": "Check who accessed your computer: connection history",
      "title": "See who accessed your computer remotely | tDesKit",
      "desc": "See every connection to this computer: time, duration, who, LAN or Internet, wrong passwords and blocks. Stored locally, no passwords or session content.",
      "h1": "Check who accessed your computer: connection history",
      "lead": "Unattended access is on for the office PC and you want to know if anyone came in over the weekend? tDesKit’s History lists every connection to this computer – including wrong-password attempts.",
      "secs": [
        {
          "h": "Open the history",
          "ol": [
            "Open tDesKit › tRemote, column Allow control of this computer.",
            "Click History below the Connected to this computer list.",
            "Each row: time, duration, result, the other computer’s name, address and connection type."
          ]
        },
        {
          "h": "Results",
          "ul": [
            "Controlled / viewed – the session got in.",
            "Presentation viewer – a tShare viewer using the join code.",
            "Declined – you clicked Decline or did not answer within 55 seconds.",
            "Wrong password – someone tried an incorrect password.",
            "Blocked – that address failed too many times and is blocked for now."
          ]
        },
        {
          "h": "What the connection type tells you",
          "ul": [
            "A local address (192.168…, 10…) – same LAN / VPN.",
            "Internet + address – through the relay server by ID.",
            "P2P + address – over the Internet but directly between the two computers."
          ]
        },
        {
          "h": "Something looks wrong?",
          "ul": [
            "Many Wrong password rows from an unknown address: switch to a longer fixed password.",
            "A session you do not recognise: change the fixed password and turn off Internet connections if you do not need them.",
            "History stays on this computer (history.csv in the data folder); Clear history removes it."
          ]
        }
      ],
      "app": "tDesKit: a local connection history – who, how long, which route, wrong passwords – no session content.",
      "faq": [
        [
          "Does the history store passwords or screen content?",
          "No. Only time, duration, result, computer name and address."
        ],
        [
          "Command line?",
          "tDesKit-cli --history (add --limit N)."
        ]
      ]
    }
  },
  {
    "id": "tatcamanhinh",
    "topic": "dieu-khien",
    "icon": "monitor",
    "date": D3,
    "tools": [],
    "related": [
      "nhieumanhinh",
      "chatluong",
      "gpu"
    ],
    "vi": {
      "slug": "xem-tat-ca-man-hinh-may-kia-cung-luc",
      "name": "Xem tất cả màn hình của máy kia cùng lúc",
      "title": "Xem tất cả màn hình của máy kia trong một khung | tDesKit",
      "desc": "Máy kia có 2–3 màn hình? Chọn Tất cả màn hình để thấy cả bàn làm việc trong một khung, kéo cửa sổ qua lại giữa các màn hình. Khi nào nên xem từng màn hình.",
      "h1": "Xem tất cả màn hình của máy kia cùng lúc",
      "lead": "Máy của kế toán, lập trình viên, phòng điều hành thường có hai ba màn hình. Xem từng màn hình thì khó kéo cửa sổ từ màn này sang màn kia. tDesKit có thêm lựa chọn Tất cả màn hình.",
      "secs": [
        {
          "h": "Cách chọn",
          "ol": [
            "Kết nối như bình thường.",
            "Ô chọn màn hình trên thanh cửa sổ phiên: mục cuối là Tất cả màn hình (chỉ có khi máy kia có từ 2 màn hình).",
            "Hình chuyển sang toàn bộ bàn làm việc; chuột và bàn phím vẫn trúng đúng vị trí trên màn hình tương ứng."
          ]
        },
        {
          "h": "Khi nào nên xem tất cả?",
          "ul": [
            "Kéo cửa sổ, tab trình duyệt từ màn hình này sang màn hình kia.",
            "Tìm cửa sổ bị mở ở màn hình phụ.",
            "Theo dõi nhiều bảng số liệu cùng lúc."
          ]
        },
        {
          "h": "Khi nào nên xem từng màn hình?",
          "ul": [
            "Đọc chữ nhỏ, sửa mã nguồn – một màn hình hiện to hơn.",
            "Mạng yếu: khung lớn tốn băng thông hơn; chọn Chất lượng Nhanh.",
            "Máy điều khiển là laptop màn hình nhỏ."
          ]
        },
        {
          "h": "Ghi chú kỹ thuật",
          "p": [
            "Khi xem tất cả màn hình, máy kia chụp cả vùng bàn làm việc ảo bằng cách thường, khung được thu nhỏ vừa tối đa 2560 điểm ảnh chiều ngang. Các màn hình khác cỡ thì vùng trống hiện màu đen."
          ]
        }
      ],
      "app": "tDesKit: xem từng màn hình hoặc tất cả màn hình của máy kia, chuột trúng đúng vị trí, đổi ngay trong phiên.",
      "faq": [
        [
          "Không thấy mục Tất cả màn hình?",
          "Máy kia chỉ có một màn hình hoặc đang dùng tDesKit bản cũ."
        ],
        [
          "Dòng lệnh?",
          "tDesKit-cli --connect <ID> --screen all."
        ]
      ]
    },
    "en": {
      "slug": "view-all-screens-of-the-remote-computer",
      "name": "View all screens of the remote computer at once",
      "title": "View all screens of a multi-monitor PC in one frame | tDesKit",
      "desc": "The other computer has 2–3 monitors? Pick All screens to see the whole desktop in one frame and drag windows between monitors. When to view one screen instead.",
      "h1": "View all screens of the remote computer at once",
      "lead": "Accountants, developers and control rooms often use two or three monitors. Viewing one at a time makes it hard to drag windows across. tDesKit adds an All screens option.",
      "secs": [
        {
          "h": "How to choose it",
          "ol": [
            "Connect as usual.",
            "In the screen picker on the session bar, the last item is All screens (only when the other computer has 2+ monitors).",
            "The whole desktop appears; mouse and keyboard still land on the right spot of the right monitor."
          ]
        },
        {
          "h": "When to view all screens",
          "ul": [
            "Dragging windows or browser tabs between monitors.",
            "Finding a window that opened on a secondary monitor.",
            "Watching several dashboards at once."
          ]
        },
        {
          "h": "When to view one screen",
          "ul": [
            "Reading small text or code – one monitor shows larger.",
            "Weak network: a bigger frame needs more bandwidth; choose Fast quality.",
            "Controlling from a small laptop screen."
          ]
        },
        {
          "h": "Technical note",
          "p": [
            "With All screens the other computer captures the whole virtual desktop with the normal capture method, scaled to at most 2560 pixels wide. Monitors of different sizes leave black areas."
          ]
        }
      ],
      "app": "tDesKit: view one monitor or all monitors of the other computer, accurate input, switch during the session.",
      "faq": [
        [
          "No All screens item?",
          "The other computer has a single monitor or runs an older tDesKit."
        ],
        [
          "Command line?",
          "tDesKit-cli --connect <ID> --screen all."
        ]
      ]
    }
  },
  {
    "id": "gpu",
    "topic": "dieu-khien",
    "icon": "zap",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "chatluong",
      "tatcamanhinh",
      "dungluongmang"
    ],
    "vi": {
      "slug": "ma-hoa-hinh-bang-card-do-hoa-nvenc-quick-sync-amf",
      "name": "Mã hóa hình bằng card đồ hoạ: NVENC, Quick Sync, AMF",
      "title": "Điều khiển từ xa nhẹ CPU hơn nhờ card đồ hoạ | tDesKit",
      "desc": "Máy kia có card NVIDIA, Intel hoặc AMD? Bật mã hóa hình bằng card đồ hoạ để nhẹ CPU, mượt hơn ở màn hình 2K / 4K. Tự quay về cách thường khi card không hỗ trợ.",
      "h1": "Mã hóa hình bằng card đồ hoạ: NVENC, Quick Sync, AMF",
      "lead": "Khi bạn điều khiển một máy, máy đó phải liên tục nén hình màn hình thành video H.264. Mặc định tDesKit dùng CPU (x264) – chạy trên mọi máy. Máy có card đồ hoạ đời mới có thể giao việc này cho card.",
      "secs": [
        {
          "h": "Bật ở đâu?",
          "ol": [
            "Trên máy được điều khiển: tDesKit › tRemote.",
            "Tích Mã hóa hình bằng card đồ hoạ khi có (NVIDIA / Intel / AMD).",
            "Phiên kết nối tiếp theo sẽ dùng card nếu được."
          ]
        },
        {
          "h": "Lợi ích",
          "ul": [
            "CPU máy kia rảnh hơn – hợp máy đang build, đang chạy phần mềm nặng.",
            "Màn hình 2K / 4K, nhiều màn hình (Tất cả màn hình) mượt hơn.",
            "Laptop đỡ nóng, đỡ hao pin khi bị điều khiển lâu."
          ]
        },
        {
          "h": "Nếu card không hỗ trợ",
          "p": [
            "tDesKit thử thật card một lần. Không có card hỗ trợ, driver cũ hoặc card không ra hình thì tự dùng lại cách thường – bạn không cần làm gì, phiên vẫn có hình. Trình chiếu (tShare) luôn dùng cách thường để người xem vào giữa chừng vẫn thấy hình ngay."
          ]
        },
        {
          "h": "Có nên bật luôn không?",
          "ul": [
            "Mặc định tắt vì card cũ, máy ảo, máy chủ không có card không được lợi gì.",
            "Card mã hóa với cùng mức chất lượng có thể tốn băng thông hơn x264 một chút – mạng yếu thì thử cả hai.",
            "Dòng lệnh: tDesKit-cli --host --hwenc."
          ]
        }
      ],
      "app": "tDesKit: tuỳ chọn mã hóa H.264 bằng NVENC / Quick Sync / AMF, tự quay về x264, không cần cài thêm gì.",
      "faq": [
        [
          "Máy điều khiển có cần card đồ hoạ không?",
          "Không. Tuỳ chọn này chỉ ở máy được điều khiển (máy nén hình)."
        ],
        [
          "Máy Linux?",
          "Linux dùng được NVENC khi có card NVIDIA và driver; không có thì dùng x264."
        ]
      ]
    },
    "en": {
      "slug": "gpu-video-encoding-nvenc-quick-sync-amf",
      "name": "GPU video encoding: NVENC, Quick Sync, AMF",
      "title": "Lighter remote desktop with GPU encoding | tDesKit",
      "desc": "The controlled PC has an NVIDIA, Intel or AMD GPU? Turn on graphics-card encoding: less CPU, smoother 2K / 4K. Falls back to normal encoding when unsupported.",
      "h1": "GPU video encoding: NVENC, Quick Sync, AMF",
      "lead": "While you control a computer, it keeps compressing its screen into H.264 video. By default tDesKit uses the CPU (x264), which works everywhere. Computers with a recent graphics card can hand that job to the GPU.",
      "secs": [
        {
          "h": "Where to turn it on",
          "ol": [
            "On the controlled computer: tDesKit › tRemote.",
            "Tick Encode video on the graphics card when available (NVIDIA / Intel / AMD).",
            "The next session uses the card when it can."
          ]
        },
        {
          "h": "Benefits",
          "ul": [
            "More free CPU on the other computer – good for build machines and heavy apps.",
            "Smoother 2K / 4K and multi-monitor (All screens) sessions.",
            "Laptops stay cooler and use less battery during long sessions."
          ]
        },
        {
          "h": "If the card is not supported",
          "p": [
            "tDesKit really tries the card once. With no supported card, an old driver or no picture, it falls back to the normal encoder automatically – nothing to do, the session still has video. Presenting (tShare) always uses the normal encoder so late viewers see the picture immediately."
          ]
        },
        {
          "h": "Should it always be on?",
          "ul": [
            "It is off by default: old cards, virtual machines and GPU-less servers gain nothing.",
            "At the same quality a GPU encoder may use slightly more bandwidth than x264 – on weak networks try both.",
            "Command line: tDesKit-cli --host --hwenc."
          ]
        }
      ],
      "app": "tDesKit: optional H.264 encoding on NVENC / Quick Sync / AMF with automatic x264 fallback – nothing extra to install.",
      "faq": [
        [
          "Does the controlling computer need a GPU?",
          "No. The option only matters on the controlled computer (the one compressing video)."
        ],
        [
          "Linux?",
          "Linux can use NVENC with an NVIDIA card and driver; otherwise x264."
        ]
      ]
    }
  },
  {
    "id": "duongnoi",
    "topic": "dieu-khien",
    "icon": "network",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "internet",
      "lan",
      "tuonglua"
    ],
    "vi": {
      "slug": "lan-p2p-hay-may-chu-chuyen-tiep-ket-noi-di-duong-nao",
      "name": "LAN, P2P hay máy chủ chuyển tiếp: kết nối đi đường nào?",
      "title": "Điều khiển từ xa đi đường nào: LAN, P2P, chuyển tiếp? | tDesKit",
      "desc": "tDesKit ưu tiên nối thẳng trong LAN, qua Internet thì thử P2P đục NAT trước, không được mới đi máy chủ chuyển tiếp. Đường nào nhanh nhất, đường nào an toàn.",
      "h1": "LAN, P2P hay máy chủ chuyển tiếp: kết nối đi đường nào?",
      "lead": "Thanh trên cửa sổ phiên ghi trực tiếp (LAN), trực tiếp qua Internet (P2P) hoặc qua máy chủ chuyển tiếp. Ba đường này khác nhau thế nào và vì sao tDesKit chọn đường đó?",
      "secs": [
        {
          "h": "1. Trực tiếp trong LAN – nhanh nhất",
          "p": [
            "Hai máy cùng mạng nội bộ hoặc cùng VPN: dữ liệu đi thẳng qua cổng 47590, độ trễ vài mili-giây. Gõ ID hay alias, tDesKit luôn tìm trong LAN trước."
          ]
        },
        {
          "h": "2. P2P qua Internet – nối thẳng xuyên NAT",
          "p": [
            "Không chung mạng, máy kia bật Cho phép kết nối qua Internet bằng ID: hai máy hẹn gặp qua máy chủ rồi thử \"đục\" NAT để nối thẳng bằng UDP. Phần lớn mạng gia đình, văn phòng làm được – hình đi thẳng, không qua máy chủ."
          ]
        },
        {
          "h": "3. Máy chủ chuyển tiếp – luôn nối được",
          "p": [
            "Mạng chặn UDP, NAT khó (một số mạng 4G, mạng công ty): dữ liệu đi qua máy chủ chuyển tiếp của tinsoftware. Chậm hơn P2P một chút nhưng hầu như luôn nối được."
          ]
        },
        {
          "h": "Đường nào cũng mã hóa đầu cuối",
          "ul": [
            "Hình, thao tác, tệp, chat mã hóa giữa hai máy – máy chủ chuyển tiếp chỉ thấy dữ liệu đã mã hóa.",
            "Gõ ID: tDesKit kiểm khoá máy kia khớp ID, máy chủ không giả được máy.",
            "Kết nối qua Internet mặc định tắt – chủ máy tự bật."
          ]
        }
      ],
      "app": "tDesKit: LAN trực tiếp, P2P đục NAT, máy chủ chuyển tiếp – tự chọn đường nhanh nhất, luôn mã hóa đầu cuối.",
      "faq": [
        [
          "Muốn buộc không đi qua máy chủ?",
          "Dòng lệnh có --no-relay; hoặc dùng VPN để hai máy chung mạng nội bộ."
        ],
        [
          "Đi qua máy chủ có tốn phí không?",
          "Không – tDesKit không yêu cầu tài khoản hay trả phí để kết nối qua Internet."
        ]
      ]
    },
    "en": {
      "slug": "lan-p2p-or-relay-which-route-does-the-connection-take",
      "name": "LAN, P2P or relay: which route does the connection take?",
      "title": "Remote desktop routes: LAN, P2P or relay? | tDesKit",
      "desc": "tDesKit prefers a direct LAN link; over the Internet it tries P2P NAT traversal first and uses the relay server only when needed. Which is fastest, which is safe.",
      "h1": "LAN, P2P or relay: which route does the connection take?",
      "lead": "The session bar says direct (LAN), direct over the Internet (P2P) or via relay server. How do these routes differ and why does tDesKit pick one?",
      "secs": [
        {
          "h": "1. Direct on the LAN – fastest",
          "p": [
            "Both computers on the same local network or VPN: data goes straight to port 47590 with a few milliseconds of latency. When you type an ID or alias, tDesKit always looks on the LAN first."
          ]
        },
        {
          "h": "2. P2P over the Internet – direct through NAT",
          "p": [
            "Different networks, and the other computer allows Internet connections by ID: both meet via the server and try to punch through NAT for a direct UDP link. Most home and office networks manage it – video goes directly, not through the server."
          ]
        },
        {
          "h": "3. Relay server – always connects",
          "p": [
            "Networks that block UDP or use strict NAT (some 4G and corporate networks): data passes through tinsoftware’s relay server. Slightly slower than P2P, but it nearly always works."
          ]
        },
        {
          "h": "Every route is end-to-end encrypted",
          "ul": [
            "Picture, input, files and chat are encrypted between the two computers – the relay only sees encrypted data.",
            "Typing the ID: tDesKit checks the other key matches the ID, so the server cannot impersonate a computer.",
            "Internet connections are off by default – the owner turns them on."
          ]
        }
      ],
      "app": "tDesKit: direct LAN, P2P NAT traversal, relay fallback – picks the fastest route, always end-to-end encrypted.",
      "faq": [
        [
          "Can I forbid the relay?",
          "The command line has --no-relay; or use a VPN so both computers share a local network."
        ],
        [
          "Does the relay cost money?",
          "No – tDesKit needs no account or payment to connect over the Internet."
        ]
      ]
    }
  },
  {
    "id": "hotrovanphong",
    "topic": "dieu-khien",
    "icon": "wrench",
    "date": D3,
    "tools": [],
    "related": [
      "chat",
      "lichsu",
      "quanlytep"
    ],
    "vi": {
      "slug": "quy-trinh-ho-tro-it-tu-xa-cho-van-phong-nho",
      "name": "Quy trình hỗ trợ IT từ xa cho văn phòng nhỏ",
      "title": "Quy trình hỗ trợ IT từ xa cho văn phòng nhỏ | tDesKit",
      "desc": "Văn phòng 5–50 máy không có IT ngồi tại chỗ: quy trình 5 bước hỗ trợ từ xa bằng tDesKit – lời mời, xác minh, chat, gửi tệp cài đặt, kiểm lịch sử sau khi xong.",
      "h1": "Quy trình hỗ trợ IT từ xa cho văn phòng nhỏ",
      "lead": "Văn phòng nhỏ thường có một người \"rành máy\" kiêm IT. Một quy trình gọn giúp hỗ trợ nhanh, đúng máy và để lại dấu vết rõ ràng.",
      "secs": [
        {
          "h": "5 bước cho mỗi yêu cầu",
          "ol": [
            "Người cần hỗ trợ mở tDesKit › tRemote › Sao chép lời mời, gửi qua Zalo / email.",
            "Người hỗ trợ bấm Dán lời mời › Kết nối – gõ ID nên không phải hỏi mã xác minh.",
            "Người dùng bấm Chấp nhận (chọn có cho điều khiển, clipboard không).",
            "Dùng Chat để hỏi thông tin, nút Tệp để gửi bộ cài, lấy tệp log về.",
            "Xong thì bấm Ngắt; người dùng xem lại tRemote › Lịch sử nếu muốn."
          ]
        },
        {
          "h": "Máy cần hỗ trợ thường xuyên",
          "ul": [
            "Đặt alias dễ nhớ theo phòng ban: ke-toan-01, le-tan…",
            "Máy chủ, máy in mã vạch, máy luôn bật: đặt mật khẩu cố định + truy cập không người trực.",
            "Máy cần vào cả khi khoá màn hình: chế độ dịch vụ Windows."
          ]
        },
        {
          "h": "Giữ an toàn cho đồng nghiệp",
          "ul": [
            "Nhắc mọi người: chỉ gửi lời mời cho người mình biết, không đọc mật khẩu cho người lạ gọi đến.",
            "Dải báo luôn hiện khi máy đang bị điều khiển, người dùng bấm Ngắt được bất cứ lúc nào.",
            "Xoá tệp chỉ làm được trên máy của chính mình – người hỗ trợ không xoá được tệp máy đồng nghiệp."
          ]
        },
        {
          "h": "Khi ở xa văn phòng",
          "p": [
            "Bật Cho phép kết nối qua Internet bằng ID trên máy cần hỗ trợ, hoặc dùng VPN công ty. Không cần mở cổng router."
          ]
        }
      ],
      "app": "tDesKit: lời mời một chạm, chat, gửi / lấy tệp, lịch sử kết nối – đủ cho IT văn phòng nhỏ, không cần tài khoản.",
      "faq": [
        [
          "Hỗ trợ nhiều máy cùng lúc được không?",
          "Được – mỗi máy một cửa sổ phiên, mỗi phiên một cửa sổ chat."
        ],
        [
          "Có ghi lại phiên làm việc thành video?",
          "Chưa có trong tRemote; có thể dùng tRecord trên máy hỗ trợ để quay lại thao tác."
        ]
      ]
    },
    "en": {
      "slug": "remote-it-support-workflow-for-small-offices",
      "name": "Remote IT support workflow for small offices",
      "title": "Remote IT support workflow for small offices | tDesKit",
      "desc": "A small office without on-site IT: a 5-step remote support routine with tDesKit – invitation, verification, chat, sending installers and checking the history.",
      "h1": "Remote IT support workflow for small offices",
      "lead": "Small offices usually have one \"computer person\" doubling as IT. A short routine makes support quick, reaches the right computer and leaves a clear trail.",
      "secs": [
        {
          "h": "5 steps per request",
          "ol": [
            "The user opens tDesKit › tRemote › Copy invitation and sends it by chat or email.",
            "The helper clicks Paste invitation › Connect – connecting by ID needs no verification prompt.",
            "The user clicks Accept (choosing control and clipboard).",
            "Use Chat to ask questions and Files to send installers or fetch log files.",
            "Click Disconnect when done; the user can review tRemote › History."
          ]
        },
        {
          "h": "Computers you support often",
          "ul": [
            "Give them aliases by department: accounting-01, reception…",
            "Servers, label printers, always-on PCs: fixed password + unattended access.",
            "PCs you need even when locked: Windows service mode."
          ]
        },
        {
          "h": "Keep colleagues safe",
          "ul": [
            "Remind everyone: send invitations only to people they know; never read a password to an unexpected caller.",
            "A bar is always shown while a computer is being controlled; the user can click Disconnect anytime.",
            "Deleting files works only on your own computer – a helper cannot delete files on a colleague’s PC."
          ]
        },
        {
          "h": "Away from the office",
          "p": [
            "Turn on Allow connections over the Internet by ID on the computer, or use the company VPN. No router ports to open."
          ]
        }
      ],
      "app": "tDesKit: one-click invitations, chat, file transfer and connection history – enough for small-office IT, no account.",
      "faq": [
        [
          "Support several PCs at once?",
          "Yes – one session window per computer, one chat window per session."
        ],
        [
          "Can sessions be recorded to video?",
          "Not in tRemote yet; tRecord on the helper’s computer can record the steps."
        ]
      ]
    }
  },
  {
    "id": "guithumuc",
    "topic": "chia-se",
    "icon": "folder-open",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "quanlytep",
      "tep",
      "duongnoi"
    ],
    "vi": {
      "slug": "gui-thu-muc-lon-giua-hai-may-tinh-nhanh-an-toan",
      "name": "Gửi thư mục lớn giữa hai máy tính nhanh và an toàn",
      "title": "Gửi thư mục lớn giữa hai máy tính, không cần USB | tDesKit",
      "desc": "Chuyển cả thư mục nhiều cấp giữa hai máy qua LAN hoặc Internet bằng cửa sổ Tệp hai cột: chọn đích, xem tiến độ, không ghi đè. Mẹo để chạy nhanh nhất.",
      "h1": "Gửi thư mục lớn giữa hai máy tính nhanh và an toàn",
      "lead": "Chép dự án, ảnh sự kiện, dữ liệu kế toán sang máy khác mà không có USB, không muốn mở thư mục chia sẻ cho cả mạng? Cửa sổ Tệp của tDesKit gửi cả thư mục qua kênh mã hóa.",
      "secs": [
        {
          "h": "Gửi cả thư mục",
          "ol": [
            "Kết nối tới máy kia (cần quyền điều khiển), bấm Tệp.",
            "Cột phải: mở thư mục đích trên máy kia.",
            "Cột trái: chọn thư mục cần gửi, bấm Gửi sang máy kia → – mọi cấp con đi kèm.",
            "Hoặc kéo thả thư mục từ Explorer vào cửa sổ Tệp."
          ]
        },
        {
          "h": "Mẹo để nhanh",
          "ul": [
            "Cùng LAN có dây là nhanh nhất; Wi-Fi 5 GHz tốt hơn 2,4 GHz.",
            "Qua Internet: P2P nhanh hơn máy chủ chuyển tiếp – xem dòng trạng thái.",
            "Hàng nghìn tệp nhỏ: nén thành một tệp .zip trước sẽ nhanh hơn."
          ]
        },
        {
          "h": "An toàn dữ liệu",
          "ul": [
            "Tệp đi trong kênh mã hóa đầu cuối, ghi tạm .part rồi mới đổi tên khi nhận đủ.",
            "Trùng tên thì thêm (2), (3)… – không ghi đè tệp có sẵn.",
            "Máy nhận kiểm chỗ trống trước khi nhận."
          ]
        },
        {
          "h": "Giới hạn hiện tại",
          "p": [
            "Đứt kết nối giữa chừng thì tệp đang gửi dở phải gửi lại (chưa có gửi tiếp từ chỗ dừng). Máy chạy chế độ dịch vụ Windows chỉ nhận tệp trong C:\\Users\\Public."
          ]
        }
      ],
      "app": "tDesKit: gửi / lấy cả thư mục nhiều cấp giữa hai máy, mã hóa đầu cuối, không ghi đè, qua LAN hoặc Internet.",
      "faq": [
        [
          "Có giới hạn dung lượng không?",
          "Không đặt giới hạn – chỉ phụ thuộc chỗ trống máy nhận và tốc độ mạng."
        ],
        [
          "Dòng lệnh?",
          "tDesKit-cli --connect <ID> --send <thư mục> --to <thư mục máy kia>."
        ]
      ]
    },
    "en": {
      "slug": "send-large-folders-between-two-computers",
      "name": "Send large folders between two computers quickly and safely",
      "title": "Send large folders between two computers | tDesKit",
      "desc": "Move whole nested folders between two PCs over LAN or the Internet with the two-pane Files window: pick the target, see progress, never overwrite. Tips for speed.",
      "h1": "Send large folders between two computers quickly and safely",
      "lead": "Copying a project, event photos or accounting data to another PC without a USB stick or a share open to the whole network? tDesKit’s Files window sends whole folders through the encrypted channel.",
      "secs": [
        {
          "h": "Send a whole folder",
          "ol": [
            "Connect to the other computer (with control permission) and click Files.",
            "Right column: open the target folder on the other computer.",
            "Left column: select the folder and click Send to other computer → – all subfolders come along.",
            "Or drag the folder from Explorer onto the Files window."
          ]
        },
        {
          "h": "Tips for speed",
          "ul": [
            "Wired LAN is fastest; 5 GHz Wi-Fi beats 2.4 GHz.",
            "Over the Internet, P2P is faster than the relay – check the status line.",
            "Thousands of small files: zip them first."
          ]
        },
        {
          "h": "Data safety",
          "ul": [
            "Files travel end-to-end encrypted and are written as .part, renamed only when complete.",
            "Name clashes get (2), (3)… – existing files are never overwritten.",
            "The receiver checks free space first."
          ]
        },
        {
          "h": "Current limits",
          "p": [
            "If the connection drops, the file in progress must be sent again (no resume yet). A computer in Windows service mode only accepts files under C:\\Users\\Public."
          ]
        }
      ],
      "app": "tDesKit: send / fetch nested folders between two computers, end-to-end encrypted, no overwrites, over LAN or Internet.",
      "faq": [
        [
          "Is there a size limit?",
          "No set limit – only the receiver’s free space and network speed."
        ],
        [
          "Command line?",
          "tDesKit-cli --connect <ID> --send <folder> --to <remote folder>."
        ]
      ]
    }
  },
  {
    "id": "khongxoatuxa",
    "topic": "an-toan",
    "icon": "trash-2",
    "date": D3,
    "tools": [],
    "related": [
      "quanlytep",
      "luadao",
      "lichsu"
    ],
    "vi": {
      "slug": "vi-sao-khong-cho-xoa-tep-tu-xa",
      "name": "Vì sao tDesKit không cho xoá tệp từ xa?",
      "title": "Vì sao không nên cho xoá tệp từ xa? | tDesKit",
      "desc": "tDesKit chỉ cho xoá tệp trên chính máy của bạn, luôn vào Thùng rác và hỏi xác nhận kỹ; máy kia từ chối mọi lệnh xoá từ xa. Lý do và cách dọn tệp an toàn.",
      "h1": "Vì sao tDesKit không cho xoá tệp từ xa?",
      "lead": "Cửa sổ Tệp của tDesKit tạo thư mục, đổi tên được ở cả hai máy, nhưng nút xoá chỉ có ở cột Máy này. Đây là lựa chọn có chủ ý để bảo vệ dữ liệu.",
      "secs": [
        {
          "h": "Rủi ro của xoá từ xa",
          "ul": [
            "Lừa đảo \"hỗ trợ kỹ thuật\" thường đe doạ hoặc xoá dữ liệu để ép nạn nhân.",
            "Bấm nhầm cột, nhầm máy khi đang mở nhiều phiên.",
            "Người ngồi máy kia không kịp thấy và ngăn lại."
          ]
        },
        {
          "h": "tDesKit làm gì?",
          "ul": [
            "Chỉ xoá được trên máy của chính bạn – cột Máy này.",
            "Hộp xác nhận liệt kê từng mục, số tệp trong thư mục, tổng dung lượng; phải tích ô đã kiểm tra mới bấm được.",
            "Luôn chuyển vào Thùng rác – khôi phục được; không vào được Thùng rác (ổ mạng, USB) thì không xoá.",
            "Máy được điều khiển tự từ chối lệnh xoá gửi từ xa – kể cả từ dòng lệnh hay bản cũ."
          ]
        },
        {
          "h": "Cần dọn tệp trên máy kia?",
          "ol": [
            "Nhắn người ngồi máy kia qua Chat để họ tự xoá.",
            "Hoặc thao tác trực tiếp trên màn hình máy kia (Explorer của máy đó) – người dùng thấy rõ từng bước.",
            "Lấy tệp về máy mình trước nếu cần lưu."
          ]
        },
        {
          "h": "Bài học chung",
          "p": [
            "Quyền càng ít thì thiệt hại khi bị lợi dụng càng nhỏ. Hãy cho phép điều khiển chỉ khi cần và ngắt ngay khi xong."
          ]
        }
      ],
      "app": "tDesKit: xoá chỉ trên máy của bạn, luôn vào Thùng rác, xác nhận kỹ – máy kia từ chối xoá từ xa.",
      "faq": [
        [
          "Lỡ xoá nhầm trên máy mình?",
          "Mở Thùng rác và khôi phục – tDesKit không xoá vĩnh viễn."
        ],
        [
          "Sau này có thêm xoá từ xa không?",
          "Không – đây là quy tắc an toàn cố định của tDesKit."
        ]
      ]
    },
    "en": {
      "slug": "why-remote-file-deletion-is-not-allowed",
      "name": "Why tDesKit does not allow remote file deletion",
      "title": "Why remote tools should not delete files | tDesKit",
      "desc": "tDesKit deletes only on your own computer, always to the Recycle Bin with a careful confirmation; the other computer refuses any remote delete. Why, and safe cleanup.",
      "h1": "Why tDesKit does not allow remote file deletion",
      "lead": "The Files window can create folders and rename on both computers, but the delete button exists only in the This computer column. That is a deliberate choice to protect data.",
      "secs": [
        {
          "h": "Risks of remote deletion",
          "ul": [
            "\"Tech support\" scams often threaten or delete data to pressure victims.",
            "Clicking the wrong column or computer with several sessions open.",
            "The person at the other computer has no time to notice and stop it."
          ]
        },
        {
          "h": "What tDesKit does",
          "ul": [
            "You can delete only on your own computer – the This computer column.",
            "The confirmation lists each item, files inside folders and total size; you must tick that you checked before the button works.",
            "Always to the Recycle Bin – recoverable; if the Bin is unavailable (network drive, USB) nothing is deleted.",
            "The controlled computer refuses delete commands sent remotely – even from the command line or older versions."
          ]
        },
        {
          "h": "Need to clean up the other computer?",
          "ol": [
            "Ask the person there via Chat to delete it themselves.",
            "Or work on the other computer’s own screen (its Explorer) – the user sees every step.",
            "Fetch the files to your computer first if you need to keep them."
          ]
        },
        {
          "h": "The general lesson",
          "p": [
            "Fewer permissions mean less damage if they are abused. Allow control only when needed and disconnect when done."
          ]
        }
      ],
      "app": "tDesKit: deletion only on your own computer, always to the Recycle Bin, careful confirmation – the other side refuses remote deletes.",
      "faq": [
        [
          "Deleted something by mistake on my computer?",
          "Open the Recycle Bin and restore it – tDesKit never deletes permanently."
        ],
        [
          "Will remote delete be added later?",
          "No – it is a fixed safety rule of tDesKit."
        ]
      ]
    }
  },
  {
    "id": "dungluongmang",
    "topic": "dieu-khien",
    "icon": "gauge",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "chatluong",
      "gpu",
      "duongnoi"
    ],
    "vi": {
      "slug": "dieu-khien-tu-xa-ton-bao-nhieu-dung-luong-4g",
      "name": "Điều khiển từ xa tốn bao nhiêu dung lượng 4G?",
      "title": "Điều khiển từ xa tốn bao nhiêu dung lượng 4G / 5G? | tDesKit",
      "desc": "Ước tính dung lượng khi điều khiển máy tính từ xa qua 4G: màn hình đứng yên tốn rất ít, video nhiều chuyển động tốn nhiều. Chọn chất lượng, độ phân giải để tiết kiệm.",
      "h1": "Điều khiển từ xa tốn bao nhiêu dung lượng 4G?",
      "lead": "Phát Wi-Fi từ điện thoại để hỗ trợ máy ở xa, liệu có hết gói dữ liệu? Câu trả lời phụ thuộc màn hình máy kia đứng yên hay chuyển động nhiều.",
      "secs": [
        {
          "h": "Màn hình đứng yên tốn rất ít",
          "p": [
            "tDesKit nén hình thành video H.264: khi màn hình gần như không đổi (gõ văn bản, đọc email), mỗi khung chỉ gửi phần thay đổi nên lưu lượng rất thấp. Lưu lượng tăng mạnh khi cuộn trang liên tục, xem video, kéo cửa sổ."
          ]
        },
        {
          "h": "Trần lưu lượng theo chất lượng",
          "ul": [
            "Nhanh: tối đa khoảng 3 Mbps ở 1080p 30 khung / giây.",
            "Cân bằng: tối đa khoảng 8 Mbps.",
            "Nét chữ: tối đa khoảng 20 Mbps – chỉ nên dùng trong LAN.",
            "Đây là trần khi màn hình thay đổi liên tục; dùng công cụ Tính băng thông trên trang này để ước theo độ phân giải và FPS."
          ]
        },
        {
          "h": "Mẹo tiết kiệm dữ liệu",
          "ul": [
            "Chọn Chất lượng Nhanh trong cửa sổ phiên.",
            "Xem một màn hình thay vì Tất cả màn hình.",
            "Không mở video trên máy kia khi không cần; đóng hiệu ứng động.",
            "Ngắt phiên khi xong – phiên mở không làm gì vẫn tốn một ít."
          ]
        },
        {
          "h": "Dòng trạng thái cho biết gì",
          "p": [
            "Thanh trên cửa sổ phiên hiện tốc độ thực tế (Mbps) và số khung / giây – nhân với số giây để ước dung lượng đã dùng."
          ]
        }
      ],
      "app": "tDesKit: H.264 có trần bitrate theo chất lượng, hiện Mbps thực tế – dễ kiểm soát dung lượng 4G.",
      "faq": [
        [
          "1 giờ hỗ trợ văn phòng tốn bao nhiêu?",
          "Thao tác văn phòng thông thường thường chỉ vài trăm MB mỗi giờ ở chất lượng Nhanh; xem video liên tục có thể vượt 1 GB."
        ],
        [
          "Truyền tệp có tính vào không?",
          "Có – tệp gửi đi tính đúng dung lượng tệp."
        ]
      ]
    },
    "en": {
      "slug": "how-much-mobile-data-does-remote-desktop-use",
      "name": "How much mobile data does remote desktop use?",
      "title": "How much 4G / 5G data does remote desktop use? | tDesKit",
      "desc": "Estimate data use when controlling a computer over 4G: a still screen uses very little, lots of motion uses much more. Choose quality and resolution to save data.",
      "h1": "How much mobile data does remote desktop use?",
      "lead": "Tethering from your phone to help a remote PC – will it eat your data plan? It depends on whether the other screen stays still or keeps moving.",
      "secs": [
        {
          "h": "A still screen uses very little",
          "p": [
            "tDesKit compresses the screen as H.264 video: when the screen barely changes (typing, reading email) each frame only carries the changes, so traffic is very low. It rises sharply with constant scrolling, video playback and dragging windows."
          ]
        },
        {
          "h": "Bitrate caps by quality",
          "ul": [
            "Fast: at most about 3 Mbps at 1080p 30 fps.",
            "Balanced: at most about 8 Mbps.",
            "Sharp text: at most about 20 Mbps – LAN only.",
            "These are caps for a constantly changing screen; use the Bandwidth calculator on this site for your resolution and FPS."
          ]
        },
        {
          "h": "Data-saving tips",
          "ul": [
            "Choose Fast quality in the session window.",
            "View one monitor instead of All screens.",
            "Avoid playing video on the other computer; turn off animations.",
            "Disconnect when done – an idle open session still uses a little."
          ]
        },
        {
          "h": "What the status line tells you",
          "p": [
            "The session bar shows actual speed (Mbps) and frames per second – multiply by seconds to estimate data used."
          ]
        }
      ],
      "app": "tDesKit: H.264 with quality-based bitrate caps and a live Mbps readout – easy to keep 4G data in check.",
      "faq": [
        [
          "One hour of office support?",
          "Typical office work is usually a few hundred MB per hour on Fast; continuous video can exceed 1 GB."
        ],
        [
          "Do file transfers count?",
          "Yes – files use exactly their size."
        ]
      ]
    }
  },
  {
    "id": "clipboard",
    "topic": "an-toan",
    "icon": "clipboard-copy",
    "date": D3,
    "tools": [],
    "related": [
      "matkhau",
      "luadao",
      "tiengviet"
    ],
    "vi": {
      "slug": "dong-bo-clipboard-khi-dieu-khien-tu-xa-an-toan",
      "name": "Đồng bộ clipboard khi điều khiển từ xa có an toàn không?",
      "title": "Đồng bộ clipboard khi điều khiển từ xa có an toàn? | tDesKit",
      "desc": "Sao chép ở máy này dán ở máy kia rất tiện nhưng clipboard hay chứa mật khẩu, số tài khoản. tDesKit chỉ đồng bộ khi được phép, không gửi nội dung có từ trước phiên.",
      "h1": "Đồng bộ clipboard khi điều khiển từ xa có an toàn không?",
      "lead": "Clipboard là nơi bạn vừa chép mật khẩu, số tài khoản, mã OTP. Đồng bộ clipboard giữa hai máy tiện nhưng cần kiểm soát. Đây là cách tDesKit xử lý.",
      "secs": [
        {
          "h": "Mặc định tắt, chủ máy quyết định",
          "ul": [
            "Ô Mặc định cho đồng bộ clipboard (chữ) ở máy được điều khiển – mặc định không tích.",
            "Hộp Chấp nhận cho chọn có cho clipboard với từng phiên.",
            "Quyền kiểm ở máy được điều khiển với từng tin – thu hồi được giữa phiên."
          ]
        },
        {
          "h": "Không gửi nội dung cũ",
          "p": [
            "Khi phiên bắt đầu, tDesKit không gửi thứ đang nằm sẵn trong clipboard – chỉ gửi nội dung bạn chép sau đó. Mật khẩu bạn chép trước khi cho người khác vào sẽ không lọt sang."
          ]
        },
        {
          "h": "Giới hạn để an toàn",
          "ul": [
            "Chỉ đồng bộ chữ (văn bản), tối đa 1 MB.",
            "Máy điều khiển chỉ nhận clipboard khi phiên thật sự được phép – máy kia không tự ghi đè clipboard của bạn được.",
            "Nội dung clipboard không ghi vào nhật ký."
          ]
        },
        {
          "h": "Thói quen tốt",
          "ul": [
            "Trước khi cho người lạ điều khiển: chép một chữ bất kỳ để \"xoá\" clipboard.",
            "Không bật clipboard nếu không cần.",
            "Cần gửi đoạn chữ dài: dùng Chat – thấy rõ mình gửi gì."
          ]
        }
      ],
      "app": "tDesKit: đồng bộ clipboard chữ chỉ khi chủ máy cho phép, không gửi nội dung có từ trước phiên, giới hạn 1 MB.",
      "faq": [
        [
          "Chép ảnh, tệp qua clipboard được không?",
          "Chưa – chỉ chữ. Tệp thì dùng cửa sổ Tệp."
        ],
        [
          "Gửi clipboard một lần?",
          "Nút Gửi clipboard trong cửa sổ phiên gửi chữ đang chép sang máy kia khi phiên có quyền clipboard."
        ]
      ]
    },
    "en": {
      "slug": "is-clipboard-sync-safe-in-remote-desktop",
      "name": "Is clipboard sync safe in remote desktop?",
      "title": "Is clipboard sync safe in remote desktop? | tDesKit",
      "desc": "Copy here, paste there is handy, but the clipboard often holds passwords and account numbers. tDesKit syncs only when allowed and never sends what was copied before.",
      "h1": "Is clipboard sync safe in remote desktop?",
      "lead": "The clipboard is where you just copied a password, an account number, a one-time code. Syncing it between two computers is handy but needs control. Here is how tDesKit handles it.",
      "secs": [
        {
          "h": "Off by default, the owner decides",
          "ul": [
            "Default clipboard sync (text) on the controlled computer – unticked by default.",
            "The Accept dialog lets you allow the clipboard per session.",
            "Permission is checked on the controlled computer for every message – revocable mid-session."
          ]
        },
        {
          "h": "Nothing from before the session",
          "p": [
            "When a session starts, tDesKit does not send what is already in the clipboard – only what you copy afterwards. A password copied before you let someone in does not leak."
          ]
        },
        {
          "h": "Limits for safety",
          "ul": [
            "Text only, up to 1 MB.",
            "The controlling computer accepts clipboard data only when the session actually allows it – the other side cannot overwrite your clipboard on its own.",
            "Clipboard content is never written to the log."
          ]
        },
        {
          "h": "Good habits",
          "ul": [
            "Before letting a stranger control your PC, copy any random word to \"clear\" the clipboard.",
            "Leave the clipboard off if you do not need it.",
            "For long text, use Chat – you see exactly what you send."
          ]
        }
      ],
      "app": "tDesKit: text clipboard sync only when the owner allows it, nothing from before the session, 1 MB limit.",
      "faq": [
        [
          "Images or files via clipboard?",
          "Not yet – text only. Use the Files window for files."
        ],
        [
          "Send the clipboard once?",
          "Send clipboard in the session window sends the copied text when the session has clipboard permission."
        ]
      ]
    }
  },
  {
    "id": "quaybaoloi",
    "topic": "quay",
    "icon": "circle-dot",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quayvung",
      "quaymicro",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "quay-video-bao-loi-phan-mem-gui-it",
      "name": "Quay video báo lỗi phần mềm gửi đội IT",
      "title": "Quay video báo lỗi phần mềm gửi đội IT | tDesKit",
      "desc": "Một video 30 giây cho thấy lỗi tốt hơn 10 tin nhắn mô tả. Quay đúng cửa sổ lỗi bằng tRecord, bật micro để giải thích, chọn khung nhẹ để gửi qua Zalo / email.",
      "h1": "Quay video báo lỗi phần mềm gửi đội IT",
      "lead": "\"Bấm vào là treo\", \"lúc được lúc không\" – mô tả lỗi bằng chữ rất khó. Một video ngắn quay đúng các bước giúp IT hoặc nhà cung cấp phần mềm hiểu ngay.",
      "secs": [
        {
          "h": "Quay đúng vùng",
          "ol": [
            "Mở tDesKit › tRecord › Chọn vùng, kéo khung quanh cửa sổ phần mềm bị lỗi.",
            "Tích Con trỏ chuột để người xem thấy bạn bấm vào đâu.",
            "Tích Micro nếu muốn vừa làm vừa nói."
          ]
        },
        {
          "h": "Quay các bước",
          "ol": [
            "Bấm F9 để bắt đầu.",
            "Làm lại từ đầu các bước dẫn tới lỗi, chậm rãi.",
            "Để thông báo lỗi hiện vài giây rồi bấm F9 để dừng."
          ]
        },
        {
          "h": "Gửi đi gọn nhẹ",
          "ul": [
            "Chất lượng Nhẹ, 15 khung / giây là đủ cho phần mềm văn phòng.",
            "Chọn MP4 – mở được trên điện thoại, trình duyệt.",
            "Kèm phiên bản phần mềm, thời điểm lỗi trong tin nhắn."
          ]
        },
        {
          "h": "Lưu ý riêng tư",
          "p": [
            "Quay vùng thay vì cả màn hình để không lộ email, tin nhắn, mật khẩu khác. Xem lại video trước khi gửi."
          ]
        }
      ],
      "app": "tDesKit tRecord: quay đúng vùng cửa sổ lỗi, có con trỏ và micro, MP4 nhẹ để gửi đi.",
      "faq": [
        [
          "Không cài được phần mềm trên máy công ty?",
          "Dùng công cụ Quay màn hình online trên trang này – chạy trong trình duyệt, không gửi video đi đâu."
        ],
        [
          "IT muốn xem trực tiếp?",
          "Gửi lời mời tDesKit để IT điều khiển và xem lỗi tận nơi."
        ]
      ]
    },
    "en": {
      "slug": "record-a-bug-report-video-for-it",
      "name": "Record a bug report video for IT",
      "title": "Record a bug report video for IT | tDesKit",
      "desc": "A 30-second video shows a bug better than ten messages. Record just the faulty window with tRecord, narrate with the mic and choose a light setting for chat or email.",
      "h1": "Record a bug report video for IT",
      "lead": "\"It freezes when I click\", \"sometimes it works\" – bugs are hard to describe in words. A short video of the exact steps lets IT or the vendor understand at once.",
      "secs": [
        {
          "h": "Record the right region",
          "ol": [
            "Open tDesKit › tRecord › Choose region and drag around the faulty app’s window.",
            "Tick Mouse cursor so viewers see where you click.",
            "Tick Microphone to explain while you work."
          ]
        },
        {
          "h": "Record the steps",
          "ol": [
            "Press F9 to start.",
            "Repeat the steps that lead to the bug, slowly.",
            "Leave the error on screen for a few seconds, then press F9 to stop."
          ]
        },
        {
          "h": "Send it light",
          "ul": [
            "Light quality at 15 FPS is enough for office software.",
            "Choose MP4 – it plays on phones and browsers.",
            "Add the software version and time of the error in your message."
          ]
        },
        {
          "h": "Privacy note",
          "p": [
            "Record a region rather than the whole screen so other emails, chats or passwords are not exposed. Watch the video before sending."
          ]
        }
      ],
      "app": "tDesKit tRecord: record just the faulty window with cursor and mic, light MP4 to share.",
      "faq": [
        [
          "Cannot install software on a work PC?",
          "Use the online screen recorder on this site – it runs in the browser and uploads nothing."
        ],
        [
          "IT wants to see it live?",
          "Send a tDesKit invitation so IT can connect and look directly."
        ]
      ]
    }
  },
  {
    "id": "khongtaikhoan",
    "topic": "dieu-khien",
    "icon": "shield-check",
    "date": D3,
    "tools": [],
    "related": [
      "idmay",
      "duongnoi",
      "lichsu"
    ],
    "vi": {
      "slug": "phan-mem-dieu-khien-may-tinh-tu-xa-khong-can-tai-khoan",
      "name": "Phần mềm điều khiển máy tính từ xa không cần tài khoản",
      "title": "Điều khiển từ xa không cần đăng ký tài khoản | tDesKit",
      "desc": "Không đăng ký, không đăng nhập, không gửi danh bạ máy lên mây: tDesKit dùng ID 9 số từ khoá riêng của máy. Ưu nhược so với phần mềm cần tài khoản, cách dùng an toàn.",
      "h1": "Phần mềm điều khiển máy tính từ xa không cần tài khoản",
      "lead": "Nhiều phần mềm điều khiển từ xa bắt đăng ký tài khoản, đồng bộ danh sách máy lên máy chủ. tDesKit chọn hướng khác: không tài khoản, không telemetry. Điều đó có nghĩa gì với bạn?",
      "secs": [
        {
          "h": "Không tài khoản thì nhận ra máy bằng gì?",
          "p": [
            "Mỗi máy có cặp khoá mã hóa riêng sinh ngay trên máy. ID 9 số tính từ khoá đó; khi kết nối bằng ID, tDesKit kiểm máy kia giữ đúng khoá – không cần máy chủ nào \"chứng nhận\" bằng tài khoản."
          ]
        },
        {
          "h": "Ưu điểm",
          "ul": [
            "Cài xong dùng ngay, không email, không mật khẩu tài khoản để bị lộ.",
            "Danh sách máy đã tin, mật khẩu đã lưu chỉ nằm trên máy của bạn (đã mã hóa).",
            "Không có tài khoản trung tâm để kẻ xấu chiếm rồi vào mọi máy."
          ]
        },
        {
          "h": "Nhược điểm cần biết",
          "ul": [
            "Không đồng bộ danh sách máy giữa các máy điều khiển – mỗi máy tự nhớ.",
            "Không có trang quản trị tập trung cho hàng trăm máy.",
            "Mất thư mục dữ liệu thì phải tin lại các máy (bấm Có khi hỏi mã xác minh)."
          ]
        },
        {
          "h": "Dùng an toàn",
          "ul": [
            "Gõ ID thay vì IP để tự xác minh máy.",
            "Mật khẩu cố định ≥ 10 ký tự cho máy không người trực; xem Lịch sử định kỳ.",
            "Kết nối qua Internet chỉ bật trên máy cần."
          ]
        }
      ],
      "app": "tDesKit: điều khiển từ xa không tài khoản, không telemetry – ID từ khoá riêng, mã hóa đầu cuối, dữ liệu nằm trên máy bạn.",
      "faq": [
        [
          "Không tài khoản thì kết nối qua Internet thế nào?",
          "Máy bật Cho phép kết nối qua Internet bằng ID sẽ chứng minh với máy chủ chuyển tiếp rằng nó giữ khoá của ID – không cần đăng nhập."
        ],
        [
          "Có bản Pro cần tài khoản không?",
          "Bản quyền tKit dùng mã bản quyền, không cần tài khoản để điều khiển."
        ]
      ]
    },
    "en": {
      "slug": "remote-desktop-software-without-an-account",
      "name": "Remote desktop software without an account",
      "title": "Remote desktop with no account sign-up | tDesKit",
      "desc": "No sign-up, no login, no device list in the cloud: tDesKit uses a 9-digit ID from each computer’s own key. Pros and cons versus account-based tools, and safe use.",
      "h1": "Remote desktop software without an account",
      "lead": "Many remote desktop tools require an account and sync your device list to their servers. tDesKit takes another path: no account, no telemetry. What does that mean for you?",
      "secs": [
        {
          "h": "Without accounts, how are computers recognised?",
          "p": [
            "Each computer generates its own key pair locally. The 9-digit ID is derived from that key; when you connect by ID, tDesKit checks the other side holds the right key – no server needs to vouch for it with an account."
          ]
        },
        {
          "h": "Advantages",
          "ul": [
            "Install and use – no email, no account password to leak.",
            "Trusted computers and saved passwords stay on your computer (encrypted).",
            "No central account an attacker could take over to reach every machine."
          ]
        },
        {
          "h": "Trade-offs",
          "ul": [
            "No device list sync between controlling computers – each remembers its own.",
            "No central admin console for hundreds of machines.",
            "Lose the data folder and you re-trust computers (click Yes at the verification prompt)."
          ]
        },
        {
          "h": "Using it safely",
          "ul": [
            "Type the ID rather than the IP to verify automatically.",
            "Fixed passwords of 10+ characters for unattended PCs; review the History regularly.",
            "Enable Internet connections only where needed."
          ]
        }
      ],
      "app": "tDesKit: remote desktop with no account and no telemetry – keys on your computer, end-to-end encryption.",
      "faq": [
        [
          "How do Internet connections work without an account?",
          "A computer that allows Internet connections by ID proves to the relay that it holds the ID’s key – no login."
        ],
        [
          "Does a Pro version need an account?",
          "tKit licences use a licence key; no account is needed to connect."
        ]
      ]
    }
  },
  {
    "id": "amthanh",
    "topic": "dieu-khien",
    "icon": "volume-2",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "chat",
      "dungluongmang",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "nghe-am-thanh-may-kia-khi-dieu-khien-tu-xa",
      "name": "Nghe âm thanh máy kia khi điều khiển từ xa",
      "title": "Nghe âm thanh máy kia khi điều khiển từ xa | tDesKit",
      "desc": "Nghe tiếng video, thông báo, lỗi phát ra từ máy kia khi điều khiển từ xa: Opus ~64 kb/s mã hóa đầu cuối, chủ máy cho hoặc không, người điều khiển tắt bằng một nút.",
      "h1": "Nghe âm thanh máy kia khi điều khiển từ xa",
      "lead": "Sửa lỗi \"máy không có tiếng\", kiểm tra bài giảng, nghe tiếng báo lỗi của phần mềm – nhiều việc cần nghe được máy kia chứ không chỉ nhìn. tDesKit gửi kèm âm thanh đang phát trên máy được điều khiển.",
      "secs": [
        {
          "h": "Người điều khiển",
          "ol": [
            "Kết nối như bình thường – nếu máy kia cho phép, thanh cửa sổ phiên có nút Âm thanh và tiếng tự phát ra loa máy bạn.",
            "Bấm Âm thanh để tắt tiếng (nút đổi thành Tắt tiếng); máy kia ngừng gửi nên đỡ tốn mạng.",
            "Bấm lại để nghe tiếp."
          ]
        },
        {
          "h": "Chủ máy được điều khiển",
          "ul": [
            "Ô Cho máy điều khiển nghe âm thanh máy này trong tRemote – mặc định bật.",
            "Bỏ tích thì tiếng dừng ngay, kể cả phiên đang chạy.",
            "Dải báo đang bị điều khiển vẫn luôn hiện như thường."
          ]
        },
        {
          "h": "Chất lượng và dung lượng",
          "ul": [
            "Âm thanh nén Opus khoảng 64 kb/s – rất nhỏ so với hình (vài Mbps).",
            "Đi trong cùng kênh mã hóa đầu cuối với hình, qua LAN, P2P hay máy chủ chuyển tiếp đều vậy.",
            "Không lưu âm thanh ra đĩa."
          ]
        },
        {
          "h": "Hệ điều hành",
          "ul": [
            "Máy được điều khiển Windows: thu tiếng của loa mặc định.",
            "Máy được điều khiển Linux: cần PulseAudio hoặc PipeWire (bản desktop thường có sẵn).",
            "Máy không có thiết bị phát âm thanh (một số máy chủ, máy ảo) thì nút Âm thanh không hiện.",
            "Chưa có: gửi tiếng micro của bạn sang máy kia, âm thanh trong trình chiếu tShare."
          ]
        }
      ],
      "app": "tDesKit: nghe âm thanh máy kia trong phiên điều khiển – Opus nhẹ, mã hóa đầu cuối, chủ máy cho phép, tắt bằng một nút.",
      "faq": [
        [
          "Âm thanh có bị trễ so với hình không?",
          "tDesKit giữ trễ âm thanh thấp (khoảng 0,1–0,2 giây); mạng chập chờn có thể lệch nhẹ."
        ],
        [
          "Ghi lại tiếng máy kia được không?",
          "Dòng lệnh có --save-audio để ghi ra tệp Opus khi cần kiểm thử."
        ]
      ]
    },
    "en": {
      "slug": "hear-the-remote-computer-sound",
      "name": "Hear the remote computer’s sound",
      "title": "Hear the other computer’s sound remotely | tDesKit",
      "desc": "Hear videos, notifications and error beeps from the computer you control: Opus at ~64 kb/s, end-to-end encrypted, the owner allows it, you mute with one button.",
      "h1": "Hear the remote computer’s sound",
      "lead": "Fixing \"no sound\", checking a lecture, hearing an app’s error beep – many jobs need to hear the other computer, not just see it. tDesKit sends the sound playing on the controlled computer along with the picture.",
      "secs": [
        {
          "h": "The person controlling",
          "ol": [
            "Connect as usual – if the other computer allows it, the session bar shows a Sound button and the sound plays on your speakers.",
            "Click Sound to mute (it turns into Muted); the other computer stops sending, saving bandwidth.",
            "Click again to listen."
          ]
        },
        {
          "h": "The owner of the controlled computer",
          "ul": [
            "Let the controlling computer hear this computer’s sound in tRemote – on by default.",
            "Untick it and the sound stops at once, even in running sessions.",
            "The being-controlled bar is always shown as usual."
          ]
        },
        {
          "h": "Quality and bandwidth",
          "ul": [
            "Sound is Opus at about 64 kb/s – tiny compared with video (a few Mbps).",
            "It travels in the same end-to-end encrypted channel as the picture, over LAN, P2P or relay.",
            "Sound is never saved to disk."
          ]
        },
        {
          "h": "Operating systems",
          "ul": [
            "Controlled Windows PC: captures the default speakers.",
            "Controlled Linux PC: needs PulseAudio or PipeWire (usual on desktops).",
            "No audio output device (some servers, VMs): the Sound button does not appear.",
            "Not yet: sending your microphone to the other side, sound in tShare presentations."
          ]
        }
      ],
      "app": "tDesKit: hear the other computer during remote control – light Opus, end-to-end encrypted, owner-approved, one-click mute.",
      "faq": [
        [
          "Is the sound behind the picture?",
          "tDesKit keeps audio latency low (about 0.1–0.2 s); unstable networks can drift slightly."
        ],
        [
          "Can I record the other computer’s sound?",
          "The command line has --save-audio to write an Opus file for testing."
        ]
      ]
    }
  },
  ...MORE_ARTICLES,
  {
    "id": "damthoai",
    "topic": "dieu-khien",
    "icon": "phone",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "chat",
      "amthanh",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "dam-thoai-noi-chuyen-khi-dieu-khien-may-tinh-tu-xa",
      "name": "Đàm thoại (nói chuyện) khi điều khiển máy tính từ xa",
      "title": "Đàm thoại bằng micro khi điều khiển máy tính từ xa | tDesKit",
      "desc": "Vừa điều khiển vừa nói chuyện với người ngồi máy kia: bấm Đàm thoại, người kia bấm Nghe máy thì micro hai bên mới bật. Mã hóa đầu cuối, nên dùng tai nghe.",
      "h1": "Đàm thoại (nói chuyện) khi điều khiển máy tính từ xa",
      "lead": "Hướng dẫn đồng nghiệp từng bước sẽ nhanh hơn nhiều khi nói được với nhau. tDesKit có đàm thoại ngay trong phiên điều khiển – nhưng micro máy kia chỉ bật khi người ngồi đó đồng ý.",
      "secs": [
        {
          "h": "Gọi",
          "ol": [
            "Trong cửa sổ phiên, bấm Đàm thoại – nút thành Đang gọi….",
            "Máy kia hiện hộp \"… muốn đàm thoại với bạn\" với hai nút Nghe máy / Từ chối.",
            "Người kia bấm Nghe máy: hai bên nói chuyện qua micro và loa; nút của bạn thành Kết thúc."
          ]
        },
        {
          "h": "Quyền riêng tư của người bị điều khiển",
          "ul": [
            "Micro chỉ bật sau khi người ngồi máy bấm Nghe máy – không có cách mở micro lén.",
            "Trong lúc nói luôn có cửa sổ đỏ \"micro máy này đang bật\" với nút Kết thúc; đóng cửa sổ cũng là kết thúc.",
            "Máy không có người (chế độ dịch vụ, truy cập không người trực) tự từ chối.",
            "Giọng nói đi trong kênh mã hóa đầu cuối, không ghi âm."
          ]
        },
        {
          "h": "Âm thanh rõ hơn",
          "ul": [
            "Dùng tai nghe ở cả hai bên để không vọng tiếng (loa phát lại lọt vào micro).",
            "Trong lúc đàm thoại, tiếng loa máy kia tạm không gửi sang để tránh vọng.",
            "Giọng nói nén Opus khoảng 32 kb/s – rất nhẹ, kể cả qua 4G."
          ]
        },
        {
          "h": "Khi nào dùng chat, khi nào đàm thoại?",
          "p": [
            "Chat hợp gửi chính xác đường dẫn, mã lỗi, mật khẩu Wi-Fi; đàm thoại hợp hướng dẫn nhiều bước, người dùng lớn tuổi, hoặc khi cần hỏi nhanh liên tục."
          ]
        }
      ],
      "app": "tDesKit: đàm thoại hai chiều trong phiên điều khiển – người kia bấm Nghe máy mới bật micro, luôn có báo \"micro đang bật\".",
      "faq": [
        [
          "Máy kia không có micro thì sao?",
          "Bạn vẫn nói được (máy kia nghe qua loa); người kia trả lời bằng chat."
        ],
        [
          "Có ghi âm cuộc nói chuyện không?",
          "Không – tDesKit không lưu giọng nói."
        ]
      ]
    },
    "en": {
      "slug": "voice-talk-during-remote-desktop",
      "name": "Voice talk during remote desktop",
      "title": "Voice talk while controlling a computer remotely | tDesKit",
      "desc": "Control and talk with the person at the other computer: click Talk; their microphone turns on only after they click Answer. End-to-end encrypted; use a headset.",
      "h1": "Voice talk during remote desktop",
      "lead": "Walking a colleague through steps is much faster when you can talk. tDesKit has voice talk inside the remote session – but the other computer’s microphone turns on only if the person there agrees.",
      "secs": [
        {
          "h": "Calling",
          "ol": [
            "In the session window click Talk – the button shows Calling….",
            "The other computer shows \"… wants to talk with you\" with Answer / Decline.",
            "When they click Answer you talk through microphones and speakers; your button turns into End."
          ]
        },
        {
          "h": "Privacy of the person being helped",
          "ul": [
            "The microphone turns on only after the person clicks Answer – no way to open it silently.",
            "While talking a red window always says \"this computer’s microphone is on\" with End; closing it ends the talk.",
            "Computers nobody sits at (service mode, unattended access) decline automatically.",
            "Voice travels end-to-end encrypted and is never recorded."
          ]
        },
        {
          "h": "Clearer sound",
          "ul": [
            "Use headsets on both sides to avoid echo (speakers leaking into the microphone).",
            "During a talk the other computer’s speaker sound is paused to avoid echo.",
            "Voice is Opus at about 32 kb/s – very light, even over 4G."
          ]
        },
        {
          "h": "Chat or talk?",
          "p": [
            "Chat is best for exact paths, error codes and Wi-Fi passwords; talking is best for multi-step guidance, older users or rapid back-and-forth questions."
          ]
        }
      ],
      "app": "tDesKit: two-way voice inside remote sessions – the microphone opens only after Answer, always with a \"microphone on\" notice.",
      "faq": [
        [
          "The other computer has no microphone?",
          "You can still talk (they hear you on their speakers); they can reply by chat."
        ],
        [
          "Are talks recorded?",
          "No – tDesKit never stores voice."
        ]
      ]
    }
  },
  {
    "id": "bangnhieumay",
    "topic": "dieu-khien",
    "icon": "layout-grid",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "khongnguoitruc",
      "wol",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "xem-nhieu-may-tinh-cung-luc-bang-nhieu-may",
      "name": "Xem nhiều máy tính cùng lúc trên một màn hình",
      "title": "Xem nhiều máy tính cùng lúc trên một màn hình | tDesKit",
      "desc": "Theo dõi máy chủ, máy build, máy quầy cùng lúc: bảng nhiều máy của tDesKit hiện tối đa 16 máy đã tin dạng hình nhỏ, chỉ xem, nhẹ mạng; bấm đúp để điều khiển.",
      "h1": "Xem nhiều máy tính cùng lúc trên một màn hình",
      "lead": "Phòng IT nhỏ thường phải để mắt tới vài máy luôn bật: máy chủ, máy build, máy in tem, máy quầy. Mở từng phiên rất mất công – bảng nhiều máy của tDesKit cho thấy tất cả trong một cửa sổ.",
      "secs": [
        {
          "h": "Chuẩn bị",
          "ol": [
            "Trên mỗi máy cần theo dõi: đặt mật khẩu cố định và bật Truy cập không người trực.",
            "Từ máy của bạn, kết nối tới từng máy một lần bằng mật khẩu cố định, để tích Nhớ mật khẩu cố định (mật khẩu được mã hóa trên máy bạn)."
          ]
        },
        {
          "h": "Mở bảng",
          "ol": [
            "tRemote › nút Bảng nhiều máy trên thanh trên cùng.",
            "Mỗi máy là một ô hình nhỏ, tên và tốc độ ở dưới; tối đa 16 máy.",
            "Bấm đúp một ô để mở phiên điều khiển đầy đủ trong cửa sổ riêng."
          ]
        },
        {
          "h": "Nhẹ mạng, minh bạch",
          "ul": [
            "Mỗi ô chỉ xem, 5 khung/giây, hình nhỏ, không âm thanh – thường vài trăm kb/s mỗi máy.",
            "Máy được xem vẫn hiện dải báo đang có người kết nối như mọi phiên – không có chế độ xem lén.",
            "Máy mất kết nối hoặc tắt: ô báo và tự nối lại sau 15 giây. Đóng bảng là ngắt hết."
          ]
        },
        {
          "h": "Kết hợp",
          "ul": [
            "Máy đang tắt: chọn trong danh sách máy đã tin, bấm Bật máy (Wake-on-LAN).",
            "Máy ở chi nhánh: bật kết nối qua Internet bằng ID – bảng nhắm máy bằng ID nên đi được cả qua Internet."
          ]
        }
      ],
      "app": "tDesKit: bảng nhiều máy – xem tối đa 16 máy đã tin cùng lúc, chỉ xem, nhẹ mạng; bấm đúp để điều khiển.",
      "faq": [
        [
          "Vì sao máy của tôi không hiện trên bảng?",
          "Bảng chỉ hiện máy đã tin có lưu mật khẩu cố định – mật khẩu một lần thì cần người bấm Chấp nhận mỗi lần."
        ],
        [
          "Điều khiển trực tiếp trên ô được không?",
          "Không – ô chỉ xem; bấm đúp để mở phiên điều khiển đầy đủ."
        ]
      ]
    },
    "en": {
      "slug": "watch-many-computers-at-once-multi-computer-board",
      "name": "Watch many computers at once on one screen",
      "title": "Watch many computers at once on one screen | tDesKit",
      "desc": "Keep an eye on servers, build machines and counters together: tDesKit’s board shows up to 16 trusted computers as small view-only tiles; double-click to control.",
      "h1": "Watch many computers at once on one screen",
      "lead": "Small IT teams keep watch over a few always-on computers: servers, build machines, label printers, counters. Opening each session is tedious – tDesKit’s multi-computer board shows them all in one window.",
      "secs": [
        {
          "h": "Preparation",
          "ol": [
            "On each computer to watch: set a fixed password and enable Unattended access.",
            "From your computer, connect to each one once with the fixed password, keeping Remember fixed password ticked (stored encrypted on your computer)."
          ]
        },
        {
          "h": "Open the board",
          "ol": [
            "tRemote › Multi-computer board button on the top bar.",
            "Each computer is a small tile with its name and speed below; up to 16 computers.",
            "Double-click a tile to open a full control session in its own window."
          ]
        },
        {
          "h": "Light and transparent",
          "ul": [
            "Each tile is view only, 5 frames/s, small, no sound – usually a few hundred kb/s per computer.",
            "Watched computers still show the notice bar as in any session – there is no hidden viewing.",
            "A computer that drops or turns off shows it and retries after 15 seconds. Closing the board ends everything."
          ]
        },
        {
          "h": "Combine with",
          "ul": [
            "Computer off: select it in the trusted list and click Wake computer (Wake-on-LAN).",
            "Branch office computers: enable Internet connections by ID – the board targets computers by ID, so it also works over the Internet."
          ]
        }
      ],
      "app": "tDesKit: multi-computer board – watch up to 16 trusted computers at once, view only, light on bandwidth; double-click to control.",
      "faq": [
        [
          "Why is my computer not on the board?",
          "The board only shows trusted computers with a saved fixed password – one-time passwords need someone to click Accept each time."
        ],
        [
          "Can I control directly in a tile?",
          "No – tiles are view only; double-click to open a full control session."
        ]
      ]
    }
  },
  {
    "id": "guinhieumay",
    "topic": "chia-se",
    "icon": "send",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "guithumuc",
      "bangnhieumay",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "gui-tep-toi-nhieu-may-tinh-cung-luc",
      "name": "Gửi tệp tới nhiều máy tính cùng lúc",
      "title": "Gửi tệp tới nhiều máy tính cùng lúc trong văn phòng | tDesKit",
      "desc": "Cần chép bộ cài, biểu mẫu, tài liệu cho cả phòng? Chọn nhiều máy, thêm tệp / thư mục, bấm Gửi – mỗi máy một dòng tiến độ, máy tắt báo lỗi riêng.",
      "h1": "Gửi tệp tới nhiều máy tính cùng lúc",
      "lead": "Phát một bộ cài, mẫu báo giá mới hay tài liệu đào tạo cho cả phòng thường phải chép USB từng máy hoặc mở thư mục chia sẻ cho cả mạng. tDesKit gửi cùng lúc tới nhiều máy qua kênh mã hóa.",
      "secs": [
        {
          "h": "Chuẩn bị",
          "ol": [
            "Các máy nhận đặt mật khẩu cố định và bật Truy cập không người trực, cho phép điều khiển.",
            "Từ máy của bạn, kết nối tới từng máy một lần bằng mật khẩu cố định, để tích Nhớ mật khẩu cố định."
          ]
        },
        {
          "h": "Gửi",
          "ol": [
            "tRemote › Gửi tệp tới nhiều máy.",
            "Tích các máy cần gửi (hoặc Chọn tất cả).",
            "Thêm tệp / thư mục bằng nút hoặc kéo thả vào cửa sổ.",
            "Ghi thư mục đích bên máy kia nếu cần (để trống = Tải về\\tDesKit), bấm Gửi."
          ]
        },
        {
          "h": "Theo dõi",
          "ul": [
            "Mỗi máy một dòng: Đang kết nối → Đang gửi … % → Xong.",
            "Máy tắt hoặc ngoài mạng báo lỗi riêng, các máy khác vẫn nhận.",
            "Thư mục giữ nguyên cấp con; trùng tên thì thêm (2), (3)… không ghi đè."
          ]
        },
        {
          "h": "Dòng lệnh, chạy theo lịch",
          "p": [
            "tDesKit-cli --send-many all --send bao-gia.xlsx --to D:\\BaoGia gửi tới mọi máy đã lưu mật khẩu; in kết quả từng máy và trả mã lỗi khi có máy chưa nhận – hợp để đặt lịch trong Task Scheduler / cron."
          ]
        }
      ],
      "app": "tDesKit: gửi cùng tệp / thư mục tới nhiều máy đã tin một lúc, mã hóa đầu cuối, tiến độ từng máy, có dòng lệnh.",
      "faq": [
        [
          "Máy nhận có biết đang nhận tệp không?",
          "Có – trong lúc nhận, máy đó hiện dải báo đang có kết nối như mọi phiên."
        ],
        [
          "Gửi tới máy chỉ có mật khẩu một lần được không?",
          "Không – mỗi máy cần người bấm Chấp nhận; dùng cửa sổ Tệp trong phiên cho từng máy."
        ]
      ]
    },
    "en": {
      "slug": "send-files-to-many-computers-at-once",
      "name": "Send files to many computers at once",
      "title": "Send files to many computers at once in the office | tDesKit",
      "desc": "Need to copy an installer, form or document to the whole team? Pick several computers, add files / folders, click Send – one progress row each, errors shown per computer.",
      "h1": "Send files to many computers at once",
      "lead": "Rolling out an installer, a new quote template or training documents usually means a USB stick for every PC or a share open to the whole network. tDesKit sends to many computers at once through the encrypted channel.",
      "secs": [
        {
          "h": "Preparation",
          "ol": [
            "On the receiving computers: set a fixed password, enable Unattended access and allow control.",
            "From your computer, connect to each one once with the fixed password, keeping Remember fixed password ticked."
          ]
        },
        {
          "h": "Sending",
          "ol": [
            "tRemote › Send files to many computers.",
            "Tick the computers (or Select all).",
            "Add files / folders with the buttons or drag and drop.",
            "Type a target folder on the other side if needed (empty = Downloads\\tDesKit), click Send."
          ]
        },
        {
          "h": "Following progress",
          "ul": [
            "One row per computer: Connecting → Sending … % → Done.",
            "A computer that is off or unreachable shows its own error; the others still receive.",
            "Folders keep their subfolders; name clashes get (2), (3)… – nothing is overwritten."
          ]
        },
        {
          "h": "Command line and schedules",
          "p": [
            "tDesKit-cli --send-many all --send quote.xlsx --to D:\\Quotes sends to every computer with a saved password, prints the result per computer and exits with an error when one did not receive – handy in Task Scheduler / cron."
          ]
        }
      ],
      "app": "tDesKit: send the same files / folders to many trusted computers at once, end-to-end encrypted, progress per computer, with a command line.",
      "faq": [
        [
          "Does the receiving computer know?",
          "Yes – while receiving it shows the connection notice bar like any session."
        ],
        [
          "Can I send to computers with only a one-time password?",
          "No – each would need someone to click Accept; use the Files window in a session for those."
        ]
      ]
    }
  },
  {
    "id": "dongbo",
    "topic": "chia-se",
    "icon": "folder-sync",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "guinhieumay",
      "guithumuc",
      "khongxoatuxa"
    ],
    "vi": {
      "slug": "dong-bo-thu-muc-giua-cac-may-tinh-mot-chieu",
      "name": "Đồng bộ thư mục giữa các máy tính (một chiều, an toàn)",
      "title": "Đồng bộ thư mục giữa các máy tính an toàn | tDesKit",
      "desc": "Giữ thư mục báo giá, mẫu biểu, bộ cài giống nhau trên nhiều máy: chỉ gửi tệp mới / đã đổi, không xoá bên kia, bản cũ vào Thùng rác, phát hiện xung đột.",
      "h1": "Đồng bộ thư mục giữa các máy tính (một chiều, an toàn)",
      "lead": "Một thư mục mẫu biểu, bảng giá hay bộ cài cần giống nhau trên nhiều máy. Chép tay dễ sót, công cụ đồng bộ hai chiều lại dễ xoá nhầm. Đồng bộ thư mục của tDesKit chọn cách an toàn: một chiều, không bao giờ xoá bên kia.",
      "secs": [
        {
          "h": "Cách làm",
          "ol": [
            "tRemote › Đồng bộ thư mục.",
            "Chọn thư mục máy này và nhập thư mục trên máy kia (thư mục cha phải có sẵn).",
            "Tích các máy nhận (máy đã tin có lưu mật khẩu cố định).",
            "Bấm Xem trước để biết bao nhiêu tệp mới / cập nhật / giống / xung đột – chưa gửi gì.",
            "Bấm Đồng bộ."
          ]
        },
        {
          "h": "Vì sao an toàn",
          "ul": [
            "Chỉ gửi tệp mới và tệp đã đổi; giờ sửa được giữ nên lần sau không gửi lại.",
            "Không xoá gì bên máy kia: tệp chỉ có bên đó vẫn giữ nguyên.",
            "Tệp được thay: bản cũ vào Thùng rác máy kia, khôi phục được; không vào được Thùng rác thì không thay.",
            "Tệp bên kia được sửa sau máy này = xung đột: bỏ qua, báo tên tệp để bạn tự xem."
          ]
        },
        {
          "h": "Đặt lịch",
          "p": [
            "Dòng lệnh tDesKit-cli --sync D:\\BaoGia --to D:\\BaoGia --machines all chạy được trong Task Scheduler (Windows) hoặc cron (Linux) – in kết quả từng máy, trả mã lỗi khi có máy không đồng bộ được."
          ]
        },
        {
          "h": "Giới hạn",
          "ul": [
            "Một chiều: máy này là bản gốc. Chưa có đồng bộ hai chiều.",
            "Tối đa 50 000 tệp mỗi thư mục.",
            "Máy kia cần cho quyền điều khiển và chạy tDesKit bản mới."
          ]
        }
      ],
      "app": "tDesKit: đồng bộ thư mục một chiều tới nhiều máy – chỉ gửi phần khác, không xoá bên kia, bản cũ vào Thùng rác, phát hiện xung đột.",
      "faq": [
        [
          "Tôi xoá tệp ở máy này thì máy kia có xoá theo không?",
          "Không – tDesKit không bao giờ xoá tệp trên máy kia."
        ],
        [
          "Có đồng bộ qua Internet được không?",
          "Được, nếu máy kia bật kết nối qua Internet bằng ID – dữ liệu vẫn mã hóa đầu cuối."
        ]
      ]
    },
    "en": {
      "slug": "one-way-folder-sync-between-computers",
      "name": "One-way folder sync between computers (safe)",
      "title": "One-way folder sync between computers without losing data | tDesKit",
      "desc": "Keep quote, template or installer folders identical on many PCs: send only new / changed files, never delete on the other side, old versions to the Recycle Bin.",
      "h1": "One-way folder sync between computers (safe)",
      "lead": "A folder of templates, price lists or installers must match on several computers. Copying by hand misses files; two-way sync tools can delete by mistake. tDesKit takes the safe route: one-way, never deleting on the other side.",
      "secs": [
        {
          "h": "How to",
          "ol": [
            "tRemote › Folder sync.",
            "Pick the folder on this computer and type the folder on the other side (its parent must exist).",
            "Tick the receiving computers (trusted ones with a saved fixed password).",
            "Click Preview to see how many files are new / updated / same / conflicting – nothing is sent.",
            "Click Sync."
          ]
        },
        {
          "h": "Why it is safe",
          "ul": [
            "Only new and changed files are sent; modification times are kept so they are not resent.",
            "Nothing is deleted on the other computer: files that exist only there stay.",
            "Replaced files: the old version goes to that computer’s Recycle Bin and can be restored; if that fails, the file is not replaced.",
            "A file edited later on the other side = conflict: skipped and listed by name for you to check."
          ]
        },
        {
          "h": "Scheduling",
          "p": [
            "tDesKit-cli --sync D:\\Quotes --to D:\\Quotes --machines all runs in Task Scheduler (Windows) or cron (Linux) – it prints the result per computer and exits with an error when one could not be synced."
          ]
        },
        {
          "h": "Limits",
          "ul": [
            "One-way: this computer is the source. No two-way sync yet.",
            "Up to 50,000 files per folder.",
            "The other computer must allow control and run a recent tDesKit."
          ]
        }
      ],
      "app": "tDesKit: one-way folder sync to many computers – sends only differences, never deletes on the other side, old versions to the Recycle Bin, conflicts detected.",
      "faq": [
        [
          "If I delete a file here, is it deleted there?",
          "No – tDesKit never deletes files on the other computer."
        ],
        [
          "Does it work over the Internet?",
          "Yes, if the other computer allows Internet connections by ID – still end-to-end encrypted."
        ]
      ]
    }
  },
  {
    "id": "chixem",
    "topic": "dieu-khien",
    "icon": "eye",
    "date": D3,
    "tools": [],
    "related": [
      "matkhau",
      "bangnhieumay",
      "hotro"
    ],
    "vi": {
      "slug": "che-do-chi-xem-khi-dieu-khien-may-tinh-tu-xa",
      "name": "Chế độ chỉ xem khi điều khiển máy tính từ xa",
      "title": "Chế độ chỉ xem (view only) khi điều khiển máy tính từ xa | tDesKit",
      "desc": "Chỉ cần xem màn hình máy kia, không bấm nhầm? Tích Chỉ xem khi kết nối, hoặc chủ máy tắt quyền điều khiển giữa phiên. Khi nào nên dùng chế độ chỉ xem.",
      "h1": "Chế độ chỉ xem khi điều khiển máy tính từ xa",
      "lead": "Không phải lúc nào cũng cần cầm chuột máy kia. Xem người khác thao tác để chỉ lỗi, theo dõi máy chủ, kiểm tra màn hình quầy – chế độ chỉ xem giúp không bấm nhầm và người ngồi máy yên tâm hơn.",
      "secs": [
        {
          "h": "Người kết nối chọn chỉ xem",
          "ol": [
            "tRemote › ô Điều khiển máy khác: tích Chỉ xem (không điều khiển).",
            "Bấm Kết nối như bình thường.",
            "Bạn thấy màn hình máy kia nhưng chuột / bàn phím của bạn không gửi sang."
          ]
        },
        {
          "h": "Chủ máy giới hạn quyền",
          "ul": [
            "Bỏ tích Mặc định cho điều khiển chuột & bàn phím: mọi phiên mới chỉ xem.",
            "Hộp Chấp nhận cho chọn có cho điều khiển với từng người.",
            "Đang có phiên: chọn trong danh sách rồi bấm Quyền điều khiển để bật / tắt ngay – quyền được kiểm ở máy này với từng thao tác."
          ]
        },
        {
          "h": "Khi nào nên dùng",
          "ul": [
            "Người kia tự thao tác, bạn chỉ nhìn và hướng dẫn qua Chat hoặc Đàm thoại.",
            "Theo dõi máy chủ, máy build, màn hình quầy – Bảng nhiều máy luôn ở chế độ chỉ xem.",
            "Kiểm tra lỗi hiển thị mà không muốn đụng vào phiên làm việc của người khác."
          ]
        },
        {
          "h": "Lưu ý",
          "p": [
            "Chỉ xem vẫn là một phiên kết nối: máy kia vẫn hiện dải báo có người đang xem và có nút Ngắt. Không có cách xem lén."
          ]
        }
      ],
      "app": "tDesKit: chỉ xem theo lựa chọn của người kết nối hoặc chủ máy, bật / tắt quyền điều khiển giữa phiên, luôn có dải báo.",
      "faq": [
        [
          "Chỉ xem có nghe được âm thanh máy kia không?",
          "Có, nếu chủ máy cho nghe âm thanh – tắt được bằng nút Âm thanh."
        ],
        [
          "Chỉ xem có gửi tệp được không?",
          "Không – truyền tệp cần quyền điều khiển."
        ]
      ]
    },
    "en": {
      "slug": "view-only-mode-in-remote-desktop",
      "name": "View-only mode in remote desktop",
      "title": "View-only mode when controlling a computer remotely | tDesKit",
      "desc": "Just need to watch the other screen without clicking by mistake? Tick View only when connecting, or let the owner turn control off mid-session. When to use it.",
      "h1": "View-only mode in remote desktop",
      "lead": "You do not always need the other mouse. Watching someone reproduce a bug, monitoring a server or checking a counter screen – view-only mode avoids accidental clicks and reassures the person at the computer.",
      "secs": [
        {
          "h": "The connecting person chooses view only",
          "ol": [
            "tRemote › Control another computer: tick View only (no control).",
            "Click Connect as usual.",
            "You see the other screen, but your mouse / keyboard are not sent."
          ]
        },
        {
          "h": "The owner limits permissions",
          "ul": [
            "Untick Default mouse & keyboard control: every new session is view only.",
            "The Accept dialog lets you allow control per person.",
            "During a session: select it in the list and click Control permission to toggle immediately – checked on this computer for every input."
          ]
        },
        {
          "h": "When to use it",
          "ul": [
            "The other person works; you watch and guide via Chat or Talk.",
            "Monitoring servers, build machines, counter screens – the Multi-computer board is always view only.",
            "Checking a display problem without touching someone’s work."
          ]
        },
        {
          "h": "Note",
          "p": [
            "View only is still a session: the other computer shows the notice bar with a Disconnect button. There is no hidden viewing."
          ]
        }
      ],
      "app": "tDesKit: view only chosen by the viewer or the owner, control toggled mid-session, notice bar always shown.",
      "faq": [
        [
          "Can I hear the other computer in view only?",
          "Yes, if the owner allows sound – mute with the Sound button."
        ],
        [
          "Can I send files in view only?",
          "No – file transfer needs control permission."
        ]
      ]
    }
  },
  {
    "id": "mahoa",
    "topic": "an-toan",
    "icon": "shield-check",
    "date": D3,
    "tools": [],
    "related": [
      "maxacminh",
      "duongnoi",
      "khongtaikhoan"
    ],
    "vi": {
      "slug": "ma-hoa-dau-cuoi-trong-dieu-khien-tu-xa-la-gi",
      "name": "Mã hóa đầu cuối trong điều khiển từ xa là gì?",
      "title": "Mã hóa đầu cuối trong phần mềm điều khiển từ xa là gì? | tDesKit",
      "desc": "Hình, thao tác, tệp, mật khẩu giữa hai máy được bảo vệ ra sao: trao khoá X25519, mã hóa ChaCha20-Poly1305, mã xác minh máy, máy chủ chỉ thấy byte đã mã hóa.",
      "h1": "Mã hóa đầu cuối trong điều khiển từ xa là gì?",
      "lead": "Khi điều khiển máy tính từ xa, màn hình, phím gõ (kể cả mật khẩu bạn gõ trên máy kia) và tệp đều đi qua mạng. Mã hóa đầu cuối nghĩa là chỉ hai máy ở hai đầu đọc được – mọi thiết bị ở giữa chỉ thấy dữ liệu vô nghĩa.",
      "secs": [
        {
          "h": "tDesKit mã hóa thế nào",
          "ul": [
            "Mỗi phiên hai máy trao khoá tạm bằng X25519 (chuẩn RFC 7748) – không gửi khoá qua mạng.",
            "Mọi gói dữ liệu được mã hóa và chống sửa bằng ChaCha20-Poly1305 (RFC 8439); gói bị sửa sẽ bị từ chối.",
            "Mật khẩu không gửi đi dạng chữ: máy chứng minh biết mật khẩu bằng mã băm PBKDF2 gắn với phiên.",
            "Mã hóa luôn bật, kể cả trong mạng nội bộ – không có tuỳ chọn tắt."
          ]
        },
        {
          "h": "Biết chắc đang nói chuyện với đúng máy",
          "p": [
            "Mỗi máy có khoá định danh riêng; ID 9 số và mã xác minh 80 bit tính từ khoá đó. Gõ ID để kết nối thì tDesKit tự kiểm máy trả lời giữ đúng khoá của ID; kết nối bằng IP lần đầu thì so mã xác minh trên hai màn hình."
          ]
        },
        {
          "h": "Qua Internet thì sao?",
          "ul": [
            "Đi thẳng P2P hoặc qua máy chủ chuyển tiếp – máy chủ chỉ chuyển byte đã mã hóa, không giải mã được.",
            "Máy chủ không giả được máy kia: khoá không khớp ID là bị từ chối.",
            "Không có tài khoản trên máy chủ, không lưu nội dung phiên."
          ]
        },
        {
          "h": "Mã hóa không thay được thói quen tốt",
          "ul": [
            "Chỉ cho người mình biết vào máy; cảnh giác cuộc gọi \"hỗ trợ kỹ thuật\" lạ.",
            "Mật khẩu cố định đủ dài, đổi khi có người nghỉ việc.",
            "Xem Lịch sử kết nối định kỳ."
          ]
        }
      ],
      "app": "tDesKit: mã hóa đầu cuối X25519 + ChaCha20-Poly1305 luôn bật, mã xác minh chống giả mạo, máy chủ chuyển tiếp không đọc được dữ liệu.",
      "faq": [
        [
          "Mã hóa có làm chậm không?",
          "Không đáng kể – ChaCha20 rất nhanh trên mọi CPU, phần nặng nhất vẫn là nén hình."
        ],
        [
          "Tinsoftware có xem được màn hình của tôi không?",
          "Không – dữ liệu chỉ giải mã được ở hai máy trong phiên."
        ]
      ]
    },
    "en": {
      "slug": "what-is-end-to-end-encryption-in-remote-desktop",
      "name": "What is end-to-end encryption in remote desktop?",
      "title": "What is end-to-end encryption in remote desktop software? | tDesKit",
      "desc": "How screen, input, files and passwords between two PCs are protected: X25519 key exchange, ChaCha20-Poly1305, device verification codes, relays that only see ciphertext.",
      "h1": "What is end-to-end encryption in remote desktop?",
      "lead": "When you control a computer remotely, the screen, every key you type (including passwords on the other machine) and files cross the network. End-to-end encryption means only the two computers can read it – anything in between sees meaningless data.",
      "secs": [
        {
          "h": "How tDesKit encrypts",
          "ul": [
            "Each session the two computers agree on temporary keys with X25519 (RFC 7748) – keys never cross the network.",
            "Every packet is encrypted and tamper-proofed with ChaCha20-Poly1305 (RFC 8439); altered packets are rejected.",
            "Passwords are never sent as text: the computer proves it knows the password with a PBKDF2-based proof bound to the session.",
            "Encryption is always on, even on the LAN – there is no option to turn it off."
          ]
        },
        {
          "h": "Knowing you reach the right computer",
          "p": [
            "Each computer has its own identity key; the 9-digit ID and the 80-bit verification code come from it. Connecting by ID, tDesKit checks the answering computer holds that ID’s key; connecting by IP for the first time, compare the verification code on both screens."
          ]
        },
        {
          "h": "What about the Internet?",
          "ul": [
            "Direct P2P or through the relay – the relay only forwards encrypted bytes and cannot decrypt them.",
            "The relay cannot impersonate a computer: a key that does not match the ID is rejected.",
            "No accounts on the server, no session content stored."
          ]
        },
        {
          "h": "Encryption does not replace good habits",
          "ul": [
            "Only let people you know in; beware of unexpected \"tech support\" calls.",
            "Use long fixed passwords and change them when staff leave.",
            "Review the connection History regularly."
          ]
        }
      ],
      "app": "tDesKit: always-on X25519 + ChaCha20-Poly1305 end-to-end encryption, verification codes against impersonation, a relay that cannot read your data.",
      "faq": [
        [
          "Does encryption slow things down?",
          "Not noticeably – ChaCha20 is fast on any CPU; video compression is the heavy part."
        ],
        [
          "Can tinsoftware see my screen?",
          "No – data can only be decrypted by the two computers in the session."
        ]
      ]
    }
  },
  {
    "id": "dulieu",
    "topic": "an-toan",
    "icon": "hard-drive",
    "date": D3,
    "tools": [],
    "related": [
      "idmay",
      "lichsu",
      "portable"
    ],
    "vi": {
      "slug": "tdeskit-luu-gi-tren-may-sao-luu-chuyen-may-moi",
      "name": "tDesKit lưu gì trên máy, sao lưu và chuyển sang máy mới",
      "title": "tDesKit lưu gì trên máy? Sao lưu và chuyển sang máy mới | tDesKit",
      "desc": "tDesKit lưu khoá máy, máy đã tin, mật khẩu đã mã hóa, lịch sử ở đâu; cách sao lưu, khi đổi máy giữ ID hay tạo ID mới, vì sao mật khẩu đã lưu không mở được ở máy khác.",
      "h1": "tDesKit lưu gì trên máy, sao lưu và chuyển sang máy mới",
      "lead": "tDesKit không có tài khoản trên mây – mọi thứ nằm trong một thư mục dữ liệu trên máy bạn. Biết thư mục đó chứa gì giúp sao lưu đúng và chuyển máy không rắc rối.",
      "secs": [
        {
          "h": "Thư mục dữ liệu ở đâu?",
          "ul": [
            "Windows: %LOCALAPPDATA%\\tDesKit.",
            "Linux: ~/.config/tDesKit.",
            "Bản mang theo USB (có tệp portable.txt cạnh tDesKit.exe): thư mục data\\ bên cạnh.",
            "Đường dẫn hiện trong Giới thiệu (bấm logo góc trái)."
          ]
        },
        {
          "h": "Trong đó có gì",
          "ul": [
            "Khoá định danh của máy (sinh ra ID 9 số và mã xác minh).",
            "Danh sách máy đã tin, địa chỉ MAC để bật máy (Wake-on-LAN).",
            "Mật khẩu cố định đã lưu – mã hóa bằng khoá riêng của máy này.",
            "Cài đặt, lịch sử kết nối, lựa chọn đồng bộ thư mục.",
            "Không có nội dung màn hình, tệp đã truyền hay nội dung chat."
          ]
        },
        {
          "h": "Chuyển sang máy mới",
          "ol": [
            "Cách đơn giản: cài tDesKit trên máy mới, để app tạo ID mới; báo ID mới cho người cần kết nối.",
            "Nếu chép cả thư mục dữ liệu sang: tDesKit phát hiện hai máy trùng ID và hỏi tạo ID mới – nên đồng ý.",
            "Mật khẩu cố định đã lưu không mở được ở máy khác (cố ý) – kết nối lại một lần bằng mật khẩu để lưu."
          ]
        },
        {
          "h": "Sao lưu nên làm gì",
          "p": [
            "Lưu lại danh sách ID / tên máy hay dùng và mật khẩu cố định ở trình quản lý mật khẩu của bạn là đủ; không cần sao lưu khoá máy."
          ]
        }
      ],
      "app": "tDesKit: dữ liệu nằm trên máy bạn, mật khẩu đã lưu được mã hóa gắn với máy, phát hiện trùng ID khi chép sang máy khác.",
      "faq": [
        [
          "Gỡ tDesKit có xoá dữ liệu không?",
          "Xoá thư mục ứng dụng không xoá thư mục dữ liệu; muốn xoá hết thì xoá thêm thư mục dữ liệu."
        ],
        [
          "Xoá lịch sử kết nối ở đâu?",
          "tRemote › Lịch sử › Xoá lịch sử."
        ]
      ]
    },
    "en": {
      "slug": "what-tdeskit-stores-backup-and-moving-to-a-new-pc",
      "name": "What tDesKit stores, backup and moving to a new PC",
      "title": "What does remote desktop software store? Backup and new PC | tDesKit",
      "desc": "Where tDesKit keeps the device key, trusted computers, encrypted passwords and history; how to back up, keep or renew the ID, why saved passwords stay on one PC.",
      "h1": "What tDesKit stores, backup and moving to a new PC",
      "lead": "tDesKit has no cloud account – everything lives in one data folder on your computer. Knowing what is inside helps you back up correctly and move PCs without trouble.",
      "secs": [
        {
          "h": "Where is the data folder?",
          "ul": [
            "Windows: %LOCALAPPDATA%\\tDesKit.",
            "Linux: ~/.config/tDesKit.",
            "Portable copy (portable.txt next to tDesKit.exe): the data\\ folder beside it.",
            "The path is shown in About (click the logo top left)."
          ]
        },
        {
          "h": "What is inside",
          "ul": [
            "The computer’s identity key (source of the 9-digit ID and verification code).",
            "Trusted computers and MAC addresses for Wake-on-LAN.",
            "Saved fixed passwords – encrypted with this computer’s own key.",
            "Settings, connection history, folder-sync choices.",
            "No screen content, transferred files or chat content."
          ]
        },
        {
          "h": "Moving to a new PC",
          "ol": [
            "Simplest: install tDesKit on the new PC and let it create a new ID; share the new ID.",
            "If you copy the whole data folder: tDesKit notices two computers with the same ID and offers a new one – accept it.",
            "Saved fixed passwords do not open on another PC (by design) – connect once with the password to save it again."
          ]
        },
        {
          "h": "What to back up",
          "p": [
            "Keeping a list of the IDs / names you use and the fixed passwords in your password manager is enough; the device key does not need backing up."
          ]
        }
      ],
      "app": "tDesKit: data stays on your PC, saved passwords are encrypted and bound to it, duplicate IDs are detected when copied.",
      "faq": [
        [
          "Does removing tDesKit delete the data?",
          "Deleting the app folder keeps the data folder; delete that too to remove everything."
        ],
        [
          "Where do I clear the history?",
          "tRemote › History › Clear history."
        ]
      ]
    }
  },
  {
    "id": "datlich",
    "topic": "chia-se",
    "icon": "clock",
    "date": D3,
    "tools": [],
    "related": [
      "dongbo",
      "guinhieumay",
      "cli"
    ],
    "vi": {
      "slug": "dat-lich-dong-bo-gui-tep-tu-dong-task-scheduler-cron",
      "name": "Đặt lịch đồng bộ / gửi tệp tự động",
      "title": "Đặt lịch đồng bộ thư mục, gửi tệp tự động | tDesKit",
      "desc": "Mỗi tối tự đồng bộ thư mục báo giá tới các máy, hoặc gửi bộ cài mới: lệnh tDesKit-cli --sync / --send-many đặt trong Task Scheduler (Windows) hoặc cron (Linux).",
      "h1": "Đặt lịch đồng bộ / gửi tệp tự động",
      "lead": "Đồng bộ thư mục và gửi tệp tới nhiều máy đều có dòng lệnh, nên có thể giao cho hệ điều hành chạy theo giờ – không cần mở app mỗi ngày.",
      "secs": [
        {
          "h": "Chuẩn bị",
          "ul": [
            "Các máy nhận đã đặt mật khẩu cố định; từ máy này đã kết nối mỗi máy một lần (mật khẩu được lưu mã hóa).",
            "Chạy lịch bằng đúng tài khoản Windows / Linux đã lưu mật khẩu – mật khẩu gắn với tài khoản và máy đó.",
            "Chạy thử lệnh bằng tay trước, thêm --dry-run để xem trước."
          ]
        },
        {
          "h": "Windows: Task Scheduler",
          "p": [
            "Mở Command Prompt, tạo lịch chạy 18:00 hằng ngày:",
            "schtasks /Create /SC DAILY /ST 18:00 /TN \"tDesKit dong bo\" /TR \"\\\"C:\\tDesKit\\tDesKit-cli.exe\\\" --sync D:\\BaoGia --to D:\\BaoGia --machines all\"",
            "Hoặc dùng giao diện Task Scheduler › Create Basic Task với cùng lệnh."
          ]
        },
        {
          "h": "Linux: cron",
          "p": [
            "crontab -e rồi thêm dòng:",
            "0 18 * * * /opt/tDesKit/tDesKit-cli --sync /srv/baogia --to D:\\BaoGia --machines all >> ~/tdeskit-sync.log 2>&1"
          ]
        },
        {
          "h": "Đọc kết quả",
          "ul": [
            "Mỗi máy một dòng: sync <tên> ok new= changed= same= conflict=…",
            "Mã thoát khác 0 khi có máy không nhận đủ – Task Scheduler / cron ghi lại, có thể gửi cảnh báo.",
            "Gửi tệp: tDesKit-cli --send-many all --send <tệp> [--to <thư mục>]."
          ]
        }
      ],
      "app": "tDesKit: đồng bộ thư mục và gửi tệp tới nhiều máy bằng dòng lệnh, chạy theo lịch, có mã thoát để giám sát.",
      "faq": [
        [
          "Máy nhận tắt lúc chạy lịch?",
          "Dòng của máy đó báo lỗi, các máy khác vẫn nhận; có thể bật máy trước bằng tDesKit-cli --wake <ID>."
        ],
        [
          "Có xoá tệp bên kia không?",
          "Không – đồng bộ chỉ thêm / cập nhật, bản cũ vào Thùng rác bên kia."
        ]
      ]
    },
    "en": {
      "slug": "schedule-folder-sync-and-file-sending",
      "name": "Schedule folder sync and file sending",
      "title": "Schedule folder sync and file sending automatically | tDesKit",
      "desc": "Sync a quotes folder to every PC each evening or push a new installer: put tDesKit-cli --sync / --send-many in Task Scheduler (Windows) or cron (Linux).",
      "h1": "Schedule folder sync and file sending",
      "lead": "Folder sync and sending files to many computers both have a command line, so the operating system can run them on a schedule – no need to open the app every day.",
      "secs": [
        {
          "h": "Preparation",
          "ul": [
            "Receiving computers have a fixed password; from this computer you connected to each once (password saved encrypted).",
            "Run the schedule under the same Windows / Linux account that saved the passwords – they are bound to that account and computer.",
            "Run the command by hand first; add --dry-run to preview."
          ]
        },
        {
          "h": "Windows: Task Scheduler",
          "p": [
            "Open Command Prompt and schedule it daily at 18:00:",
            "schtasks /Create /SC DAILY /ST 18:00 /TN \"tDesKit sync\" /TR \"\\\"C:\\tDesKit\\tDesKit-cli.exe\\\" --sync D:\\Quotes --to D:\\Quotes --machines all\"",
            "Or use Task Scheduler › Create Basic Task with the same command."
          ]
        },
        {
          "h": "Linux: cron",
          "p": [
            "Run crontab -e and add:",
            "0 18 * * * /opt/tDesKit/tDesKit-cli --sync /srv/quotes --to D:\\Quotes --machines all >> ~/tdeskit-sync.log 2>&1"
          ]
        },
        {
          "h": "Reading the result",
          "ul": [
            "One line per computer: sync <name> ok new= changed= same= conflict=…",
            "A non-zero exit code when a computer did not receive everything – Task Scheduler / cron records it for alerts.",
            "Sending files: tDesKit-cli --send-many all --send <file> [--to <folder>]."
          ]
        }
      ],
      "app": "tDesKit: folder sync and multi-computer file sending from the command line, schedulable, with exit codes for monitoring.",
      "faq": [
        [
          "A receiving PC is off at run time?",
          "Its line reports an error while others still receive; wake it first with tDesKit-cli --wake <ID>."
        ],
        [
          "Does it delete files on the other side?",
          "No – sync only adds / updates; old versions go to that computer’s Recycle Bin."
        ]
      ]
    }
  },
  {
    "id": "phongmay",
    "topic": "dieu-khien",
    "icon": "monitor",
    "date": D3,
    "tools": [],
    "related": [
      "bangnhieumay",
      "lophoc",
      "guinhieumay"
    ],
    "vi": {
      "slug": "quan-ly-phong-may-thuc-hanh-minh-bach",
      "name": "Quản lý phòng máy thực hành minh bạch",
      "title": "Quản lý phòng máy thực hành, phòng đào tạo minh bạch | tDesKit",
      "desc": "Giáo viên xem nhiều máy cùng lúc, trình chiếu màn hình mình, phát bài tập tới cả phòng, bật máy đầu giờ – học viên luôn thấy dải báo khi máy đang được xem.",
      "h1": "Quản lý phòng máy thực hành minh bạch",
      "lead": "Phòng máy ở trường, trung tâm tin học hay phòng đào tạo doanh nghiệp cần vài việc lặp lại mỗi buổi: bật máy, phát tài liệu, trình chiếu, xem học viên làm bài. tDesKit làm được cả, và học viên luôn biết khi máy đang được xem.",
      "secs": [
        {
          "h": "Chuẩn bị một lần",
          "ul": [
            "Trên các máy học viên: đặt mật khẩu cố định, bật Truy cập không người trực, đặt tên dễ nhận (May-01, May-02…).",
            "Trên máy giáo viên: kết nối mỗi máy một lần để lưu mật khẩu.",
            "Bật Wake-on-LAN trong BIOS các máy nếu muốn bật máy từ xa."
          ]
        },
        {
          "h": "Trong mỗi buổi",
          "ol": [
            "Bật máy: chọn máy trong danh sách đã tin, bấm Bật máy (Wake-on-LAN).",
            "Phát tài liệu: Gửi tệp tới nhiều máy, hoặc Đồng bộ thư mục bài tập.",
            "Giảng: tShare trình chiếu màn hình giáo viên, học viên vào bằng mã 6 số.",
            "Xem học viên làm bài: Bảng nhiều máy (chỉ xem); bấm đúp một máy để hỗ trợ trực tiếp, nhắn bằng Chat."
          ]
        },
        {
          "h": "Minh bạch với học viên",
          "ul": [
            "Máy đang được xem hoặc điều khiển luôn hiện dải báo, có nút Ngắt.",
            "Không có chế độ chạy ẩn, không tự chụp màn hình, không ghi lịch sử duyệt web.",
            "Lịch sử kết nối trên từng máy cho biết ai đã vào, lúc nào."
          ]
        },
        {
          "h": "Mạng",
          "p": [
            "Cùng mạng LAN là đủ, không cần Internet; mã hóa đầu cuối kể cả trong LAN."
          ]
        }
      ],
      "app": "tDesKit: bảng nhiều máy, trình chiếu, gửi / đồng bộ tệp, bật máy từ xa cho phòng máy – luôn có dải báo, không theo dõi ngầm.",
      "faq": [
        [
          "Xem được tối đa bao nhiêu máy?",
          "Bảng nhiều máy hiện tối đa 16 máy cùng lúc."
        ],
        [
          "Học viên tắt được dải báo không?",
          "Không tắt được dải báo; học viên có thể bấm Ngắt nếu cần."
        ]
      ]
    },
    "en": {
      "slug": "run-a-computer-lab-transparently",
      "name": "Run a computer lab transparently",
      "title": "Run a computer lab or training room transparently | tDesKit",
      "desc": "Watch many PCs at once, present your screen, hand out files to the whole room, wake PCs at the start of class – students always see a notice bar when watched.",
      "h1": "Run a computer lab transparently",
      "lead": "School labs, IT training centres and corporate training rooms repeat the same tasks each session: power on PCs, hand out material, present, watch students work. tDesKit covers them, and students always know when their PC is being viewed.",
      "secs": [
        {
          "h": "One-time setup",
          "ul": [
            "On student PCs: set a fixed password, enable Unattended access, use clear names (PC-01, PC-02…).",
            "On the teacher PC: connect to each once to save the passwords.",
            "Enable Wake-on-LAN in BIOS if you want to power PCs on remotely."
          ]
        },
        {
          "h": "Each session",
          "ol": [
            "Power on: select PCs in the trusted list, click Wake computer.",
            "Hand out material: Send files to many computers or Folder sync.",
            "Teach: tShare presents the teacher’s screen; students join with a 6-digit code.",
            "Watch work: Multi-computer board (view only); double-click a PC to help directly, message via Chat."
          ]
        },
        {
          "h": "Transparent for students",
          "ul": [
            "A PC being viewed or controlled always shows a notice bar with Disconnect.",
            "No hidden mode, no automatic screenshots, no browsing history logging.",
            "The connection History on each PC shows who connected and when."
          ]
        },
        {
          "h": "Network",
          "p": [
            "The same LAN is enough, no Internet needed; end-to-end encrypted even on the LAN."
          ]
        }
      ],
      "app": "tDesKit: multi-computer board, presenting, file sending / sync and Wake-on-LAN for labs – notice bar always on, no hidden monitoring.",
      "faq": [
        [
          "How many PCs can I watch?",
          "The Multi-computer board shows up to 16 at once."
        ],
        [
          "Can students hide the notice bar?",
          "No; they can click Disconnect if needed."
        ]
      ]
    }
  },
  {
    "id": "quydinh",
    "topic": "an-toan",
    "icon": "list-checks",
    "date": D3,
    "tools": [],
    "related": [
      "luadao",
      "lichsu",
      "matkhau"
    ],
    "vi": {
      "slug": "quy-dinh-dung-phan-mem-dieu-khien-tu-xa-trong-cong-ty",
      "name": "Quy định dùng phần mềm điều khiển từ xa trong công ty",
      "title": "Quy định dùng phần mềm điều khiển từ xa trong công ty | tDesKit",
      "desc": "Checklist cho công ty nhỏ: ai được điều khiển máy ai, khi nào cần đồng ý, mật khẩu cố định cho máy nào, bật Internet hay không, xem lịch sử, xử lý khi nghỉ việc.",
      "h1": "Quy định dùng phần mềm điều khiển từ xa trong công ty",
      "lead": "Phần mềm điều khiển từ xa rất tiện nhưng cũng là \"cửa vào\" máy tính. Một quy định ngắn, rõ giúp IT làm việc nhanh mà nhân viên vẫn yên tâm về dữ liệu cá nhân trên màn hình.",
      "secs": [
        {
          "h": "Checklist quy định",
          "ol": [
            "Ai được điều khiển máy nào (IT, trưởng nhóm…) – ghi rõ.",
            "Máy nhân viên: mật khẩu một lần + bấm Chấp nhận mỗi lần; không đặt truy cập không người trực.",
            "Máy chủ, máy dùng chung: mật khẩu cố định ≥ 10 ký tự, lưu trong trình quản lý mật khẩu của IT.",
            "Kết nối qua Internet chỉ bật trên máy cần làm việc từ xa.",
            "Thông báo cho nhân viên: khi bị điều khiển luôn có dải báo, có quyền bấm Ngắt.",
            "Xem lịch sử kết nối định kỳ; đổi mật khẩu cố định khi có người nghỉ việc."
          ]
        },
        {
          "h": "Tôn trọng dữ liệu cá nhân",
          "p": [
            "Màn hình nhân viên có thể có tin nhắn, tài khoản cá nhân. Chỉ kết nối khi có việc, báo trước qua Chat, đóng phiên khi xong. Doanh nghiệp nên tham khảo quy định về bảo vệ dữ liệu cá nhân hiện hành (như Nghị định 13/2023/NĐ-CP) khi soạn nội quy."
          ]
        },
        {
          "h": "tDesKit hỗ trợ quy định thế nào",
          "ul": [
            "Không có chế độ chạy ẩn; dải báo luôn hiện.",
            "Quyền điều khiển, clipboard từng phiên; bật / tắt giữa phiên.",
            "Lịch sử kết nối, khoá dò mật khẩu sai.",
            "Không xoá tệp từ xa; micro chỉ mở khi người dùng bấm Nghe máy."
          ]
        }
      ],
      "app": "tDesKit: minh bạch theo mặc định – dải báo, quyền từng phiên, lịch sử kết nối, không xoá từ xa, không mở micro khi chưa đồng ý.",
      "faq": [
        [
          "Có cần nhân viên đồng ý mỗi lần không?",
          "Với máy cá nhân nên có (mật khẩu một lần + Chấp nhận); máy chủ dùng chung thì dùng mật khẩu cố định."
        ],
        [
          "Bài này có phải tư vấn pháp lý không?",
          "Không – đây là gợi ý thực hành; nội quy cụ thể nên tham khảo bộ phận pháp chế."
        ]
      ]
    },
    "en": {
      "slug": "company-policy-for-remote-desktop-tools",
      "name": "Company policy for remote desktop tools",
      "title": "Company policy for remote desktop software: a checklist | tDesKit",
      "desc": "A checklist for small companies: who controls which PC, when consent is needed, which PCs get fixed passwords, Internet access, reviewing history, staff leaving.",
      "h1": "Company policy for remote desktop tools",
      "lead": "Remote desktop software is handy but it is also a door into computers. A short, clear policy lets IT work fast while staff stay confident about personal data on their screens.",
      "secs": [
        {
          "h": "Policy checklist",
          "ol": [
            "Who may control which computers (IT, team leads…) – write it down.",
            "Staff PCs: one-time password + Accept each time; no unattended access.",
            "Servers and shared PCs: fixed passwords of 10+ characters stored in IT’s password manager.",
            "Internet connections only on computers that need remote work.",
            "Tell staff: a notice bar always shows while controlled, and they may click Disconnect.",
            "Review connection history regularly; change fixed passwords when someone leaves."
          ]
        },
        {
          "h": "Respect personal data",
          "p": [
            "Staff screens may show personal messages and accounts. Connect only when needed, announce it via Chat, end the session when done. Check the data protection rules that apply to your organisation when writing the policy."
          ]
        },
        {
          "h": "How tDesKit supports the policy",
          "ul": [
            "No hidden mode; the notice bar is always shown.",
            "Control and clipboard permissions per session, changeable mid-session.",
            "Connection history and lockout after wrong passwords.",
            "No remote deletion; the microphone opens only when the user clicks Answer."
          ]
        }
      ],
      "app": "tDesKit: transparent by default – notice bar, per-session permissions, connection history, no remote deletion, no microphone without consent.",
      "faq": [
        [
          "Must staff consent every time?",
          "For personal PCs, yes is recommended (one-time password + Accept); shared servers use fixed passwords."
        ],
        [
          "Is this legal advice?",
          "No – it is practical guidance; consult your legal team for the actual policy."
        ]
      ]
    }
  },
  {
    "id": "portable",
    "topic": "dieu-khien",
    "icon": "download",
    "date": D3,
    "tools": [],
    "related": [
      "dulieu",
      "idmay",
      "tuonglua"
    ],
    "vi": {
      "slug": "chay-tdeskit-khong-can-cai-dat-ban-mang-theo-usb",
      "name": "Chạy tDesKit không cần cài đặt (mang theo USB)",
      "title": "Phần mềm điều khiển từ xa không cần cài đặt, mang theo USB | tDesKit",
      "desc": "tDesKit chạy ngay sau khi giải nén, không cần quyền quản trị để cài. Bật chế độ mang theo USB bằng tệp portable.txt để giữ dữ liệu cạnh chương trình.",
      "h1": "Chạy tDesKit không cần cài đặt (mang theo USB)",
      "lead": "Kỹ thuật viên hay đi hỗ trợ nhiều nơi cần một công cụ chạy ngay, không để lại nhiều dấu vết trên máy khách. tDesKit cho Windows là một thư mục giải nén ra là chạy.",
      "secs": [
        {
          "h": "Chạy ngay",
          "ol": [
            "Tải tDesKit-win64.zip, giải nén ra thư mục bất kỳ.",
            "Chạy tDesKit.exe – không cần trình cài đặt.",
            "Lần đầu app hỏi tải ffmpeg (một lần) để quay / nén hình."
          ]
        },
        {
          "h": "Chế độ mang theo USB",
          "ul": [
            "Tạo tệp trống portable.txt cạnh tDesKit.exe.",
            "Dữ liệu (ID máy, máy đã tin, mật khẩu đã lưu, cài đặt) nằm ở thư mục data\\ bên cạnh thay vì trong hồ sơ người dùng Windows.",
            "Mang USB sang máy khác vẫn giữ danh sách máy đã tin; mật khẩu đã lưu mã hóa gắn với máy nên có thể phải nhập lại."
          ]
        },
        {
          "h": "Khi nào cần quyền quản trị",
          "ul": [
            "Mở tường lửa để máy này nhận kết nối trong LAN (Windows hỏi một lần).",
            "Cài chế độ dịch vụ Windows (vào được màn hình khoá / đăng nhập).",
            "Chỉ đi điều khiển máy khác thì không cần."
          ]
        },
        {
          "h": "Lưu ý",
          "p": [
            "Chép thư mục data\\ của một máy sang máy khác sẽ trùng ID – tDesKit phát hiện và hỏi tạo ID mới."
          ]
        }
      ],
      "app": "tDesKit: giải nén là chạy, chế độ mang theo USB bằng portable.txt, chỉ cần quyền quản trị khi mở tường lửa hoặc cài dịch vụ.",
      "faq": [
        [
          "Linux có bản mang theo không?",
          "Bản Linux cũng là tệp nén giải ra là chạy (cần ffmpeg, GTK2 từ hệ thống)."
        ],
        [
          "Bản này có tự cập nhật không?",
          "Có – nút phiên bản báo khi có bản mới và tải về giúp."
        ]
      ]
    },
    "en": {
      "slug": "run-tdeskit-without-installing-portable-usb",
      "name": "Run tDesKit without installing (portable USB)",
      "title": "Remote desktop software with no install, portable on USB | tDesKit",
      "desc": "tDesKit runs right after unzipping, no installer or admin rights to install. Enable portable mode with portable.txt to keep data next to the program.",
      "h1": "Run tDesKit without installing (portable USB)",
      "lead": "Technicians who support many places need a tool that runs instantly and leaves little behind on the customer’s PC. tDesKit for Windows is a folder you unzip and run.",
      "secs": [
        {
          "h": "Run instantly",
          "ol": [
            "Download tDesKit-win64.zip and unzip it anywhere.",
            "Run tDesKit.exe – no installer.",
            "The first time the app offers to download ffmpeg (once) for capturing / compressing video."
          ]
        },
        {
          "h": "Portable USB mode",
          "ul": [
            "Create an empty portable.txt next to tDesKit.exe.",
            "Data (computer ID, trusted computers, saved passwords, settings) lives in the data\\ folder beside it instead of the Windows user profile.",
            "Taking the USB to another PC keeps the trusted list; saved passwords are bound to the computer, so you may need to re-enter them."
          ]
        },
        {
          "h": "When admin rights are needed",
          "ul": [
            "Opening the firewall so this PC accepts LAN connections (Windows asks once).",
            "Installing Windows service mode (lock / login screen access).",
            "Only controlling other computers needs none."
          ]
        },
        {
          "h": "Note",
          "p": [
            "Copying one PC’s data\\ folder to another causes a duplicate ID – tDesKit detects it and offers a new ID."
          ]
        }
      ],
      "app": "tDesKit: unzip and run, portable mode with portable.txt, admin rights only for the firewall or service mode.",
      "faq": [
        [
          "Is there a portable Linux build?",
          "The Linux build is also an archive you unpack and run (needs ffmpeg and GTK2 from the system)."
        ],
        [
          "Does it update itself?",
          "Yes – the version button shows new releases and downloads them for you."
        ]
      ]
    }
  },
  {
    "id": "khongwatermark",
    "topic": "quay",
    "icon": "circle-dot",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quayvung",
      "quaymicro",
      "videohd"
    ],
    "vi": {
      "slug": "quay-man-hinh-khong-chen-logo-watermark",
      "name": "Quay màn hình không chèn logo, watermark",
      "title": "Quay màn hình máy tính không chèn logo, watermark | tDesKit",
      "desc": "Video quay màn hình sạch, không logo phần mềm: tRecord quay đúng vùng bạn chọn, kèm micro, MP4 / MKV, khung dọc 9:16 cho Shorts – không đóng dấu lên video.",
      "h1": "Quay màn hình không chèn logo, watermark",
      "lead": "Nhiều phần mềm quay màn hình đóng logo lên góc video, phải trả phí mới gỡ. tRecord trong tDesKit không chèn gì vào video – thứ bạn quay là thứ bạn nhận.",
      "secs": [
        {
          "h": "Quay video sạch",
          "ol": [
            "Mở tDesKit › tRecord, chọn màn hình hoặc vùng (chính xác từng pixel).",
            "Chọn khung xuất: giữ nguyên, 16:9, 9:16 cho Shorts / TikTok, 1:1…",
            "Bấm F9 để bắt đầu / dừng; tệp MP4 hoặc MKV lưu vào thư mục bạn chọn."
          ]
        },
        {
          "h": "Vì sao không có watermark",
          "ul": [
            "tRecord chỉ quay đúng vùng màn hình bạn chọn và nén bằng ffmpeg – không lớp chèn nào.",
            "Dải ● REC · Dừng nằm ngoài vùng quay nên không lọt vào video.",
            "Không cần tài khoản, không tải video lên đâu."
          ]
        },
        {
          "h": "Gợi ý cho video đẹp",
          "ul": [
            "Bật con trỏ chuột khi làm hướng dẫn, tắt khi quay trình chiếu.",
            "Chất lượng Nét cho chữ nhỏ, mã nguồn.",
            "Micro: nói gần mic, phòng yên tĩnh."
          ]
        }
      ],
      "app": "tDesKit tRecord: quay màn hình không watermark, vùng chính xác từng pixel, khung dọc 9:16, micro, MP4 / MKV.",
      "faq": [
        [
          "tRecord có giới hạn thời lượng không?",
          "Không đặt giới hạn – chỉ phụ thuộc chỗ trống ổ đĩa."
        ],
        [
          "Quay được âm thanh hệ thống không?",
          "Bản hiện tại ghi micro; âm thanh hệ thống nằm trong lộ trình tRecord."
        ]
      ]
    },
    "en": {
      "slug": "screen-recording-without-watermark",
      "name": "Screen recording without a watermark",
      "title": "Record your screen without a logo or watermark | tDesKit",
      "desc": "Clean screen recordings with no software logo: tRecord captures exactly the region you pick, with microphone, MP4 / MKV, vertical 9:16 for Shorts – nothing stamped on.",
      "h1": "Screen recording without a watermark",
      "lead": "Many screen recorders stamp a logo in the corner unless you pay. tRecord in tDesKit adds nothing to your video – what you record is what you get.",
      "secs": [
        {
          "h": "Clean recordings",
          "ol": [
            "Open tDesKit › tRecord and pick a monitor or a pixel-exact region.",
            "Choose the output frame: original, 16:9, 9:16 for Shorts / TikTok, 1:1…",
            "Press F9 to start / stop; MP4 or MKV is saved to your chosen folder."
          ]
        },
        {
          "h": "Why there is no watermark",
          "ul": [
            "tRecord only captures the region you choose and compresses with ffmpeg – no overlay layer.",
            "The ● REC · Stop badge sits outside the recorded area so it never appears in the video.",
            "No account, nothing uploaded anywhere."
          ]
        },
        {
          "h": "Tips for good videos",
          "ul": [
            "Show the cursor for tutorials, hide it for presentations.",
            "Sharp quality for small text and code.",
            "Microphone: speak close to it in a quiet room."
          ]
        }
      ],
      "app": "tDesKit tRecord: watermark-free screen recording, pixel-exact regions, vertical 9:16, microphone, MP4 / MKV.",
      "faq": [
        [
          "Is there a time limit?",
          "No set limit – only free disk space."
        ],
        [
          "Can it record system sound?",
          "The current version records the microphone; system audio is on the tRecord roadmap."
        ]
      ]
    }
  },
  {
    "id": "loimoi",
    "topic": "dieu-khien",
    "icon": "clipboard-copy",
    "date": D3,
    "tools": [],
    "related": [
      "idmay",
      "hotro",
      "matkhau"
    ],
    "vi": {
      "slug": "gui-loi-moi-dieu-khien-may-tinh-tu-xa-qua-zalo-email",
      "name": "Gửi lời mời điều khiển từ xa qua Zalo, email",
      "title": "Gửi lời mời điều khiển máy tính từ xa qua Zalo, email | tDesKit",
      "desc": "Một nút Sao chép lời mời gom tên máy, ID 9 số, mật khẩu một lần và link tải; người nhận bấm Dán lời mời là kết nối – không đọc số qua điện thoại.",
      "h1": "Gửi lời mời điều khiển từ xa qua Zalo, email",
      "lead": "Đọc ID và mật khẩu qua điện thoại rất dễ nhầm, nhất là với người lớn tuổi. tDesKit gom mọi thứ cần thiết vào một tin nhắn: người nhờ hỗ trợ sao chép, người hỗ trợ dán – xong.",
      "secs": [
        {
          "h": "Người cần được hỗ trợ",
          "ol": [
            "Mở tDesKit › tRemote, tích Nhận kết nối.",
            "Bấm Sao chép lời mời.",
            "Dán vào Zalo, Messenger hoặc email gửi người hỗ trợ."
          ]
        },
        {
          "h": "Tin nhắn lời mời gồm gì",
          "ul": [
            "Tên máy và ID máy 9 chữ số.",
            "Mật khẩu một lần 8 ký tự – tự đổi mỗi lần mở app, bấm Đổi để đổi ngay.",
            "Địa chỉ trong mạng nội bộ (khi hai máy cùng mạng).",
            "Link tải tDesKit cho người chưa cài."
          ]
        },
        {
          "h": "Người hỗ trợ",
          "ol": [
            "Sao chép cả tin nhắn nhận được.",
            "Mở tDesKit › tRemote, bấm Dán lời mời – app tự điền ID và mật khẩu.",
            "Bấm Kết nối; máy kia bấm Chấp nhận."
          ]
        },
        {
          "h": "An toàn khi gửi lời mời",
          "ul": [
            "Chỉ gửi cho người bạn biết, qua kênh bạn tin (không đăng lên nhóm đông người).",
            "Mật khẩu một lần hết tác dụng khi mở lại app hoặc bấm Đổi.",
            "Máy kia vẫn phải bấm Chấp nhận; không trả lời trong 55 giây thì tự từ chối.",
            "Hai máy ở hai nơi: máy được điều khiển cần bật Cho phép kết nối qua Internet."
          ]
        }
      ],
      "app": "tDesKit: Sao chép lời mời / Dán lời mời – ID, mật khẩu một lần, link tải trong một tin nhắn; vẫn cần Chấp nhận.",
      "faq": [
        [
          "Lời mời có hết hạn không?",
          "Mật khẩu trong lời mời đổi khi máy kia mở lại app hoặc bấm Đổi – lời mời cũ không dùng được nữa."
        ],
        [
          "Người nhận chưa cài tDesKit?",
          "Tin nhắn có link tải; Windows giải nén là chạy, không cần cài."
        ]
      ]
    },
    "en": {
      "slug": "send-a-remote-desktop-invitation-by-chat-or-email",
      "name": "Send a remote desktop invitation by chat or email",
      "title": "Send a remote desktop invitation by chat or email | tDesKit",
      "desc": "One Copy invitation button bundles the computer name, 9-digit ID, one-time password and download link; the helper clicks Paste invitation and connects.",
      "h1": "Send a remote desktop invitation by chat or email",
      "lead": "Reading an ID and password over the phone invites mistakes. tDesKit puts everything into one message: the person who needs help copies it, the helper pastes it – done.",
      "secs": [
        {
          "h": "The person who needs help",
          "ol": [
            "Open tDesKit › tRemote and tick Accept connections.",
            "Click Copy invitation.",
            "Paste it into WhatsApp, Messenger or an email to the helper."
          ]
        },
        {
          "h": "What the invitation contains",
          "ul": [
            "Computer name and 9-digit ID.",
            "An 8-character one-time password – it changes each time the app opens; click Change to renew it now.",
            "The LAN address (when both are on the same network).",
            "A download link for anyone without tDesKit."
          ]
        },
        {
          "h": "The helper",
          "ol": [
            "Copy the whole message.",
            "Open tDesKit › tRemote and click Paste invitation – ID and password are filled in.",
            "Click Connect; the other side clicks Accept."
          ]
        },
        {
          "h": "Staying safe",
          "ul": [
            "Send invitations only to people you know, over a channel you trust.",
            "The one-time password stops working when the app restarts or you click Change.",
            "The other side still has to click Accept; no answer within 55 seconds means decline.",
            "For different locations the controlled computer must enable Internet connections."
          ]
        }
      ],
      "app": "tDesKit: Copy invitation / Paste invitation – ID, one-time password and download link in one message; Accept still required.",
      "faq": [
        [
          "Does an invitation expire?",
          "Its password changes when the other computer restarts the app or clicks Change – old invitations stop working."
        ],
        [
          "The helper has no tDesKit yet?",
          "The message has a download link; on Windows you unzip and run, no installer."
        ]
      ]
    }
  },
  {
    "id": "phimtat",
    "topic": "dieu-khien",
    "icon": "keyboard",
    "date": D3,
    "tools": [],
    "related": [
      "tiengviet",
      "nhieumanhinh",
      "chatluong"
    ],
    "vi": {
      "slug": "phim-tat-toan-man-hinh-khi-dieu-khien-may-tinh-tu-xa",
      "name": "Phím tắt và toàn màn hình khi điều khiển từ xa",
      "title": "Phím tắt, toàn màn hình khi điều khiển máy tính từ xa | tDesKit",
      "desc": "Ctrl+Alt+Enter bật / tắt toàn màn hình, 1:1 hay Vừa cửa sổ, phím tắt nào gửi sang máy kia, vì sao Ctrl+Alt+Del cần chế độ dịch vụ, gõ tiếng Việt đúng dấu.",
      "h1": "Phím tắt và toàn màn hình khi điều khiển từ xa",
      "lead": "Làm việc lâu trên máy kia thì nên dùng như máy thật: toàn màn hình, phím tắt quen tay. Vài điều cần biết để bàn phím của bạn đi đúng chỗ.",
      "secs": [
        {
          "h": "Hiển thị",
          "ul": [
            "Toàn màn hình: nút Toàn màn hình, thoát bằng Ctrl+Alt+Enter.",
            "1:1: đúng từng điểm ảnh – chữ sắc nét, cuộn khi màn hình máy kia lớn hơn.",
            "Vừa cửa sổ: thấy toàn bộ màn hình máy kia, chữ có thể nhỏ.",
            "Máy kia nhiều màn hình: chọn từng màn hình hoặc Tất cả màn hình."
          ]
        },
        {
          "h": "Phím nào đi sang máy kia",
          "ul": [
            "Chữ, số gửi dạng chữ – gõ tiếng Việt bằng Unikey / EVKey trên máy bạn, máy kia nhận đúng dấu.",
            "Phím tắt như Ctrl+C, Ctrl+V, F5, Alt+Tab trong cửa sổ phiên gửi dạng phím sang máy kia.",
            "Rời cửa sổ phiên (mất tiêu điểm) thì mọi phím đang giữ được nhả – không bị kẹt Ctrl / Shift bên kia."
          ]
        },
        {
          "h": "Ctrl+Alt+Del và màn hình khoá",
          "p": [
            "Windows giữ riêng Ctrl+Alt+Del và màn hình khoá / UAC cho hệ thống. Muốn thao tác ở đó, máy kia cần cài Chế độ dịch vụ Windows (chủ máy tự cài bằng quyền quản trị, luôn có dải báo)."
          ]
        },
        {
          "h": "Mẹo làm việc lâu",
          "ul": [
            "Dùng dây mạng, chất lượng Cân bằng hoặc Nét cho chữ rõ.",
            "Gửi clipboard bằng nút khi cần, thay vì gõ lại.",
            "Nhiều máy: mỗi máy một cửa sổ, chuyển bằng Alt+Tab trên máy bạn khi đã ra khỏi toàn màn hình."
          ]
        }
      ],
      "app": "tDesKit: toàn màn hình Ctrl+Alt+Enter, 1:1 / Vừa cửa sổ, phím tắt gửi sang máy kia, gõ tiếng Việt bằng bộ gõ máy bạn.",
      "faq": [
        [
          "Phím Windows có gửi sang không?",
          "Phím ký tự gửi dạng chữ; phím tắt hệ thống của máy bạn có thể bị Windows máy bạn giữ lại – dùng menu Start trên màn hình máy kia bằng chuột."
        ],
        [
          "Toàn màn hình nhiều màn hình?",
          "Toàn màn hình hiện trên màn hình đang chứa cửa sổ phiên."
        ]
      ]
    },
    "en": {
      "slug": "keyboard-shortcuts-and-full-screen-in-remote-desktop",
      "name": "Keyboard shortcuts and full screen in remote desktop",
      "title": "Keyboard shortcuts and full screen in remote desktop | tDesKit",
      "desc": "Ctrl+Alt+Enter toggles full screen, 1:1 or Fit window, which shortcuts reach the other computer, why Ctrl+Alt+Del needs service mode, typing accented text.",
      "h1": "Keyboard shortcuts and full screen in remote desktop",
      "lead": "For long sessions you want the other computer to feel local: full screen, familiar shortcuts. A few things to know so your keyboard goes where you expect.",
      "secs": [
        {
          "h": "Display",
          "ul": [
            "Full screen: the Full screen button; exit with Ctrl+Alt+Enter.",
            "1:1: pixel-exact – sharp text, scroll when the other screen is larger.",
            "Fit window: see the whole remote screen, text may be small.",
            "Multiple remote monitors: pick one or All screens."
          ]
        },
        {
          "h": "Which keys reach the other computer",
          "ul": [
            "Letters and digits are sent as text – your local input method (e.g. for accented languages) works, the other side gets the right characters.",
            "Shortcuts like Ctrl+C, Ctrl+V, F5, Alt+Tab inside the session window are sent as keys.",
            "When the session window loses focus, all held keys are released – no stuck Ctrl / Shift on the other side."
          ]
        },
        {
          "h": "Ctrl+Alt+Del and the lock screen",
          "p": [
            "Windows reserves Ctrl+Alt+Del, the lock screen and UAC for the system. To work there, the other computer needs Windows service mode (installed by its owner with admin rights, notice bar always shown)."
          ]
        },
        {
          "h": "Tips for long sessions",
          "ul": [
            "Use a cable and Balanced or Sharp quality for clear text.",
            "Send the clipboard with the button instead of retyping.",
            "Several computers: one window each; switch with Alt+Tab on your PC once out of full screen."
          ]
        }
      ],
      "app": "tDesKit: full screen with Ctrl+Alt+Enter, 1:1 / Fit window, shortcuts sent to the other computer, local input methods.",
      "faq": [
        [
          "Is the Windows key sent?",
          "Character keys are sent as text; your own system shortcuts may be kept by your Windows – use the remote Start menu with the mouse."
        ],
        [
          "Full screen with several monitors?",
          "Full screen uses the monitor that holds the session window."
        ]
      ]
    }
  },
  {
    "id": "capnhat",
    "topic": "an-toan",
    "icon": "refresh-cw",
    "date": D3,
    "tools": [],
    "related": [
      "mahoa",
      "matkhau",
      "luadao"
    ],
    "vi": {
      "slug": "vi-sao-can-cap-nhat-phan-mem-dieu-khien-tu-xa",
      "name": "Vì sao cần cập nhật phần mềm điều khiển từ xa",
      "title": "Vì sao cần cập nhật phần mềm điều khiển từ xa thường xuyên? | tDesKit",
      "desc": "Phần mềm điều khiển từ xa là cửa vào máy tính – bản cũ có thể còn lỗi đã sửa. Nút phiên bản tDesKit đổi màu xanh / cam / đỏ, tải và kiểm SHA-256 trước khi thay.",
      "h1": "Vì sao cần cập nhật phần mềm điều khiển từ xa",
      "lead": "Phần mềm điều khiển từ xa nhận kết nối từ mạng, nên mỗi bản sửa lỗi đều đáng giá. tDesKit cho thấy ngay bạn đang dùng bản mới hay cũ bằng màu của nút phiên bản.",
      "secs": [
        {
          "h": "Bản mới thường sửa gì",
          "ul": [
            "Lỗi bảo mật và lỗi có thể làm treo phiên.",
            "Tương thích Windows / Linux mới, card mạng, nhiều màn hình.",
            "Tính năng mới: máy cũ thiếu tính năng thì máy mới không dùng được với nó."
          ]
        },
        {
          "h": "Đọc màu nút phiên bản",
          "ul": [
            "Xanh lá: đang dùng bản mới nhất.",
            "Cam: có bản mới, đang tải, hoặc chờ Khởi động lại để cập nhật – bấm để cập nhật.",
            "Đỏ: bản đã cũ (bản mới ra từ 30 ngày hoặc cách từ 2 bản) – nên cập nhật ngay.",
            "Tối: chưa kiểm tra (tắt tự kiểm tra / chưa có mạng) – bấm để kiểm tra."
          ]
        },
        {
          "h": "Cập nhật an toàn",
          "ul": [
            "tDesKit tải bản mới từ trang phát hành chính thức trên GitHub.",
            "Kiểm dung lượng và mã SHA-256 trước khi thay – tệp sai là bỏ.",
            "Chỉ tải tDesKit từ trang chính thức; không cài bản ai đó gửi qua tin nhắn."
          ]
        },
        {
          "h": "Cập nhật cả hai đầu",
          "p": [
            "Giữ cả máy điều khiển và máy được điều khiển cùng bản mới. Máy được điều khiển dùng chế độ dịch vụ Windows: sau khi cập nhật app, bấm Dịch vụ Windows… › Cập nhật để chép bản mới vào dịch vụ."
          ]
        }
      ],
      "app": "tDesKit: nút phiên bản báo bằng màu, tự tải từ trang chính thức, kiểm SHA-256 trước khi thay.",
      "faq": [
        [
          "Cập nhật có mất cấu hình không?",
          "Không – ID máy, máy đã tin, mật khẩu đã lưu nằm trong thư mục dữ liệu, không bị thay."
        ],
        [
          "Tắt tự kiểm tra cập nhật được không?",
          "Được, trong Cài đặt; nút phiên bản khi đó màu tối, bấm để kiểm tra bằng tay."
        ]
      ]
    },
    "en": {
      "slug": "why-keep-remote-desktop-software-updated",
      "name": "Why keep remote desktop software updated",
      "title": "Why keep remote desktop software updated? | tDesKit",
      "desc": "Remote desktop software is a door into your PC – old versions may carry fixed bugs. tDesKit’s version button turns green / orange / red; updates are SHA-256 checked.",
      "h1": "Why keep remote desktop software updated",
      "lead": "Remote desktop software accepts network connections, so every fix matters. tDesKit shows at a glance whether you are up to date through the colour of its version button.",
      "secs": [
        {
          "h": "What updates usually fix",
          "ul": [
            "Security issues and bugs that can freeze sessions.",
            "Compatibility with new Windows / Linux builds, network cards, multiple monitors.",
            "New features – an older peer cannot use features it lacks."
          ]
        },
        {
          "h": "Reading the version button",
          "ul": [
            "Green: latest version.",
            "Orange: an update is available, downloading, or waiting for Restart to update – click to update.",
            "Red: outdated (a newer release is 30+ days old or 2+ releases ahead) – update now.",
            "Dark: not checked (auto-check off / offline) – click to check."
          ]
        },
        {
          "h": "Updating safely",
          "ul": [
            "tDesKit downloads from the official GitHub releases page.",
            "It checks size and SHA-256 before replacing – a wrong file is discarded.",
            "Only download tDesKit from the official page; never install a copy someone sent you."
          ]
        },
        {
          "h": "Update both ends",
          "p": [
            "Keep both the controlling and the controlled computer current. If the controlled PC uses Windows service mode, click Windows service… › Update after updating the app."
          ]
        }
      ],
      "app": "tDesKit: colour-coded version button, downloads from the official page, SHA-256 checked before replacing.",
      "faq": [
        [
          "Do I lose settings?",
          "No – the ID, trusted computers and saved passwords live in the data folder and are kept."
        ],
        [
          "Can I turn off update checks?",
          "Yes, in Settings; the version button turns dark and you can click it to check by hand."
        ]
      ]
    }
  },
  {
    "id": "doicho",
    "topic": "dieu-khien",
    "icon": "move",
    "date": D3,
    "tools": [],
    "related": [
      "portable",
      "dulieu",
      "tuonglua"
    ],
    "vi": {
      "slug": "doi-thu-muc-cai-dat-tdeskit-sang-o-khac",
      "name": "Đổi thư mục cài đặt tDesKit sang ổ khác",
      "title": "Chuyển thư mục cài đặt phần mềm sang ổ D: không cần cài lại | tDesKit",
      "desc": "Ổ C đầy? tDesKit có nút Di chuyển… chép cả app và ffmpeg sang thư mục mới, mở lại ở chỗ mới, xoá chỗ cũ, sửa lối tắt Desktop / Start menu.",
      "h1": "Đổi thư mục cài đặt tDesKit sang ổ khác",
      "lead": "ffmpeg đi kèm tDesKit khá nặng, ổ C máy văn phòng lại hay đầy. Thay vì xoá rồi tải lại, dùng nút Di chuyển… để app tự chuyển sang ổ khác.",
      "secs": [
        {
          "h": "Các bước",
          "ol": [
            "Mở Cài đặt › Bản quyền & cập nhật › Thư mục cài.",
            "Bấm Di chuyển…, chọn thư mục mới (trống, hoặc app tự tạo thư mục con tDesKit).",
            "App chép cả thư mục (cấu hình, ffmpeg) sang, mở lại ở chỗ mới, xoá chỗ cũ và sửa lối tắt Desktop / Start menu."
          ]
        },
        {
          "h": "Sau khi chuyển",
          "ul": [
            "Máy đang nhận kết nối: vào tRemote bấm Mở tường lửa… một lần nữa – luật tường lửa Windows gắn với đường dẫn tệp chạy.",
            "Có cài chế độ dịch vụ: bấm Dịch vụ Windows… › Cập nhật.",
            "ID máy, máy đã tin, mật khẩu đã lưu giữ nguyên."
          ]
        },
        {
          "h": "Khi nào không cần",
          "p": [
            "Bản mang theo USB (có portable.txt) thì chỉ cần chép cả thư mục sang chỗ mới. Nút Di chuyển… dành cho bản tự cập nhật được."
          ]
        }
      ],
      "app": "tDesKit: Di chuyển… chép app + ffmpeg sang thư mục mới, sửa lối tắt, nhắc mở lại tường lửa.",
      "faq": [
        [
          "Có mất dữ liệu không?",
          "Không – dữ liệu (ID, máy đã tin) nằm trong thư mục dữ liệu riêng hoặc được chép theo."
        ],
        [
          "Đang có phiên kết nối thì sao?",
          "App khởi động lại nên phiên sẽ ngắt – chuyển lúc không có người đang dùng."
        ]
      ]
    },
    "en": {
      "slug": "move-the-tdeskit-install-folder-to-another-drive",
      "name": "Move the tDesKit install folder to another drive",
      "title": "Move an app’s install folder to drive D: without reinstall | tDesKit",
      "desc": "Drive C full? tDesKit’s Move… button copies the app and ffmpeg to a new folder, restarts there, deletes the old copy and fixes Desktop / Start menu shortcuts.",
      "h1": "Move the tDesKit install folder to another drive",
      "lead": "The ffmpeg bundled with tDesKit is fairly large and office drive C is often full. Instead of deleting and downloading again, let the Move… button relocate the app.",
      "secs": [
        {
          "h": "Steps",
          "ol": [
            "Open Settings › License & updates › Install folder.",
            "Click Move… and pick a new folder (empty, or the app creates a tDesKit subfolder).",
            "The app copies the whole folder (settings, ffmpeg), restarts there, removes the old copy and fixes Desktop / Start menu shortcuts."
          ]
        },
        {
          "h": "Afterwards",
          "ul": [
            "If the PC accepts connections: in tRemote click Open firewall… again – Windows firewall rules are tied to the program path.",
            "With service mode installed: click Windows service… › Update.",
            "The ID, trusted computers and saved passwords stay the same."
          ]
        },
        {
          "h": "When you do not need it",
          "p": [
            "A portable copy (with portable.txt) can simply be copied to the new place. Move… is for the self-updating build."
          ]
        }
      ],
      "app": "tDesKit: Move… copies app + ffmpeg to a new folder, fixes shortcuts, reminds you to reopen the firewall.",
      "faq": [
        [
          "Do I lose data?",
          "No – data (ID, trusted computers) lives in its own data folder or is copied along."
        ],
        [
          "What about active sessions?",
          "The app restarts, so sessions drop – move it when nobody is connected."
        ]
      ]
    }
  },
  {
    "id": "quaydoc",
    "topic": "quay",
    "icon": "circle-dot",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quayvung",
      "khongwatermark",
      "videohd"
    ],
    "vi": {
      "slug": "quay-man-hinh-may-tinh-khung-doc-9-16-tiktok-shorts-reels",
      "name": "Quay màn hình máy tính khung dọc 9:16",
      "title": "Quay màn hình máy tính khung dọc 9:16 cho TikTok, Shorts | tDesKit",
      "desc": "Màn hình máy tính ngang, video ngắn lại dọc. tRecord quay một vùng rồi xuất 9:16 bằng Vừa khung, Lấp đầy hoặc Kéo giãn – không phải cắt lại bằng phần mềm dựng.",
      "h1": "Quay màn hình máy tính khung dọc 9:16",
      "lead": "TikTok, YouTube Shorts, Reels đều cần video dọc 9:16 (1080×1920), còn màn hình máy tính là 16:9 ngang. Quay thẳng ra khung dọc giúp bỏ bước cắt dựng.",
      "secs": [
        {
          "h": "Cách quay",
          "ol": [
            "tDesKit › tRecord, chọn vùng: bấm Chọn trên màn hình rồi kéo vùng cần quay (bật khoá tỉ lệ nếu muốn vùng đúng 9:16).",
            "Khung xuất: chọn 9:16.",
            "Cách lắp khi tỉ lệ vùng khác khung: Vừa khung (thêm viền), Lấp đầy (cắt mép) hoặc Kéo giãn.",
            "F9 để bắt đầu / dừng."
          ]
        },
        {
          "h": "Chọn vùng thế nào cho đẹp",
          "ul": [
            "Vùng dọc hẹp quanh nội dung chính (ứng dụng điện thoại giả lập, cột chat, khung mã) – chữ to, rõ trên điện thoại.",
            "Vùng ngang cả màn hình + Vừa khung: thấy đủ nhưng chữ nhỏ; hợp với phần trên / dưới để chèn chữ.",
            "Lấp đầy cắt hai mép – kiểm tra nội dung quan trọng nằm giữa."
          ]
        },
        {
          "h": "Thông số gợi ý",
          "ul": [
            "30 khung / giây cho hướng dẫn, 60 cho thao tác nhanh.",
            "Chất lượng Nét khi có chữ nhỏ.",
            "MP4 để tải thẳng lên mạng xã hội."
          ]
        }
      ],
      "app": "tDesKit tRecord: khung 9:16 / 1:1 / 4:5, Vừa khung · Lấp đầy · Kéo giãn, vùng chính xác từng pixel, không watermark.",
      "faq": [
        [
          "Có cần phần mềm dựng để chuyển sang dọc?",
          "Không – tRecord xuất thẳng 9:16."
        ],
        [
          "Có quay được 4:5 cho bài đăng?",
          "Có, cùng các tỉ lệ 1:1, 4:3, 21:9."
        ]
      ]
    },
    "en": {
      "slug": "record-your-screen-in-vertical-9-16",
      "name": "Record your screen in vertical 9:16",
      "title": "Record your PC screen in vertical 9:16 for TikTok, Shorts | tDesKit",
      "desc": "PC screens are landscape, short videos are vertical. tRecord captures a region and outputs 9:16 with Fit, Fill or Stretch – no re-cropping in an editor.",
      "h1": "Record your screen in vertical 9:16",
      "lead": "TikTok, YouTube Shorts and Reels want vertical 9:16 (1080×1920), while a PC screen is 16:9 landscape. Recording straight to vertical skips the cropping step.",
      "secs": [
        {
          "h": "How to record",
          "ol": [
            "tDesKit › tRecord: click Select on screen and drag the area (lock the ratio for an exact 9:16 region).",
            "Output frame: choose 9:16.",
            "When the region ratio differs: Fit (adds bars), Fill (crops edges) or Stretch.",
            "F9 to start / stop."
          ]
        },
        {
          "h": "Choosing a good region",
          "ul": [
            "A narrow vertical area around the content (an emulator, a chat column, a code pane) – large, readable text on phones.",
            "The full landscape screen + Fit: everything visible but small; leaves room above / below for captions.",
            "Fill crops both sides – keep key content centred."
          ]
        },
        {
          "h": "Suggested settings",
          "ul": [
            "30 fps for tutorials, 60 for fast action.",
            "Sharp quality for small text.",
            "MP4 for direct upload to social networks."
          ]
        }
      ],
      "app": "tDesKit tRecord: 9:16 / 1:1 / 4:5 frames, Fit · Fill · Stretch, pixel-exact regions, no watermark.",
      "faq": [
        [
          "Do I need an editor to make it vertical?",
          "No – tRecord outputs 9:16 directly."
        ],
        [
          "Can it record 4:5 for posts?",
          "Yes, along with 1:1, 4:3 and 21:9."
        ]
      ]
    }
  },
  {
    "id": "quayhuongdan",
    "topic": "quay",
    "icon": "film",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quaymicro",
      "quayvung",
      "quaydoc"
    ],
    "vi": {
      "slug": "lam-video-huong-dan-su-dung-phan-mem-bang-quay-man-hinh",
      "name": "Làm video hướng dẫn phần mềm bằng quay màn hình",
      "title": "Làm video hướng dẫn sử dụng phần mềm bằng quay màn hình | tDesKit",
      "desc": "Quy trình 5 bước làm video hướng dẫn rõ ràng: kịch bản ngắn, dọn màn hình, quay đúng vùng kèm micro, nét chữ, đặt tên tệp – với tRecord trong tDesKit.",
      "h1": "Làm video hướng dẫn phần mềm bằng quay màn hình",
      "lead": "Video hướng dẫn tốt giúp đồng nghiệp, khách hàng tự làm mà không cần gọi hỏi. Không cần thiết bị đắt tiền – cần quy trình gọn và một công cụ quay đúng vùng.",
      "secs": [
        {
          "h": "1. Viết kịch bản ngắn",
          "ul": [
            "Một video một việc (VD \"Xuất hoá đơn\"), 1–3 phút.",
            "Liệt kê các bước bấm, câu nói chính cho mỗi bước."
          ]
        },
        {
          "h": "2. Dọn màn hình",
          "ul": [
            "Tắt thông báo, đóng tab không liên quan, ẩn dữ liệu cá nhân / khách hàng.",
            "Tăng cỡ chữ ứng dụng nếu chữ nhỏ."
          ]
        },
        {
          "h": "3. Quay",
          "ol": [
            "tRecord: chọn đúng vùng cửa sổ ứng dụng (Chọn trên màn hình).",
            "Bật con trỏ chuột và micro.",
            "Khung xuất giữ nguyên hoặc 16:9; chất lượng Nét.",
            "F9 bắt đầu, nói chậm, dừng một nhịp sau mỗi bước; F9 để dừng."
          ]
        },
        {
          "h": "4. Kiểm tra và đặt tên",
          "ul": [
            "Xem lại một lượt: chữ đọc được, tiếng rõ.",
            "Tên tệp theo việc: \"huong-dan-xuat-hoa-don.mp4\".",
            "Sai một đoạn: quay lại đoạn đó, video ngắn dễ quay lại hơn cắt ghép."
          ]
        },
        {
          "h": "5. Chia sẻ",
          "p": [
            "Gửi MP4 qua nhóm chat, lưu trên ổ chung, hoặc tải lên YouTube để nhúng vào tài liệu."
          ]
        }
      ],
      "app": "tDesKit tRecord: quay đúng cửa sổ, micro, con trỏ, MP4 / MKV, không watermark, F9 bắt đầu / dừng.",
      "faq": [
        [
          "Quay được âm thanh máy tính không?",
          "Bản hiện tại ghi micro; âm thanh hệ thống nằm trong lộ trình tRecord."
        ],
        [
          "Máy tắt đột ngột khi đang quay?",
          "tRecord ghi MP4 dạng phân mảnh / MKV nên phần đã quay thường vẫn mở được."
        ]
      ]
    },
    "en": {
      "slug": "make-software-tutorial-videos-with-screen-recording",
      "name": "Make software tutorial videos with screen recording",
      "title": "Make software tutorial videos with screen recording | tDesKit",
      "desc": "A 5-step workflow for clear tutorial videos: short script, clean screen, record the right region with microphone, readable text, good file names – with tRecord.",
      "h1": "Make software tutorial videos with screen recording",
      "lead": "Good tutorial videos let colleagues and customers help themselves. You need no expensive gear – just a tidy workflow and a recorder that captures the right area.",
      "secs": [
        {
          "h": "1. Write a short script",
          "ul": [
            "One video, one task (e.g. \"Export an invoice\"), 1–3 minutes.",
            "List the clicks and the key sentence for each step."
          ]
        },
        {
          "h": "2. Clean the screen",
          "ul": [
            "Turn off notifications, close unrelated tabs, hide personal / customer data.",
            "Increase the app’s font size if text is small."
          ]
        },
        {
          "h": "3. Record",
          "ol": [
            "tRecord: select exactly the app window region (Select on screen).",
            "Turn on cursor and microphone.",
            "Keep the original frame or 16:9; Sharp quality.",
            "F9 to start, speak slowly, pause briefly after each step; F9 to stop."
          ]
        },
        {
          "h": "4. Review and name",
          "ul": [
            "Watch once: text readable, voice clear.",
            "Name files by task: \"how-to-export-invoice.mp4\".",
            "A mistake? Re-record that short video – easier than editing."
          ]
        },
        {
          "h": "5. Share",
          "p": [
            "Send the MP4 in chat, keep it on a shared drive, or upload to YouTube to embed in docs."
          ]
        }
      ],
      "app": "tDesKit tRecord: exact window capture, microphone, cursor, MP4 / MKV, no watermark, F9 start / stop.",
      "faq": [
        [
          "Can it record system sound?",
          "The current version records the microphone; system audio is on the tRecord roadmap."
        ],
        [
          "What if the PC shuts down mid-recording?",
          "tRecord writes fragmented MP4 / MKV, so the recorded part usually still opens."
        ]
      ]
    }
  },
  {
    "id": "biendieukhien",
    "topic": "an-toan",
    "icon": "shield-alert",
    "date": D3,
    "tools": [],
    "related": [
      "luadao",
      "lichsu",
      "quydinh"
    ],
    "vi": {
      "slug": "lam-sao-biet-may-tinh-dang-bi-dieu-khien-tu-xa",
      "name": "Làm sao biết máy tính đang bị điều khiển từ xa?",
      "title": "Làm sao biết máy tính đang bị điều khiển từ xa? | tDesKit",
      "desc": "Dấu hiệu máy đang bị điều khiển, kiểm tra phần mềm điều khiển từ xa lạ, ngắt ngay và đổi mật khẩu. Với tDesKit: dải báo luôn hiện, danh sách phiên, lịch sử.",
      "h1": "Làm sao biết máy tính đang bị điều khiển từ xa?",
      "lead": "Chuột tự di chuyển, cửa sổ tự mở – hay chỉ là nghi ngờ? Phần mềm điều khiển từ xa đúng chuẩn luôn cho bạn biết khi có người vào. Đây là cách kiểm tra và xử lý.",
      "secs": [
        {
          "h": "Dấu hiệu đáng ngờ",
          "ul": [
            "Chuột, bàn phím tự thao tác; cửa sổ tự mở / đóng.",
            "Biểu tượng hoặc thông báo của phần mềm điều khiển từ xa bạn không nhớ đã cài.",
            "Ai đó gọi điện xưng \"hỗ trợ kỹ thuật / ngân hàng\" và bảo bạn cài phần mềm."
          ]
        },
        {
          "h": "Với tDesKit",
          "ul": [
            "Khi có người kết nối, dải báo luôn nổi trên cùng màn hình, ghi ai đang kết nối, có nút Ngắt – không có chế độ ẩn.",
            "tRemote › Đang kết nối tới máy này: Ngắt phiên hoặc tắt Quyền điều khiển ngay.",
            "Lịch sử kết nối: ai, lúc nào, kết quả – kể cả lần sai mật khẩu.",
            "Mặc định không nhận kết nối; qua Internet mặc định tắt."
          ]
        },
        {
          "h": "Xử lý ngay",
          "ol": [
            "Ngắt kết nối (nút Ngắt, hoặc rút dây mạng / tắt Wi-Fi).",
            "Gỡ phần mềm điều khiển từ xa lạ trong Cài đặt › Ứng dụng.",
            "Đổi mật khẩu email, ngân hàng từ một máy khác an toàn.",
            "Báo ngân hàng nếu đã lộ mã OTP hoặc thông tin thẻ."
          ]
        },
        {
          "h": "Phòng ngừa",
          "ul": [
            "Chỉ cho người quen vào máy, luôn đọc kỹ hộp Chấp nhận.",
            "Không đặt mật khẩu cố định trên máy cá nhân nếu không cần truy cập không người trực.",
            "Xem Lịch sử kết nối định kỳ."
          ]
        }
      ],
      "app": "tDesKit: dải báo luôn hiện khi bị điều khiển, Ngắt / thu hồi quyền ngay, lịch sử kết nối, mặc định không nhận kết nối.",
      "faq": [
        [
          "Có phần mềm điều khiển từ xa chạy ẩn được không?",
          "Phần mềm độc hại thì có thể; tDesKit không có chế độ ẩn – luôn có dải báo khi có người kết nối."
        ],
        [
          "Tắt dải báo được không?",
          "Không – dải báo là cam kết minh bạch của tDesKit."
        ]
      ]
    },
    "en": {
      "slug": "how-to-tell-if-your-computer-is-being-remotely-controlled",
      "name": "How to tell if your computer is being remotely controlled",
      "title": "How to tell if your computer is being remotely controlled | tDesKit",
      "desc": "Signs of remote control, checking for unknown remote desktop tools, disconnecting and changing passwords. With tDesKit: an always-on notice bar, session list, history.",
      "h1": "How to tell if your computer is being remotely controlled",
      "lead": "The mouse moves by itself, windows open on their own – or is it just a hunch? Proper remote desktop software always tells you when someone is connected. Here is how to check and act.",
      "secs": [
        {
          "h": "Warning signs",
          "ul": [
            "Mouse and keyboard acting by themselves; windows opening / closing.",
            "An icon or notice from a remote tool you do not remember installing.",
            "Someone calling as \"tech support / your bank\" asking you to install software."
          ]
        },
        {
          "h": "With tDesKit",
          "ul": [
            "When someone connects, a notice bar stays on top of the screen showing who, with a Disconnect button – there is no hidden mode.",
            "tRemote › Connected to this computer: Disconnect or turn off Control permission immediately.",
            "Connection history: who, when and the result – including wrong-password attempts.",
            "By default no connections are accepted; Internet access is off by default."
          ]
        },
        {
          "h": "Act now",
          "ol": [
            "Disconnect (the Disconnect button, or unplug the cable / turn off Wi-Fi).",
            "Uninstall unknown remote tools in Settings › Apps.",
            "Change email and banking passwords from another safe device.",
            "Call your bank if you shared an OTP or card details."
          ]
        },
        {
          "h": "Prevention",
          "ul": [
            "Only let people you know in; read the Accept dialog carefully.",
            "Do not set a fixed password on a personal PC unless you need unattended access.",
            "Review the connection History regularly."
          ]
        }
      ],
      "app": "tDesKit: always-on notice bar while controlled, instant Disconnect / revoke, connection history, no connections by default.",
      "faq": [
        [
          "Can remote software run hidden?",
          "Malware can; tDesKit has no hidden mode – a notice bar is always shown while someone is connected."
        ],
        [
          "Can I hide the notice bar?",
          "No – it is part of tDesKit’s transparency promise."
        ]
      ]
    }
  },
  {
    "id": "ketnoiip",
    "topic": "dieu-khien",
    "icon": "network",
    "date": D3,
    "tools": [],
    "related": [
      "idmay",
      "lan",
      "internet"
    ],
    "vi": {
      "slug": "ket-noi-bang-id-ip-hay-alias-nen-dung-cach-nao",
      "name": "Kết nối bằng ID, IP hay alias: nên dùng cách nào?",
      "title": "Kết nối điều khiển từ xa bằng ID, IP hay alias? | tDesKit",
      "desc": "So sánh ba cách nhập máy cần điều khiển trong tDesKit: ID 9 số (tự xác minh, qua Internet được), địa chỉ IP (LAN / VPN), alias (dễ nhớ). Khi nào dùng cách nào.",
      "h1": "Kết nối bằng ID, IP hay alias: nên dùng cách nào?",
      "lead": "Ô địa chỉ trong tRemote nhận ba kiểu: ID 9 số, địa chỉ IP hoặc alias. Cả ba đều mã hóa đầu cuối, nhưng khác nhau ở chỗ tìm máy và cách xác minh.",
      "secs": [
        {
          "h": "ID 9 số – khuyên dùng",
          "ul": [
            "Tìm trong mạng nội bộ trước; không thấy thì đi qua Internet (khi máy kia bật Cho phép kết nối qua Internet).",
            "App tự kiểm máy trả lời giữ đúng khoá của ID – không phải hỏi xác minh, không ai giả được.",
            "Không đổi khi máy đổi IP."
          ]
        },
        {
          "h": "Địa chỉ IP",
          "ul": [
            "Dùng trong LAN hoặc qua VPN công ty (nhập IP VPN).",
            "Cổng khác 47590 thì ghi địa chỉ:cổng.",
            "Lần đầu app hiện ID và mã xác minh – so với màn hình máy kia rồi bấm Có.",
            "IP do router cấp có thể đổi – lần sau nên dùng ID."
          ]
        },
        {
          "h": "Alias",
          "ul": [
            "Tên dễ nhớ do chủ máy đặt (VD may-ke-toan), chỉ tìm trong mạng nội bộ.",
            "Máy khác có thể đặt trùng – lần đầu vẫn phải so mã xác minh.",
            "Hợp với văn phòng có ít máy, nhiều người không nhớ số."
          ]
        },
        {
          "h": "Tóm tắt",
          "p": [
            "Máy ở xa hoặc cần chắc chắn đúng máy: ID. Qua VPN / máy chủ có IP cố định: IP. Gọi nhanh trong văn phòng: alias hoặc chọn từ Tìm máy trong mạng."
          ]
        }
      ],
      "app": "tDesKit: một ô nhập nhận ID, IP hoặc alias; ID tự xác minh bằng khoá, IP / alias so mã xác minh lần đầu.",
      "faq": [
        [
          "ID có lộ thông tin máy không?",
          "Không – ID tính từ khoá ngẫu nhiên, không từ MAC, sê-ri hay tên máy."
        ],
        [
          "Có tự tìm máy trong mạng không?",
          "Có – tRemote tự tìm lại mỗi 10 giây, hoặc bấm Tìm máy trong mạng."
        ]
      ]
    },
    "en": {
      "slug": "connect-by-id-ip-or-alias-which-to-use",
      "name": "Connect by ID, IP or alias: which to use?",
      "title": "Remote desktop: connect by ID, IP or alias – which to use? | tDesKit",
      "desc": "Three ways to reach a computer in tDesKit: 9-digit ID (self-verifying, works over the Internet), IP address (LAN / VPN), alias (easy to remember). When to use which.",
      "h1": "Connect by ID, IP or alias: which to use?",
      "lead": "The address box in tRemote takes a 9-digit ID, an IP address or an alias. All three are end-to-end encrypted, but they differ in how the computer is found and verified.",
      "secs": [
        {
          "h": "9-digit ID – recommended",
          "ul": [
            "Looked up on the LAN first; if not found, over the Internet (when the other computer allows Internet connections).",
            "The app checks the answering computer holds that ID’s key – no verification prompt, cannot be faked.",
            "Does not change when the computer’s IP changes."
          ]
        },
        {
          "h": "IP address",
          "ul": [
            "For the LAN or a company VPN (enter the VPN IP).",
            "For a port other than 47590 write address:port.",
            "The first time, the app shows the ID and verification code – compare with the other screen and click Yes.",
            "Router-assigned IPs can change – use the ID next time."
          ]
        },
        {
          "h": "Alias",
          "ul": [
            "An easy name set by the owner (e.g. accounting-pc), LAN only.",
            "Others may pick the same alias – the first connection still asks you to compare the verification code.",
            "Handy in small offices where nobody remembers numbers."
          ]
        },
        {
          "h": "In short",
          "p": [
            "Remote or must-be-sure computers: ID. Over VPN / servers with fixed IPs: IP. Quick access in the office: alias, or pick from Find computers on the network."
          ]
        }
      ],
      "app": "tDesKit: one box for ID, IP or alias; IDs verify by key, IP / alias compare the verification code the first time.",
      "faq": [
        [
          "Does the ID reveal anything about my PC?",
          "No – it is derived from a random key, not the MAC, serial number or name."
        ],
        [
          "Does it find computers automatically?",
          "Yes – tRemote searches every 10 seconds, or click Find computers on the network."
        ]
      ]
    }
  },
  {
    "id": "tieuchi",
    "topic": "an-toan",
    "icon": "shield-check",
    "date": D3,
    "tools": [],
    "related": [
      "mahoa",
      "biendieukhien",
      "maxacminh"
    ],
    "vi": {
      "slug": "phan-mem-dieu-khien-may-tinh-tu-xa-an-toan-tieu-chi-chon",
      "name": "Phần mềm điều khiển từ xa an toàn: 8 tiêu chí để chọn",
      "title": "Phần mềm điều khiển máy tính từ xa nào an toàn? 8 tiêu chí | tDesKit",
      "desc": "Cách chọn phần mềm điều khiển từ xa an toàn: mã hóa đầu cuối, phải được đồng ý, luôn báo khi bị điều khiển, khoá dò mật khẩu, xác minh máy, lịch sử.",
      "h1": "Phần mềm điều khiển máy tính từ xa nào an toàn? 8 tiêu chí để chọn",
      "lead": "Phần mềm điều khiển từ xa cho người khác toàn quyền trên máy bạn, nên \"tiện\" thôi là chưa đủ. Dưới đây là 8 tiêu chí kiểm nhanh trước khi cài – áp dụng cho mọi phần mềm, kèm cách tDesKit đáp ứng.",
      "tldr": [
        "Phần mềm an toàn phải mã hóa đầu cuối, luôn hỏi người ngồi máy (hoặc dùng mật khẩu cố định do chủ máy đặt) và luôn báo khi đang bị điều khiển.",
        "Cần có khoá dò mật khẩu, cách xác minh đúng máy (mã xác minh) và lịch sử kết nối để kiểm tra lại.",
        "Tránh phần mềm có chế độ chạy ẩn, phải đăng ký tài khoản mới dùng được trong mạng nội bộ, hoặc cập nhật không kiểm tra tệp."
      ],
      "secs": [
        {
          "h": "1. Mã hóa đầu cuối, luôn bật",
          "p": [
            "Hình, phím gõ, tệp chỉ hai máy đọc được – kể cả khi đi qua máy chủ trung gian. Không có tuỳ chọn \"tắt mã hóa cho nhanh\"."
          ]
        },
        {
          "h": "2. Người ngồi máy phải đồng ý",
          "ul": [
            "Mặc định không nhận kết nối.",
            "Mỗi lần có người xin vào: hộp Chấp nhận / Từ chối, tự từ chối khi không ai trả lời.",
            "Truy cập không người trực chỉ khi chủ máy chủ động bật bằng mật khẩu cố định."
          ]
        },
        {
          "h": "3. Luôn thấy khi đang bị điều khiển",
          "p": [
            "Một dải báo không tắt được, có nút Ngắt. Phần mềm có \"chế độ ẩn\" là dấu hiệu đỏ."
          ]
        },
        {
          "h": "4. Chống dò mật khẩu",
          "p": [
            "Sai nhiều lần thì khoá tạm, mỗi lần sai trả lời chậm lại; mật khẩu một lần đổi mỗi phiên."
          ]
        },
        {
          "h": "5. Xác minh đúng máy",
          "p": [
            "Lần đầu kết nối có mã xác minh để so trên hai màn hình; máy đã biết mà đổi khoá thì cảnh báo giả mạo."
          ]
        },
        {
          "h": "6. Quyền theo từng phiên",
          "p": [
            "Bật / tắt quyền điều khiển, clipboard giữa phiên; không có lệnh xoá tệp từ xa."
          ]
        },
        {
          "h": "7. Lịch sử kết nối",
          "p": [
            "Ghi ai vào, lúc nào, kết quả (kể cả sai mật khẩu) – lưu trên máy bạn, không gửi đi."
          ]
        },
        {
          "h": "8. Cập nhật có kiểm tra",
          "p": [
            "Tải từ trang chính thức và kiểm mã SHA-256 trước khi thay; báo rõ khi đang dùng bản cũ."
          ]
        }
      ],
      "app": "tDesKit đáp ứng cả 8 tiêu chí: mã hóa X25519 + ChaCha20-Poly1305, Chấp nhận / Từ chối, dải báo luôn hiện, khoá dò mật khẩu, mã xác minh, quyền từng phiên, lịch sử, cập nhật kiểm SHA-256.",
      "faq": [
        [
          "Phần mềm miễn phí có an toàn không?",
          "Miễn phí hay trả phí không quyết định an toàn – hãy kiểm 8 tiêu chí trên."
        ],
        [
          "Dùng trong mạng nội bộ có cần tài khoản không?",
          "Không nên bắt buộc; tDesKit kết nối thẳng hai máy trong LAN không cần tài khoản."
        ]
      ]
    },
    "en": {
      "slug": "how-to-choose-secure-remote-desktop-software",
      "name": "How to choose secure remote desktop software",
      "title": "Which remote desktop software is secure? 8 criteria | tDesKit",
      "desc": "How to choose secure remote desktop software: end-to-end encryption, consent, a visible indicator, lockout, device verification, history, verified updates.",
      "h1": "Which remote desktop software is secure? 8 criteria",
      "lead": "Remote desktop software gives someone full control of your computer, so \"convenient\" is not enough. Here are 8 quick checks before installing any tool – with how tDesKit meets them.",
      "tldr": [
        "Secure remote desktop software encrypts end-to-end, always asks the person at the computer (or uses an owner-set fixed password) and always shows when the computer is being controlled.",
        "It needs password lockout, a way to verify the right computer (verification code) and a connection history.",
        "Avoid tools with a hidden mode, mandatory accounts for LAN use, or updates that are not verified."
      ],
      "secs": [
        {
          "h": "1. End-to-end encryption, always on",
          "p": [
            "Screen, keystrokes and files are readable only by the two computers – even through a relay. No \"disable encryption for speed\" switch."
          ]
        },
        {
          "h": "2. Consent from the person at the computer",
          "ul": [
            "No incoming connections by default.",
            "Each request shows Accept / Decline and declines automatically when unanswered.",
            "Unattended access only when the owner deliberately enables a fixed password."
          ]
        },
        {
          "h": "3. Always visible while controlled",
          "p": [
            "A notice bar that cannot be hidden, with Disconnect. A \"stealth mode\" is a red flag."
          ]
        },
        {
          "h": "4. Password-guessing protection",
          "p": [
            "Temporary lockout after repeated failures, slower answers, one-time passwords renewed per session."
          ]
        },
        {
          "h": "5. Verify the right computer",
          "p": [
            "A verification code to compare on both screens the first time; a warning if a known computer’s key changes."
          ]
        },
        {
          "h": "6. Per-session permissions",
          "p": [
            "Control and clipboard can be toggled mid-session; no remote file deletion."
          ]
        },
        {
          "h": "7. Connection history",
          "p": [
            "Who connected, when and the result (including wrong passwords) – stored on your computer only."
          ]
        },
        {
          "h": "8. Verified updates",
          "p": [
            "Downloaded from the official page and SHA-256 checked before replacing; a clear warning when outdated."
          ]
        }
      ],
      "app": "tDesKit meets all 8: X25519 + ChaCha20-Poly1305, Accept / Decline, always-on notice bar, lockout, verification codes, per-session permissions, history, SHA-256-verified updates.",
      "faq": [
        [
          "Is free software less secure?",
          "Price does not decide security – check the 8 criteria above."
        ],
        [
          "Do I need an account on a LAN?",
          "It should not be required; tDesKit connects two LAN computers directly without accounts."
        ]
      ]
    }
  },
  {
    "id": "tatnhan",
    "topic": "an-toan",
    "icon": "lock-keyhole",
    "date": D3,
    "tools": [],
    "related": [
      "biendieukhien",
      "lichsu",
      "khongnguoitruc"
    ],
    "vi": {
      "slug": "cach-tat-quyen-truy-cap-tu-xa-vao-may-tinh",
      "name": "Cách tắt hoàn toàn quyền truy cập từ xa vào máy tính",
      "title": "Cách tắt hoàn toàn quyền truy cập từ xa vào máy tính | tDesKit",
      "desc": "Ngừng cho người khác vào máy: ngắt phiên, tắt nhận kết nối và kết nối qua Internet, xoá mật khẩu cố định, gỡ chế độ dịch vụ, đổi mật khẩu một lần, xem lịch sử.",
      "h1": "Cách tắt hoàn toàn quyền truy cập từ xa vào máy tính",
      "lead": "Hết đợt hỗ trợ, nhân viên nghỉ việc, hay chỉ muốn chắc chắn không ai vào được máy nữa – đây là danh sách đóng mọi lối vào, theo thứ tự.",
      "tldr": [
        "Ngắt phiên đang có, bỏ tích Nhận kết nối và Cho phép kết nối qua Internet.",
        "Xoá mật khẩu cố định (Đặt mật khẩu cố định… để trống) và gỡ chế độ dịch vụ Windows nếu đã cài.",
        "Xem Lịch sử kết nối để biết ai đã vào; gỡ các phần mềm điều khiển từ xa khác không dùng tới."
      ],
      "secs": [
        {
          "h": "Đóng lối vào của tDesKit",
          "ol": [
            "Đang có người kết nối: bấm Ngắt trên dải báo (hoặc Ngắt phiên trong danh sách Đang kết nối).",
            "tRemote: bỏ tích Nhận kết nối.",
            "Bỏ tích Cho phép kết nối qua Internet.",
            "Bấm Đặt mật khẩu cố định…, để trống, xác nhận Xoá – truy cập không người trực tắt theo.",
            "Đã cài chế độ dịch vụ: Dịch vụ Windows… › Gỡ dịch vụ (trả lại chính sách và tường lửa như cũ).",
            "Bấm Đổi để đổi mật khẩu một lần – lời mời cũ hết dùng được."
          ]
        },
        {
          "h": "Kiểm tra lại",
          "ul": [
            "Lịch sử kết nối: ai đã vào, lúc nào.",
            "Mở lại tRemote: dòng trạng thái báo không nhận kết nối.",
            "Danh sách máy đã tin trên các máy điều khiển khác vẫn còn, nhưng không vào được nữa."
          ]
        },
        {
          "h": "Ngoài tDesKit",
          "ul": [
            "Cài đặt Windows › Ứng dụng: gỡ phần mềm điều khiển từ xa khác không dùng.",
            "Cài đặt › Hệ thống › Remote Desktop: tắt nếu không cần.",
            "Đổi mật khẩu tài khoản quan trọng nếu nghi ngờ đã có người lạ vào."
          ]
        }
      ],
      "app": "tDesKit: mọi lối vào đều do chủ máy bật / tắt – nhận kết nối, Internet, mật khẩu cố định, dịch vụ – và có lịch sử để kiểm tra.",
      "faq": [
        [
          "Tắt tDesKit có đủ không?",
          "Đóng app thì không nhận kết nối, trừ chế độ dịch vụ (chạy cả khi app đóng) – hãy gỡ dịch vụ."
        ],
        [
          "Có cần gỡ tDesKit?",
          "Không bắt buộc: bỏ tích Nhận kết nối là máy không nhận ai."
        ]
      ]
    },
    "en": {
      "slug": "how-to-turn-off-remote-access-to-your-computer",
      "name": "How to turn off remote access to your computer completely",
      "title": "How to turn off remote access to your computer completely | tDesKit",
      "desc": "Stop others connecting: disconnect, turn off incoming and Internet connections, remove the fixed password, uninstall service mode, check history.",
      "h1": "How to turn off remote access to your computer completely",
      "lead": "The support job is over, an employee left, or you simply want to be sure nobody can connect anymore – here is the checklist to close every door, in order.",
      "tldr": [
        "Disconnect active sessions, untick Accept connections and Allow connections over the Internet.",
        "Remove the fixed password (Set fixed password… left empty) and uninstall Windows service mode if installed.",
        "Check the connection History; uninstall other remote tools you no longer use."
      ],
      "secs": [
        {
          "h": "Close tDesKit’s doors",
          "ol": [
            "Someone connected: click Disconnect on the notice bar (or in the Connected list).",
            "tRemote: untick Accept connections.",
            "Untick Allow connections over the Internet.",
            "Click Set fixed password…, leave it empty, confirm removal – unattended access turns off.",
            "Service mode installed: Windows service… › Uninstall service (policy and firewall are restored).",
            "Click Change to renew the one-time password – old invitations stop working."
          ]
        },
        {
          "h": "Double-check",
          "ul": [
            "Connection History: who connected and when.",
            "Reopen tRemote: the status shows no incoming connections.",
            "Other controllers keep this computer in their trusted list but can no longer get in."
          ]
        },
        {
          "h": "Beyond tDesKit",
          "ul": [
            "Windows Settings › Apps: uninstall unused remote tools.",
            "Settings › System › Remote Desktop: turn it off if not needed.",
            "Change important account passwords if a stranger may have connected."
          ]
        }
      ],
      "app": "tDesKit: every door is opened and closed by the owner – incoming connections, Internet, fixed password, service – with a history to check.",
      "faq": [
        [
          "Is closing tDesKit enough?",
          "A closed app accepts nothing, except service mode (runs even when the app is closed) – uninstall the service."
        ],
        [
          "Must I uninstall tDesKit?",
          "No: untick Accept connections and nobody can connect."
        ]
      ]
    }
  },
  {
    "id": "tocdomang",
    "topic": "dieu-khien",
    "icon": "gauge",
    "date": D3,
    "tools": [
      "tinh-bang-thong-dieu-khien-tu-xa"
    ],
    "related": [
      "chatluong",
      "dungluongmang",
      "duongnoi"
    ],
    "vi": {
      "slug": "mang-bao-nhieu-mbps-thi-dieu-khien-may-tinh-tu-xa-muot",
      "name": "Mạng bao nhiêu Mbps thì điều khiển từ xa mượt?",
      "title": "Mạng bao nhiêu Mbps thì điều khiển máy tính từ xa mượt? | tDesKit",
      "desc": "Điều khiển từ xa màn hình 1080p cần khoảng 1–3 Mbps cho việc văn phòng, tối đa 3 / 8 / 20 Mbps theo mức chất lượng; độ trễ dưới 50 ms là mượt. Cách đo và chọn mức.",
      "h1": "Mạng bao nhiêu Mbps thì điều khiển máy tính từ xa mượt?",
      "lead": "Câu trả lời phụ thuộc độ phân giải, số khung hình và nội dung trên màn hình. Con số dưới đây theo đúng cấu hình nén của tDesKit (H.264, màn hình 1080p, 30 khung / giây).",
      "tldr": [
        "Việc văn phòng (Word, Excel, web) ở 1080p: trung bình khoảng 0,4–2,5 Mbps tuỳ mức chất lượng.",
        "Lúc màn hình đổi nhiều (video), tDesKit giới hạn tối đa 3 Mbps (Nhanh), 8 Mbps (Cân bằng), 20 Mbps (Nét).",
        "Độ trễ quan trọng hơn băng thông: dưới 50 ms gần như tức thì, trên 150 ms thấy rõ chậm.",
        "Chiều tải lên của máy được điều khiển là chiều cần đủ nhanh."
      ],
      "secs": [
        {
          "h": "Bảng tham khảo (1080p, 30 khung / giây)",
          "ul": [
            "Nhanh: trung bình ~0,4 Mbps, đỉnh ≤ 3 Mbps – hợp Wi-Fi yếu, 4G.",
            "Cân bằng: trung bình ~1 Mbps, đỉnh ≤ 8 Mbps.",
            "Nét (chữ nhỏ, mã nguồn): trung bình ~2,4 Mbps, đỉnh ≤ 20 Mbps – nên dùng LAN dây.",
            "Màn hình 4K hoặc 60 khung / giây: tăng theo, xem bằng công cụ tính băng thông."
          ]
        },
        {
          "h": "Độ trễ (ping) mới quyết định cảm giác",
          "p": [
            "Thanh trên cửa sổ phiên ghi độ trễ (ms), tốc độ (Mbps) và khung hình / giây. Trong LAN thường dưới 5 ms; qua Internet P2P thường 20–60 ms; đi qua máy chủ chuyển tiếp xa hơn một chút."
          ]
        },
        {
          "h": "Mạng chậm thì làm gì",
          "ol": [
            "Chọn chất lượng Nhanh.",
            "Dùng dây mạng thay Wi-Fi ở máy được điều khiển.",
            "Thu nhỏ cửa sổ phiên hoặc xem một màn hình thay vì Tất cả màn hình.",
            "Tắt âm thanh máy kia nếu không cần."
          ]
        }
      ],
      "app": "tDesKit: ba mức chất lượng có trần bitrate rõ ràng, thanh phiên hiện độ trễ / Mbps / khung hình, LAN không đi qua Internet.",
      "faq": [
        [
          "Mạng 10 Mbps có đủ không?",
          "Đủ cho mức Nhanh và Cân bằng ở 1080p, miễn tải lên của máy được điều khiển đạt vài Mbps."
        ],
        [
          "Vì sao Mbps thấp mà vẫn giật?",
          "Thường do độ trễ cao hoặc Wi-Fi chập chờn, không phải băng thông."
        ]
      ]
    },
    "en": {
      "slug": "how-much-bandwidth-for-smooth-remote-desktop",
      "name": "How much bandwidth for smooth remote desktop?",
      "title": "How many Mbps do you need for smooth remote desktop? | tDesKit",
      "desc": "Remote desktop at 1080p needs about 1–3 Mbps for office work, capped at 3 / 8 / 20 Mbps per quality level; latency under 50 ms feels instant. How to measure and choose.",
      "h1": "How many Mbps do you need for smooth remote desktop?",
      "lead": "It depends on resolution, frame rate and what is on screen. The numbers below follow tDesKit’s actual encoder settings (H.264, 1080p screen, 30 frames per second).",
      "tldr": [
        "Office work (documents, spreadsheets, web) at 1080p: about 0.4–2.5 Mbps on average depending on quality.",
        "When the screen changes a lot (video), tDesKit caps at 3 Mbps (Fast), 8 Mbps (Balanced), 20 Mbps (Sharp).",
        "Latency matters more than bandwidth: under 50 ms feels instant, above 150 ms feels sluggish.",
        "The controlled computer’s upload is the direction that must be fast enough."
      ],
      "secs": [
        {
          "h": "Reference table (1080p, 30 fps)",
          "ul": [
            "Fast: ~0.4 Mbps average, ≤ 3 Mbps peak – good for weak Wi-Fi, 4G.",
            "Balanced: ~1 Mbps average, ≤ 8 Mbps peak.",
            "Sharp (small text, code): ~2.4 Mbps average, ≤ 20 Mbps peak – prefer wired LAN.",
            "4K or 60 fps: higher – see the bandwidth calculator."
          ]
        },
        {
          "h": "Latency (ping) decides the feel",
          "p": [
            "The session bar shows latency (ms), speed (Mbps) and frames per second. On a LAN it is usually under 5 ms; over the Internet P2P typically 20–60 ms; via the relay a bit more."
          ]
        },
        {
          "h": "On a slow network",
          "ol": [
            "Choose Fast quality.",
            "Use a cable instead of Wi-Fi on the controlled computer.",
            "Shrink the session window or view one monitor instead of All screens.",
            "Mute the other computer’s sound if not needed."
          ]
        }
      ],
      "app": "tDesKit: three quality levels with clear bitrate caps, latency / Mbps / fps in the session bar, LAN traffic never leaves the network.",
      "faq": [
        [
          "Is 10 Mbps enough?",
          "Yes for Fast and Balanced at 1080p, as long as the controlled computer can upload a few Mbps."
        ],
        [
          "Low Mbps but still choppy?",
          "Usually high latency or unstable Wi-Fi, not bandwidth."
        ]
      ]
    }
  },
  {
    "id": "hotrokhachhang",
    "topic": "dieu-khien",
    "icon": "users",
    "date": D3,
    "tools": [],
    "related": [
      "loimoi",
      "damthoai",
      "hotrovanphong"
    ],
    "vi": {
      "slug": "ho-tro-khach-hang-tu-xa-cho-don-vi-ban-phan-mem",
      "name": "Hỗ trợ khách hàng từ xa cho đơn vị bán phần mềm, thiết bị",
      "title": "Hỗ trợ khách hàng từ xa cho đơn vị bán phần mềm, thiết bị | tDesKit",
      "desc": "Quy trình hỗ trợ khách từ xa: bản không cần cài, lời mời có mã xác minh, chat và đàm thoại, gửi bản vá, lịch sử – minh bạch, không cần tài khoản.",
      "h1": "Hỗ trợ khách hàng từ xa cho đơn vị bán phần mềm, thiết bị",
      "lead": "Đơn vị bán phần mềm kế toán, bán hàng, máy POS hay camera thường phải hỗ trợ khách ở xa mỗi ngày. Một quy trình gọn giúp xử lý nhanh mà khách vẫn yên tâm.",
      "tldr": [
        "Khách tải tDesKit (giải nén là chạy), bấm Sao chép lời mời rồi gửi qua Zalo; kỹ thuật viên bấm Dán lời mời – app tự kiểm đúng máy.",
        "Trong phiên: nói chuyện bằng Đàm thoại, nhắn bằng Chat, gửi bản vá bằng cửa sổ Tệp.",
        "Khách luôn thấy dải báo và có nút Ngắt; mỗi phiên được ghi vào lịch sử trên cả hai máy."
      ],
      "secs": [
        {
          "h": "Phía khách hàng",
          "ol": [
            "Tải tDesKit-win64.zip từ trang chính thức, giải nén, chạy (không cần quyền quản trị).",
            "tRemote › tích Nhận kết nối › Sao chép lời mời › gửi cho kỹ thuật viên.",
            "Bấm Chấp nhận khi kỹ thuật viên xin vào."
          ]
        },
        {
          "h": "Phía kỹ thuật viên",
          "ol": [
            "Dán lời mời – ID, mật khẩu và mã xác minh được điền, app chỉ vào đúng máy khách.",
            "Đàm thoại để hướng dẫn bằng giọng nói (khách bấm Nghe máy mới mở micro).",
            "Cửa sổ Tệp: gửi bản vá, lấy tệp nhật ký lỗi về.",
            "Xong việc: bấm Ngắt, nhắc khách bỏ tích Nhận kết nối."
          ]
        },
        {
          "h": "Khách có máy chủ cần hỗ trợ thường xuyên",
          "p": [
            "Khách tự đặt mật khẩu cố định và (nếu cần vào cả màn hình khoá) cài chế độ dịch vụ Windows; kỹ thuật viên lưu mật khẩu đã mã hóa, lần sau chỉ cần chọn máy trong danh sách."
          ]
        },
        {
          "h": "Giữ uy tín với khách",
          "ul": [
            "Không bao giờ yêu cầu khách đọc mã OTP ngân hàng.",
            "Báo trước việc sẽ làm qua Chat.",
            "Không xoá tệp của khách từ xa – tDesKit không có lệnh này."
          ]
        }
      ],
      "app": "tDesKit: lời mời có mã xác minh, chat, đàm thoại, truyền tệp, lịch sử, bản chạy không cần cài – không tài khoản, không giới hạn số phiên.",
      "faq": [
        [
          "Khách dùng máy Linux được không?",
          "Được – tDesKit có bản Linux (phiên X11)."
        ],
        [
          "Có giới hạn thời gian phiên không?",
          "Không đặt giới hạn thời gian phiên."
        ]
      ]
    },
    "en": {
      "slug": "remote-customer-support-for-software-vendors",
      "name": "Remote customer support for software and device vendors",
      "title": "Remote customer support for software and device vendors | tDesKit",
      "desc": "A remote support workflow: no-install build, invitations with a verification code, chat and voice, send patches, history – transparent, no accounts.",
      "h1": "Remote customer support for software and device vendors",
      "lead": "Vendors of accounting, point-of-sale or camera software support remote customers every day. A tidy workflow resolves issues fast while customers stay confident.",
      "tldr": [
        "The customer downloads tDesKit (unzip and run), clicks Copy invitation and sends it by chat; the technician clicks Paste invitation – the app verifies the right computer.",
        "During the session: talk with Talk, message with Chat, send patches with the Files window.",
        "The customer always sees the notice bar with Disconnect; every session is logged in the history on both sides."
      ],
      "secs": [
        {
          "h": "Customer side",
          "ol": [
            "Download tDesKit-win64.zip from the official page, unzip, run (no admin rights).",
            "tRemote › tick Accept connections › Copy invitation › send it to the technician.",
            "Click Accept when the technician asks to connect."
          ]
        },
        {
          "h": "Technician side",
          "ol": [
            "Paste invitation – ID, password and verification code are filled in; the app only accepts that computer.",
            "Talk to guide by voice (the customer’s microphone opens only after they click Answer).",
            "Files window: send patches, fetch error logs.",
            "Done: Disconnect, remind the customer to untick Accept connections."
          ]
        },
        {
          "h": "Customers with servers you support regularly",
          "p": [
            "The customer sets a fixed password and, if the lock screen must be reachable, installs Windows service mode; the technician saves the password encrypted and just picks the computer next time."
          ]
        },
        {
          "h": "Protect your reputation",
          "ul": [
            "Never ask customers to read out bank OTP codes.",
            "Announce what you will do via Chat.",
            "Never delete customer files remotely – tDesKit has no such command."
          ]
        }
      ],
      "app": "tDesKit: invitations with verification codes, chat, voice, file transfer, history, no-install build – no accounts, no session limits.",
      "faq": [
        [
          "Can customers use Linux?",
          "Yes – tDesKit has a Linux build (X11 sessions)."
        ],
        [
          "Is there a session time limit?",
          "No session time limit is imposed."
        ]
      ]
    }
  },
  {
    "id": "chuyenmaymoi",
    "topic": "chia-se",
    "icon": "folder-sync",
    "date": D3,
    "tools": [],
    "related": [
      "guithumuc",
      "teplon",
      "dongbo"
    ],
    "vi": {
      "slug": "chuyen-du-lieu-sang-may-tinh-moi-qua-mang-lan",
      "name": "Chuyển dữ liệu sang máy tính mới qua mạng LAN",
      "title": "Chuyển dữ liệu sang máy tính mới qua mạng LAN, không cần USB | tDesKit",
      "desc": "Chép Documents, ảnh, dự án từ máy cũ sang máy mới qua mạng nội bộ: gửi cả thư mục bằng cửa sổ Tệp, hoặc Đồng bộ thư mục để chạy lại chỉ chép phần còn thiếu.",
      "h1": "Chuyển dữ liệu sang máy tính mới qua mạng LAN",
      "lead": "Mua máy mới, việc mất thời gian nhất là chép dữ liệu. Thay vì ổ USB chép đi chép lại, hai máy cùng mạng có thể chuyển thẳng cho nhau – có mã hóa, giữ nguyên cấu trúc thư mục.",
      "tldr": [
        "Cài tDesKit trên cả hai máy; máy mới tích Nhận kết nối, máy cũ kết nối tới máy mới.",
        "Cửa sổ Tệp: chọn cả thư mục (Documents, Ảnh…) bên Máy này, mở thư mục đích bên Máy kia, bấm Gửi sang máy kia.",
        "Dữ liệu lớn: dùng Đồng bộ thư mục – bị ngắt giữa chừng thì chạy lại, chỉ chép tệp còn thiếu.",
        "Ứng dụng đã cài không chép được – cần cài lại trên máy mới."
      ],
      "secs": [
        {
          "h": "Cách nhanh: cửa sổ Tệp",
          "ol": [
            "Máy mới: tRemote › Nhận kết nối.",
            "Máy cũ: kết nối tới máy mới, bấm Tệp.",
            "Cột Máy này: chọn thư mục cần chuyển; cột Máy kia: mở thư mục đích.",
            "Bấm Gửi sang máy kia → – thư mục đi kèm mọi cấp con, có tiến độ từng lượt."
          ]
        },
        {
          "h": "Dữ liệu nhiều: Đồng bộ thư mục",
          "ul": [
            "Máy mới đặt mật khẩu cố định; máy cũ kết nối một lần để lưu.",
            "Đồng bộ thư mục: chọn thư mục máy cũ, nhập thư mục trên máy mới, Xem trước rồi Đồng bộ.",
            "Chạy lại bao nhiêu lần cũng được: chỉ gửi tệp mới / đã đổi, giữ nguyên giờ sửa."
          ]
        },
        {
          "h": "Để chép nhanh hơn",
          "ul": [
            "Cắm dây mạng cho cả hai máy.",
            "Đóng phần mềm đang ghi vào thư mục cần chép.",
            "Dữ liệu trình duyệt, mật khẩu: dùng tính năng đồng bộ tài khoản của trình duyệt."
          ]
        }
      ],
      "app": "tDesKit: gửi cả thư mục giữ cấu trúc, đồng bộ chạy lại chỉ chép phần thiếu, mã hóa đầu cuối kể cả trong LAN.",
      "faq": [
        [
          "Có chép được phần mềm đã cài không?",
          "Không – chương trình cần cài lại; chỉ chép dữ liệu."
        ],
        [
          "Tệp trùng tên trên máy mới?",
          "Gửi bằng cửa sổ Tệp thì thêm (2), (3); Đồng bộ thì thay bản cũ hơn, bản cũ vào Thùng rác."
        ]
      ]
    },
    "en": {
      "slug": "transfer-files-to-a-new-pc-over-lan",
      "name": "Transfer data to a new PC over the LAN",
      "title": "Transfer data to a new PC over your network, no USB drive | tDesKit",
      "desc": "Copy Documents, photos and projects to a new PC over the LAN: send whole folders with the Files window, or Folder sync so reruns copy only what is missing.",
      "h1": "Transfer data to a new PC over the LAN",
      "lead": "With a new computer, copying data takes the longest. Instead of shuttling a USB drive, two computers on the same network can transfer directly – encrypted, keeping the folder structure.",
      "tldr": [
        "Install tDesKit on both; the new PC ticks Accept connections, the old PC connects to it.",
        "Files window: select whole folders (Documents, Pictures…) under This computer, open the target under Other computer, click Send to other computer.",
        "Lots of data: use Folder sync – if interrupted, run it again and only missing files are copied.",
        "Installed applications cannot be copied – reinstall them on the new PC."
      ],
      "secs": [
        {
          "h": "Quick way: the Files window",
          "ol": [
            "New PC: tRemote › Accept connections.",
            "Old PC: connect to the new PC, click Files.",
            "This computer: select folders; Other computer: open the target folder.",
            "Click Send to other computer → – subfolders included, progress per item."
          ]
        },
        {
          "h": "Lots of data: Folder sync",
          "ul": [
            "The new PC sets a fixed password; the old PC connects once to save it.",
            "Folder sync: pick the old PC folder, enter the folder on the new PC, Preview, then Sync.",
            "Rerun as often as needed: only new / changed files are sent, modification times kept."
          ]
        },
        {
          "h": "For faster copying",
          "ul": [
            "Use cables on both computers.",
            "Close programs writing into the folders.",
            "Browser data and passwords: use the browser’s account sync."
          ]
        }
      ],
      "app": "tDesKit: whole-folder transfer keeping structure, sync reruns copy only what is missing, end-to-end encrypted even on the LAN.",
      "faq": [
        [
          "Can installed software be copied?",
          "No – programs must be reinstalled; only data is copied."
        ],
        [
          "Same file names on the new PC?",
          "The Files window adds (2), (3); Sync replaces older versions and moves them to the Recycle Bin."
        ]
      ]
    }
  },
  {
    "id": "thuatngu",
    "topic": "dieu-khien",
    "icon": "book-open",
    "date": D3,
    "tools": [],
    "related": [
      "duongnoi",
      "mahoa",
      "maxacminh"
    ],
    "vi": {
      "slug": "thuat-ngu-dieu-khien-may-tinh-tu-xa",
      "name": "Thuật ngữ điều khiển máy tính từ xa",
      "title": "Thuật ngữ điều khiển từ xa: RDP, P2P, relay, NAT, mã hóa | tDesKit",
      "desc": "Giải thích ngắn các thuật ngữ điều khiển từ xa: RDP, LAN, VPN, NAT, P2P, máy chủ chuyển tiếp, mã hóa đầu cuối, mã xác minh, Wake-on-LAN, độ trễ.",
      "h1": "Thuật ngữ điều khiển máy tính từ xa",
      "lead": "Một bảng giải thích ngắn các thuật ngữ hay gặp khi tìm hiểu phần mềm điều khiển từ xa – mỗi mục một hai câu, kèm cách tDesKit dùng nó.",
      "tldr": [
        "Điều khiển từ xa = xem màn hình và dùng chuột / bàn phím của máy khác qua mạng.",
        "P2P là hai máy nối thẳng qua Internet; máy chủ chuyển tiếp (relay) là đường dự phòng khi không nối thẳng được.",
        "Mã hóa đầu cuối nghĩa là chỉ hai máy đọc được dữ liệu, kể cả khi đi qua máy chủ trung gian."
      ],
      "secs": [
        {
          "h": "Kết nối",
          "ul": [
            "LAN (mạng nội bộ): các máy cùng router / cùng mạng công ty – nhanh, không cần Internet.",
            "VPN: mạng riêng ảo nối các nơi lại như một LAN.",
            "NAT: cơ chế router dùng chung một IP công khai – lý do hai máy ở hai nơi khó nối thẳng.",
            "P2P (đục NAT): kỹ thuật cho hai máy sau NAT nối thẳng nhau.",
            "Máy chủ chuyển tiếp (relay): chuyển dữ liệu đã mã hóa khi P2P không được.",
            "RDP: giao thức Remote Desktop của Windows, cổng 3389 – không nên mở thẳng ra Internet."
          ]
        },
        {
          "h": "Bảo mật",
          "ul": [
            "Mã hóa đầu cuối: chỉ hai máy giải mã được (tDesKit: X25519 + ChaCha20-Poly1305).",
            "Mã xác minh (fingerprint): chuỗi rút từ khoá của máy để biết đúng máy.",
            "Mật khẩu một lần: đổi mỗi phiên, cần người ngồi máy chấp nhận.",
            "Truy cập không người trực: vào bằng mật khẩu cố định do chủ máy đặt.",
            "Khoá dò mật khẩu: tạm chặn sau nhiều lần sai."
          ]
        },
        {
          "h": "Hình ảnh và hiệu năng",
          "ul": [
            "Độ trễ (ping, RTT): thời gian đi về của tín hiệu, tính bằng ms.",
            "Băng thông (Mbps): lượng dữ liệu mỗi giây.",
            "H.264: chuẩn nén hình phổ biến, tDesKit dùng cho luồng màn hình.",
            "Khung hình / giây (fps): số hình mỗi giây.",
            "Opus: chuẩn nén âm thanh cho tiếng máy kia và đàm thoại."
          ]
        },
        {
          "h": "Tiện ích khác",
          "ul": [
            "Wake-on-LAN: gói tin bật máy đang tắt trong LAN.",
            "Chế độ dịch vụ: chạy nền để vào được màn hình khoá / đăng nhập.",
            "Clipboard: vùng sao chép / dán dùng chung giữa hai máy."
          ]
        }
      ],
      "app": "tDesKit dùng đủ các thành phần này: LAN trước, P2P rồi relay, mã hóa đầu cuối luôn bật, mã xác minh, Wake-on-LAN, chế độ dịch vụ.",
      "faq": [
        [
          "P2P có an toàn hơn relay không?",
          "Cả hai đều mã hóa đầu cuối như nhau; P2P thường nhanh hơn."
        ],
        [
          "Điều khiển từ xa có cần IP tĩnh?",
          "Không – tDesKit tìm máy bằng ID 9 số."
        ]
      ]
    },
    "en": {
      "slug": "remote-desktop-glossary",
      "name": "Remote desktop glossary",
      "title": "Remote desktop glossary: RDP, P2P, relay, NAT, encryption | tDesKit",
      "desc": "Short explanations of remote desktop terms: RDP, LAN, VPN, NAT, P2P, relay, end-to-end encryption, verification code, unattended access, Wake-on-LAN, latency.",
      "h1": "Remote desktop glossary",
      "lead": "Short explanations of terms you meet when researching remote desktop software – one or two sentences each, with how tDesKit uses them.",
      "tldr": [
        "Remote desktop = seeing another computer’s screen and using its mouse / keyboard over a network.",
        "P2P is a direct Internet connection between two computers; a relay is the fallback when a direct path is not possible.",
        "End-to-end encryption means only the two computers can read the data, even through intermediate servers."
      ],
      "secs": [
        {
          "h": "Connecting",
          "ul": [
            "LAN: computers on the same router / office network – fast, no Internet needed.",
            "VPN: a private network joining sites as if one LAN.",
            "NAT: routers sharing one public IP – why two remote computers rarely connect directly.",
            "P2P (NAT traversal): lets two computers behind NAT connect directly.",
            "Relay: forwards encrypted data when P2P fails.",
            "RDP: Windows’ Remote Desktop protocol, port 3389 – should not be exposed to the Internet."
          ]
        },
        {
          "h": "Security",
          "ul": [
            "End-to-end encryption: only the two computers can decrypt (tDesKit: X25519 + ChaCha20-Poly1305).",
            "Verification code (fingerprint): derived from a computer’s key to confirm identity.",
            "One-time password: changes per session, needs the person at the computer to accept.",
            "Unattended access: connecting with an owner-set fixed password.",
            "Lockout: temporary block after repeated wrong passwords."
          ]
        },
        {
          "h": "Picture and performance",
          "ul": [
            "Latency (ping, RTT): round-trip time in ms.",
            "Bandwidth (Mbps): data per second.",
            "H.264: common video codec, used by tDesKit for the screen stream.",
            "Frames per second (fps): pictures per second.",
            "Opus: audio codec for remote sound and talk."
          ]
        },
        {
          "h": "Other features",
          "ul": [
            "Wake-on-LAN: a packet that powers on a computer on the LAN.",
            "Service mode: background service to reach the lock / login screen.",
            "Clipboard: shared copy / paste between computers."
          ]
        }
      ],
      "app": "tDesKit uses all of these: LAN first, then P2P, then relay, always-on end-to-end encryption, verification codes, Wake-on-LAN, service mode.",
      "faq": [
        [
          "Is P2P safer than relay?",
          "Both are equally end-to-end encrypted; P2P is usually faster."
        ],
        [
          "Do I need a static IP?",
          "No – tDesKit finds computers by their 9-digit ID."
        ]
      ]
    }
  },
  {
    "id": "fpsquay",
    "topic": "quay",
    "icon": "timer",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "videohd",
      "dungluong",
      "quayhuongdan"
    ],
    "vi": {
      "slug": "quay-man-hinh-bao-nhieu-fps-la-du-30-hay-60",
      "name": "Quay màn hình bao nhiêu FPS là đủ: 30 hay 60?",
      "title": "Quay màn hình bao nhiêu FPS là đủ: 30 hay 60? | tDesKit",
      "desc": "30 khung / giây đủ cho video hướng dẫn, thuyết trình; 60 cho game, cuộn trang nhanh, hoạt ảnh; 15 cho slide tĩnh. FPS cao tăng dung lượng và tải CPU – cách chọn đúng.",
      "h1": "Quay màn hình bao nhiêu FPS là đủ: 30 hay 60?",
      "lead": "FPS (khung hình / giây) quyết định chuyển động trong video mượt tới đâu. Cao hơn không phải lúc nào cũng tốt hơn: file nặng hơn, máy làm việc nhiều hơn.",
      "tldr": [
        "30 FPS: lựa chọn mặc định cho video hướng dẫn phần mềm, thuyết trình, báo lỗi.",
        "60 FPS: game, cuộn trang nhanh, hoạt ảnh, thao tác chuột cần thấy rõ từng nhịp.",
        "15 FPS: slide hoặc nội dung gần như đứng yên – file nhỏ nhất.",
        "Tăng FPS làm tăng dung lượng file và tải CPU khi quay."
      ],
      "secs": [
        {
          "h": "Chọn theo nội dung",
          "ul": [
            "Hướng dẫn phần mềm, gõ chữ, điền form: 30.",
            "Trình chiếu slide, bảng tính: 15–30.",
            "Game, video, cuộn web nhanh, thiết kế có hoạt ảnh: 60.",
            "Video ngắn mạng xã hội: 30 thường đủ, 60 nếu nhiều chuyển động."
          ]
        },
        {
          "h": "FPS ảnh hưởng gì",
          "ul": [
            "Dung lượng: 60 FPS nặng hơn đáng kể so với 30 với cùng chất lượng.",
            "CPU: máy yếu quay 60 FPS có thể rớt khung – hình giật, tiếng lệch.",
            "Màn hình 4K: hạ FPS hoặc quay một vùng nhỏ hơn."
          ]
        },
        {
          "h": "Đặt trong tRecord",
          "ol": [
            "tRecord › Chất lượng: chọn khung hình / giây từ 15 tới 60.",
            "Chọn mức Nhẹ / Cân bằng / Nét.",
            "Quay thử 10 giây, xem lại trước khi quay dài."
          ]
        }
      ],
      "app": "tDesKit tRecord: chọn 15–60 khung / giây, ba mức chất lượng, quay đúng vùng để giảm tải.",
      "faq": [
        [
          "Quay 60 FPS có làm video nét hơn không?",
          "Không – FPS chỉ làm chuyển động mượt hơn; độ nét do độ phân giải và mức chất lượng."
        ],
        [
          "Màn hình 144 Hz có nên quay 144 FPS?",
          "Hầu hết nền tảng video chỉ phát tới 60 FPS; tRecord tối đa 60."
        ]
      ]
    },
    "en": {
      "slug": "screen-recording-fps-30-or-60",
      "name": "Screen recording FPS: 30 or 60?",
      "title": "What FPS should you record your screen at: 30 or 60? | tDesKit",
      "desc": "30 fps suits tutorials and presentations; 60 suits games, fast scrolling and animation; 15 suits still slides. Higher fps means bigger files and more CPU.",
      "h1": "What FPS should you record your screen at: 30 or 60?",
      "lead": "FPS (frames per second) decides how smooth motion looks. Higher is not always better: files grow and the computer works harder.",
      "tldr": [
        "30 fps: the default for software tutorials, presentations, bug reports.",
        "60 fps: games, fast scrolling, animation, mouse work you need to see clearly.",
        "15 fps: slides or nearly static content – smallest files.",
        "Higher fps increases file size and CPU load while recording."
      ],
      "secs": [
        {
          "h": "Choose by content",
          "ul": [
            "Software tutorials, typing, forms: 30.",
            "Slides, spreadsheets: 15–30.",
            "Games, video, fast web scrolling, animated design: 60.",
            "Short social videos: 30 is usually enough, 60 for lots of motion."
          ]
        },
        {
          "h": "What fps affects",
          "ul": [
            "File size: 60 fps is noticeably larger than 30 at the same quality.",
            "CPU: a weak computer may drop frames at 60 fps – stutter, audio drift.",
            "4K screens: lower the fps or record a smaller region."
          ]
        },
        {
          "h": "Set it in tRecord",
          "ol": [
            "tRecord › Quality: pick 15 to 60 frames per second.",
            "Choose Light / Balanced / Sharp.",
            "Record 10 seconds as a test before a long take."
          ]
        }
      ],
      "app": "tDesKit tRecord: 15–60 fps, three quality levels, region recording to reduce load.",
      "faq": [
        [
          "Does 60 fps make video sharper?",
          "No – fps makes motion smoother; sharpness comes from resolution and quality."
        ],
        [
          "144 Hz monitor – record 144 fps?",
          "Most video platforms play up to 60 fps; tRecord goes up to 60."
        ]
      ]
    }
  },
  {
    "id": "mp4mkv",
    "topic": "quay",
    "icon": "file-down",
    "date": D3,
    "tools": [
      "quay-man-hinh-online"
    ],
    "related": [
      "quay",
      "videohd",
      "quaydoc"
    ],
    "vi": {
      "slug": "quay-man-hinh-nen-luu-mp4-hay-mkv",
      "name": "Quay màn hình nên lưu MP4 hay MKV?",
      "title": "Quay màn hình nên lưu MP4 hay MKV? Khác nhau thế nào | tDesKit",
      "desc": "MP4 mở được ở mọi nơi và đăng thẳng lên mạng xã hội; MKV bền hơn khi máy tắt đột ngột và chứa được nhiều luồng. tRecord ghi MP4 dạng phân mảnh nên vẫn an toàn khi lỗi.",
      "h1": "Quay màn hình nên lưu MP4 hay MKV?",
      "lead": "MP4 và MKV đều là \"vỏ\" chứa video – hình bên trong (H.264) giống nhau. Khác nhau ở chỗ mở được ở đâu và chịu lỗi thế nào.",
      "tldr": [
        "Chọn MP4 nếu cần gửi ngay, đăng mạng xã hội hay mở trên điện thoại – tương thích rộng nhất.",
        "Chọn MKV nếu quay dài, sợ máy tắt đột ngột, hoặc sẽ dựng lại bằng phần mềm dựng phim.",
        "tRecord ghi MP4 dạng phân mảnh: nếu máy tắt giữa chừng, phần đã quay thường vẫn mở được."
      ],
      "secs": [
        {
          "h": "So sánh nhanh",
          "ul": [
            "Tương thích: MP4 mở trên mọi máy, điện thoại, trình duyệt; MKV cần trình phát hỗ trợ (đa số máy tính có).",
            "Đăng mạng xã hội: MP4 được nhận ở hầu hết nơi; MKV thì tuỳ nền tảng.",
            "Chịu lỗi: MKV và MP4 phân mảnh đều giữ được phần đã quay khi bị ngắt; MP4 thường (không phân mảnh) dễ hỏng cả tệp.",
            "Chất lượng: như nhau với cùng bộ nén."
          ]
        },
        {
          "h": "Gợi ý theo việc",
          "ul": [
            "Video hướng dẫn gửi khách / đăng YouTube, TikTok: MP4.",
            "Ghi buổi họp, bài giảng dài: MKV hoặc MP4 phân mảnh.",
            "Cần chuyển MKV sang MP4: đổi vỏ bằng ffmpeg không mất chất lượng."
          ]
        },
        {
          "h": "Trong tRecord",
          "ol": [
            "tRecord › Chất lượng: chọn MP4 hoặc MKV.",
            "Dừng bằng nút Dừng hoặc F9 để tệp được đóng đúng cách."
          ]
        }
      ],
      "app": "tDesKit tRecord: MP4 phân mảnh hoặc MKV, H.264, không watermark, dừng bằng F9 để đóng tệp đúng cách.",
      "faq": [
        [
          "MKV có nặng hơn MP4 không?",
          "Gần như bằng nhau – chỉ khác phần vỏ."
        ],
        [
          "Điện thoại có mở được MKV không?",
          "Nhiều điện thoại cần ứng dụng phát riêng; gửi điện thoại thì nên dùng MP4."
        ]
      ]
    },
    "en": {
      "slug": "screen-recording-mp4-or-mkv",
      "name": "Screen recording: MP4 or MKV?",
      "title": "Should you save screen recordings as MP4 or MKV? | tDesKit",
      "desc": "MP4 opens everywhere and uploads straight to social networks; MKV survives sudden shutdowns. tRecord writes fragmented MP4, so it stays safe on crashes too.",
      "h1": "Should you save screen recordings as MP4 or MKV?",
      "lead": "MP4 and MKV are both \"containers\" – the video inside (H.264) is the same. They differ in where they open and how they handle failures.",
      "tldr": [
        "Choose MP4 to send right away, post on social networks or open on phones – the widest compatibility.",
        "Choose MKV for long takes, when a sudden shutdown is a risk, or for later editing.",
        "tRecord writes fragmented MP4: if the computer stops mid-recording, the recorded part usually still opens."
      ],
      "secs": [
        {
          "h": "Quick comparison",
          "ul": [
            "Compatibility: MP4 plays on every computer, phone and browser; MKV needs a supporting player (most computers have one).",
            "Social networks: MP4 is accepted almost everywhere; MKV depends on the platform.",
            "Failure handling: MKV and fragmented MP4 keep what was recorded; regular MP4 can lose the whole file.",
            "Quality: identical with the same encoder."
          ]
        },
        {
          "h": "Suggestions by task",
          "ul": [
            "Tutorials for customers / YouTube, TikTok: MP4.",
            "Long meetings, lectures: MKV or fragmented MP4.",
            "Need MKV as MP4: remux with ffmpeg without quality loss."
          ]
        },
        {
          "h": "In tRecord",
          "ol": [
            "tRecord › Quality: choose MP4 or MKV.",
            "Stop with the Stop button or F9 so the file is closed properly."
          ]
        }
      ],
      "app": "tDesKit tRecord: fragmented MP4 or MKV, H.264, no watermark, stop with F9 to close the file cleanly.",
      "faq": [
        [
          "Is MKV bigger than MP4?",
          "Almost the same – only the container differs."
        ],
        [
          "Do phones play MKV?",
          "Many need a separate player app; use MP4 for phones."
        ]
      ]
    }
  }
];

export const artPath = (lang, a) => ARTICLE_HUB.path[lang === 'en' ? 'en' : 'vi'] + (a ? '/' + a[lang === 'en' ? 'en' : 'vi'].slug : '');
export const articleById = (id) => ARTICLES.find((a) => a.id === id) || null;
export const topicById = (id) => TOPICS.find((x) => x.id === id) || null;
export const topicBySlug = (lang, slug) => TOPICS.find((x) => x.slug[lang === 'en' ? 'en' : 'vi'] === slug) || null;
export const topicPath = (lang, tp) => ARTICLE_HUB.path[lang === 'en' ? 'en' : 'vi'] + '/cat/' + tp.slug[lang === 'en' ? 'en' : 'vi'];
export const articleBySlug = (lang, slug) => ARTICLES.find((a) => a[lang === 'en' ? 'en' : 'vi'].slug === slug) || null;
/** bài từng đặt ở gốc tên miền (chưa có với tDesKit) */
export const LEGACY_ROOT = [];
