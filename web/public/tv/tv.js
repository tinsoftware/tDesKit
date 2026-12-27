// tDesKit – trang của bố mẹ: nhắn lên TV, giờ xem TV từ xa. Phần giao diện Gia đình giống trang trên điện thoại của app TV
// (web.html kho tTVKit – sửa thì sửa cả hai); khác ở đường truyền: kênh mã hóa đầu cuối qua máy chủ chuyển tiếp (crypt.js, src/tvhub.js).
import { b64, cat, hex, parseLink, importKey, hello, accept, pack, unpack, unb64 } from './crypt.js';

const T={vi:{faT:"Nhắn lên TV",faMsg:"Nhận tin nhắn khi TV đang mở app khác",faMsgH:"Bật rồi thì TV luôn nhận tin, không cần mở tDesKit. Gửi được từ bất cứ đâu có mạng.",faOver:"TV chưa cho tDesKit hiện trên ứng dụng khác nên chưa hiện được tin nhắn. Trên TV: mở tDesKit › Gia đình › Hiện trên ứng dụng khác.",
faFrom:"Người gửi",faText:"Lời nhắn",faCam:"Chụp ảnh",faPick:"Chọn ảnh",faNoPic:"Bỏ ảnh",faSec:"Hiện trong",faAfter:"Sau đó",faA0:"Xem tiếp",faA1:"Dừng phim, về màn hình chính",faA2:"Dừng phim, tắt màn hình",faImp:"Quan trọng: viền vàng, chuông to, tạm dừng phim",faGo:"Gửi lên TV",faClr:"Xóa tất cả tin đã gửi",faOffH:"TV chưa cho tDesKit tắt màn hình, nên chỉ dừng phim và về màn hình chính. Cấp quyền trên TV: tDesKit › Gia đình.",
faQ:["Ra ăn cơm","Làm bài tập","Đi ngủ","Bố mẹ sắp về","Tắt TV nhé"],faWho:"Bố mẹ",faEmpty:"Nhập lời nhắn hoặc chọn ảnh.",faSent:"Đã gửi",faClose:"Đóng trên TV",s_wait:"Chờ TV",s_show:"Đang hiện",s_seen:"Đã đọc",s_done:"Đã hiện",s_closed:"Đã đóng",s_old:"TV tắt, chưa hiện",e_overlay:"TV chưa cho tDesKit hiện trên ứng dụng khác.",e_msgoff:"Bật nhận tin nhắn trước đã.",e_nopin:"Đặt mã của bố mẹ trước đã.",e_timeoff:"Bật đếm giờ trước đã.",sec:" giây",min:" phút",hr:" giờ",
ftT:"Giờ xem TV",ftLockH:"Phần này có mã riêng của bố mẹ, khác với mã PIN đang hiện trên TV.",ftPin:"Mã của bố mẹ (4 số)",ftIn:"Mở",ftBad:"Mã chưa đúng.",ftWait:"Sai nhiều lần. Đợi 5 phút rồi thử lại.",ftOn:"Đếm và giới hạn giờ xem",ftOnH:"Hết giờ thì TV hiện màn khóa, mở bằng mã của bố mẹ hoặc từ đây. Khôi phục cài đặt gốc TV vẫn thoát được.",
ftNoPin:"Chưa đặt mã nên TV chỉ nhắc, chưa khóa. Đặt mã ở cuối mục này.",ftNoUse:"TV chưa cho tDesKit biết app nào đang mở, nên cứ TV bật là tính giờ và chưa khóa được Cài đặt TV. Cấp quyền trên TV: tDesKit › Gia đình.",ftUsed:"Hôm nay đã xem ",ftLeft:"còn ",ftFreeDay:"không giới hạn",ftLocked:"TV đang khóa",r_time:"hết giờ",r_bed:"giờ ngủ",r_manual:"bố mẹ khóa",ftParOn:"Bố mẹ đang xem, chưa tính giờ: còn ",ftAppNow:"Đang mở: ",ftIdle:"TV đang tắt, hoặc ở màn hình chính.",
ftAskQ:"Con xin xem thêm ",ftAskC:"Con nhận việc: ",ftYes:"Đồng ý",ftNo:"Chưa được",ftAdd:"Thêm ",ftPar:"Bố mẹ xem 2 giờ",ftParOff:"Thôi bố mẹ xem",ftLk:"Khóa TV ngay",ftUn:"Mở khóa",ftWork:"Thứ Hai – Thứ Sáu, mỗi ngày",ftRest:"Thứ Bảy, Chủ nhật, mỗi ngày",ftBed:"Khóa trong giờ ngủ",ftEvery:"Nhắc nghỉ mắt sau mỗi",ftOff:"Khóa rồi thì tắt màn hình sau",ftNever:"Không",ftText:"Câu trên màn khóa (trống = câu có sẵn)",ftChores:"Việc nhà đổi giờ xem, mỗi dòng một việc",ftChoresH:"VD: Rửa bát | 15. Con chọn việc trên TV, bố mẹ bấm Đồng ý ở đây thì mới được thêm giờ.",ftAsks:"Con được xin thêm mỗi ngày (lần)",ftGuard:"Hỏi mã khi vào Cài đặt của TV",ftFree:"App không tính giờ",ftFreeH:"Chọn app học tập, nghe nhạc… Màn hình chính và tTVKit không bao giờ tính.",ftTest:"Thử màn khóa",ftReset:"Tính lại từ 0 hôm nay",ftSetT:"Đặt mã của bố mẹ (4 số)",ftChgT:"Đổi mã của bố mẹ (4 số)",ftSet:"Lưu mã",ftPinH:"Đổi mã thì điện thoại, máy tính khác phải nhập mã mới.",ftPinE:"Mã phải đủ 4 số.",
e_type:"Ảnh này không đọc được.",e_big:"Ảnh quá lớn.",err:"Lỗi: ",lost:"Mất kết nối với TV. Đang nối lại…",saved:"Đã lưu",del:"Xóa",from:"Từ",to:"Đến",back:"Quay lại",
pairT:"Ghép với TV",pairH:"Trên TV mở tDesKit › Gia đình › Ghép điện thoại từ xa, rồi quét mã QR bằng máy ảnh của điện thoại.",pairL:"Hoặc dán liên kết ghép",pairGo:"Ghép",pairS:"Tin nhắn, ảnh và giờ xem được mã hóa giữa điện thoại và TV. Máy chủ chỉ chuyển tiếp, không đọc được.",pairBad:"Liên kết chưa đúng hoặc thiếu ký tự. Chép lại cả liên kết.",pairOld:"Mã ghép này đã dùng hoặc quá 10 phút. Lấy mã mới trên TV.",pairOk:"Đã ghép với TV",pairOldBr:"Trình duyệt này quá cũ hoặc đang ở chế độ ẩn danh nên không ghép được.",
c_wait:"Đang nối…",c_on:"TV đang nối mạng",c_off:"TV đang tắt hoặc mất mạng",c_net:"Điện thoại chưa vào được mạng",c_gone:"TV không còn nhận điện thoại này",c_offH:"Bật TV lên thì trang này tự nối lại.",c_goneH:"Điện thoại đã bị bỏ khỏi TV, hoặc TV cài lại app. Ghép lại bằng mã QR mới.",
devT:"Điện thoại đã ghép",me:"máy này",nf:"Bật thông báo khi con xin xem thêm",nfOn:"Đang bật thông báo trên máy này.",nfNo:"Trình duyệt đang chặn thông báo. Mở phần cài đặt trang web để cho phép.",nfIos:"Trên iPhone, iPad: bấm Chia sẻ › Thêm vào MH chính, mở tDesKit TV từ đó rồi ghép lại bằng liên kết từ nút Ghép thêm máy.",nfErr:"Chưa bật được thông báo: ",
inv:"Ghép thêm máy",invH:"Nút Ghép thêm máy tạo liên kết dùng một lần trong 10 phút. Chỉ gửi cho người trong nhà.",invOk:"Đã chép liên kết ghép",invT:"Ghép điện thoại với TV",more:"Ghép thêm TV",fgt:"Bỏ TV này",fgtA:"Bỏ TV này khỏi điện thoại?",devA:"Bỏ máy này? Máy đó sẽ không điều khiển TV được nữa.",never:"chưa dùng",lastS:"dùng "},
en:{faT:"Message the TV",faMsg:"Show messages while the TV is on another app",faMsgH:"Once on, the TV always accepts messages without opening tDesKit. Send from anywhere with internet.",faOver:"The TV has not allowed tDesKit to display over other apps, so messages cannot appear yet. On the TV: tDesKit › Family › Display over other apps.",
faFrom:"From",faText:"Message",faCam:"Take a photo",faPick:"Choose a photo",faNoPic:"Remove photo",faSec:"Show for",faAfter:"Then",faA0:"Keep watching",faA1:"Stop and go to the home screen",faA2:"Stop and turn the screen off",faImp:"Important: gold border, louder chime, pauses the video",faGo:"Send to TV",faClr:"Delete all sent messages",faOffH:"The TV has not allowed tDesKit to turn the screen off, so it will only stop and go to the home screen. Allow it on the TV: tDesKit › Family.",
faQ:["Dinner is ready","Homework time","Time for bed","We are almost home","Please turn the TV off"],faWho:"Parents",faEmpty:"Type a message or choose a photo.",faSent:"Sent",faClose:"Close on TV",s_wait:"Waiting for TV",s_show:"On screen",s_seen:"Read",s_done:"Shown",s_closed:"Closed",s_old:"TV was off, not shown",e_overlay:"The TV has not allowed tDesKit to display over other apps.",e_msgoff:"Turn messages on first.",e_nopin:"Set the parent code first.",e_timeoff:"Turn screen time on first.",sec:" sec",min:" min",hr:" h",
ftT:"Screen time",ftLockH:"This part has its own parent code, not the PIN shown on the TV.",ftPin:"Parent code (4 digits)",ftIn:"Open",ftBad:"Wrong code.",ftWait:"Too many tries. Wait 5 minutes.",ftOn:"Count and limit screen time",ftOnH:"When time is up the TV shows a lock screen, opened with the parent code or from here. A factory reset of the TV still gets around it.",
ftNoPin:"No code yet, so the TV only reminds and does not lock. Set a code at the end of this section.",ftNoUse:"The TV has not let tDesKit see which app is open, so all time with the TV on counts and TV settings cannot be locked. Allow it on the TV: tDesKit › Family.",ftUsed:"Watched today: ",ftLeft:"left: ",ftFreeDay:"no limit",ftLocked:"The TV is locked",r_time:"time is up",r_bed:"bedtime",r_manual:"locked by a parent",ftParOn:"Parents watching, not counted. Left: ",ftAppNow:"Open now: ",ftIdle:"The TV is off or on its home screen.",
ftAskQ:"Your child asks for ",ftAskC:"Your child offers a chore: ",ftYes:"Allow",ftNo:"Not now",ftAdd:"Add ",ftPar:"Parents watch, 2 hours",ftParOff:"End parents watching",ftLk:"Lock TV now",ftUn:"Unlock",ftWork:"Monday – Friday, per day",ftRest:"Saturday, Sunday, per day",ftBed:"Lock at bedtime",ftEvery:"Eye break reminder every",ftOff:"Once locked, turn the screen off after",ftNever:"Never",ftText:"Lock screen text (empty = default)",ftChores:"Chores for extra time, one per line",ftChoresH:"E.g. Wash the dishes | 15. Your child picks one on the TV; time is added once you press Allow here.",ftAsks:"Requests allowed per day",ftGuard:"Ask for the code in TV settings",ftFree:"Apps that do not count",ftFreeH:"Pick learning or music apps. The home screen and tTVKit never count.",ftTest:"Test lock screen",ftReset:"Restart today from 0",ftSetT:"Set a parent code (4 digits)",ftChgT:"Change the parent code (4 digits)",ftSet:"Save code",ftPinH:"After a change, other phones and PCs must enter the new code.",ftPinE:"The code needs 4 digits.",
e_type:"This photo cannot be read.",e_big:"The photo is too large.",err:"Error: ",lost:"Lost the TV. Reconnecting…",saved:"Saved",del:"Delete",from:"From",to:"To",back:"Back",
pairT:"Pair with a TV",pairH:"On the TV open tDesKit › Family › Pair a phone for remote use, then scan the QR code with your phone camera.",pairL:"Or paste the pairing link",pairGo:"Pair",pairS:"Messages, photos and screen time are encrypted between your phone and the TV. The server only passes them on and cannot read them.",pairBad:"The link is wrong or incomplete. Copy the whole link again.",pairOld:"This pairing code was used already or is over 10 minutes old. Get a new one on the TV.",pairOk:"Paired with the TV",pairOldBr:"This browser is too old or in private mode, so it cannot pair.",
c_wait:"Connecting…",c_on:"TV is online",c_off:"The TV is off or offline",c_net:"Your phone is offline",c_gone:"The TV no longer accepts this phone",c_offH:"Turn the TV on and this page reconnects by itself.",c_goneH:"The phone was removed on the TV, or the app was reinstalled. Pair again with a new QR code.",
devT:"Paired phones",me:"this phone",nf:"Notify me when my child asks for more time",nfOn:"Notifications are on for this phone.",nfNo:"The browser blocks notifications. Allow them in the site settings.",nfIos:"On iPhone and iPad: tap Share › Add to Home Screen, open tDesKit TV from there, then pair again with the link from Pair another phone.",nfErr:"Could not turn on notifications: ",
inv:"Pair another phone",invH:"Pair another phone creates a link that works once within 10 minutes. Only share it with family.",invOk:"Pairing link copied",invT:"Pair a phone with the TV",more:"Pair another TV",fgt:"Remove this TV",fgtA:"Remove this TV from your phone?",devA:"Remove this phone? It will no longer control the TV.",never:"not used yet",lastS:"used "}};
const MAX_PIC=900000;
const $=i=>document.getElementById(i),el=(n,p,...c)=>{const e=Object.assign(document.createElement(n),p);e.append(...c);return e};
const store=(k,v)=>{try{if(v===undefined)return localStorage.getItem(k);localStorage.setItem(k,v)}catch(e){return null}};
let L=store("tvLang")||(/^vi/i.test(navigator.language)?"vi":"en");
const t=k=>T[L][k];
let sayT=0;
function say(m,bad){$("st").textContent=m;$("st").style.color=bad?"#FCA5A5":"";clearTimeout(sayT);sayT=setTimeout(()=>{$("st").textContent=""},bad?9000:4000)}
const isOn=i=>document.activeElement===$(i),val=(i,v)=>{if(!isOn(i))$(i).value=v},chk=(i,v)=>$(i).checked=v;

