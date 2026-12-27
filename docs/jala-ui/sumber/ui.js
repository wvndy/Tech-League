/* ================= KOMPONEN ================= */
const go_=(id,l,c)=>'<button class="btn '+(c||"")+'" data-go="'+id+'">'+l+"</button>";
const btn=(d,l,c,x)=>'<button class="btn '+(c||"")+'" data-do="'+d+'"'+(x||"")+">"+l+"</button>";
const chev='<svg class="i chev" viewBox="0 0 24 24" aria-hidden="true">'+IC.chev+"</svg>";
/* baris daftar: satu pola untuk semua peran */
function row(o){
 const act=o.go?' data-go="'+o.go+'"':o.do?' data-do="'+o.do+'"':o.sh?' data-sh="'+o.sh+'"':"", T=act?"button":"div";
 return "<"+T+' class="row"'+act+(o.attr||"")+">"+(o.img?'<img class="th" src="'+IMG[o.img]+'" alt="">':o.ini?'<span class="ava">'+o.ini+"</span>":o.ic?ic(o.ic):"")
 +'<span class="g"><span class="hl">'+o.t+"</span>"+(o.s?'<span class="sub">'+o.s+"</span>":"")+(o.x||"")+"</span>"
 +(o.r?'<span class="r num">'+o.r+"</span>":"")+(act&&!o.nochev?chev:"")+"</"+T+">";
}
const grp=(...r)=>'<div class="grp">'+r.flat().join("")+"</div>";
const kv=(k,v,c)=>'<div class="kv '+(c||"")+'"><span>'+k+"</span><span>"+v+"</span></div>";
const tag=(t,c)=>'<span class="tag '+(c||"")+'">'+t+"</span>";
const hint=(i,t)=>'<p class="hint">'+ic(i)+"<span>"+t+"</span></p>";
const sech=(t,go,l)=>'<div class="sech"><h2 class="t2">'+t+"</h2>"+(go?'<button class="lnk" data-go="'+go+'">'+(l||"Semua")+"</button>":"")+"</div>";
const sw=(k,on,l)=>'<button class="sw" role="switch" aria-checked="'+!!on+'" aria-label="'+l+'" data-do="'+k+'"></button>';
const swrow=(i,t,s,k,on)=>'<div class="row">'+ic(i)+'<span class="g"><span class="hl">'+t+'</span><span class="sub">'+s+"</span></span>"+sw(k,on,t)+"</div>";
const fld=o=>'<div class="fld"><label for="f-'+o.id+'">'+o.l+"</label>"+(o.area?'<textarea id="f-'+o.id+'" rows="3" placeholder="'+(o.ph||"")+'">'+(o.v||"")+"</textarea>"
 :'<input id="f-'+o.id+'" type="'+(o.type||"text")+'" value="'+esc(o.v||"")+'" placeholder="'+(o.ph||"")+'"'+(o.mode?' inputmode="'+o.mode+'"':"")+' autocomplete="off">')+'<span class="err" role="alert">'+(o.e||"Wajib diisi")+"</span></div>";
const val=id=>($("#f-"+id)||{}).value||"";
function check(rules){let ok=true,first=null;rules.forEach(([id,f])=>{const el=$("#f-"+id);if(!el)return;const good=f(el.value.trim());el.closest(".fld").classList.toggle("bad",!good);if(!good){ok=false;first=first||el}});if(first)first.focus();return ok}
const isMail=v=>/^\S+@\S+\.\S+$/.test(v),isHp=v=>v.replace(/\D/g,"").length>=10;
const segm=(o,on,d)=>'<div class="seg" role="tablist">'+o.map(x=>'<button role="tab" aria-selected="'+(x[1]===on)+'" data-do="'+d+":"+x[1]+'">'+x[0]+"</button>").join("")+"</div>";
const chips=(o,on,d,w)=>'<div class="chips '+(w||"")+'">'+o.map(x=>'<button class="chip" aria-pressed="'+(x[1]===on)+'" data-do="'+d+":"+x[1]+'">'+x[0]+"</button>").join("")+"</div>";
const step=(d,v)=>'<span class="step"><button data-do="'+d+':-1" aria-label="Kurangi">'+ic("minus")+"</button><b>"+v+'</b><button data-do="'+d+':1" aria-label="Tambah">'+ic("plus")+"</button></span>";
const wait=l=>'<button class="btn" disabled><span class="spin"></span>'+l+"</button>";

