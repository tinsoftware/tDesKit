// tDesKit web – trang HTML dựng sẵn (SEO): trang chủ + trang riêng từng công cụ, tiếng Việt (/) và tiếng Anh (/en).
// Công cụ chạy hoàn toàn trên trình duyệt (public/js/*.js) – hình quay, số liệu của người dùng không gửi lên máy chủ.
// Khuôn theo web/src/page.js của tDesKit (thanh đầu, sáng / tối, phông hệ sinh thái, JSON-LD, Hỏi đáp, khu vực chèn <!--z:…-->).
import { ic } from './icons.js';
import { DK_FAQ, DK_TIPS } from './guides.js';
import { ARTICLES, ARTICLE_HUB, TOPICS, artPath, articleById, topicById, topicPath } from './articles.js';

export const SITE = 'https://tdeskit.tinsoftware.net';
export const INTRO_URL = 'https://tinsoftware.net/app/tdeskit';
export const INTRO_URL_EN = 'https://tinsoftware.net/en/app/tdeskit';
export const DOWNLOAD_URL = 'https://github.com/tinsoftware/tDesKit-releases/releases/latest';
/** công cụ: slug (giống nhau ở /vi và /en), biểu tượng, file JS, nội dung từng ngôn ngữ */
export const TOOLS = [
  {
    slug: 'quay-man-hinh-online', icon: 'circle-dot', js: 'recorder',
    vi: {
      name: 'Quay màn hình online',
      title: 'Quay màn hình online miễn phí, không cần cài – có âm thanh, micro | tDesKit',
      desc: 'Quay màn hình máy tính ngay trên trình duyệt: cả màn hình, một cửa sổ hoặc một tab, kèm âm thanh hệ thống và micro, tải về WebM / MP4. Miễn phí, không giới hạn, không gửi video lên mạng.',
      h1: 'Quay màn hình online trên trình duyệt',
      lead: 'Bấm Bắt đầu quay, chọn màn hình, cửa sổ hoặc tab muốn quay – video ghi ngay trên máy bạn rồi tải về. Không cài phần mềm, không đăng nhập, không có logo chèn vào video.',
      steps: ['Chọn có ghi micro hay không và chất lượng video.', 'Bấm Bắt đầu quay, chọn Toàn màn hình / Cửa sổ / Thẻ trình duyệt (tích Chia sẻ âm thanh nếu cần tiếng hệ thống).', 'Bấm Dừng (hoặc Dừng chia sẻ của trình duyệt) khi xong.', 'Xem lại rồi bấm Tải video – tệp WebM (Chrome, Edge) hoặc MP4 (Safari).'],
      faq: [
        ['Quay màn hình online có bị giới hạn thời gian không?', 'Không. Video ghi trong bộ nhớ trình duyệt nên độ dài chỉ giới hạn bởi RAM của máy – quay vài chục phút ở 1080p là bình thường.'],
        ['Video có bị gửi lên mạng không?', 'Không. Trang dùng API ghi màn hình của trình duyệt; video nằm trên máy bạn và chỉ lưu khi bạn bấm Tải video.'],
        ['Vì sao không có âm thanh máy tính?', 'Khi trình duyệt hỏi, tích Chia sẻ âm thanh (Share audio). Chrome / Edge trên Windows chia sẻ được âm thanh cả màn hình; macOS chỉ chia sẻ âm thanh của thẻ trình duyệt.'],
        ['Cần quay đúng vùng, khung 9:16 cho TikTok, Shorts?', 'Dùng tDesKit bản máy tính – chế độ tRecord quay vùng chính xác X, Y, rộng, cao và xuất khung 16:9, 9:16, 1:1 không méo hình, MP4 H.264.'],
      ],
      cta: 'tDesKit bản máy tính (tRecord): quay vùng chính xác từng pixel, khung 9:16 / 1:1 cho Shorts, Reels, MP4 H.264, phím F9.',
    },
    en: {
      name: 'Online screen recorder',
      title: 'Free online screen recorder – no install, with system audio & mic | tDesKit',
      desc: 'Record your screen in the browser: full screen, a window or a tab, with system audio and microphone, download WebM / MP4. Free, no time limit, nothing uploaded.',
      h1: 'Online screen recorder in your browser',
      lead: 'Click Start recording, pick the screen, window or tab – the video is recorded on your computer and downloaded. No install, no sign-in, no watermark.',
      steps: ['Choose whether to record the microphone and the video quality.', 'Click Start recording and pick Entire screen / Window / Tab (tick Share audio for system sound).', 'Click Stop (or the browser’s Stop sharing) when done.', 'Preview, then click Download video – WebM (Chrome, Edge) or MP4 (Safari).'],
      faq: [
        ['Is there a time limit?', 'No. The video is kept in browser memory, so length depends only on RAM – tens of minutes at 1080p are fine.'],
        ['Is the video uploaded?', 'No. The page uses the browser’s screen capture API; the video stays on your computer and is saved only when you click Download.'],
        ['No computer sound?', 'Tick Share audio when the browser asks. Chrome / Edge on Windows can share full-screen audio; macOS only shares tab audio.'],
        ['Need an exact region or 9:16 for TikTok / Shorts?', 'Use tDesKit for desktop – tRecord records a pixel-exact X, Y, width, height region and exports 16:9, 9:16 or 1:1 without distortion, as MP4 H.264.'],
      ],
      cta: 'tDesKit for desktop (tRecord): pixel-exact region recording, 9:16 / 1:1 frames for Shorts and Reels, MP4 H.264, F9 hotkey.',
    },
  },
  {
    slug: 'tinh-bang-thong-dieu-khien-tu-xa', icon: 'gauge', js: 'bandwidth',
    vi: {
      name: 'Tính băng thông điều khiển từ xa',
      title: 'Tính băng thông Remote Desktop, trình chiếu màn hình qua LAN, Wi-Fi, VPN | tDesKit',
      desc: 'Ước tính băng thông cần cho điều khiển máy tính từ xa và trình chiếu màn hình: độ phân giải, khung hình / giây, mức nét, số người xem – xem mạng LAN, Wi-Fi, VPN của bạn có đủ không.',
      h1: 'Tính băng thông điều khiển từ xa & trình chiếu',
      lead: 'Nhập độ phân giải, số khung hình / giây, mức nét và kiểu nội dung – biết ngay một phiên điều khiển (hoặc một buổi trình chiếu nhiều người xem) cần bao nhiêu Mbps.',
      steps: ['Chọn độ phân giải gửi đi (màn hình máy kia, hoặc thu nhỏ còn 1080p).', 'Chọn khung hình / giây và mức chất lượng (Nhanh · Cân bằng · Nét chữ).', 'Chọn kiểu nội dung: văn phòng tĩnh, lướt web, video / game.', 'Trình chiếu: nhập số người xem để thấy băng thông tổng của máy trình chiếu.'],
      faq: [
        ['Điều khiển từ xa cần mạng bao nhiêu Mbps?', 'Màn hình 1080p làm việc văn phòng thường chỉ 0,5–3 Mbps với H.264; xem video, cuộn trang nhiều có thể lên 8–20 Mbps ở mức nét cao. Wi-Fi 5 / LAN có dây dư sức.'],
        ['Vì sao chất lượng “Nét chữ” tốn băng thông hơn?', 'Mức nét giữ chữ nhỏ, code sắc nét (nén ít hơn) nên trần bitrate cao hơn – hợp mạng LAN có dây. Wi-Fi yếu hoặc VPN chậm nên chọn Nhanh.'],
        ['Trình chiếu cho 20 người có nặng máy không?', 'tDesKit dùng một bộ mã hoá cho mọi người xem nên CPU không tăng theo số người; băng thông gửi đi bằng số người × bitrate một luồng – trên LAN gigabit vẫn rất dư.'],
      ],
      cta: 'tDesKit bản máy tính tự điều chỉnh: 3 mức chất lượng, CRF có trần bitrate, hiện độ trễ và Mbps thật trong cửa sổ phiên.',
    },
    en: {
      name: 'Remote desktop bandwidth calculator',
      title: 'Remote desktop & screen sharing bandwidth calculator for LAN, Wi-Fi, VPN | tDesKit',
      desc: 'Estimate the bandwidth for remote desktop control and screen presenting: resolution, frames per second, quality, number of viewers – check whether your LAN, Wi-Fi or VPN is enough.',
      h1: 'Remote desktop & presenting bandwidth calculator',
      lead: 'Enter the resolution, frames per second, quality and content type to see how many Mbps one remote session (or a presentation with many viewers) needs.',
      steps: ['Pick the sent resolution (the other screen, or scaled to 1080p).', 'Pick frames per second and quality (Fast · Balanced · Sharp text).', 'Pick the content: static office work, web browsing, video / games.', 'Presenting: enter the number of viewers to see the total upload of the presenting computer.'],
      faq: [
        ['How much bandwidth does remote desktop need?', 'A 1080p screen doing office work usually needs only 0.5–3 Mbps with H.264; video or heavy scrolling can reach 8–20 Mbps at high quality. Wi-Fi 5 or wired LAN is plenty.'],
        ['Why does “Sharp text” use more bandwidth?', 'Sharp text keeps small fonts and code crisp (less compression) with a higher bitrate cap – ideal for wired LAN. Weak Wi-Fi or slow VPNs should use Fast.'],
        ['Does presenting to 20 people load my computer?', 'tDesKit uses one encoder for all viewers, so CPU does not grow with viewers; upload is viewers × one stream – easily handled on gigabit LAN.'],
      ],
      cta: 'tDesKit for desktop adapts for you: 3 quality levels, CRF with a bitrate cap, live latency and Mbps in the session window.',
    },
  },
];