// ── TV đã ghép: IndexedDB, khoá ở dạng không xuất ra được ──
const db=new Promise((ok,no)=>{const r=indexedDB.open("tdk-tv",1);r.onupgradeneeded=()=>r.result.createObjectStore("tv",{keyPath:"room"});r.onsuccess=()=>ok(r.result);r.onerror=()=>no(r.error)});
db.catch(()=>{});
const tx=async(mode,f)=>{const d=await db;return new Promise((ok,no)=>{const x=d.transaction("tv",mode),q=f(x.objectStore("tv"));x.oncomplete=()=>ok(q&&q.result);x.onerror=x.onabort=()=>no(x.error)})};
const all=()=>tx("readonly",s=>s.getAll()),keep=v=>tx("readwrite",s=>s.put(v)),drop=r=>tx("readwrite",s=>s.delete(r));

// ── đường nối ──
let tv=null,ws=null,ch=null,np=null,up=false,wait=2,again=0,ping=0,seq=0,gone=false,outQ=Promise.resolve(),inQ=Promise.resolve(),hid=0;
const jobs=new Map();
function con(k){$("dot").className="dot"+(k==="on"?" on":k==="wait"?"":" off");$("con").textContent=t("c_"+k);$("con").dataset.k=k;const h=t("c_"+k+"H");$("conH").hidden=!h;$("conH").textContent=h||"";$("body").id="body";$("body").inert=k!=="on";$("body").style.opacity=k==="on"?"":.55}
function fail(e){for(const j of jobs.values())j.no(e);jobs.clear()}
function cut(){clearTimeout(again);clearInterval(ping);up=false;ch=null;fail(new TypeError("lost"));if(ws){const w=ws;ws=null;w.onclose=w.onmessage=null;w.close()}}
function open(){
  cut();if(!tv)return;gone=false;con(navigator.onLine===false?"net":"wait");
  const w=ws=new WebSocket(location.origin.replace(/^http/,"ws")+"/relay/tv/phone?room="+tv.room),me=tv;w.binaryType="arraybuffer";
  ping=setInterval(()=>{if(w.readyState===1)w.send("ping")},25000);
  w.onmessage=e=>{inQ=inQ.then(()=>w===ws&&got(w,me,e.data)).catch(x=>{if(w===ws){console.warn(x);open()}})};
  w.onclose=e=>{if(w!==ws)return;cut();if(e.code===4403){gone=true;con("gone");if(me.fresh)unpaired(me);return}con(navigator.onLine===false?"net":"off");again=setTimeout(open,wait*1000);wait=Math.min(30,wait*2)}}