/* Garis Acuan: harga selalu dibaca terhadap satu garis harga Bapanas */
const gpos=(v,b)=>Math.max(3,Math.min(97,50+(v/b-1)*190));
function gparts(v,b){const p=gpos(v,b);return '<i class="tr"></i><i class="sp" style="left:'+Math.min(p,50)+"%;width:"+Math.abs(p-50)+'%"></i><i class="rf" style="left:50%"></i><i class="pt" style="left:'+p+'%"></i>'}
const line=(v,b,l)=>'<div role="img" aria-label="'+rp(v)+", "+vs(v,b)+" "+rp(b)+'"><div class="gl '+(v>b?"over":"")+'">'+gparts(v,b)+'</div><div class="gll num"><span>'+(l||(v>b?"Di atas acuan":"Lebih murah"))+"</span><span>Acuan "+rp(b)+"</span></div></div>";
const mline=(v,b)=>'<span class="gm '+(v>b?"over":"")+'" aria-hidden="true">'+gparts(v,b)+"</span>";

function addCtl(i){const q=cart[i]||0,p=PRODUCTS[i];
 return q?'<span class="step"><button data-do="cart:'+i+':-1" aria-label="Kurangi '+p.n+'">'+ic("minus")+'</button><b class="num">'+qt(i,q)+'</b><button data-do="cart:'+i+':1" aria-label="Tambah '+p.n+'">'+ic("plus")+"</button></span>"
 :'<button class="plus" data-do="cart:'+i+':1" aria-label="Tambah '+p.n+" dari "+p.seller+' ke keranjang">'+ic("plus")+"</button>"}
const tile=i=>{const p=PRODUCTS[i];return '<div class="pt-c '+(cart[i]?"incart":"")+'" data-tile="'+i+'"><button class="open" data-go="detail-produk:'+i+'"><img src="'+IMG[p.img]+'" alt="'+p.n+'" loading="lazy"><span class="nm">'+p.n+'</span><span class="pr num">'+rp(price(i))+"<small>"+p.u+"</small></span>"+mline(price(i),p.bv)+'<span class="vh">'+vs(price(i),p.bv)+'</span><span class="foot">'+p.seller+'</span><span class="foot">'+p.f+'</span></button><span class="addw">'+addCtl(i)+"</span></div>"};
const shelf=a=>'<div class="shelf">'+a.map(tile).join("")+"</div>";
const timeline=a=>'<ul class="tl">'+a.map(x=>'<li class="'+x[2]+'"><b>'+x[0]+"</b><span>"+x[1]+"</span></li>").join("")+"</ul>";
const cols=(v,l,hi)=>'<div class="cols" role="img" aria-label="Grafik batang '+l.join(", ")+'">'+v.map((x,k)=>'<div class="'+(k===hi?"hi":"")+'"><i style="height:'+Math.round(x/Math.max(...v)*92)+'px"></i>'+l[k]+"</div>").join("")+"</div>";
const facts=a=>'<div class="facts">'+a.map(x=>"<div><b>"+x[0]+'</b><span class="foot">'+x[1]+"</span></div>").join("")+"</div>";
const state=(i,t,s,b)=>'<div class="state">'+ic(i)+'<h2 class="t2">'+t+'</h2><p class="sub">'+s+"</p>"+(b||"")+"</div>";
/* gerbang persetujuan: apa yang terjadi, apa yang tidak */
const gate=(yes,no)=>'<div class="gate"><div class="gh">Setelah kamu setuju</div><ul>'+yes.map(x=>"<li>"+ic("check")+"<span>"+x+"</span></li>").join("")+'</ul><div class="no"><div class="gh2">Agen tidak akan</div><ul>'+no.map(x=>"<li>"+ic("close")+"<span>"+x+"</span></li>").join("")+"</ul></div></div>";