/** trang nội dung (không phải công cụ) – nội dung trong guides.js */
export const PAGES = [
  {
    slug: 'hoi-dap-dieu-khien-tu-xa', icon: 'circle-help', kind: 'faq',
    vi: { name: 'Hỏi đáp điều khiển từ xa', title: 'Hỏi đáp điều khiển máy tính từ xa trong LAN, màn hình khoá, truyền tệp, trình chiếu | tDesKit',
      desc: 'Hỏi đáp điều khiển máy tính từ xa: trong mạng LAN không cần Internet, mã hóa đầu cuối, điều khiển máy đang khoá màn hình, gửi tệp, trình chiếu cho nhiều người, gõ tiếng Việt, điều khiển máy ở xa qua VPN.',
      h1: 'Hỏi đáp điều khiển máy tính từ xa', lead: 'Những câu hỏi hay gặp khi điều khiển máy tính khác, trình chiếu màn hình và gửi tệp giữa các máy trong văn phòng, nhà, phòng lab – cùng các mẹo dùng an toàn.', tipsH: 'Mẹo nhanh' },
    en: { name: 'Remote desktop FAQ', title: 'Remote desktop FAQ: LAN without Internet, lock screen, file transfer, presenting | tDesKit',
      desc: 'Remote desktop questions answered: LAN control without Internet, end-to-end encryption, controlling a locked computer, file transfer, presenting to many viewers, accented typing, remote access over VPN.',
      h1: 'Remote desktop FAQ', lead: 'Common questions about controlling other computers, presenting your screen and moving files between computers in offices, homes and labs – plus tips for safe use.', tipsH: 'Quick tips' },
  },
];

export const SLUGS = [...TOOLS.map((x) => x.slug), ...PAGES.map((x) => x.slug)];

