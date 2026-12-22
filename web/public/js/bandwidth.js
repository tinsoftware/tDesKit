// tDesKit web – Tính băng thông điều khiển từ xa & trình chiếu (chạy trên trình duyệt).
import { U, $, f } from './ui.js';
import { streamMbps, NETS, fmtMbps } from './bandwidth-core.js';

function calc() {
  const r = streamMbps(+$('br').value, +$('bf').value, +$('bq').value, +$('bk').value);
  const n = Math.max(1, Math.min(200, +$('bv').value || 1));
  $('bo').textContent = f(U.out1, fmtMbps(r.avg), fmtMbps(r.peak));
  $('bn').textContent = n > 1 ? f(U.outN, fmtMbps(r.peak * n), n) : '';
  const need = r.peak * n;
  $('bl').innerHTML = '';
  U.nets.forEach((name, i) => {
    const li = document.createElement('li');
    li.textContent = name + ': ' + (NETS[i] >= need ? U.netOk : U.netLow);
    $('bl').appendChild(li);
  });
}
['br', 'bf', 'bq', 'bk', 'bv'].forEach((id) => $(id).addEventListener('input', calc));
calc();
