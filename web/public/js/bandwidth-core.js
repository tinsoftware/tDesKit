// tDesKit web – lõi tính băng thông (dùng chung trang & kiểm thử). Theo cấu hình thật của tDesKit (tdk_host.HostVideoArgs):
// H.264 ultrafast + zerolatency, CRF 30 / 25 / 20, trần bitrate 3 / 8 / 20 Mbps cho Nhanh / Cân bằng / Nét chữ ở 1080p30.
export const RES = [[1280, 720], [1920, 1080], [2560, 1440], [3840, 2160]];
export const FPS = [10, 15, 20, 30, 60];
const CAP = [3, 8, 20];              // Mbps trần ở 1080p30
const LOAD = [0.12, 0.35, 0.8];      // tỉ lệ trung bình so với trần: văn phòng · lướt web · video / game

/** → { avg, peak } Mbps cho một luồng */
export function streamMbps(resIdx, fpsIdx, quality, kind) {
  const [w, h] = RES[resIdx] || RES[1];
  const px = (w * h) / (1920 * 1080);
  const fr = (FPS[fpsIdx] || 30) / 30;
  const scale = Math.pow(px, 0.75) * Math.pow(fr, 0.7);
  // app đặt -maxrate cố định 3 / 8 / 20M bất kể độ phân giải / fps → đỉnh không vượt trần; trung bình vẫn theo nội dung
  const raw = CAP[quality] * scale;
  const peak = Math.min(CAP[quality], raw);
  const avg = Math.min(peak, raw * LOAD[kind]);
  return { avg: Math.max(0.05, avg), peak: Math.max(0.2, peak) };
}

/** đường truyền tham khảo (Mbps dùng được thực tế) */
export const NETS = [15, 150, 90, 900, 15];

export const fmtMbps = (x) => (x < 10 ? x.toFixed(1) : Math.round(x)) + ' Mbps';