/* jejak kerja agen: [kalimat, alat, hasil, perlu perhatian] */
const runs={};
const stepsHtml=(st,at)=>'<ol class="runs">'+st.map((s,k)=>{const c=k<at?(s[3]?"flag":"ok"):k===at?"now":"wait";return '<li class="'+c+'"><span class="mk">'+(k<at?(s[3]?"<b style='font-size:14px'>!</b>":ic("check")):k===at?'<span class="spin"></span>':"")+"</span><span>"+s[0]+(k<at?'<span class="res">'+s[2]+"</span>":"")+"<code>"+s[1]+"</code></span></li>"}).join("")+"</ol>";
const runBox=(k,st)=>'<div id="run-'+k+'" aria-live="polite">'+stepsHtml(st,runs[k]?runs[k].at:0)+"</div>";
function startRun(k,st,cb){if(runs[k]&&!runs[k].done)return;const r=runs[k]={at:0,done:false};
 const tick=()=>{if(runs[k]!==r)return;r.at++;const el=$("#run-"+k);if(el)el.innerHTML=stepsHtml(st,r.at);if(r.at>=st.length){r.done=true;setTimeout(cb,260)}else setTimeout(tick,520)};setTimeout(tick,520)}

/* ================= OBROLAN AGEN ================= */
const AI_PROD=[{i:0,keys:["kembung"]},{i:5,keys:["tongkol"]},{i:6,keys:["kakap"]},{i:8,keys:["rawit"]},{i:1,keys:["cabai","cabe","lombok"]},{i:2,keys:["beras"]},{i:3,keys:["telur","telor"]},{i:4,keys:["paket sayur","sayur","sayuran"]}];
const ses={},aiDrafts={};let aiDraftSeq=0,lastDraft=null,pend=null,aiBusy=false,rec=null;
const skey=()=>actor==="penjual"?persona:actor;
const cartCount=()=>items().length,cartTotal=()=>sumV(items()),cartSaving=()=>totals(items()).save;
const shipFor=a=>ship(a);
const qtyText=x=>x.i===2?qf(x.q)+" sak ("+qf(x.q*5)+" kg)":qt(x.i,x.q);
const defaultDraft=()=>({id:0,items:[{i:6,q:12},{i:7,q:8},{i:8,q:10}],budget:null,added:false,short:[]});
const draftTotals=d=>{const t=totals(d.items);return{sub:t.sub,hemat:t.save,ongkir:t.on,total:t.total}};
function makeDraft(a,budget){
 const short=[],it=a.map(x=>{const m=PRODUCTS[x.i].stock;if(x.q>m)short.push(PRODUCTS[x.i].n+" tersisa "+qt(x.i,m));return{i:x.i,q:Math.min(x.q,m)}});
 if(kgOf(it)<20&&courier==="kargo")courier="dingin";
 const d={id:++aiDraftSeq,items:it,budget:budget||null,added:false,short};aiDrafts[d.id]=d;return lastDraft=d}