export const T = {
  vi: {
    lang: 'vi', sub: 'Điều khiển từ xa · trình chiếu · quay màn hình',
    title: 'tDesKit – Điều khiển máy tính từ xa, trình chiếu, màn hình TV',
    desc: 'Miễn phí cho Windows, Linux: điều khiển máy khác bằng ID trong mạng nội bộ hoặc qua Internet, mã hóa đầu cuối, trình chiếu, quay màn hình, soạn màn hình Android TV.',
    h1: 'Điều khiển từ xa, trình chiếu & quay màn hình', lead: 'tDesKit là ứng dụng máy tính miễn phí (Windows, Linux) của tinsoftware: điều khiển máy khác trong mạng nội bộ hoặc qua Internet bằng ID, gửi tệp, trình chiếu cho cả phòng họp, quay màn hình chính xác từng pixel và soạn màn hình thương hiệu cho Android TV. Trang này có thêm công cụ chạy ngay trên trình duyệt.',
    toolsH: 'Công cụ & hướng dẫn', open: 'Mở công cụ', howH: 'Cách dùng', faqH: 'Câu hỏi thường gặp',
    deskH: 'tDesKit bản máy tính (Windows, Linux)', deskBtn: 'Tải tDesKit miễn phí', deskNote: 'Windows 10/11 64-bit, chạy luôn không cần cài · Linux X11.', about: 'Giới thiệu tDesKit',
    desk: ['tRemote – điều khiển máy khác trong LAN / VPN bằng ID 9 số, alias hoặc IP; mã hóa đầu cuối (X25519 + ChaCha20-Poly1305), không tài khoản; ở nơi khác gõ ID qua Internet (máy chủ chuyển tiếp không xem được dữ liệu).',
      'Mật khẩu một lần + Chấp nhận / Từ chối, truy cập không người trực bằng mật khẩu cố định, dải báo luôn nổi có nút Ngắt – không chế độ ẩn.',
      'Chế độ dịch vụ Windows: kết nối cả khi màn hình khoá, ở màn hình đăng nhập, hộp UAC, RDP ngắt, sau khởi động lại; nút Ctrl+Alt+Del.',
      'Truyền tệp trong phiên: duyệt thư mục máy kia, lấy về, gửi đi, kéo thả; gõ tiếng Việt bằng bộ gõ máy điều khiển; nhiều màn hình; clipboard.',
      'tShare – trình chiếu cho nhiều người xem bằng mã tham gia (một bộ mã hoá dùng chung); tRecord – quay vùng chính xác, khung 16:9 / 9:16 / 1:1.',
      'tTVKit – biến Android TV, Google TV thành màn hình thương hiệu: logo, đồng hồ, thực đơn, gọi số, lịch họp, vòng quay may mắn; soạn trên máy tính rồi gửi sang TV.'],
    rights: 'Chỉ điều khiển, xem hoặc ghi hình máy bạn sở hữu hoặc được người dùng máy đó đồng ý.', local: 'Chạy ngay trên trình duyệt – video, số liệu không gửi lên máy chủ.',
    theme: 'Giao diện sáng / tối', langBtn: 'English', privacy: 'Quyền riêng tư', terms: 'Điều khoản', home: 'Tất cả công cụ',
    faq: [
      ['tDesKit có miễn phí không?', 'Có. tDesKit bản máy tính đang thử nghiệm, dùng miễn phí; công cụ trên trang này miễn phí, không cần tài khoản.'],
      ['tDesKit khác phần mềm điều khiển từ xa thông thường thế nào?', 'tDesKit kết nối thẳng hai máy trong mạng nội bộ / VPN (không cần Internet), ở nơi khác thì gõ ID qua Internet khi chủ máy cho phép; không tài khoản, mã hóa đầu cuối kể cả trong LAN – máy chủ chuyển tiếp chỉ chuyển dữ liệu đã mã hóa.'],
      ['Bản web khác gì bản máy tính?', 'Trình duyệt không điều khiển được máy khác, nên bản web gồm công cụ quay màn hình và tính băng thông. Điều khiển từ xa, truyền tệp, trình chiếu, quay vùng chính xác cần tDesKit bản máy tính.'],
    ],
  },
  en: {
    lang: 'en', sub: 'Remote desktop · presenting · screen recording',
    title: 'tDesKit – Free remote desktop, presenting and TV screens',
    desc: 'Free for Windows and Linux: control computers by ID on your LAN or over the Internet, end-to-end encrypted, present, record and design Android TV screens.',
    h1: 'Remote desktop, presenting & screen recording', lead: 'tDesKit is a free tinsoftware desktop app (Windows, Linux): control other computers on your network or over the Internet by ID, send files, present to a whole meeting room, record your screen pixel-exact and design branded screens for Android TV. This site adds tools that run right in your browser.',
    toolsH: 'Tools & guides', open: 'Open tool', howH: 'How to use', faqH: 'FAQ',
    deskH: 'tDesKit for desktop (Windows, Linux)', deskBtn: 'Download tDesKit free', deskNote: 'Windows 10/11 64-bit, portable – no installer · Linux X11.', about: 'About tDesKit',
    desk: ['tRemote – control other computers on your LAN / VPN by 9-digit ID, alias or IP; end-to-end encrypted (X25519 + ChaCha20-Poly1305), no account; from elsewhere type the ID over the Internet (the relay server cannot read your data).',
      'One-time password + Accept / Deny, unattended access with a fixed password, always-on-top banner with Disconnect – no hidden mode.',
      'Windows service mode: connect at the lock / sign-in screen, during UAC prompts, after RDP disconnects or a restart; Ctrl+Alt+Del button.',
      'File transfer in sessions: browse the other computer, download, send, drag and drop; accented typing via your own input method; multiple monitors; clipboard.',
      'tShare – present to many viewers with a join code (one shared encoder); tRecord – pixel-exact region recording, 16:9 / 9:16 / 1:1 frames.',
      'tTVKit – turn an Android TV or Google TV into a branded screen: logo, clock, menu board, queue numbers, room schedule, prize wheel; design it on the PC and send it to the TV.'],
    rights: 'Only control, view or record computers you own or have the user’s consent for.', local: 'Runs in your browser – videos and figures are never uploaded.',
    theme: 'Light / dark', langBtn: 'Tiếng Việt', privacy: 'Privacy', terms: 'Terms', home: 'All tools',
    faq: [
      ['Is tDesKit free?', 'Yes. tDesKit for desktop is in beta and free to use; the tools on this site are free and need no account.'],
      ['How is tDesKit different from typical remote desktop software?', 'tDesKit connects two computers directly on your LAN / VPN (no Internet needed); from elsewhere, type the ID over the Internet when the owner allows it. No account, end-to-end encrypted even inside the LAN – the relay only forwards encrypted data.'],
      ['Web vs desktop?', 'Browsers cannot control other computers, so the web offers a screen recorder and a bandwidth calculator. Remote control, file transfer, presenting and pixel-exact recording need tDesKit for desktop.'],
    ],
  },
};

