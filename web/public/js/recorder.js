// tDesKit web – Quay màn hình online: getDisplayMedia (+ micro) → MediaRecorder → tải WebM / MP4. Không gửi video đi đâu.
import { U, $, f, say, download, human } from './ui.js';

const BPS = [1.5e6, 4e6, 8e6];
let rec = null, chunks = [], streams = [], t0 = 0, timer = 0, blob = null, mime = '';

const pickMime = () => ['video/webm;codecs=vp9,opus', 'video/webm;codecs=vp8,opus', 'video/webm', 'video/mp4;codecs=avc1,mp4a', 'video/mp4']
  .find((m) => window.MediaRecorder && MediaRecorder.isTypeSupported(m)) || '';
const clock = () => { const s = Math.floor((Date.now() - t0) / 1000); return String(Math.floor(s / 60)).padStart(2, '0') + ':' + String(s % 60).padStart(2, '0'); };
const stopAll = () => { streams.forEach((s) => s.getTracks().forEach((t) => t.stop())); streams = []; };

async function start() {
  if (!navigator.mediaDevices?.getDisplayMedia || !window.MediaRecorder) return say($('rmsg'), U.nosupport, true);
  let scr;
  try {
    scr = await navigator.mediaDevices.getDisplayMedia({ video: { frameRate: 30 }, audio: true });
  } catch (e) {
    return say($('rmsg'), U.denied, true);
  }
  streams = [scr];
  const tracks = [...scr.getVideoTracks()];
  let audio = scr.getAudioTracks();
  if ($('rm').checked) {
    try {
      const mic = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true } });
      streams.push(mic);
      if (audio.length) {
        // trộn âm thanh hệ thống + micro thành một rãnh
        const ac = new AudioContext(), dst = ac.createMediaStreamDestination();
        ac.createMediaStreamSource(new MediaStream(audio)).connect(dst);
        ac.createMediaStreamSource(mic).connect(dst);
        audio = dst.stream.getAudioTracks();
      } else audio = mic.getAudioTracks();
    } catch (e) {
      say($('rmsg'), U.noMic, true);
    }
  }
  const ms = new MediaStream([...tracks, ...audio]);
  mime = pickMime();
  chunks = [];
  rec = new MediaRecorder(ms, { mimeType: mime || undefined, videoBitsPerSecond: BPS[+$('rq').value] || BPS[1] });
  rec.ondataavailable = (e) => e.data.size && chunks.push(e.data);
  rec.onstop = done;
  scr.getVideoTracks()[0].addEventListener('ended', stop);   // người dùng bấm "Dừng chia sẻ" của trình duyệt
  rec.start(1000);
  t0 = Date.now();
  $('rs').disabled = true; $('rx').disabled = false; $('rd').disabled = true;
  $('rv').removeAttribute('src');
  timer = setInterval(() => { $('rt').textContent = f(U.rec, clock()); }, 500);
  say($('rmsg'), '');
}

function stop() {
  if (rec && rec.state !== 'inactive') rec.stop();
}

function done() {
  clearInterval(timer);
  stopAll();
  blob = new Blob(chunks, { type: mime || 'video/webm' });
  $('rv').src = URL.createObjectURL(blob);
  $('rt').textContent = f(U.done, clock(), human(blob.size));
  $('rs').disabled = false; $('rx').disabled = true; $('rd').disabled = false;
}

$('rs').onclick = start;
$('rx').onclick = stop;
$('rd').onclick = () => {
  if (!blob) return;
  const ext = (mime || '').includes('mp4') ? 'mp4' : 'webm';
  const d = new Date(), p = (n) => String(n).padStart(2, '0');
  download(blob, `quay-man-hinh-${d.getFullYear()}${p(d.getMonth() + 1)}${p(d.getDate())}-${p(d.getHours())}${p(d.getMinutes())}.${ext}`);
};
if (!navigator.mediaDevices?.getDisplayMedia) say($('rmsg'), U.nosupport, true);