const draftCard=d=>{const t=draftTotals(d);return "<b>Draf pesanan</b>"+d.items.map(x=>kv(PRODUCTS[x.i].n+", "+qtyText(x)+"<br><span class='foot'>"+PRODUCTS[x.i].seller+"</span>",rp(price(x.i)*x.q))).join("")+kv(COUR[courier][0],rp(t.ongkir))+kv("Biaya layanan","Rp2.000")+(d.budget?kv("Budget",rp(d.budget)):"")+kv("Total",rp(t.total),"total")};
function draftReply(d,intro){
 const t=draftTotals(d),over=d.budget&&t.total>d.budget;
 return{r:"ai",steps:[["Membaca kebutuhan","ekstrak_kebutuhan()",d.items.length+" produk, kirim "+delivery],["Mencari di katalog","cari_produk()",sellersOf(d.items).length+" penjual cocok"],["Memeriksa stok","cek_stok()",d.short.length?d.short.join(", "):"Semua cukup",d.short.length],["Memeriksa masa layak","cek_masa_layak()","Layak sampai hari kirim"],["Membandingkan harga","harga_acuan_bapanas()","Hemat "+rp(t.hemat)+" dari acuan"]],
 h:intro+(d.short.length?" "+d.short.join(", ")+", jadi jumlahnya kusesuaikan.":"")+(over?" Totalnya <b>"+rp(t.total)+"</b>, lewat "+rp(t.total-d.budget)+" dari budgetmu.":" Totalnya <b>"+rp(t.total)+"</b>, hemat "+rp(t.hemat)+" dari harga acuan."),
 card:draftCard(d),acts:(over?[["Sesuaikan ke budget","trimdraft",String(d.id),"solid"]]:[]).concat([["Periksa draf","draf",String(d.id),over?"":"solid"]]),
 chips:[d.items.some(x=>x.i===4)?null:["Tambah sayur","tambah sayur 1 paket"],d.items.some(x=>x.i===0)?["Ganti tongkol","ganti ikan kembung jadi tongkol"]:null,["Kirim Kamis siang","Kirim besok siang bisa?"]].filter(Boolean)}}
const productCard=i=>{const p=PRODUCTS[i];return '<div class="mini"><img src="'+IMG[p.img]+'" alt=""><span style="flex:1"><b>'+p.n+'</b><br><span class="num">'+rp(price(i))+p.u+"</span></span></div>"+line(price(i),p.bv)};
function capabilitiesReply(){
 const c={pembeli:["Menyusun pesanan dari kalimatmu","Membagi pesanan ke beberapa penjual saat stok kurang","Membandingkan harga dengan acuan Bapanas","Melacak pesanan dan membuka klaim"],penjual:["Menyusun listing dari foto dan suara","Menilai penawaran terhadap acuan, stok, dan masa layak","Mengingatkan pesanan yang harus dikirim"],koperasi:["Membaca foto catatan panen","Menandai catatan yang ragu","Menyusun draf produk per binaan dan jadwal kumpul"],admin:["Mencari harga, stok, dan pesanan yang janggal","Mengumpulkan bukti tiap kasus","Menyusun daftar tindakan untuk kamu setujui"]}[actor];
 return{r:"ai",h:"Ini yang bisa kukerjakan:<ul>"+c.map(x=>"<li>"+x+"</li>").join("")+"</ul>Keputusan akhir tetap di kamu.",chips:ACTORS[actor].ai.slice()}}