async function got(w,me,d){
  if(typeof d==="string"){if(d==="pong")return;const o=JSON.parse(d);if(o.t!=="tv")return;
    if(!o.on){up=false;ch=null;fail(new TypeError("lost"));con("off");return}
    const h=hello(me.dev);np=h.np;up=false;ch=null;w.send(h.frame);return}
  const f=new Uint8Array(d);
  if(!ch){ch=await accept(me.key,me.dev,np,f);if(!ch)throw new Error("tv");wait=2;up=true;con("on");ready(me).catch(()=>{});return}
  const [j,b]=unpack(await ch.open(f));
  if(j.e){refresh();return}
  const k=jobs.get(j.i);if(k){jobs.delete(j.i);k.ok([j,b])}}
// mã hóa và gửi lần lượt: số thứ tự phải đúng thứ tự tới nơi
function ask(o,blob){return new Promise((ok,no)=>{if(!up)return no(new TypeError("lost"));const i=++seq,c=ch,w=ws,z=setTimeout(()=>{jobs.delete(i);no(new TypeError("lost"));if(w===ws)open()},25000);
  jobs.set(i,{ok:x=>{clearTimeout(z);ok(x)},no:x=>{clearTimeout(z);no(x)}});
  outQ=outQ.then(async()=>{const f=await c.seal(pack({...o,i},blob));if(w===ws&&c===ch)w.send(f)}).catch(()=>{})})}