/** chữ giao diện của từng công cụ (gửi cho JS trên trình duyệt qua <script type="application/json">) */
export const UI = {
  vi: {
    mic: 'Ghi micro', q: 'Chất lượng', qs: ['Nhẹ (1,5 Mbps)', 'Cân bằng (4 Mbps)', 'Nét (8 Mbps)'], start: 'Bắt đầu quay', stop: 'Dừng', dl: 'Tải video',
    rec: 'Đang quay %1', done: 'Xong: %1 · %2. Bấm Tải video để lưu.', denied: 'Bạn chưa cho phép chia sẻ màn hình.', nosupport: 'Trình duyệt này chưa hỗ trợ quay màn hình (cần Chrome, Edge, Firefox hoặc Safari bản mới trên máy tính).',
    noMic: 'Không mở được micro – vẫn quay màn hình không có tiếng micro.',
    res: 'Độ phân giải gửi đi', fps: 'Khung hình / giây', ql: 'Chất lượng', qls: ['Nhanh', 'Cân bằng', 'Nét chữ'], kind: 'Nội dung', kinds: ['Văn phòng, ít chuyển động', 'Lướt web, cuộn trang', 'Video, game'],
    viewers: 'Số người xem (trình chiếu)', out1: 'Một luồng: khoảng %1 (đỉnh %2).', outN: 'Máy trình chiếu gửi tổng khoảng %1 cho %2 người xem.',
    nets: ['Wi-Fi 4 (802.11n) yếu', 'Wi-Fi 5 / 6', 'LAN 100 Mbps', 'LAN gigabit', 'VPN qua Internet 20 Mbps'], netOk: 'đủ', netLow: 'có thể giật – chọn Nhanh hoặc giảm FPS',
    calcNote: 'Ước lượng H.264 theo kinh nghiệm thực tế của tDesKit (CRF có trần bitrate) – nội dung thật có thể thấp hơn nhiều khi màn hình ít thay đổi.',
  },
  en: {
    mic: 'Record microphone', q: 'Quality', qs: ['Light (1.5 Mbps)', 'Balanced (4 Mbps)', 'Sharp (8 Mbps)'], start: 'Start recording', stop: 'Stop', dl: 'Download video',
    rec: 'Recording %1', done: 'Done: %1 · %2. Click Download video to save.', denied: 'Screen sharing was not allowed.', nosupport: 'This browser cannot record the screen (use a recent desktop Chrome, Edge, Firefox or Safari).',
    noMic: 'Could not open the microphone – recording the screen without mic audio.',
    res: 'Sent resolution', fps: 'Frames per second', ql: 'Quality', qls: ['Fast', 'Balanced', 'Sharp text'], kind: 'Content', kinds: ['Office work, little motion', 'Web browsing, scrolling', 'Video, games'],
    viewers: 'Viewers (presenting)', out1: 'One stream: about %1 (peaks %2).', outN: 'The presenting computer sends about %1 in total to %2 viewers.',
    nets: ['Weak Wi-Fi 4 (802.11n)', 'Wi-Fi 5 / 6', '100 Mbps LAN', 'Gigabit LAN', 'VPN over 20 Mbps Internet'], netOk: 'enough', netLow: 'may stutter – pick Fast or lower FPS',
    calcNote: 'H.264 estimate based on tDesKit’s real-world settings (CRF with a bitrate cap) – actual traffic is often far lower when the screen changes little.',
  },
};
const esc = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
export const pathOf = (lang, slug) => (lang === 'en' ? '/en' : '') + (slug ? '/' + slug : '') || '/';
export const abs = (lang, slug) => SITE + pathOf(lang, slug);
const ldj = (o) => JSON.stringify(o).replace(/</g, '\\u003c');