const switchOffer=(t,w)=>({r:"ai",h:w+" Itu tersedia di peran <b>"+ACTORS[t].label+"</b>. Obrolan ini tetap tersimpan.",acts:[["Pindah ke "+ACTORS[t].label,"switch",t,"solid"]],chips:ACTORS[actor].ai.slice()});
const has=(t,w)=>w.some(x=>t.includes(x));
function penjualReply(t){
 const L=LISTDATA[persona],O=offers[persona],M=mine[persona],I=inbox[persona].filter(x=>x.st!=="terkirim");
 if(has(t,["penawaran","tawaran","nawar"])){const s=O.filter(x=>!x.sent),q=s.reduce((a,x)=>a+x.q,0);return{r:"ai",h:s.length?s.length+" penawaran menunggu, total "+q+" kg. Stokmu "+PRODUCTS[O[0].p].stock+" kg, jadi tidak semua terpenuhi. Aku perlu tahu siapa yang didahulukan.":"Semua penawaran hari ini sudah dijawab.",acts:[["Buka penawaran","go","penawaran","solid"]]}}
 if(has(t,["listing","jual","naikkan"]))return{r:"ai",h:"Kirim foto dan ceritakan hasilmu lewat suara. Aku isi jenis, jumlah, dan waktu panennya. Yang belum lengkap akan kutanyakan.",acts:[["Buat listing","go","buat-listing","solid"]]};
 if(has(t,["pesanan","siapkan","kemas","resi"]))return{r:"ai",h:I.length?I.length+" pesanan perlu dikemas sebelum kurir datang 13.00:<ul>"+I.map(x=>"<li>"+x.who+", "+PRODUCTS[x.p].n.toLowerCase()+" "+x.q+" kg</li>").join("")+"</ul>":"Tidak ada pesanan yang menunggu.",acts:[["Lihat pesanan","go","pesanan-masuk","solid"]]};
 if(has(t,["saldo","dompet","tarik","cair"]))return{r:"ai",h:"Saldo yang bisa ditarik <b>"+rp(saldo[persona])+"</b>. Rp486.000 lagi cair setelah pembeli mengonfirmasi barang.",acts:[["Buka dompet","go","dompet","solid"]]};
 if(has(t,["stok"]))return{r:"ai",h:"Stokmu sekarang:<ul>"+M.map(m=>"<li>"+m.n+", "+m.q+" kg, layak "+m.sl+" hari lagi</li>").join("")+"</ul>",acts:[["Lihat produk","go","produk-saya","solid"]]};
 if(has(t,["statistik","penjualan","omzet"]))return{r:"ai",h:"Penjualan bulan ini Rp4.860.000, naik 22% dari November. Pembeli paling ramai pukul 06.00 sampai 09.00.",acts:[["Lihat statistik","go","statistik-penjual","solid"]]};
 if(has(t,["offline","sinyal"]))return{r:"ai",h:offl.length+" draf tersimpan di HP dan menunggu sinyal.",acts:[["Lihat draf","go","draf-offline","solid"]]};
 if(has(t,["cuaca","gelombang","ombak"]))return{r:"ai",h:"Aku belum terhubung ke data cuaca laut. Cek BMKG sebelum berangkat."};
 return null}
function koperasiReply(t){
 const bad=EX.filter(x=>x.ask&&!x.fix);
 if(has(t,["catatan","ekstraksi","periksa","upload","ragu"]))return{r:"ai",h:coop.read?(bad.length?bad.length+" dari 5 baris belum bisa kupastikan. Aku butuh konfirmasimu.":"Semua baris sudah jelas. Draf produk siap diperiksa."):"Dua foto catatan menunggu dibaca. Mulai dari unggah foto.",acts:[coop.read?["Periksa bacaan","go","review-ekstraksi","solid"]:["Buka catatan panen","go","upload-panen","solid"]]};
 if(has(t,["stok","gudang","menipis"]))return{r:"ai",h:"<b>Telur tersisa 30 kg</b>, di bawah batas aman 50 kg. Beras, cabai, dan sayur masih cukup.",acts:[["Stok gudang","go","stok-gudang","solid"]]};
 if(has(t,["verifikasi"])){const m=MEM.filter(x=>!x.ok);return{r:"ai",h:m.length?m.map(x=>x.n).join(", ")+" belum terverifikasi. KTP dan foto kandang sudah terlampir.":"Semua binaan sudah terverifikasi.",acts:[["Buka verifikasi","go","verifikasi-anggota","solid"]]}}
 if(has(t,["jadwal","kumpul","pengiriman","kirim","pesanan"]))return{r:"ai",h:"3 pengambilan besok pagi: Pak Darman 06.30, Bu Lastri 07.10, Pak Umar 07.40. Kurir berangkat 08.30.",acts:[["Lihat jadwal","go","pesanan-binaan","solid"]]};
 if(has(t,["laporan","bagi hasil","penjualan"]))return{r:"ai",h:"Penjualan binaan bulan ini Rp38.400.000. Rp34.900.000 diterima anggota, Rp3.500.000 bagian koperasi.",acts:[["Lihat laporan","go","laporan-koperasi","solid"]]};
 if(has(t,["anggota","binaan"]))return{r:"ai",h:"Koperasi membina 15 petani dan nelayan, "+MEM.filter(x=>x.ok).length+" sudah terverifikasi.",acts:[["Lihat anggota","go","anggota-binaan","solid"]]};
 return null}