async function ready(me){
  if(me.fresh){ // vừa quét mã: xin khoá riêng thay cho khoá trong mã QR
    const [j]=await ask({m:"PAIR",name:devName(),lang:L});if(j.s!==200)throw new Error(j.b&&j.b.error);
    const n={room:me.room,dev:unb64(j.b.dev),key:await importKey(unb64(j.b.key)),name:j.b.name||me.name,fk:j.b.fk||"",at:Date.now()};
    await keep(n);tv=n;say(t("pairOk"));await list();open();return}
  await refresh();subAgain()}
const devName=()=>{const u=navigator.userAgent;return /iPhone/.test(u)?"iPhone":/iPad/.test(u)||(/Mac/.test(u)&&navigator.maxTouchPoints>1)?"iPad":(/Android[^;]*; ([^;)]+)/.exec(u)||[])[1]?.replace(/ Build.*/,"").replace(/^K$/,"Android")||(/Windows/.test(u)?"Windows":/Mac/.test(u)?"Mac":"Web")};
async function unpaired(me){tv=null;const l=await all();if(l.length)await pick(l[0].room);await list();$("pe").textContent=t("pairOld");$("none").hidden=false;$("pBack").hidden=!l.length;$("app").hidden=true}

// ── danh sách TV ──
async function list(){const l=await all();$("tv").replaceChildren(...l.map(x=>el("option",{value:x.room,textContent:x.name||"TV"})));if(tv)$("tv").value=tv.room;$("tv").hidden=l.length<1;
  $("none").hidden=!!tv;$("app").hidden=!tv;$("pBack").hidden=!l.length}
