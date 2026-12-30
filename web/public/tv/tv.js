// tDesKit – trang của bố mẹ: nhắn lên TV, giờ xem TV từ xa. Phần giao diện Gia đình giống trang trên điện thoại của app TV
// (web.html kho tTVKit – sửa thì sửa cả hai); khác ở đường truyền: kênh mã hóa đầu cuối qua máy chủ chuyển tiếp (crypt.js, src/tvhub.js).
import { b64, cat, hex, parseLink, importKey, hello, accept, pack, unpack, unb64 } from './crypt.js';
// trang chính /tv không bao giờ chạy trong khung (chỉ setup.html chạy trong khung CỦA trang này): trang khác cùng tên miền nhúng /tv
// vào khung rồi gọi window.tvNet là điều khiển được TV đã ghép → bị nhúng thì dừng, không mở kênh, không tạo tvNet
if (window.top !== window.self) { document.body.textContent = ''; throw new Error('tDesKit /tv: framed'); }

const T={vi:{pwT:"Bật, tắt TV",pwIsOn:"TV đang bật",pwIsOff:"TV đang tắt màn hình",needPinH:"Nhập mã của bố mẹ ở phần Giờ xem TV trước.",pwOn:"Bật TV",pwOff:"Tắt TV",pwAll:"Tắt tất cả TV",pwAllQ:"Tắt tất cả TV ngay bây giờ?",pwAllD:"Đã tắt ",pwOnH:"Tắt giống nút nguồn trên remote. Bật chỉ được khi TV ngủ mà vẫn giữ mạng; rút điện thì không bật được.",pwOnW:"Đã gửi lệnh bật. TV sáng sau vài giây nếu còn giữ mạng.",e_op:"App tDesKit trên TV là bản cũ, cần cập nhật.",e_admin:"TV chưa cho tDesKit tắt màn hình. Trên TV mở tDesKit, vào Gia đình rồi cấp quyền Tắt màn hình TV.",
pwSl:"Tắt sau",pwSlN:"TV nhắc trước 1 phút, bấm OK trên remote để xem tiếp.",pwSlL:"TV tắt sau ",pwX:"Bỏ hẹn",pwPl:"Bật, tắt theo lịch",pwA1:"Thêm giờ bật",pwA0:"Thêm giờ tắt",pwShow:"Bật lên thì mở màn hình tTVKit",pwR1:"Bật lúc",pwR0:"Tắt lúc",pwD:["T2","T3","T4","T5","T6","T7","CN"],pwN1:"Lần tới: bật ",pwN0:"Lần tới: tắt ",pwL1:"Lần bật gần nhất: đúng giờ, ",pwL2:"Lần bật gần nhất: trễ ",pwL3:"Lần bật gần nhất: TV không tự sáng, ",
faT:"Nhắn lên TV",faMsg:"Nhận tin nhắn khi TV đang mở app khác",faMsgH:"Bật rồi thì TV luôn nhận tin, không cần mở tDesKit. Gửi được từ bất cứ đâu có mạng.",faOver:"TV chưa cho tDesKit hiện trên ứng dụng khác nên chưa hiện được tin nhắn. Trên TV: mở tDesKit › Gia đình › Hiện trên ứng dụng khác.",
faFrom:"Người gửi",faText:"Lời nhắn",faCam:"Chụp ảnh",faPick:"Chọn ảnh",faNoPic:"Bỏ ảnh",faSec:"Hiện trong",faAfter:"Sau đó",faA0:"Xem tiếp",faA1:"Dừng phim, về màn hình chính",faA2:"Dừng phim, tắt màn hình",faImp:"Quan trọng: viền vàng, chuông to, tạm dừng phim",faGo:"Gửi lên TV",faClr:"Xóa tất cả tin đã gửi",faOffH:"TV chưa cho tDesKit tắt màn hình, nên chỉ dừng phim và về màn hình chính. Cấp quyền trên TV: tDesKit › Gia đình.",
faQ:["Ra ăn cơm","Làm bài tập","Đi ngủ","Bố mẹ sắp về","Tắt TV nhé"],faWho:"Bố mẹ",faEmpty:"Nhập lời nhắn hoặc chọn ảnh.",faSent:"Đã gửi",faClose:"Đóng trên TV",s_wait:"Chờ TV",s_show:"Đang hiện",s_seen:"Đã đọc",s_done:"Đã hiện",s_closed:"Đã đóng",s_old:"TV tắt, chưa hiện",e_overlay:"TV chưa cho tDesKit hiện trên ứng dụng khác.",e_msgoff:"Bật nhận tin nhắn trước đã.",e_nopin:"Đặt mã của bố mẹ trước đã.",e_timeoff:"Bật đếm giờ trước đã.",sec:" giây",min:" phút",hr:" giờ",
ftT:"Giờ xem TV",ftLockH:"Phần này có mã riêng của bố mẹ, khác với mã PIN đang hiện trên TV.",ftPin:"Mã của bố mẹ (4 số)",ftIn:"Mở",ftBad:"Mã chưa đúng.",ftWait:"Sai nhiều lần. Đợi 5 phút rồi thử lại.",ftOn:"Đếm và giới hạn giờ xem",ftOnH:"Hết giờ thì TV hiện màn khóa, mở bằng mã của bố mẹ hoặc từ đây. Khôi phục cài đặt gốc TV vẫn thoát được.",
ftNoPin:"Chưa đặt mã nên TV chỉ nhắc, chưa khóa. Đặt mã ở cuối mục này.",ftNoUse:"TV chưa cho tDesKit biết app nào đang mở, nên cứ TV bật là tính giờ và chưa khóa được Cài đặt TV. Cấp quyền trên TV: tDesKit › Gia đình.",ftUsed:"Hôm nay đã xem ",ftLeft:"còn ",ftFreeDay:"không giới hạn",ftLocked:"TV đang khóa",r_time:"hết giờ",r_bed:"giờ ngủ",r_manual:"bố mẹ khóa",ftParOn:"Bố mẹ đang xem, chưa tính giờ: còn ",ftAppNow:"Đang mở: ",ftIdle:"TV đang tắt, hoặc ở màn hình chính.",
ftAskQ:"Con xin xem thêm ",ftAskC:"Con nhận việc: ",ftYes:"Đồng ý",ftNo:"Chưa được",ftAdd:"Thêm ",ftPar:"Bố mẹ xem 2 giờ",ftParOff:"Thôi bố mẹ xem",ftLk:"Khóa TV ngay",ftUn:"Mở khóa",ftWork:"Thứ Hai – Thứ Sáu, mỗi ngày",ftRest:"Thứ Bảy, Chủ nhật, mỗi ngày",ftBed:"Khóa trong giờ ngủ",ftEvery:"Nhắc nghỉ mắt sau mỗi",ftOff:"Khóa rồi thì tắt màn hình sau",ftNever:"Không",ftText:"Câu trên màn khóa (trống = câu có sẵn)",ftChores:"Việc nhà đổi giờ xem, mỗi dòng một việc",ftChoresH:"VD: Rửa bát | 15. Con chọn việc trên TV, bố mẹ bấm Đồng ý ở đây thì mới được thêm giờ.",ftAsks:"Con được xin thêm mỗi ngày (lần)",ftGuard:"Hỏi mã khi vào Cài đặt của TV",ftFree:"App không tính giờ",ftFreeH:"Chọn app học tập, nghe nhạc… Màn hình chính và tTVKit không bao giờ tính.",ftTest:"Thử màn khóa",ftReset:"Tính lại từ 0 hôm nay",ftSetT:"Đặt mã của bố mẹ (4 số)",ftChgT:"Đổi mã của bố mẹ (4 số)",ftSet:"Lưu mã",ftPinH:"Đổi mã thì điện thoại, máy tính khác phải nhập mã mới.",ftPinE:"Mã phải đủ 4 số.",
e_type:"Ảnh này không đọc được.",e_big:"Ảnh quá lớn.",err:"Lỗi: ",lost:"Mất kết nối với TV. Đang nối lại…",saved:"Đã lưu",del:"Xóa",from:"Từ",to:"Đến",back:"Quay lại",
pairT:"Ghép với TV",pairH:"Trên TV mở tDesKit › Gia đình › Ghép điện thoại từ xa, rồi quét mã QR bằng máy ảnh của điện thoại.",pairL:"Hoặc dán liên kết ghép",pairGo:"Ghép",pairS:"Tin nhắn, ảnh và giờ xem được mã hóa giữa điện thoại và TV. Máy chủ chỉ chuyển tiếp, không đọc được.",pairBad:"Liên kết chưa đúng hoặc thiếu ký tự. Chép lại cả liên kết.",pairOld:"Mã ghép này đã dùng hoặc quá 10 phút. Lấy mã mới trên TV.",pairOk:"Đã ghép với TV",pairOldBr:"Trình duyệt này quá cũ hoặc đang ở chế độ ẩn danh nên không ghép được.",
c_wait:"Đang nối…",c_on:"TV đang nối mạng",c_off:"TV đang tắt hoặc mất mạng",c_net:"Điện thoại chưa vào được mạng",c_gone:"TV không còn nhận điện thoại này",c_offH:"Bật TV lên thì trang này tự nối lại.",c_goneH:"Điện thoại đã bị bỏ khỏi TV, hoặc TV cài lại app. Ghép lại bằng mã QR mới.",
tabF:"Gia đình",tabS:"Tùy chỉnh TV",setOld:"App tDesKit trên TV là bản cũ, chưa tùy chỉnh từ xa được. Mở tDesKit trên TV và cập nhật lên 0.11.0 trở lên.",setLockH:"Nhập mã của bố mẹ để tùy chỉnh TV này từ xa.",farBig:"Tệp quá 40 MB. Gửi khi cùng Wi-Fi với TV, hoặc dùng YouTube.",e_disk:"TV gần hết bộ nhớ. Xóa bớt ảnh, video rồi thử lại.",
asks:"xin giờ",isOff:"đang tắt",isGone:"cần ghép lại",needPin:"nhập mã của bố mẹ trước",notYet:"Chưa được: ",faAll:"Gửi tới tất cả TV",sentN:"Đã gửi tới ",lkAll:"Khóa tất cả TV",unAll:"Mở khóa tất cả TV",lkAsk:"Khóa tất cả TV ngay bây giờ?",lkDone:"Đã khóa ",unDone:"Đã mở khóa ",
devT:"Điện thoại đã ghép",me:"máy này",nf:"Bật thông báo khi con xin xem thêm",nfOn:"Đang bật thông báo trên máy này.",nfNo:"Trình duyệt đang chặn thông báo. Mở phần cài đặt trang web để cho phép.",nfIos:"Trên iPhone, iPad: bấm Chia sẻ › Thêm vào MH chính, mở tDesKit TV từ đó rồi ghép lại bằng liên kết từ nút Ghép thêm máy.",nfErr:"Chưa bật được thông báo: ",
inv:"Ghép thêm máy",invH:"Nút Ghép thêm máy tạo liên kết dùng một lần trong 10 phút. Chỉ gửi cho người trong nhà.",invOk:"Đã chép liên kết ghép",invT:"Ghép điện thoại với TV",more:"Ghép thêm TV",fgt:"Bỏ TV này",fgtA:"Bỏ TV này khỏi điện thoại?",devA:"Bỏ máy này? Máy đó sẽ không điều khiển TV được nữa.",never:"chưa dùng",lastS:"dùng "},
en:{pwT:"Turn the TV on and off",pwIsOn:"The TV is on",pwIsOff:"The TV screen is off",needPinH:"Enter the parent code under Screen time first.",pwOn:"Turn on",pwOff:"Turn off",pwAll:"Turn off all TVs",pwAllQ:"Turn off all TVs now?",pwAllD:"Turned off ",pwOnH:"Turning off works like the power button on the remote. Turning on only works while the sleeping TV keeps its network; an unplugged TV cannot be turned on.",pwOnW:"Sent. The TV lights up in a few seconds if it still has a network connection.",e_op:"tDesKit on the TV is an old version and needs updating.",e_admin:"The TV has not allowed tDesKit to turn the screen off. On the TV open tDesKit, go to Family and allow turning the screen off.",
pwSl:"Turn off after",pwSlN:"The TV warns 1 minute before. Press OK on the remote to keep watching.",pwSlL:"The TV turns off in ",pwX:"Cancel timer",pwPl:"Turn on and off on a schedule",pwA1:"Add on time",pwA0:"Add off time",pwShow:"Open the tTVKit screen when turning on",pwR1:"On at",pwR0:"Off at",pwD:["Mon","Tue","Wed","Thu","Fri","Sat","Sun"],pwN1:"Next: on ",pwN0:"Next: off ",pwL1:"Last start: on time, ",pwL2:"Last start: late by ",pwL3:"Last start: the TV did not light up, ",
faT:"Message the TV",faMsg:"Show messages while the TV is on another app",faMsgH:"Once on, the TV always accepts messages without opening tDesKit. Send from anywhere with internet.",faOver:"The TV has not allowed tDesKit to display over other apps, so messages cannot appear yet. On the TV: tDesKit › Family › Display over other apps.",
faFrom:"From",faText:"Message",faCam:"Take a photo",faPick:"Choose a photo",faNoPic:"Remove photo",faSec:"Show for",faAfter:"Then",faA0:"Keep watching",faA1:"Stop and go to the home screen",faA2:"Stop and turn the screen off",faImp:"Important: gold border, louder chime, pauses the video",faGo:"Send to TV",faClr:"Delete all sent messages",faOffH:"The TV has not allowed tDesKit to turn the screen off, so it will only stop and go to the home screen. Allow it on the TV: tDesKit › Family.",
faQ:["Dinner is ready","Homework time","Time for bed","We are almost home","Please turn the TV off"],faWho:"Parents",faEmpty:"Type a message or choose a photo.",faSent:"Sent",faClose:"Close on TV",s_wait:"Waiting for TV",s_show:"On screen",s_seen:"Read",s_done:"Shown",s_closed:"Closed",s_old:"TV was off, not shown",e_overlay:"The TV has not allowed tDesKit to display over other apps.",e_msgoff:"Turn messages on first.",e_nopin:"Set the parent code first.",e_timeoff:"Turn screen time on first.",sec:" sec",min:" min",hr:" h",
ftT:"Screen time",ftLockH:"This part has its own parent code, not the PIN shown on the TV.",ftPin:"Parent code (4 digits)",ftIn:"Open",ftBad:"Wrong code.",ftWait:"Too many tries. Wait 5 minutes.",ftOn:"Count and limit screen time",ftOnH:"When time is up the TV shows a lock screen, opened with the parent code or from here. A factory reset of the TV still gets around it.",
ftNoPin:"No code yet, so the TV only reminds and does not lock. Set a code at the end of this section.",ftNoUse:"The TV has not let tDesKit see which app is open, so all time with the TV on counts and TV settings cannot be locked. Allow it on the TV: tDesKit › Family.",ftUsed:"Watched today: ",ftLeft:"left: ",ftFreeDay:"no limit",ftLocked:"The TV is locked",r_time:"time is up",r_bed:"bedtime",r_manual:"locked by a parent",ftParOn:"Parents watching, not counted. Left: ",ftAppNow:"Open now: ",ftIdle:"The TV is off or on its home screen.",
ftAskQ:"Your child asks for ",ftAskC:"Your child offers a chore: ",ftYes:"Allow",ftNo:"Not now",ftAdd:"Add ",ftPar:"Parents watch, 2 hours",ftParOff:"End parents watching",ftLk:"Lock TV now",ftUn:"Unlock",ftWork:"Monday – Friday, per day",ftRest:"Saturday, Sunday, per day",ftBed:"Lock at bedtime",ftEvery:"Eye break reminder every",ftOff:"Once locked, turn the screen off after",ftNever:"Never",ftText:"Lock screen text (empty = default)",ftChores:"Chores for extra time, one per line",ftChoresH:"E.g. Wash the dishes | 15. Your child picks one on the TV; time is added once you press Allow here.",ftAsks:"Requests allowed per day",ftGuard:"Ask for the code in TV settings",ftFree:"Apps that do not count",ftFreeH:"Pick learning or music apps. The home screen and tTVKit never count.",ftTest:"Test lock screen",ftReset:"Restart today from 0",ftSetT:"Set a parent code (4 digits)",ftChgT:"Change the parent code (4 digits)",ftSet:"Save code",ftPinH:"After a change, other phones and PCs must enter the new code.",ftPinE:"The code needs 4 digits.",
e_type:"This photo cannot be read.",e_big:"The photo is too large.",err:"Error: ",lost:"Lost the TV. Reconnecting…",saved:"Saved",del:"Delete",from:"From",to:"To",back:"Back",
pairT:"Pair with a TV",pairH:"On the TV open tDesKit › Family › Pair a phone for remote use, then scan the QR code with your phone camera.",pairL:"Or paste the pairing link",pairGo:"Pair",pairS:"Messages, photos and screen time are encrypted between your phone and the TV. The server only passes them on and cannot read them.",pairBad:"The link is wrong or incomplete. Copy the whole link again.",pairOld:"This pairing code was used already or is over 10 minutes old. Get a new one on the TV.",pairOk:"Paired with the TV",pairOldBr:"This browser is too old or in private mode, so it cannot pair.",
c_wait:"Connecting…",c_on:"TV is online",c_off:"The TV is off or offline",c_net:"Your phone is offline",c_gone:"The TV no longer accepts this phone",c_offH:"Turn the TV on and this page reconnects by itself.",c_goneH:"The phone was removed on the TV, or the app was reinstalled. Pair again with a new QR code.",
tabF:"Family",tabS:"Customize TV",setOld:"This TV has an older tDesKit that cannot be customized remotely. Open tDesKit on the TV and update to 0.11.0 or later.",setLockH:"Enter the parent code to customize this TV remotely.",farBig:"File over 40 MB. Send it on the TV's Wi-Fi, or use YouTube.",e_disk:"The TV is almost out of storage. Delete some photos or videos and try again.",
asks:"asking",isOff:"off",isGone:"pair again",needPin:"enter the parent code first",notYet:"Not done: ",faAll:"Send to all TVs",sentN:"Sent to ",lkAll:"Lock all TVs",unAll:"Unlock all TVs",lkAsk:"Lock all TVs now?",lkDone:"Locked ",unDone:"Unlocked ",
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

// ── đường nối: mỗi TV đã ghép một kênh riêng, mở cùng lúc để biết TV nào có mạng, con ở TV nào đang xin giờ ──
let cur=null,tv=null,F=null,hid=0;   // cur: TV đang chọn; tv, F: bản ghi và trạng thái của nó
const conns=new Map();
class Conn{
  constructor(rec){this.tv=rec;this.k="wait";this.F=null;this.jobs=new Map();this.seq=0;this.wait=2;this.gone=false;this.outQ=this.inQ=Promise.resolve();this.clear()}
  clear(){this.ws=this.ch=this.np=null;this.up=false}
  con(k){this.k=k;bar();if(this===cur)con(k)}
  fail(e){for(const j of this.jobs.values())j.no(e);this.jobs.clear()}
  cut(){clearTimeout(this.again);clearInterval(this.ping);const w=this.ws;this.clear();this.fail(new TypeError("lost"));if(w){w.onclose=w.onmessage=null;w.close()}}
  open(){
    this.cut();this.gone=false;this.con(navigator.onLine===false?"net":"wait");
    const w=this.ws=new WebSocket(location.origin.replace(/^http/,"ws")+"/relay/tv/phone?room="+this.tv.room);w.binaryType="arraybuffer";
    this.ping=setInterval(()=>{if(w.readyState===1)w.send("ping")},25000);
    w.onmessage=e=>{this.inQ=this.inQ.then(()=>w===this.ws&&this.got(w,e.data)).catch(x=>{if(w===this.ws){console.warn(x);this.retry("off")}})};
    w.onclose=e=>{if(w!==this.ws)return;this.cut();if(e.code===4403){this.gone=true;this.F=null;this.con("gone");if(this.tv.fresh)unpaired();return}this.retry(navigator.onLine===false?"net":"off")}}
  retry(k){this.cut();this.con(k);this.again=setTimeout(()=>this.open(),this.wait*1000);this.wait=Math.min(30,this.wait*2)}
  async got(w,d){
    if(typeof d==="string"){if(d==="pong")return;const o=JSON.parse(d);if(o.t!=="tv")return;
      this.up=false;this.ch=null;
      if(!o.on){this.fail(new TypeError("lost"));this.con("off");return}
      const h=hello(this.tv.dev);this.np=h.np;w.send(h.frame);return}
    const f=new Uint8Array(d);
    if(!this.ch){const c=await accept(this.tv.key,this.tv.dev,this.np,f);if(!c)throw new Error("tv");this.ch=c;this.wait=2;this.up=true;this.con("on");ready(this).catch(()=>{});return}
    const [j,b]=unpack(await this.ch.open(f));
    if(j.e){this.refresh();return}
    const k=this.jobs.get(j.i);if(k){this.jobs.delete(j.i);k.ok([j,b])}}
  // mã hóa và gửi lần lượt: số thứ tự phải đúng thứ tự tới nơi
  ask(o,blob,ms=25000){return new Promise((ok,no)=>{if(!this.up)return no(new TypeError("lost"));const i=++this.seq,c=this.ch,w=this.ws,z=setTimeout(()=>{this.jobs.delete(i);no(new TypeError("lost"));if(w===this.ws)this.open()},ms);
    this.jobs.set(i,{ok:x=>{clearTimeout(z);ok(x)},no:x=>{clearTimeout(z);no(x)}});
    this.outQ=this.outQ.then(async()=>{const f=await c.seal(pack({...o,i},blob));if(w===this.ws&&c===this.ch)w.send(f)}).catch(()=>{})})}
  /** Gọi phần Gia đình của TV này, nhớ trạng thái mới. */
  async call(m,p,body){
    const [path,q]=p.split("?"),o={m,p:path,q:Object.fromEntries(new URLSearchParams(q||"")),k:this.tv.fk||""};let blob;
    if(body instanceof Blob)blob=new Uint8Array(await body.arrayBuffer());else if(body)o.b=JSON.parse(body);
    const [j]=await this.ask(o,blob);
    if(j.s!==200)throw Object.assign(new Error(j.b&&j.b.error),{code:j.s});
    if(j.b.key){this.tv.fk=j.b.key;await keep(this.tv)}
    this.F=j.b;bar();if(this===cur){F=j.b;faShow();devShow();view()}
    return j.b}
  async refresh(){if(this.busy||!this.up)return;this.busy=true;try{await this.call("GET","/api/family")}catch(e){}finally{this.busy=false}}
}
function con(k){$("dot").className="dot"+(k==="on"?" on":k==="wait"?"":" off");$("con").textContent=t("c_"+k);$("con").dataset.k=k;const h=t("c_"+k+"H");$("conH").hidden=!h;$("conH").textContent=h||"";$("body").inert=k!=="on";$("body").style.opacity=k==="on"?"":.55}
const asking=c=>c.up&&c.F&&c.F.ask&&c.F.ask.state==="wait";
/** Hàng nút chọn TV, luôn hiện ở đầu trang. */
function bar(){
  const l=[...conns.values()],s=JSON.stringify([l.map(c=>[c.tv.room,c.tv.name,c.k,!!asking(c)]),cur&&cur.tv.room,L]);
  many();$("tvs").hidden=!l.length||$("app").hidden;if($("tvs").dataset.s===s)return;$("tvs").dataset.s=s;
  const had=$("tvs").contains(document.activeElement);
  $("tvs").replaceChildren(...l.map(c=>{const b=el("button",{type:"button",title:t("c_"+c.k),onclick:()=>pick(c.tv.room)},el("span",{className:"dot"+(asking(c)?" ask":c.k==="on"?" on":"")}),el("span",{className:"nm",textContent:c.tv.name||"TV"}),...(asking(c)?[el("small",{textContent:t("asks")})]:c.k==="off"||c.k==="gone"?[el("small",{textContent:t(c.k==="off"?"isOff":"isGone")})]:[]));
    b.setAttribute("aria-pressed",c===cur);return b}));
  if(had)$("tvs").querySelector("[aria-pressed=true]")?.focus();
  $("tvs").querySelector("[aria-pressed=true]")?.scrollIntoView({block:"nearest",inline:"nearest"})}
/** Phần chỉ có nghĩa khi ghép từ hai TV trở lên. */
function many(){const l=[...conns.values()];$("allB").hidden=$("lkAll").hidden=$("pwAll").hidden=l.length<2;const on=l.filter(c=>c.up&&c.F&&c.F.ok&&c.F.timeOn);$("lkAll").dataset.un=on.length&&on.every(c=>c.F.reason)?1:"";$("lkAll").className=$("lkAll").dataset.un?"":"x";$("lkAll").textContent=t($("lkAll").dataset.un?"unAll":"lkAll")}

async function ready(c){
  if(c.tv.fresh){ // vừa quét mã: xin khoá riêng thay cho khoá trong mã QR
    const [j]=await c.ask({m:"PAIR",name:devName(),lang:L});if(j.s!==200)throw new Error(j.b&&j.b.error);
    const n={room:c.tv.room,dev:unb64(j.b.dev),key:await importKey(unb64(j.b.key)),name:j.b.name||c.tv.name,fk:"",at:Date.now()};
    await keep(n);c.cut();conns.get(n.room)?.cut();conns.set(n.room,new Conn(n));say(t("pairOk"));await pick(n.room);cur.open();return}
  await c.refresh();subAgain(c);if(c===cur&&frame&&frame.contentWindow.tvLoaded&&!frame.contentWindow.tvLoaded()){unframe();view()}}
const devName=()=>{const u=navigator.userAgent;return /iPhone/.test(u)?"iPhone":/iPad/.test(u)||(/Mac/.test(u)&&navigator.maxTouchPoints>1)?"iPad":(/Android[^;]*; ([^;)]+)/.exec(u)||[])[1]?.replace(/ Build.*/,"").replace(/^K$/,"Android")||(/Windows/.test(u)?"Windows":/Mac/.test(u)?"Mac":"Web")};

// ── danh sách TV ──
function form(show,msg){$("none").hidden=!show;$("app").hidden=show;$("pBack").hidden=!conns.size;$("pe").textContent=msg||"";bar()}
function unpaired(){cur=null;pick();form(true,t("pairOld"))}
async function load(){for(const x of (await all()).sort((a,b)=>(a.at||0)-(b.at||0)))if(!conns.has(x.room)){const c=new Conn(x);conns.set(x.room,c);c.open()}}
async function pick(room){const o=cur;if(o&&o.tv.fresh)o.cut();cur=conns.get(room)||conns.get(store("tvLast"))||conns.values().next().value||null;tv=cur&&cur.tv;
  if(!cur){F=null;form(true);return}
  store("tvLast",tv.room);form(false);if(cur!==o){F=cur.F;ftKey="";$("ftErr").textContent=$("ftPin").value=$("ftNew").value="";con(cur.k);if(F)faShow();devShow();view()}}
async function pair(link){const p=parseLink(link);if(!p)return form(true,t("pairBad"));
  let key;try{await db;key=await importKey(p.key)}catch(e){return form(true,t("pairOldBr"))}
  cur=new Conn({room:p.room,dev:p.dev,key,name:p.name,fresh:true});tv=cur.tv;F=null;form(false);view();cur.open()}

// ── tùy chỉnh TV: trang của app TV (setup.html) chạy trong khung, mọi lời gọi đi qua kênh mã hóa của đúng TV đó ──
const FAR=40e6,PART=480e3;
let tab="fam",frame=null;
window.tvNet=room=>{const c=conns.get(room);if(!c)return null;
  const go=async(m,p,x={},blob,ms)=>{const [path,q]=p.split("?");const [j,b]=await c.ask({m,p:path,q:{...Object.fromEntries(new URLSearchParams(q||"")),...x.q},k:c.tv.fk||"",...(x.b?{b:x.b}:{})},blob,ms);
    if(j.s===403&&j.b&&j.b.error==="family")c.refresh();   // mã của bố mẹ vừa đổi
    return {ok:j.s===200,status:j.s,json:async()=>j.b,data:b}};
  const err=r=>new Error(({507:t("e_disk"),415:t("e_type"),413:t("farBig")})[r.status]||"");
  return {lang:L,say,
    fetch:async(p,o={})=>go(o.method||"GET",p,{b:o.body?JSON.parse(o.body):null},undefined,/sync/.test(p)?90000:25000),
    pic:async p=>{const r=await go("GET",p);if(!r.ok)throw err(r);return URL.createObjectURL(new Blob([r.data]))},
    // tệp gửi từng khúc nhỏ: mạng yếu vẫn qua, và tin nhắn khác vẫn chen vào được
    put:async(p,f,on)=>{if(f.size>FAR)throw new Error(t("farBig"));const n=f.size;
      for(let o=0;o<n;o+=PART){const r=await go("PUT",p,{q:{o:""+o,n:""+n}},new Uint8Array(await f.slice(o,o+PART).arrayBuffer()),90000);if(!r.ok)throw err(r);if(on)on(Math.min(1,(o+PART)/n))}}}};
/** Đóng khung; sửa chưa kịp gửi thì gửi nốt. */
async function unframe(){const f=frame;if(!f)return;frame=null;f.hidden=true;try{await f.contentWindow.tvFlush?.()}catch(e){console.warn(e)}f.remove()}
function view(){
  const set=tab==="set";$("tabF").setAttribute("aria-selected",!set);$("tabS").setAttribute("aria-selected",set);
  $("tabs").hidden=!F;$("famAll").hidden=!F||set;$("dev").hidden=set;$("setAll").hidden=!F||!set;
  // chưa nhập mã thì TV không nói gì về phần từ xa
  const lock=F&&!F.ok,old=F&&F.ok&&!(F.remote&&F.remote.setup);$("setOld").hidden=!old;$("setLock").hidden=!lock;
  if(!F||!set||old||lock){unframe();return}
  if(frame&&frame.name===tv.room)return;
  unframe();const f=frame=el("iframe",{name:tv.room,title:t("tabS"),src:"/tv/setup"});
  f.onload=()=>{const d=f.contentDocument;if(d)new ResizeObserver(()=>{f.style.height=d.documentElement.offsetHeight+"px"}).observe(d.documentElement)};
  $("setBox").append(f)}
$("tabF").onclick=()=>{tab="fam";view()};$("tabS").onclick=()=>{tab="set";view()};
$("setF").onsubmit=async e=>{e.preventDefault();const p=$("setP").value;$("setP").value=$("setE").textContent="";try{await cur.call("POST","/api/family",JSON.stringify({op:"login",pin:p}))}catch(x){$("setE").textContent=x instanceof TypeError?t("lost"):t(x.code===429?"ftWait":"ftBad")}};


// ── thông báo ──
const canPush="serviceWorker" in navigator&&"PushManager" in window&&"Notification" in window,ios=/iPhone|iPad/.test(navigator.userAgent)||(/Mac/.test(navigator.userAgent)&&navigator.maxTouchPoints>1);
// mỗi TV một khoá gửi thông báo riêng nên cần một đăng ký riêng
const sw=async tv=>{const r=await navigator.serviceWorker.register("/tv/sw.js",{scope:"/tv/n/"+tv.room.slice(0,16)+"/"});for(let i=0;i<50&&!r.active;i++)await new Promise(a=>setTimeout(a,100));return r};
async function sub(c){const r=await sw(c.tv),k=unb64(c.F.remote.vapid);let s=await r.pushManager.getSubscription();
  if(s&&b64(new Uint8Array(s.options.applicationServerKey||[]))!==b64(k)){await s.unsubscribe();s=null}
  s=s||await r.pushManager.subscribe({userVisibleOnly:true,applicationServerKey:k});const j=s.toJSON();
  await c.call("POST","/api/family",JSON.stringify({op:"push",endpoint:j.endpoint,p256dh:j.keys.p256dh,auth:j.keys.auth,lang:L}));c.tv.push=true;await keep(c.tv);nfShow()}
async function subAgain(c){if(canPush&&c.tv.push&&c.F&&c.F.remote&&Notification.permission==="granted")try{await sub(c)}catch(e){console.warn(e)}else nfShow()}
function nfShow(){const on=canPush&&tv&&tv.push&&Notification.permission==="granted";$("nf").hidden=on||!canPush;$("nfH").textContent=on?t("nfOn"):canPush?Notification.permission==="denied"?t("nfNo"):"":ios?t("nfIos"):"";$("nfB").hidden=!F||!F.ok||!F.remote}
$("nf").onclick=async()=>{try{if(await Notification.requestPermission()!=="granted")return nfShow();await sub(cur)}catch(e){say(t("nfErr")+e.message,1)}};

// ── Gia đình ──
let faPic=null,ftKey="";
const why=e=>e instanceof TypeError?t("isOff"):t({415:"e_type",413:"e_big"}[e.code]||"e_"+e.message)||e.message;
async function fa(m,p,body,quiet){try{return await cur.call(m,p,body)}catch(e){if(!quiet)say(e instanceof TypeError?t("lost"):e.message==="family"?t("needPin"):t({415:"e_type",413:"e_big"}[e.code]||"e_"+e.message)||t("err")+e.message,1);throw e}}
/** Làm một việc trên nhiều TV cùng lúc; báo TV nào chưa được và vì sao. */
async function each(l,f,done){const bad=[];await Promise.all(l.map(c=>f(c).catch(e=>bad.push((c.tv.name||"TV")+" ("+(e.message==="family"?t("needPin"):why(e)).replace(/\.$/,"")+")"))));
  if(bad.length)say((bad.length<l.length?done(l.length-bad.length)+". ":"")+t("notYet")+bad.join(", "),1);else say(done(l.length));return bad.length<l.length}
const pics=new Map();
function photo(id){const i=el("img",{alt:"",style:"max-width:100%;max-height:140px;border-radius:8px"}),k=tv.room+id;
  if(!pics.has(k))pics.set(k,cur.ask({m:"GET",p:"/api/family/photo",q:{id:""+id}}).then(([j,b])=>j.s===200?URL.createObjectURL(new Blob([b],{type:"image/jpeg"})):""));
  pics.get(k).then(u=>{if(u)i.src=u}).catch(()=>pics.delete(k));return i}
setInterval(()=>{if(!document.hidden)conns.forEach(c=>c.refresh())},20000);
const ago=x=>new Date(x).toLocaleString([],{day:"2-digit",month:"2-digit",hour:"2-digit",minute:"2-digit"});
function devShow(){const r=F&&F.ok&&F.remote;$("devL").replaceChildren(...(r?r.devs.map(d=>el("div",{className:"app"},el("label",{},d.name+(d.me?" ("+t("me")+")":""),el("span",{className:"hint",style:"margin-left:8px",textContent:d.at?t("lastS")+ago(d.at):t("never")})),...(d.me?[]:[el("button",{type:"button",className:"x",textContent:t("del"),onclick:()=>{if(confirm(t("devA")))famGo(()=>fop("devDel",{id:d.id}))}})]))):[]));
  $("inv").hidden=!r;nfShow()}
$("inv").onclick=()=>famGo(async()=>{const l=(await fop("invite")).link;if(!l)return;if(navigator.share)try{return await navigator.share({title:t("invT"),url:l})}catch(e){if(e.name==="AbortError")return}
  try{await navigator.clipboard.writeText(l);say(t("invOk"))}catch(e){prompt(t("invT"),l)}});
$("more").onclick=()=>{form(true);scrollTo(0,0)};
$("pBack").onclick=()=>{form(false);pick(cur&&!tv.fresh?tv.room:undefined)};
$("fgt").onclick=async()=>{if(!confirm(t("fgtA")))return;const c=cur,x=c.tv.room;try{if(c.up)await Promise.race([c.ask({m:"BYE"}),new Promise(a=>setTimeout(a,2000))])}catch(e){}
  try{const g=await navigator.serviceWorker?.getRegistration("/tv/n/"+x.slice(0,16)+"/");await g?.unregister()}catch(e){}c.cut();conns.delete(x);await drop(x);pick()};
$("lkAll").onclick=()=>famGo(async()=>{const un=$("lkAll").dataset.un;if(!un&&!confirm(t("lkAsk")))return;
  // chưa bật đếm giờ thì TV đó không khóa được: vẫn gọi để báo rõ lý do
  const l=[...conns.values()].filter(c=>un?c.up&&c.F&&c.F.reason:!(c.F&&c.F.reason));await each(l,c=>c.call("POST","/api/family",JSON.stringify({op:un?"unlock":"lock"})),n=>t(un?"unDone":"lkDone")+n+" TV")});
$("pf").onsubmit=e=>{e.preventDefault();pair($("pl").value);$("pl").value=""};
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
  pwDraw();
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
// ── bật, tắt TV ──
const pwAt=x=>new Date(x).toLocaleString(L,{weekday:"short",day:"2-digit",month:"2-digit",hour:"2-digit",minute:"2-digit"});
const pwList=()=>[...$("pwL").children].map(e=>e.r),pwSave=async()=>{await fop("plan",{plan:{list:pwList()}})};
function pwRow(r){const s=t(r.on?"pwR1":"pwR0"),d=[...t("pwD")].map((n,i)=>{const k=""+(i+1),b=el("button",{type:"button",textContent:n,style:"padding:0;min-width:0",onclick:()=>{const v=r.days.includes(k)?r.days.replace(k,""):[...r.days+k].sort().join("");if(!v)return;r.days=v;set();famGo(pwSave)}}),set=()=>{const on=r.days.includes(k);b.setAttribute("aria-pressed",on);b.className=on?"p":""};set();return b});
  const e=el("div",{className:"n"},el("div",{className:"row",style:"margin:0;align-items:center"},el("b",{textContent:s}),el("input",{type:"time",value:r.at,ariaLabel:s,style:"width:auto;flex:1",onchange:x=>{if(x.target.value){r.at=x.target.value;famGo(pwSave)}}}),el("button",{type:"button",className:"x",textContent:t("del"),onclick:()=>{e.remove();famGo(pwSave)}})),el("div",{style:"display:grid;grid-template-columns:repeat(7,1fr);gap:4px;margin-top:8px"},...d));e.r=r;return e}
function pwDraw(){const p=F.power;$("pw").hidden=!p&&F.ok;$("pwNeed").hidden=F.ok;$("pwB").hidden=!p;$("pwS").textContent=p?t(p.awake?"pwIsOn":"pwIsOff"):"";if(!p)return;
  $("pwAdm").hidden=F.admin;$("pwOff").disabled=!F.admin;$("pwSlS").textContent=p.sleep?t("pwSlL")+dur(p.sleep+59):t("pwSlN");
  const k=L+!!p.sleep;if($("pwSl").dataset.k!==k){$("pwSl").dataset.k=k;$("pwSl").replaceChildren(...[15,30,60,90].map(m=>el("button",{type:"button",textContent:dur(m*60),onclick:()=>famGo(()=>fop("sleep",{min:m}))})),...(p.sleep?[el("button",{type:"button",className:"x",textContent:t("pwX"),onclick:()=>famGo(()=>fop("sleep",{min:0}))})]:[]))}
  chk("pwPl",p.plan.on);$("pwPlB").hidden=!p.plan.on;chk("pwShow",p.plan.show);
  const s=L+tv.room+JSON.stringify(p.plan.list);if($("pwL").dataset.s!==s&&!$("pwL").contains(document.activeElement)){$("pwL").dataset.s=s;$("pwL").replaceChildren(...p.plan.list.map(r=>pwRow({...r})))}
  $("pwNext").textContent=p.next?t(p.next.on?"pwN1":"pwN0")+pwAt(p.next.at):"";
  const l=p.last,m=l?(l.at-l.due)/1000:0;$("pwLast").textContent=!l?"":!l.ok?t("pwL3")+pwAt(l.due):m>=60?t("pwL2")+dur(m)+", "+pwAt(l.due):t("pwL1")+pwAt(l.due)}
const pwAdd=(on,at)=>async()=>{const l=pwList();while(l.some(r=>r.on===on&&r.at===at)){const m=(+at.slice(0,2)*60+ +at.slice(3)+30)%1440;at=(""+Math.floor(m/60)).padStart(2,"0")+":"+(""+m%60).padStart(2,"0")}$("pwL").append(pwRow({on,at,days:"1234567"}));await pwSave()};
FA("pwOn",async()=>{await fop("screen",{on:true});say(t("pwOnW"))});FA("pwOff",()=>fop("screen",{on:false}));FA("pwA1",pwAdd(true,"06:30"));FA("pwA0",pwAdd(false,"22:00"));
FA("pwPl",()=>fop("plan",{plan:{on:$("pwPl").checked}}),"onchange");FA("pwShow",()=>fop("plan",{plan:{show:$("pwShow").checked}}),"onchange");
$("pwAll").onclick=()=>famGo(async()=>{if(!confirm(t("pwAllQ")))return;await each([...conns.values()],c=>c.call("POST","/api/family",JSON.stringify({op:"screen",on:false})),n=>t("pwAllD")+n+" TV")});
FA("faMsg",()=>fop("msg",{on:$("faMsg").checked}),"onchange");FA("faAfter",async()=>faShow(),"onchange");FA("faClr",()=>fop("clear"));
$("faFrom").onchange=()=>store("faFrom",$("faFrom").value);$("faCam").onclick=()=>$("faCamF").click();$("faPick").onclick=()=>$("faPicF").click();
const faSet=b=>{faPic=b;if($("faImg").src)URL.revokeObjectURL($("faImg").src);$("faImg").hidden=$("faNoPic").hidden=!b;if(b)$("faImg").src=URL.createObjectURL(b);else $("faImg").removeAttribute("src")};
$("faNoPic").onclick=()=>faSet(null);
// thu nhỏ ngay trên điện thoại: gửi nhanh, và ảnh HEIC đổi sang JPEG cho TV đọc được
["faCamF","faPicF"].forEach(i=>$(i).onchange=async e=>{const f=e.target.files[0];e.target.value="";if(!f)return;const u=URL.createObjectURL(f);
  try{const m=new Image();await new Promise((a,b)=>{m.onload=a;m.onerror=b;m.src=u});const k=Math.min(1,1600/Math.max(m.naturalWidth,m.naturalHeight)),c=el("canvas",{width:Math.round(m.naturalWidth*k),height:Math.round(m.naturalHeight*k)});const x=c.getContext("2d");x.fillStyle="#fff";x.fillRect(0,0,c.width,c.height);x.drawImage(m,0,0,c.width,c.height);
    let q=.85,b;do{b=await new Promise(a=>c.toBlob(a,"image/jpeg",q));q-=.12}while(b.size>MAX_PIC&&q>.2);if(b.size>MAX_PIC)return say(t("e_big"),1);faSet(b)}catch(_){say(t("e_type"),1)}finally{URL.revokeObjectURL(u)}});
FA("faGo",async()=>{const x=$("faText").value.trim();if(!x&&!faPic)return say(t("faEmpty"),1);$("faGo").disabled=true;
  try{const u="/api/family/msg?"+new URLSearchParams({from:$("faFrom").value,text:x,sec:$("faSec").value,after:$("faAfter").value,important:$("faImp").checked?1:""});
    if($("faAll").checked&&conns.size>1){if(!await each([...conns.values()],c=>c.call("POST",u,faPic||undefined),n=>t("sentN")+n+" TV"))return}else{await fa("POST",u,faPic||undefined);say(t("faSent"))}
    $("faText").value="";faSet(null)}finally{$("faGo").disabled=false}});
FA("ftForm",async()=>{$("ftErr").textContent="";const p=$("ftPin").value;$("ftPin").value="";try{await fa("POST","/api/family",JSON.stringify({op:"login",pin:p}),true)}catch(e){$("ftErr").textContent=t(e.code===429?"ftWait":"ftBad")}},"onsubmit");
FA("ftPf",async()=>{const p=$("ftNew").value;if(!/^\d{4}$/.test(p))return say(t("ftPinE"),1);$("ftNew").value="";await fop("pin",{pin:p});say(t("saved"))},"onsubmit");
FA("ftOn",()=>fop("time",{on:$("ftOn").checked}),"onchange");FA("ft15",()=>fop("grant",{min:15}));FA("ft30",()=>fop("grant",{min:30}));FA("ftPar",()=>fop("parent",{min:F.parent?0:120}));FA("ftLk",()=>fop(F.reason?"unlock":"lock"));
FA("ftYes",()=>fop("answer",{yes:true}));FA("ftNo",()=>fop("answer",{yes:false}));FA("ftTest",()=>fop("test"));FA("ftReset",()=>fop("reset"));
[["ftWork","workMin",1],["ftRest","restMin",1],["ftEvery","breakEvery",1],["ftOff","offAfter",1],["ftAsks","asks",1],["ftFrom","bedFrom"],["ftTo","bedTo"],["ftText","lockText"],["ftChores","chores"]].forEach(([i,k,n])=>FA(i,()=>fop("rules",{rules:{[k]:n?+$(i).value||0:$(i).value}}),"onchange"));
[["ftBed","bed"],["ftGuard","guard"]].forEach(([i,k])=>FA(i,()=>fop("rules",{rules:{[k]:$(i).checked}}),"onchange"));
function words(){document.documentElement.lang=L;$("lang").textContent=L==="vi"?"EN":"VI";document.querySelectorAll("[data-t]").forEach(e=>{e.textContent=t(e.dataset.t)});faWords();if($("con").dataset.k)con($("con").dataset.k);if(F){devShow();unframe().then(view)}$("tvs").dataset.s="";bar()}
$("lang").onclick=()=>{L=L==="vi"?"en":"vi";store("tvLang",L);words()};
document.addEventListener("visibilitychange",()=>{clearTimeout(hid);if(document.hidden)hid=setTimeout(()=>conns.forEach(c=>c.cut()),60000);else conns.forEach(c=>{if(!c.gone){if(!c.ws)c.open();else c.refresh()}})});
addEventListener("online",()=>conns.forEach(c=>{if(!c.gone){c.wait=2;c.open()}}));
addEventListener("hashchange",()=>start());
navigator.serviceWorker?.addEventListener("message",e=>{if(e.data&&conns.has(e.data.tv))pick(e.data.tv)});
async function start(){const h=location.hash,q=new URLSearchParams(location.search).get("tv");
  if(h||q)history.replaceState(null,"","/tv/");   // khoá không nằm lại trong thanh địa chỉ, lịch sử
  try{await load()}catch(e){return form(true,t("pairOldBr"))}
  if(h.length>1)return pair(h);
  pick(q||undefined)}
words();start();