function adminReply(t){
 const open=CASES.filter(c=>!c.dir),pl=planActs();
 if(has(t,["tindakan","setujui","persetujuan"]))return{r:"ai",h:execd?"Semua tindakan yang disetujui sudah dijalankan dan tercatat.":pl.length?pl.length+" tindakan siap diperiksa. "+pl.filter(a=>a.risk).length+" di antaranya berisiko dan perlu konfirmasi satu per satu.":"Belum ada tindakan. Beri arahan pada kasus dulu.",acts:[[pl.length?"Buka daftar tindakan":"Buka kasus","go",pl.length?"tindakan-ai":"admin-dashboard","solid"]]};
 if(has(t,["anomali","kasus","janggal"]))return{r:"ai",h:open.length?open.length+" kasus butuh arahanmu:<ul>"+open.map(c=>"<li>"+c.t+"</li>").join("")+"</ul>":"Semua kasus sudah diberi arahan.",acts:[["Buka kasus","go","admin-dashboard","solid"]]};
 if(has(t,["moderasi","spam","konten"]))return{r:"ai",h:"Antrean moderasi: "+Object.values(MOD).flat().length+" laporan. Yang terbanyak soal ajakan transaksi di luar JALA.",acts:[["Buka moderasi","go","moderasi","solid"]]};
 if(has(t,["escrow","transaksi","refund","sengketa"]))return{r:"ai",h:"Rp18.600.000 tertahan di escrow dari 142 pesanan. Satu di antaranya, JLA-1412-8702, sudah 46 jam tanpa resi.",acts:[["Lihat transaksi","go","transaksi","solid"]]};
 if(has(t,["audit","log"]))return{r:"ai",h:"Catatan terakhir: "+audit[0].a+".",acts:[["Buka audit log","go","audit-log","solid"]]};
 if(has(t,["laporan"]))return{r:"ai",h:"Transaksi bulan ini Rp412.000.000, naik 19% dari November.",acts:[["Lihat laporan","go","laporan-admin","solid"]]};
 return null}
function agentReply(raw){
 const t=normAi(raw);
 if(actor==="pembeli"){
  if(t.includes("jumat"))delivery="Jumat 18 Des, 07.00 sampai 09.00";
  if(pend){const p=pend;
   if(has(t,["dua penjual","ya","boleh","bersedia"])){pend=null;const need=p.q-12,it=[{i:6,q:12},{i:7,q:Math.min(14,need)}].concat(p.rest);courier=kgOf(it)>=20?"kargo":"dingin";const d=makeDraft(it);return draftReply(d,"Kakap kubagi: 12 kg dari H. Bahar dan "+Math.min(14,need)+" kg dari Pak Samsul."+(need>14?" Jumlah itu batas stok hari ini.":""))}
   if(has(t,["cukup","12 kg","satu penjual"])){pend=null;return draftReply(makeDraft([{i:6,q:12}].concat(p.rest)),"Kakap 12 kg dari H. Bahar saja.")}
   if(has(t,["tongkol"])){pend=null;return draftReply(makeDraft([{i:6,q:12},{i:5,q:Math.min(18,p.q-12)}].concat(p.rest)),"Kekurangannya kuisi tongkol.")}
  }
  const it=parseItems(t).items,k=it.find(x=>x.i===6);
  if(k&&k.q>12){pend={q:k.q,rest:it.filter(x=>x.i!==6).map(x=>({i:x.i,q:x.q}))};draftQ=null;
   return{r:"ai",steps:[["Membaca kebutuhan","ekstrak_kebutuhan()",it.map(x=>PRODUCTS[x.i].n+" "+qt(x.i,x.q)).join(", ")+", "+delivery.split(",")[0]],["Mencari di katalog","cari_produk()","2 penjual kakap"+(pend.rest.length?", "+pend.rest.length+" produk lain":"")],["Memeriksa stok","cek_stok()","H. Bahar 12 kg, Pak Samsul 14 kg",1],["Memeriksa masa layak","cek_masa_layak()","Kakap layak sampai Jumat 18 Des"],["Membandingkan harga","harga_acuan_bapanas()","Keduanya di bawah acuan"]],
    h:"Tidak ada satu penjual yang punya "+qf(k.q)+" kg kakap. Bersedia membeli dari dua penjual?",chips:[["Ya, dari dua penjual","Ya, dari dua penjual"],["Cukup 12 kg","Cukup 12 kg dari H. Bahar"],["Sisanya tongkol","Isi sisanya dengan tongkol"]]}}
 }
 return aiReply(raw)}