async function pick(room){const l=await all();tv=l.find(x=>x.room===room)||l[0]||null;F=null;ftKey="";if(tv){store("tvLast",tv.room);await list();open()}else{cut();await list()}}
async function pair(link){const p=parseLink(link);if(!p){$("pe").textContent=t("pairBad");return}
  $("pe").textContent="";try{await db;tv={room:p.room,dev:p.dev,key:await importKey(p.key),name:p.name,fresh:true}}catch(e){$("pe").textContent=t("pairOldBr");return}
  F=null;$("none").hidden=true;$("app").hidden=false;$("tv").replaceChildren(el("option",{textContent:p.name||"TV"}));open()}

// ── thông báo ──
const canPush="serviceWorker" in navigator&&"PushManager" in window&&"Notification" in window,ios=/iPhone|iPad/.test(navigator.userAgent)||(/Mac/.test(navigator.userAgent)&&navigator.maxTouchPoints>1);
// mỗi TV một khoá gửi thông báo riêng nên cần một đăng ký riêng
const sw=async()=>{const r=await navigator.serviceWorker.register("/tv/sw.js",{scope:"/tv/n/"+tv.room.slice(0,16)+"/"});for(let i=0;i<50&&!r.active;i++)await new Promise(a=>setTimeout(a,100));return r};
async function sub(){const r=await sw(),k=unb64(F.remote.vapid);let s=await r.pushManager.getSubscription();
  if(s&&b64(new Uint8Array(s.options.applicationServerKey||[]))!==b64(k)){await s.unsubscribe();s=null}
  s=s||await r.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:k});const j=s.toJSON();
  await fop("push",{endpoint:j.endpoint,p256dh:j.keys.p256dh,auth:j.keys.auth,lang:L});tv.push=true;await keep(tv);nfShow()}
async function subAgain(){if(canPush&&tv&&tv.push&&F&&F.remote&&Notification.permission==="granted")try{await sub()}catch(e){console.warn(e)}else nfShow()}
function nfShow(){const on=canPush&&tv&&tv.push&&Notification.permission==="granted";$("nf").hidden=on||!canPush;$("nfH").textContent=on?t("nfOn"):canPush?Notification.permission==="denied"?t("nfNo"):"":ios?t("nfIos"):"";$("nfB").hidden=!F||!F.ok||!F.remote}
$("nf").onclick=async()=>{try{if(await Notification.requestPermission()!=="granted")return nfShow();await sub()}catch(e){say(t("nfErr")+e.message,1)}};

// ── Gia đình ──
let F=null,faPic=null,ftKey="";
async function fa(m,p,body,quiet){
  let j,o={m,p:p.split("?")[0],q:Object.fromEntries(new URLSearchParams(p.split("?")[1]||"")),k:tv.fk||""},blob;
  if(body instanceof Blob)blob=new Uint8Array(await body.arrayBuffer());else if(body)o.b=JSON.parse(body);
  try{[j]=await ask(o,blob)}catch(e){if(!quiet)say(t("lost"),1);throw e}
  if(j.s!==200){const e=Object.assign(new Error(j.b&&j.b.error),{code:j.s});if(!quiet)say(t({415:"e_type",413:"e_big"}[j.s]||"e_"+e.message)||t("err")+e.message,1);throw e}
  if(j.b.key){tv.fk=j.b.key;await keep(tv)}
  F=j.b;faShow();devShow();return F}