const CSS = `:root{--c:#2563eb;--bg:#f6f8fb;--card:#fff;--ink:#0f172a;--muted:#5b6474;--line:#dfe5ee;--ok:#3E8C66;--err:#c81e1e;--t:#F87171;--brand:#3d9bff;--sung:#d97706;color-scheme:light}
:root[data-theme=dark]{--c:#60a5fa;--bg:#0b1220;--card:#121a2b;--ink:#e6ecf5;--muted:#9aa6b8;--line:#243049;--ok:#5fbf8f;--err:#f87171;--t:#FDE047;--sung:#FDE047;color-scheme:dark}
*{box-sizing:border-box}html{-webkit-text-size-adjust:100%}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 "Exo 2",system-ui,-apple-system,"Segoe UI",Roboto,sans-serif}
h1,h2,h3,.brand,.btn{font-family:"Chakra Petch","Exo 2",system-ui,sans-serif}a{color:var(--c)}
.ic{width:1.15em;height:1.15em;vertical-align:-.2em;flex:none}
header{display:flex;align-items:center;justify-content:space-between;gap:12px;max-width:1040px;margin:0 auto;padding:14px 18px}
.brand{display:flex;align-items:center;gap:10px;text-decoration:none;color:var(--ink)}.brand b{color:var(--t);font-size:22px}.brand i{font-style:normal;color:var(--brand);font-size:22px;font-weight:700}.brand small{display:block;color:var(--muted);font:12px "Exo 2",sans-serif}
.eco-ics{display:flex;gap:6px}.eco-ic{display:inline-flex;align-items:center;justify-content:center;width:38px;height:38px;border-radius:10px;border:1px solid var(--line);background:var(--card);color:var(--ink);cursor:pointer}
main{max-width:1040px;margin:0 auto;padding:0 18px 30px}h1{font-size:clamp(24px,4vw,34px);line-height:1.2;margin:10px 0 8px}h1 .app b{color:var(--t)}h1 .app{color:var(--brand)}
.lead{color:var(--muted);margin:0 0 18px;max-width:780px}.crumb{font-size:14px;color:var(--muted);margin-top:4px}.crumb a{text-decoration:none}
.tldr{border-left:4px solid var(--brand,#2563eb)}.tldr ul{margin:0;padding-left:20px}.tldr li{margin:4px 0}.box{background:var(--card);border:1px solid var(--line);border-radius:16px;padding:18px;margin:16px 0}.box h2{display:flex;gap:8px;align-items:center;font-size:20px;margin:0 0 12px}
.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:14px}.card{display:block;text-decoration:none;color:var(--ink);border:1px solid var(--line);border-radius:14px;padding:16px;background:var(--card)}.card:hover{border-color:var(--c)}.card h3{display:flex;gap:8px;align-items:center;margin:0 0 6px;font-size:18px}.card p{margin:0;color:var(--muted);font-size:14px}
.btn{display:inline-flex;align-items:center;gap:8px;border:1px solid var(--line);background:var(--card);color:var(--ink);border-radius:10px;padding:9px 14px;font-size:15px;font-weight:600;cursor:pointer;text-decoration:none}
.btn.pri{background:var(--c);border-color:var(--c);color:#fff}.btn.ok{background:var(--ok);border-color:var(--ok);color:#fff}.btn:disabled{opacity:.5;cursor:default}
.row{display:flex;flex-wrap:wrap;gap:10px;align-items:center;margin:10px 0}.row label.f{display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--muted)}
input[type=text],input[type=number],input[type=password],select,textarea{font:inherit;color:var(--ink);background:var(--bg);border:1px solid var(--line);border-radius:10px;padding:8px 10px}input[type=number]{width:110px}
textarea{width:100%;min-height:260px;resize:vertical;font-size:15px}.two{display:grid;grid-template-columns:1fr 1fr;gap:14px}@media(max-width:760px){.two{grid-template-columns:1fr}}
.lines{margin:0;padding:0 0 0 34px;max-height:300px;overflow:auto;border:1px solid var(--line);border-radius:10px;font-size:15px}.lines li{padding:3px 6px;cursor:pointer}.lines li.cur{background:color-mix(in srgb,var(--c) 15%,transparent)}.lines .t{color:var(--muted);font-variant-numeric:tabular-nums;margin-right:8px}
.kview{background:#0f172a;border-radius:14px;padding:22px 18px;min-height:130px;text-align:center;font:700 clamp(18px,3.2vw,30px) "Exo 2",sans-serif;color:#fff}.kview p{margin:6px 0}.kview .s{color:#FDE047}
audio{width:100%;margin:8px 0}.msg{min-height:1.4em;color:var(--muted);margin:6px 0}.msg.err{color:var(--err)}
canvas.wave{width:100%;height:160px;border:1px solid var(--line);border-radius:10px;background:var(--bg);cursor:crosshair;touch-action:none}
.imgs{list-style:none;padding:0;margin:10px 0;display:grid;grid-template-columns:repeat(auto-fill,minmax(170px,1fr));gap:12px}.imgs li{border:1px solid var(--line);border-radius:12px;padding:8px;font-size:13px;color:var(--muted)}.imgs img{width:100%;height:120px;object-fit:contain;background:var(--bg);border-radius:8px}
.steps{padding-left:22px}.steps li{margin:4px 0}details{border-top:1px solid var(--line);padding:10px 0}summary{cursor:pointer;font-weight:600;list-style:none;display:flex;justify-content:space-between;gap:10px}details p{color:var(--muted);margin:8px 0 0}
.desk ul{padding-left:20px}.note{color:var(--muted);font-size:14px}.rights{color:var(--muted);font-size:14px;display:flex;gap:8px;align-items:center}
label.f.wide{display:flex;flex-direction:column;gap:4px;font-size:13px;color:var(--muted);margin:12px 0}.urlrow{display:flex;gap:8px}.urlrow input{flex:1;min-width:0;font-family:ui-monospace,Consolas,monospace;font-size:14px}
.big{font-size:18px;font-weight:600;margin:10px 0}video.cam{width:100%;max-height:520px;background:#0f172a;border-radius:14px}
.tbl{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:14px}th,td{text-align:left;padding:7px 8px;border-bottom:1px solid var(--line);vertical-align:top}th{color:var(--muted);font-weight:600}td code{font-size:13px;word-break:break-all}
.tips{padding-left:22px}.tips li{margin:5px 0}
.art h2{margin-top:0}.art p{margin:8px 0}.art pre{background:var(--bg);border:1px solid var(--line);border-radius:10px;padding:10px 12px;overflow-x:auto;margin:8px 0}.art pre code{word-break:break-all;white-space:pre-wrap}
.meta{display:flex;gap:6px;align-items:center;color:var(--muted);font-size:14px;margin:-4px 0 8px}.toc h2{font-size:17px;margin:0 0 6px}.toc ol{margin:0;padding-left:22px}.toc li{margin:3px 0}
.appbox{border-color:var(--c)}.tchips{display:flex;flex-wrap:wrap;gap:8px;margin:0 0 16px}.tchips a{display:inline-flex;gap:6px;align-items:center;border:1px solid var(--line);border-radius:999px;padding:6px 12px;text-decoration:none;color:var(--ink);background:var(--card);font-size:14px}.tchips a[aria-current]{border-color:var(--c);color:var(--c)}.box h2 a{text-decoration:none;color:inherit}.more{margin:10px 0 0;text-align:right}.prods{display:grid;grid-template-columns:repeat(auto-fit,minmax(290px,1fr));gap:14px}.prod{border:1px solid var(--line);border-radius:14px;padding:16px}.prod h3{display:flex;gap:8px;align-items:center;margin:0 0 4px;font-size:18px}.prod ul{padding-left:20px;margin:8px 0}.prod .ex{font-weight:600;margin:6px 0}.disc{border-top:1px solid var(--line);padding-top:10px}
footer{max-width:1040px;margin:0 auto;padding:20px 18px 40px;color:var(--muted);font-size:14px}footer a{color:var(--muted)}.zone{margin:16px 0}`;

/** khung công cụ: các ô có id cố định – public/js/<tool>.js gắn xử lý */
function toolBox(tool, u) {
  const sel = (id, label, opts, def = 0) => `<label class="f">${esc(label)}<select id="${id}">${opts.map((o, i) => `<option value="${i}"${i === def ? ' selected' : ''}>${esc(o)}</option>`).join('')}</select></label>`;
  switch (tool.js) {
    case 'recorder':
      return `<div class="row"><label class="f"><span><input type="checkbox" id="rm"> ${esc(u.mic)}</span></label>${sel('rq', u.q, u.qs, 1)}
<button class="btn pri" id="rs" type="button">${ic('circle-dot')}<span>${esc(u.start)}</span></button><button class="btn" id="rx" type="button" disabled>${ic('square')}<span>${esc(u.stop)}</span></button>
<button class="btn ok" id="rd" type="button" disabled>${ic('download')}<span>${esc(u.dl)}</span></button></div>
<video id="rv" class="cam" playsinline controls></video><p class="big" id="rt" role="status"></p><p class="msg" id="rmsg"></p>`;
    case 'bandwidth':
      return `<div class="row">${sel('br', u.res, ['1280 × 720', '1920 × 1080', '2560 × 1440', '3840 × 2160'], 1)}${sel('bf', u.fps, ['10', '15', '20', '30', '60'], 3)}
${sel('bq', u.ql, u.qls, 1)}${sel('bk', u.kind, u.kinds, 0)}<label class="f">${esc(u.viewers)}<input type="number" id="bv" min="1" max="200" value="1"></label></div>
<p class="big" id="bo" role="status"></p><p class="big" id="bn"></p><ul class="tips" id="bl"></ul><p class="note">${esc(u.calcNote)}</p>`;
  }
  return '';
}
/** bảng đường dẫn RTSP theo hãng – nội dung tĩnh cho SEO (trang Tạo link RTSP) */
/** dải chuyên mục (trang Blog, chuyên mục, bài) */
const catChips = (L, cur = null) => `<nav class="tchips">${TOPICS.map((tp) => `<a href="${topicPath(L, tp)}"${tp === cur ? ' aria-current="page"' : ''}>${ic(tp.icon)}<span>${esc(tp[L][0])}</span></a>`).join('')}</nav>`;