const greet=()=>({r:"ai",h:{pembeli:"Tulis kebutuhanmu dengan bahasa sehari-hari. Aku cari penjual, cek stok dan harga, lalu susun drafnya. Kamu yang menyetujui dan membayar.",penjual:"Aku bisa menilai penawaran, menyusun listing, dan mengingatkan pengiriman. Kamu yang memutuskan.",koperasi:"Aku membaca catatan panen, menyusun draf produk, dan mengatur jadwal kumpul binaanmu.",admin:"Aku memantau harga, stok, dan pengiriman. Setiap tindakan menunggu persetujuanmu."}[actor]});
const sess=()=>ses[skey()]||(ses[skey()]={m:[greet()],c:ACTORS[actor].ai.slice()});
const actsHtml=(a,k)=>a&&a.length?'<div class="acts">'+a.map(x=>'<button class="act '+(x[3]||"")+'" data-act="'+x[1]+'" data-arg="'+esc(x[2]||"")+'">'+x[0]+"</button>").join("")+"</div>":"";
const msgHtml=m=>m.r==="me"?'<div class="msg me">'+esc(m.h)+"</div>":'<div class="msg">'+(m.steps?stepsHtml(m.steps,m.at===undefined?99:m.at):"")+(m.busy?m.steps?"":'<span class="dots" aria-label="Agen bekerja"><i></i><i></i><i></i></span>':m.h+(m.card?'<div class="card">'+m.card+"</div>":"")+actsHtml(m.acts))+"</div>";
function drawChat(top){const th=$("#thread");if(!th)return;const s=sess();th.innerHTML=s.m.map(msgHtml).join("");const fresh=s.m.length<2;if(fresh)th.innerHTML+='<div style="margin-top:20px">'+s.c.map(c=>'<button class="opt" data-say="'+esc(c[1])+'"><span class="hl" style="flex:1">'+esc(c[1])+"</span>"+chev+"</button>").join("")+"</div>";$("#cchips").innerHTML=fresh?"":s.c.map(c=>'<button class="chip" data-say="'+esc(c[1])+'">'+esc(c[0])+"</button>").join("");const sc=$("#scroll");sc.scrollTop=top?0:sc.scrollHeight}
function say(text){
 const v=String(text||"").trim();if(!v||aiBusy)return;const s=sess();aiBusy=true;s.m.push({r:"me",h:v});s.c=[];
 const r=agentReply(v),m=Object.assign({},r,{busy:true});if(r.steps)m.at=0;s.m.push(m);drawChat();
 const end=()=>{m.busy=false;s.c=r.chips||ACTORS[actor].ai.slice();aiBusy=false;drawChat()};
 if(!r.steps)return setTimeout(end,600);
 const tick=()=>{m.at++;drawChat();m.at>=r.steps.length?setTimeout(end,300):setTimeout(tick,480)};setTimeout(tick,480)}
function aiSay(h,acts,ch){const s=sess();s.m.push({r:"ai",h,acts});if(ch)s.c=ch;drawChat()}
const ACT={
 go:a=>go(a),send:a=>say(a),toast:a=>toast(a),switch:a=>{actor=a;stack=[];go(ACTORS[a].home)},
 draf:a=>{lastDraft=aiDrafts[a]||lastDraft;go("ai-draf")},
 trimdraft:a=>{const d=aiDrafts[a]||lastDraft;const n=trimDraftToBudget(d),r=draftReply(n,"Jumlahnya kukurangi supaya muat di "+rp(d.budget)+".");delete r.steps;sess().m.push(r);drawChat()},
 reminder:a=>{alertOn=true;toast("Pengingat harga "+PRODUCTS[a].n+" aktif")}
};