const pics=new Map();
function photo(id){const i=el("img",{alt:"",style:"max-width:100%;max-height:140px;border-radius:8px"}),k=tv.room+id;
  if(!pics.has(k))pics.set(k,ask({m:"GET",p:"/api/family/photo",q:{id:""+id}}).then(([j,b])=>j.s===200?URL.createObjectURL(new Blob([b],{type:"image/jpeg"})):""));
  pics.get(k).then(u=>{if(u)i.src=u}).catch(()=>pics.delete(k));return i}
let busyR=false;
async function refresh(){if(busyR||!up)return;busyR=true;try{await fa("GET","/api/family",undefined,true)}catch(e){}finally{busyR=false}}
setInterval(()=>{if(!document.hidden&&up)refresh()},20000);
const ago=x=>new Date(x).toLocaleString([],{day:"2-digit",month:"2-digit",hour:"2-digit",minute:"2-digit"});
function devShow(){const r=F&&F.ok&&F.remote;$("devL").replaceChildren(...(r?r.devs.map(d=>el("div",{className:"app"},el("label",{},d.name+(d.me?" ("+t("me")+")":""),el("span",{className:"hint",style:"margin-left:8px",textContent:d.at?t("lastS")+ago(d.at):t("never")})),...(d.me?[]:[el("button",{type:"button",className:"x",textContent:t("del"),onclick:()=>{if(confirm(t("devA")))famGo(()=>fop("devDel",{id:d.id}))}})]))):[]));
  $("inv").hidden=!r;nfShow()}
$("inv").onclick=()=>famGo(async()=>{const l=(await fop("invite")).link;if(!l)return;if(navigator.share)try{return await navigator.share({title:t("invT"),url:l})}catch(e){if(e.name==="AbortError")return}
  try{await navigator.clipboard.writeText(l);say(t("invOk"))}catch(e){prompt(t("invT"),l)}});
$("more").onclick=()=>{$("app").hidden=true;$("none").hidden=false;$("pBack").hidden=false;$("pe").textContent=""};
$("pBack").onclick=()=>pick(tv&&!tv.fresh?tv.room:store("tvLast"));
$("fgt").onclick=async()=>{if(!confirm(t("fgtA")))return;const r=tv.room;try{if(up)await Promise.race([ask({m:"BYE"}),new Promise(a=>setTimeout(a,2000))])}catch(e){}
  try{const g=await navigator.serviceWorker?.getRegistration("/tv/n/"+r.slice(0,16)+"/");await g?.unregister()}catch(e){}await drop(r);pick()};
$("pf").onsubmit=e=>{e.preventDefault();pair($("pl").value);$("pl").value=""};
$("tv").onchange=()=>pick($("tv").value);
const famGo=async f=>{try{await f()}catch(e){if(!e.code&&!(e instanceof TypeError))console.error(e)}};   // lỗi đã báo trong fa()
const fop=(op,x)=>fa("POST","/api/family",JSON.stringify({op,...x}));
const FA=(i,f,ev)=>$(i)[ev||"onclick"]=e=>{if(e&&e.type==="submit")e.preventDefault();famGo(f)};
const dur=s=>{const m=Math.floor(s/60),h=Math.floor(m/60);return h?h+t("hr")+(m%60?" "+m%60+t("min"):""):m+t("min")};
function fsel(id,l,v){const e=$(id);if(document.activeElement===e)return;if(!l.some(x=>x[0]===v))l=[...l,[v,dur(v*60)]].sort((x,y)=>x[0]-y[0]);const s=JSON.stringify(l);if(e.dataset.l!==s){e.dataset.l=s;e.replaceChildren(...l.map(x=>el("option",{value:x[0],textContent:x[1]})))}e.value=v}
function faWords(){const q=t("faQ");$("faQuick").replaceChildren(...q.map(x=>el("button",{type:"button",textContent:x,onclick:()=>{$("faText").value=x}})));
  if(!$("faFrom").value)$("faFrom").value=store("faFrom")||t("faWho");
  const s=$("faSec").value||30;$("faSec").replaceChildren(...[15,30,60,180,300].map(x=>el("option",{value:x,textContent:x<60?x+t("sec"):x/60+t("min")})));$("faSec").value=s;ftKey="";if(F)faShow()}