/** một bài viết: mục lục, các phần, ô “Làm nhanh bằng tDesKit” (công cụ liên quan + tải app), bài liên quan */
function articleBody(t, art, hx, home) {
  const a = art[t.lang];
  const sec = (s, i) => `<section class="box art" id="s${i + 1}"><h2>${esc(s.h)}</h2>` +
    (s.p || []).map((x) => `<p>${esc(x)}</p>`).join('') +
    (s.code ? s.code.map((x) => `<pre><code>${esc(x)}</code></pre>`).join('') : '') +
    (s.ul ? `<ul class="tips">${s.ul.map((x) => `<li>${esc(x)}</li>`).join('')}</ul>` : '') +
    (s.ol ? `<ol class="steps">${s.ol.map((x) => `<li>${esc(x)}</li>`).join('')}</ol>` : '') + '</section>';
  const tools = art.tools.map((sl) => TOOLS.find((x) => x.slug === sl)).filter(Boolean);
  const rel = art.related.map(articleById).filter(Boolean);
  const tp = topicById(art.topic);
  return `<nav class="crumb"><a href="${home}">tDesKit</a> › <a href="${artPath(t.lang)}">${esc(hx.name)}</a> › <a href="${topicPath(t.lang, tp)}">${esc(tp[t.lang][0])}</a></nav>
<article><h1>${esc(a.h1)}</h1><p class="meta">${ic('clock')}<span>${esc(hx.upd)}: <time datetime="${art.date}">${art.date}</time> · tinsoftware</span></p><p class="lead">${esc(a.lead)}</p>${a.tldr && a.tldr.length ? `<section class="box tldr" id="tra-loi-nhanh"><h2>${ic('zap')}${esc(hx.tldr)}</h2><ul>${a.tldr.map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section>` : ''}<!--z:top-->
<nav class="box toc"><h2>${esc(hx.toc)}</h2><ol>${a.secs.map((s, i) => `<li><a href="#s${i + 1}">${esc(s.h)}</a></li>`).join('')}</ol></nav>
${a.secs.map(sec).join('')}
<section class="box appbox"><h2>${ic('wand-sparkles')}${esc(hx.appH)}</h2><p>${esc(a.app)}</p><div class="row">${tools.map((x) => `<a class="btn" href="${pathOf(t.lang, x.slug)}">${ic(x.icon)}<span>${esc(x[t.lang].name)}</span></a>`).join('')}<a class="btn pri" href="${DOWNLOAD_URL}" rel="noopener">${ic('download')}<span>${esc(t.deskBtn)}</span></a></div></section></article><!--z:mid-->
${rel.length ? `<section class="box"><h2>${ic('book-open')}${esc(hx.relH)}</h2><div class="grid">${rel.map((r) => `<a class="card" href="${artPath(t.lang, r)}"><h3>${ic(r.icon)}${esc(r[t.lang].name)}</h3><p>${esc(r[t.lang].lead)}</p></a>`).join('')}</div></section>` : ''}`;
}

/** mô tả trang chuyên mục: câu giới thiệu + tên bài, dừng trước 160 ký tự (không cắt giữa chữ) */
function topicDesc(lang, topic) {
  let d = topic[lang][1];
  for (const a of ARTICLES.filter((x) => x.topic === topic.id)) {
    const more = `${d}${d.endsWith('.') ? ' ' : ' · '}${a[lang].name}`;
    if (more.length > 160) break;
    d = more;
  }
  return d;
}

/** bài hiện ở trang chủ: 2 bài đầu mỗi chuyên mục (đủ để dẫn vào blog, không kéo dài trang) */
const homeArticles = () => TOPICS.flatMap((tp) => ARTICLES.filter((a) => a.topic === tp.id).slice(0, 2));

/** lang: vi | en · slug: '' (trang chủ) hoặc một TOOLS[].slug */
export function renderPage(lang, slug = '', basic = {}, opt = {}) {
  const t = T[lang] || T.vi;
  const tool = TOOLS.find((x) => x.slug === slug) || null;
  const pg = PAGES.find((x) => x.slug === slug) || null;
  const art = opt.art || null;
  const hub = !!opt.hub;
  const topic = opt.topic || null;
  const hx = ARTICLE_HUB[t.lang === 'en' ? 'en' : 'vi'];
  const tpx = topic ? { name: topic[t.lang][0], h1: topic[t.lang][0], lead: topic[t.lang][1], title: hx.topicTitle.replace('{t}', topic[t.lang][0]),
    desc: topicDesc(t.lang, topic) } : null;
  const tt = tool ? tool[t.lang] : pg ? pg[t.lang] : art ? art[t.lang] : hub ? hx : topic ? tpx : null;
  const intro = t.lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  // bài viết: đường dẫn riêng từng ngôn ngữ (giống tFolderAudit) – /bai-viet/<slug vi> · /en/guides/<slug en>
  const href = (L) => (topic ? topicPath(L, topic) : art || hub ? artPath(L, art || undefined) : pathOf(L, slug));
  const canon = SITE + href(t.lang);
  const home = pathOf(t.lang, '');
  const other = href(t.lang === 'en' ? 'vi' : 'en');
  const title = tt ? tt.title : t.title;
  const desc = tt ? tt.desc : t.desc;
  const faq = art ? art[t.lang].faq : hub || topic ? [] : pg ? (pg.kind === 'faq' ? DK_FAQ[t.lang] : t.faq) : tt ? [...tt.faq, ...t.faq.slice(1)] : t.faq;
  const ld = [];
  if (tool || !tt) ld.push({
    '@context': 'https://schema.org', '@type': 'WebApplication', name: tt ? `tDesKit – ${tt.name}` : 'tDesKit Web', url: canon, description: desc,
    applicationCategory: 'UtilitiesApplication', operatingSystem: 'Any', inLanguage: t.lang, isAccessibleForFree: true,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' }, publisher: { '@type': 'Organization', name: 'tinsoftware', url: 'https://tinsoftware.net' },
  });
  if (faq.length) ld.push({ '@context': 'https://schema.org', '@type': 'FAQPage', mainEntity: faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) });
  if (tool) {
    ld.push({ '@context': 'https://schema.org', '@type': 'HowTo', name: tt.h1, step: tt.steps.map((s, i) => ({ '@type': 'HowToStep', position: i + 1, text: s })) });
    ld.push({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tDesKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: tt.name, item: canon }] });
  } else if (art) {
    ld.push({ '@context': 'https://schema.org', '@type': 'Article', headline: tt.h1, description: desc, inLanguage: t.lang, url: canon,
      mainEntityOfPage: canon, articleSection: topicById(art.topic)[t.lang][0], datePublished: art.date, dateModified: art.upd || art.date, image: SITE + '/og.png',
      ...(tt.tldr && tt.tldr.length ? { abstract: tt.tldr.join(' ') } : {}),
      author: { '@type': 'Organization', name: 'tinsoftware', url: 'https://tinsoftware.net' },
      publisher: { '@type': 'Organization', name: 'tinsoftware', url: 'https://tinsoftware.net', logo: { '@type': 'ImageObject', url: SITE + '/icon-192.png' } } });
    ld.push({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tDesKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: hx.name, item: SITE + artPath(t.lang) },
      { '@type': 'ListItem', position: 3, name: topicById(art.topic)[t.lang][0], item: SITE + topicPath(t.lang, topicById(art.topic)) },
      { '@type': 'ListItem', position: 4, name: tt.name, item: canon }] });
  } else if (topic) {
    const list = ARTICLES.filter((a) => a.topic === topic.id);
    ld.push({ '@context': 'https://schema.org', '@type': 'CollectionPage', name: tpx.h1, url: canon, inLanguage: t.lang,
      mainEntity: { '@type': 'ItemList', itemListElement: list.map((a, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE + artPath(t.lang, a), name: a[t.lang].h1 })) } });
    ld.push({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tDesKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: hx.name, item: SITE + artPath(t.lang) },
      { '@type': 'ListItem', position: 3, name: tpx.name, item: canon }] });
  } else if (hub) {
    ld.push({ '@context': 'https://schema.org', '@type': 'CollectionPage', name: hx.h1, url: canon, inLanguage: t.lang,
      mainEntity: { '@type': 'ItemList', itemListElement: ARTICLES.map((a, i) => ({ '@type': 'ListItem', position: i + 1, url: SITE + artPath(t.lang, a), name: a[t.lang].h1 })) } });
    ld.push({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tDesKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: hx.name, item: canon }] });
  } else if (pg) {
    ld.push({ '@context': 'https://schema.org', '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tDesKit', item: abs(t.lang, '') }, { '@type': 'ListItem', position: 2, name: tt.name, item: canon }] });
  } else {
    ld.push({ '@context': 'https://schema.org', '@type': 'SoftwareApplication', name: 'tDesKit', operatingSystem: 'Windows 10, Windows 11, Linux',
      applicationCategory: 'UtilitiesApplication', downloadUrl: DOWNLOAD_URL, offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD' } });
  }
  const cards = [...TOOLS, ...PAGES].map((x) => `<a class="card" href="${pathOf(t.lang, x.slug)}"${x.slug === slug ? ' aria-current="page"' : ''}><h3>${ic(x.icon)}${esc(x[t.lang].name)}</h3><p>${esc(x[t.lang].lead)}</p></a>`).join('');
  const u = UI[t.lang];
  const artCards = (list) => list.map((a) => `<a class="card" href="${artPath(t.lang, a)}"${a === art ? ' aria-current="page"' : ''}><h3>${ic(a.icon)}${esc(a[t.lang].name)}</h3><p>${esc(a[t.lang].lead)}</p></a>`).join('');
  const artBox = (h, list) => list.length ? `<section class="box"><h2>${ic('book-open')}${esc(h)}</h2><div class="grid">${artCards(list)}</div><p class="more"><a href="${artPath(t.lang)}">${esc(hx.allH)} ›</a></p></section>` : '';
  const body = art ? articleBody(t, art, hx, home)
    : hub ? `<nav class="crumb"><a href="${home}">tDesKit</a> › <span>${esc(hx.name)}</span></nav><h1>${esc(hx.h1)}</h1><p class="lead">${esc(hx.lead)}</p>${catChips(t.lang)}<!--z:top-->
${TOPICS.map((tp) => `<section class="box" id="${tp.id}"><h2>${ic(tp.icon)}<a href="${topicPath(t.lang, tp)}">${esc(tp[t.lang][0])}</a></h2><p class="note">${esc(tp[t.lang][1])}</p><div class="grid">${artCards(ARTICLES.filter((a) => a.topic === tp.id))}</div></section>`).join('')}<!--z:mid-->`
    : topic ? `<nav class="crumb"><a href="${home}">tDesKit</a> › <a href="${artPath(t.lang)}">${esc(hx.name)}</a> › <span>${esc(tpx.name)}</span></nav><h1>${esc(tpx.h1)}</h1><p class="lead">${esc(tpx.lead)}</p><!--z:top-->
<section class="box"><div class="grid">${artCards(ARTICLES.filter((a) => a.topic === topic.id))}</div></section>
<section class="box"><h2>${ic('book-open')}${esc(hx.others)}</h2>${catChips(t.lang, topic)}</section><!--z:mid-->`
    : pg
    ? `<nav class="crumb"><a href="${home}">tDesKit</a> › <span>${esc(tt.name)}</span></nav><h1>${esc(tt.h1)}</h1><p class="lead">${esc(tt.lead)}</p><!--z:top-->
<section class="box"><h2>${ic('wand-sparkles')}${esc(tt.tipsH)}</h2><ul class="tips">${DK_TIPS[t.lang].map((x) => `<li>${esc(x)}</li>`).join('')}</ul></section><!--z:mid-->`
    : tt
    ? `<nav class="crumb"><a href="${home}">tDesKit</a> › <span>${esc(tt.name)}</span></nav><h1>${esc(tt.h1)}</h1><p class="lead">${esc(tt.lead)}</p><!--z:top-->
<section class="box tool" id="tool">${toolBox(tool, u)}</section>
<p class="rights">${ic('shield-check')}<span>${esc(t.local)} ${esc(t.rights)}</span></p>
<section class="box"><h2>${ic('circle-help')}${esc(t.howH)}</h2><ol class="steps">${tt.steps.map((s) => `<li>${esc(s)}</li>`).join('')}</ol></section><!--z:mid-->
${artBox(hx.relH, ARTICLES.filter((a) => a.tools.includes(tool.slug)))}`
    : `<h1><span class="app"><b>t</b>DesKit</span> • ${esc(t.h1)}</h1><p class="lead">${esc(t.lead)}</p><!--z:top-->
<section class="box"><h2>${ic('layout-grid')}${esc(t.toolsH)}</h2><div class="grid">${cards}</div></section><!--z:mid-->
${artBox(hx.name, homeArticles())}`;
  const cta = tool ? tt.cta : '';
  return `<!doctype html>
<html lang="${t.lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(title)}</title><meta name="description" content="${esc(desc)}"><meta name="robots" content="index,follow,max-image-preview:large">
<link rel="canonical" href="${canon}"><link rel="alternate" hreflang="vi" href="${SITE + href('vi')}"><link rel="alternate" hreflang="en" href="${SITE + href('en')}"><link rel="alternate" hreflang="x-default" href="${SITE + href('vi')}">
<meta property="og:type" content="${art ? 'article' : 'website'}"><meta property="og:site_name" content="tDesKit"><meta property="og:locale" content="${t.lang === 'en' ? 'en_US' : 'vi_VN'}">
<meta property="og:title" content="${esc(title)}"><meta property="og:description" content="${esc(desc)}"><meta property="og:url" content="${canon}"><meta property="og:image" content="${SITE}/og.png"><meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">
<meta name="twitter:card" content="summary_large_image"><meta name="theme-color" content="#2563eb">
<link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="icon" href="/icon-192.png" sizes="192x192" type="image/png"><link rel="preload" href="/fonts/exo2-lat.woff2" as="font" type="font/woff2" crossorigin><link rel="preload" href="/fonts/exo2-vi.woff2" as="font" type="font/woff2" crossorigin><link rel="stylesheet" href="/fonts/eco.css">
<script type="application/ld+json">${ldj(ld)}</script>
<script>try{var m=localStorage.getItem('tdk-theme')||(matchMedia('(prefers-color-scheme: dark)').matches?'dark':'light');document.documentElement.dataset.theme=m}catch(e){}</script>
<style>${CSS}</style></head><body>
<header><a class="brand" href="${home}"><img src="/favicon.svg" alt="" width="38" height="38"><span><b>t</b><i>DesKit</i><small>${esc(t.sub)}</small></span></a>
<nav class="eco-ics"><a class="eco-ic" href="${other}" hreflang="${t.lang === 'en' ? 'vi' : 'en'}" title="${esc(t.langBtn)}" aria-label="${esc(t.langBtn)}">${ic('languages')}</a><a class="eco-ic" href="${artPath(t.lang)}" title="${esc(hx.name)}" aria-label="${esc(hx.name)}">${ic('book-open')}</a><button class="eco-ic" id="th" type="button" title="${esc(t.theme)}" aria-label="${esc(t.theme)}">${ic('sun')}</button><a class="eco-ic" href="${intro}" title="${esc(t.about)}" aria-label="${esc(t.about)}">${ic('info')}</a></nav></header>
<main>${body}
${tt ? `<section class="box"><h2>${ic('layout-grid')}${esc(t.toolsH)}</h2><div class="grid">${cards}</div></section>` : ''}
${faq.length ? `<section class="box faq" id="faq"><h2>${ic('circle-help')}${esc(t.faqH)}</h2>${faq.map(([q, a], i) => `<details${(i === 0 && tt) || pg?.kind === 'faq' ? ' open' : ''}><summary><span>${esc(q)}</span>${ic('chevron-down')}</summary><p>${esc(a)}</p></details>`).join('')}</section>` : ''}
<section class="box desk"><h2>${ic('laptop')}${esc(t.deskH)}</h2>${cta ? `<p>${esc(cta)}</p>` : ''}<ul>${t.desk.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>
<div class="row"><a class="btn pri" href="${DOWNLOAD_URL}" rel="noopener">${ic('download')}<span>${esc(t.deskBtn)}</span></a><a class="btn" href="${intro}">${ic('info')}<span>${esc(t.about)}</span></a><span class="note">${esc(t.deskNote)}</span></div></section><!--z:foot--></main>
<footer><a href="https://tinsoftware.net">tinsoftware</a> · <a href="${home}">${esc(t.home)}</a> · <a href="${artPath(t.lang)}">${esc(hx.name)}</a> · <a href="${t.lang === 'en' ? '/en' : ''}/privacy">${esc(t.privacy)}</a> · <a href="${t.lang === 'en' ? '/en' : ''}/terms">${esc(t.terms)}</a></footer>
<script>(()=>{const th=document.getElementById('th'),S=${JSON.stringify(ic('sun'))},M=${JSON.stringify(ic('moon'))},set=()=>{th.innerHTML=document.documentElement.dataset.theme==='dark'?M:S};set();th.onclick=()=>{const d=document.documentElement,n=d.dataset.theme==='dark'?'light':'dark';d.dataset.theme=n;try{localStorage.setItem('tdk-theme',n)}catch(e){}set()}})()</script>
${tool ? `<script type="application/json" id="tdk-ui">${ldj(u)}</script><script type="module" src="/js/${tool.js}.js"></script>` : ''}
</body></html>`;
}

export const renderArticle = (lang, art, basic = {}) => renderPage(lang, '', basic, { art });
export const renderHub = (lang, basic = {}) => renderPage(lang, '', basic, { hub: true });
export const renderTopic = (lang, topic, basic = {}) => renderPage(lang, '', basic, { topic });

export function sitemap() {
  const xs = ['', ...SLUGS].map((s) => {
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${abs('vi', s)}"/><xhtml:link rel="alternate" hreflang="en" href="${abs('en', s)}"/><xhtml:link rel="alternate" hreflang="x-default" href="${abs('vi', s)}"/>`;
    return ['vi', 'en'].map((l) => `<url><loc>${abs(l, s)}</loc>${alt}<changefreq>weekly</changefreq><priority>${s ? '0.8' : '1.0'}</priority></url>`).join('');
  });
  // bài viết: trang tổng hợp + từng bài, mỗi ngôn ngữ một đường dẫn riêng (hreflang ghép cặp vi ↔ en)
  for (const tp of TOPICS) {
    const u = (L) => SITE + topicPath(L, tp);
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${u('vi')}"/><xhtml:link rel="alternate" hreflang="en" href="${u('en')}"/><xhtml:link rel="alternate" hreflang="x-default" href="${u('vi')}"/>`;
    xs.push(['vi', 'en'].map((l) => `<url><loc>${u(l)}</loc>${alt}<changefreq>weekly</changefreq><priority>0.7</priority></url>`).join(''));
  }
  for (const a of [null, ...ARTICLES]) {
    const u = (L) => SITE + artPath(L, a || undefined);
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${u('vi')}"/><xhtml:link rel="alternate" hreflang="en" href="${u('en')}"/><xhtml:link rel="alternate" hreflang="x-default" href="${u('vi')}"/>`;
    xs.push(['vi', 'en'].map((l) => `<url><loc>${u(l)}</loc>${a ? `<lastmod>${a.date}</lastmod>` : ''}${alt}<changefreq>${a ? 'monthly' : 'weekly'}</changefreq><priority>${a ? '0.7' : '0.8'}</priority></url>`).join(''));
  }
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">${xs.join('')}</urlset>\n`;
}