function faShow(){
  chk("faMsg",F.msgOn);$("faSend").hidden=!F.msgOn;$("faOver").hidden=!F.msgOn||F.overlay;$("faOffH").hidden=$("faAfter").value!=="off"||F.admin;$("faClr").hidden=!F.msgs.length;
  const s=JSON.stringify(F.msgs)+L;if($("faList").dataset.s!==s){$("faList").dataset.s=s;$("faList").replaceChildren(...F.msgs.map(m=>el("div",{className:"n"},
    el("p",{className:"hint",style:"margin:0",textContent:[m.from,new Date(m.at).toLocaleTimeString([],{hour:"2-digit",minute:"2-digit"}),t("s_"+m.state)].join(" · ")}),
    el("p",{textContent:m.text,style:"margin:4px 0;white-space:pre-wrap;overflow-wrap:anywhere"}),...(m.photo?[photo(m.id)]:[]),
    el("div",{className:"row",style:"margin-top:6px"},...(m.state==="show"||m.state==="wait"?[el("button",{type:"button",textContent:t("faClose"),onclick:()=>famGo(()=>fop("close",{id:m.id}))})]:[]),el("button",{type:"button",className:"x",textContent:t("del"),onclick:()=>famGo(()=>fop("del",{id:m.id}))})))))}
  $("ftLock").hidden=F.ok;$("ftBody").hidden=!F.ok;if(!F.ok)return;
  const r=F.rules;chk("ftOn",F.timeOn);$("ftMain").hidden=!F.timeOn;
  const need=!F.overlay?"faOver":!F.pinSet?"ftNoPin":!F.usage?"ftNoUse":"";$("ftNeed").hidden=!F.timeOn||!need;$("ftNeed").textContent=need&&t(need);
  $("ftNewL").textContent=t(F.pinSet?"ftChgT":"ftSetT");
  $("ftNow").textContent=F.reason?t("ftLocked")+": "+t("r_"+F.reason):F.parent?t("ftParOn")+dur(F.parent+59):t("ftUsed")+dur(F.used)+" · "+(F.left<0?t("ftFreeDay"):t("ftLeft")+dur(F.left+59));
  $("ftApp").textContent=(F.reason?t("ftUsed")+dur(F.used):F.app?t("ftAppNow")+F.app:F.usage?t("ftIdle"):"");
  const a=F.ask;$("ftAsk").hidden=!a||a.state!=="wait";if(a)$("ftAskT").textContent=a.text?t("ftAskC")+a.text+" (+"+dur(a.min*60)+")":t("ftAskQ")+dur(a.min*60);
  $("ft15").textContent=t("ftAdd")+15+t("min");$("ft30").textContent=t("ftAdd")+30+t("min");$("ftPar").textContent=t(F.parent?"ftParOff":"ftPar");$("ftLk").textContent=t(F.reason?"ftUn":"ftLk");$("ftLk").className=F.reason?"":"x";
  const lim=[[0,t("ftFreeDay")],...[15,30,45,60,90,120,150,180,240,300].map(x=>[x,dur(x*60)])];fsel("ftWork",lim,r.workMin);fsel("ftRest",lim,r.restMin);
  fsel("ftEvery",[[0,t("ftNever")],...[15,20,30,45,60].map(x=>[x,dur(x*60)])],r.breakEvery);fsel("ftOff",[[0,t("ftNever")],...[1,3,5,10,20].map(x=>[x,dur(x*60)])],r.offAfter);$("ftOffH").hidden=!r.offAfter||F.admin;
  chk("ftBed",r.bed);$("ftBedB").hidden=!r.bed;val("ftFrom",r.bedFrom);val("ftTo",r.bedTo);val("ftText",r.lockText);val("ftChores",r.chores);val("ftAsks",r.asks);chk("ftGuard",r.guard);
  const k=JSON.stringify([F.apps.length,r.free,L]);if(k!==ftKey){ftKey=k;$("ftApps").replaceChildren(...F.apps.map(p=>el("label",{className:"c"},el("input",{type:"checkbox",checked:r.free.includes(p.pkg),onchange:e=>{const f=F.rules.free.filter(x=>x!==p.pkg);if(e.target.checked)f.push(p.pkg);famGo(()=>fop("rules",{rules:{free:f}}))}}),p.label)))}}
FA("faMsg",()=>fop("msg",{on:$("faMsg").checked}),"onchange");FA("faAfter",async()=>faShow(),"onchange");FA("faClr",()=>fop("clear"));
$("faFrom").onchange=()=>store("faFrom",$("faFrom").value);$("faCam").onclick=()=>$("faCamF").click();$("faPick").onclick=()=>$("faPicF").click();
const faSet=b=>{faPic=b;if($("faImg").src)URL.revokeObjectURL($("faImg").src);$("faImg").hidden=$("faNoPic").hidden=!b;if(b)$("faImg").src=URL.createObjectURL(b);else $("faImg").removeAttribute("src")};
$("faNoPic").onclick=()=>faSet(null);
// thu nhỏ ngay trên điện thoại: gửi nhanh, và ảnh HEIC đổi sang JPEG cho TV đọc được
["faCamF","faPicF"].forEach(i=>$(i).onchange=async e=>{const f=e.target.files[0];e.target.value="";if(!f)return;const u=URL.createObjectURL(f);
  try{const m=new Image();await new Promise((a,b)=>{m.onload=a;m.onerror=b;m.src=u});const k=Math.min(1,1600/Math.max(m.naturalWidth,m.naturalHeight)),c=el("canvas",{width:Math.round(m.naturalWidth*k),height:Math.round(m.naturalHeight*k)});const x=c.getContext("2d");x.fillStyle="#fff";x.fillRect(0,0,c.width,c.height);x.drawImage(m,0,0,c.width,c.height);
    let q=.85,b;do{b=await new Promise(a=>c.toBlob(a,"image/jpeg",q));q-=.12}while(b.size>MAX_PIC&&q>.2);if(b.size>MAX_PIC)return say(t("e_big"),1);faSet(b)}catch(_){say(t("e_type"),1)}finally{URL.revokeObjectURL(u)}});
FA("faGo",async()=>{const x=$("faText").value.trim();if(!x&&!faPic)return say(t("faEmpty"),1);$("faGo").disabled=true;
  try{await fa("POST","/api/family/msg?"+new URLSearchParams({from:$("faFrom").value,text:x,sec:$("faSec").value,after:$("faAfter").value,important:$("faImp").checked?1:""}),faPic||undefined);$("faText").value="";faSet(null);say(t("faSent"))}finally{$("faGo").disabled=false}});
FA("ftForm",async()=>{$("ftErr").textContent="";const p=$("ftPin").value;$("ftPin").value="";try{await fa("POST","/api/family",JSON.stringify({op:"login",pin:p}),true)}catch(e){$("ftErr").textContent=t(e.code===429?"ftWait":"ftBad")}},"onsubmit");
FA("ftPf",async()=>{const p=$("ftNew").value;if(!/^\d{4}$/.test(p))return say(t("ftPinE"),1);$("ftNew").value="";await fop("pin",{pin:p});say(t("saved"))},"onsubmit");
FA("ftOn",()=>fop("time",{on:$("ftOn").checked}),"onchange");FA("ft15",()=>fop("grant",{min:15}));FA("ft30",()=>fop("grant",{min:30}));FA("ftPar",()=>fop("parent",{min:F.parent?0:120}));FA("ftLk",()=>fop(F.reason?"unlock":"lock"));
FA("ftYes",()=>fop("answer",{yes:true}));FA("ftNo",()=>fop("answer",{yes:false}));FA("ftTest",()=>fop("test"));FA("ftReset",()=>fop("reset"));
[["ftWork","workMin",1],["ftRest","restMin",1],["ftEvery","breakEvery",1],["ftOff","offAfter",1],["ftAsks","asks",1],["ftFrom","bedFrom"],["ftTo","bedTo"],["ftText","lockText"],["ftChores","chores"]].forEach(([i,k,n])=>FA(i,()=>fop("rules",{rules:{[k]:n?+$(i).value||0:$(i).value}}),"onchange"));
[["ftBed","bed"],["ftGuard","guard"]].forEach(([i,k])=>FA(i,()=>fop("rules",{rules:{[k]:$(i).checked}}),"onchange"));
function words(){document.documentElement.lang=L;$("lang").textContent=L==="vi"?"EN":"VI";document.querySelectorAll("[data-t]").forEach(e=>{e.textContent=t(e.dataset.t)});faWords();if($("con").dataset.k)con($("con").dataset.k);if(F)devShow()}
$("lang").onclick=()=>{L=L==="vi"?"en":"vi";store("tvLang",L);words()};
document.addEventListener("visibilitychange",()=>{clearTimeout(hid);if(document.hidden)hid=setTimeout(cut,60000);else if(tv&&!gone){if(!ws)open();else refresh()}});
addEventListener("online",()=>{if(tv&&!gone){wait=2;open()}});
addEventListener("hashchange",()=>start());
navigator.serviceWorker?.addEventListener("message",e=>{if(e.data&&e.data.tv&&(!tv||tv.room!==e.data.tv))pick(e.data.tv)});
async function start(){const h=location.hash,q=new URLSearchParams(location.search).get("tv");
  if(h||q)history.replaceState(null,"","/tv/");   // khoá không nằm lại trong thanh địa chỉ, lịch sử
  if(h.length>1)return pair(h);
  try{await pick(q||store("tvLast"))}catch(e){$("none").hidden=false;$("pe").textContent=t("pairOldBr")}}
words();start();
