/* ================= SHEET ================= */
const FAQ=["Setelah pembeli mengonfirmasi barang diterima. Jika tidak ada konfirmasi dalam 2 hari setelah tiba, admin memeriksa pesanan itu.","Foto barang dalam 2 jam setelah tiba, lalu buka klaim dari halaman pesanan. Pilih ganti barang atau uang kembali.","Panel Harga Pangan milik Badan Pangan Nasional. JALA mengambilnya tiap pagi. Penjual tidak bisa mengubahnya.","Tidak. Agen menyusun draf dan memeriksa data. Membayar, menerbitkan produk, dan menjawab penawaran selalu menunggu persetujuanmu."];
const pick=(o,on,d)=>grp(o.map(x=>'<button class="row" role="radio" aria-checked="'+(x[1]===on)+'" data-do="'+d+":"+x[1]+'"><span class="g"><span class="hl">'+x[0]+"</span>"+(x[2]?'<span class="sub">'+x[2]+"</span>":"")+'</span><span class="radio">'+ic("check")+"</span></button>"));
const gap=' style="margin-top:14px"';
const SH={
 sort:()=>["Urutkan",pick(SORT,sortBy,"sort")],
 kurir:()=>{const a=cur==="ai-draf"&&lastDraft?lastDraft.items:items(),kg=kgOf(a);return["Pilih pengiriman",grp(Object.entries(COUR).map(([k,c])=>{const cold=k==="reguler"&&needCold(a),no=cold||k==="kargo"&&kg<20;return '<button class="row" role="radio" aria-checked="'+(courier===k)+'" data-do="cour:'+k+'"'+(no?" disabled":"")+'><span class="g"><span class="hl">'+c[0]+'</span><span class="sub">'+(cold?"Ikan dan sayur wajib pendingin. Ubah di Pengaturan":no?"Pesananmu "+qf(kg)+" kg, minimal 20 kg":c[1])+'</span></span><span class="r num">'+rp(c[2](a))+'</span><span class="radio">'+ic("check")+"</span></button>"}))]},
 waktu:()=>["Waktu antar",pick(["Kamis 17 Des, 07.00 sampai 09.00","Kamis 17 Des, 15.00 sampai 17.00","Jumat 18 Des, 07.00 sampai 09.00"].map(x=>[x,x]),delivery,"deliv")],
 dq:i=>{const x=lastDraft.items.find(y=>y.i==i);return[PRODUCTS[i].n,'<p class="sub">'+PRODUCTS[i].seller+", stok "+qt(i,PRODUCTS[i].stock)+'</p><div style="display:flex;justify-content:space-between;align-items:center;margin:18px 0"><span class="t2 num">'+rp(price(i)*x.q)+"</span>"+step("dqs:"+i,'<span class="num">'+qt(i,x.q)+"</span>")+"</div>"+btn("dqdel:"+i,"Hapus dari draf","bad")]},
 tawar:()=>{const p=PRODUCTS[sel.p];return["Ajukan penawaran",'<p class="sub">Harga jual '+rp(p.v)+p.u+", acuan "+rp(p.bv)+"</p>"+grp(fld({id:"tq",l:"Jumlah ("+unit(sel.p)+")",v:"10",mode:"numeric",e:"Minimal 10, paling banyak stok "+p.stock}),fld({id:"tv",l:"Harga tawaran per "+unit(sel.p),v:Math.round(p.v*.95/500)*500+"",mode:"numeric",e:"Isi antara "+rp(p.v*.6)+" dan "+rp(p.v)}))+hint("clock","Penjual membalas dalam 1 hari. Jika sepakat, produk masuk keranjangmu dengan harga itu.")+btn("offer","Kirim penawaran","",gap)]},
 diri:()=>["Data diri",grp(fld({id:"dn",l:"Nama",v:"Afif Hamzah",e:"Isi nama"}),fld({id:"dh",l:"WhatsApp",v:"0812 3456 7890",type:"tel",e:"Nomor minimal 10 angka"}),fld({id:"de",l:"Email",v:"apip@jala.id",e:"Format email belum benar"}))+btn("diri","Simpan","",gap)],
 bayar:()=>["Metode pembayaran",pick(pay.map((p,k)=>[p[0],p[0],p[1]]),payPick,"payset")],
 alamat:()=>["Tambah alamat",grp(fld({id:"an",l:"Nama tempat",ph:"Contoh: Warung cabang",e:"Isi nama tempat"}),fld({id:"aa",l:"Alamat lengkap",area:1,ph:"Jalan, kelurahan, kota",e:"Alamat minimal 10 huruf"}))+btn("addaddr","Simpan alamat","",gap)],
 keluar:()=>["Keluar dari JALA?",'<p class="sub">Draf dan keranjangmu tetap tersimpan di akun.</p>'+go_("splash","Keluar","bad").replace("<button ","<button"+gap+" ")],
 aman:()=>["Keamanan",grp(swrow("lock","Verifikasi dua langkah","Kode WhatsApp saat masuk","tg:two",tg.two))+btn("sheetmsg:Tautan ganti PIN terkirim","Ganti PIN","sec",gap)],
 bahasa:()=>["Bahasa",'<p class="sub">Saat ini JALA tersedia dalam Bahasa Indonesia.</p>'],
 faq:k=>[["Kapan dana sampai ke penjual?","Barang tiba tidak segar","Dari mana harga acuan?","Apakah agen bisa membayar sendiri?"][k],'<p style="padding-bottom:10px">'+FAQ[k]+"</p>"],
 admin:()=>["Hubungi admin",grp(fld({id:"ad",l:"Pesan",area:1,ph:"Ceritakan masalahnya",e:"Tulis minimal 10 huruf"}))+btn("toadmin","Kirim","",gap)],
 stok:k=>{const m=mine[persona][k];return[m.n,'<div style="display:flex;justify-content:space-between;align-items:center;margin:14px 0"><span class="hl">Stok</span>'+step("stk:"+k,'<span class="num">'+m.q+" kg</span>")+"</div>"+line(m.v||PRODUCTS[m.p].v,m.bv||PRODUCTS[m.p].bv,rp(m.v||PRODUCTS[m.p].v)+"/kg")+btn("stkoff:"+k,"Tandai habis","bad",gap)]},
 tarik:()=>["Tarik saldo",'<p class="sub">Ke BRI •••• 2210, tanpa biaya. Masuk paling lama 1 hari kerja.</p>'+grp(fld({id:"wd",l:"Jumlah",v:saldo[persona]+"",mode:"numeric",e:"Isi antara Rp10.000 dan "+rp(saldo[persona])}))+btn("withdraw","Tarik","",gap)],
 anggota:k=>{const m=MEM[k];return[m.n,'<p class="sub">'+m.c+", "+m.l+". Terverifikasi.</p>"+facts([[m.s,"Pesanan selesai"],["4,8","Rating"]])+btn("sheetmsg:Pesan terkirim ke "+m.n,ic("chat")+"Kirim pesan","sec",gap)]},
 undang:()=>["Undang anggota",grp(fld({id:"ui",l:"Nomor WhatsApp",type:"tel",ph:"08",e:"Nomor minimal 10 angka"}))+btn("invite","Kirim undangan","",gap)],
 ketik:k=>[EX[k].n||"Pemilik catatan",EX[k].n?grp(fld({id:"kt",l:"Jumlah (kg)",mode:"numeric",e:"Isi angka lebih dari 0"}))+btn("exman:"+k,"Simpan","",gap):pick(MEM.filter(m=>m.ok).map((m,j)=>[m.n,m.n,m.c+", "+m.l]),"","exmem:"+k)],
 gudang:k=>[stock[k][0],'<div style="display:flex;justify-content:space-between;align-items:center;margin:14px 0"><span><span class="hl">Stok sekarang</span><br><span class="sub">Batas aman '+stock[k][2]+" "+stock[k][3]+"</span></span>"+step("gd:"+k,'<span class="num">'+stock[k][1]+"</span>")+"</div>"+btn("closesheet","Selesai")],
 jam:k=>["Jam ambil, "+JOBS[k].who,pick(["06.00","06.30","07.10","07.40","08.00"].map(x=>[x,x]),JOBS[k].t,"jam:"+k)],
 resi:k=>["Nomor resi",'<p class="sub">'+JOBS[k].who+", "+JOBS[k].items+"</p>"+grp(fld({id:"jr",l:"Nomor resi",ph:"Contoh JNK-88120994",e:"Nomor resi minimal 8 karakter"}))+btn("jresi:"+k,"Simpan dan tandai dikirim","",gap)],
 chats:()=>["Chat penjual",grp(Object.keys(SELLERS).map(n=>row({ini:SELLERS[n].ini,t:n,s:esc(chatOf(n)[chatOf(n).length-1][1]),do:"chat:"+n})))],
 putus:v=>{const c=CASES[sel.kasus],o=c.o||orders[0],rf=v==="refund";return[rf?"Kembalikan dana?":"Teruskan dana?",'<p class="sub">'+o.id+", "+rp(oTotal(o))+'.</p><div class="warnbox">'+(rf?"Uang kembali ke pembeli dan pesanan ditutup. Penjual tidak menerima dana.":"Penjual menerima dana dan laporan ditutup. Pembeli bisa banding.")+"</div>"+btn("putus:"+v,rf?"Kembalikan "+rp(oTotal(o)):"Teruskan "+rp(oTotal(o)),rf?"":"sec",gap)]},
 unduh:()=>["Unduh",pick([["PDF","PDF","Untuk dibaca dan dicetak"],["Excel","Excel","Untuk diolah lagi"]],"","dl")],
 trx:k=>{const o=orders[k];return[o.id,'<div style="padding:4px 0">'+kv("Status",o.st===4?"Dana cair":"Dana ditahan")+kv("Pembeli","Warung Apip")+kv("Penjual",sellersOf(o.items).join(", "))+kv("Total",rp(oTotal(o)),"total")+"</div>"]},
 risiko:()=>{const l=planActs().filter(a=>a.risk&&!actOff[a.id]&&!riskOk[a.id]),a=l[0];return["Konfirmasi tindakan berisiko",'<h3 class="t3">'+a.t+'</h3><p class="sub">'+a.s+". Kasus: "+a.c.t.toLowerCase()+'.</p><div class="warnbox">'+a.c.unsure+'</div><div style="display:flex;gap:8px;margin-top:14px">'+btn("riskno:"+a.id,"Jangan jalankan","sec")+btn("riskok:"+a.id,"Izinkan")+"</div>"]}
};
let shCur=null,lastFocus=null;
function sheet(k,arg){const x=SH[k](arg),was=$("#sheet").classList.contains("on");if(!was)lastFocus=document.activeElement;shCur=[k,arg];$("#sheet").innerHTML='<div class="grab"></div><div class="shh"><h2 class="t2">'+x[0]+'</h2><button data-do="closesheet" aria-label="Tutup">'+ic("close")+"</button></div>"+x[1];requestAnimationFrame(()=>{segThumb();glassify()});$("#scrim").classList.add("on");$("#sheet").classList.add("on");$("#sheet").setAttribute("aria-label",x[0]);if(!was)$("#sheet .shh button").focus({preventScroll:true})}
function closeSheet(){if(!shCur)return;shCur=null;$("#scrim").classList.remove("on");$("#sheet").classList.remove("on");$("#sheet").style.transform="";if(lastFocus&&document.contains(lastFocus))lastFocus.focus({preventScroll:true})}
let toastT,undoFn=null;
function toast(m,undo){const t=$("#toast");undoFn=undo||null;t.innerHTML="<span>"+m+"</span>"+(undo?'<button data-do="undo">Urungkan</button>':"");t.classList.add("on");clearTimeout(toastT);toastT=setTimeout(()=>{t.classList.remove("on");undoFn=null},undo?4500:2400)}

/* ================= NAVIGASI ================= */
function parse(to){const k=to.indexOf(":"),id=k<0?to:to.slice(0,k),a=k<0?null:to.slice(k+1);if(a!==null){if(id==="detail-produk"||id==="riwayat-harga")sel.p=+a;else if(id==="profil-penjual"||id==="chat-penjual")sel.seller=a;else if(["tracking","ulasan","konfirmasi","sengketa"].includes(id))sel.order=+a;else if(id==="detail-penawaran")sel.offer=+a;else if(id==="detail-kasus")sel.kasus=+a;else if(id==="kirim-resi")sel.job=a;else if(id==="katalog"){filt=a;query=""}}return id}
const isRoot=id=>ACTORS[actor].tabs.some(t=>t[2]===id);
function enter(id){
 if(id==="detail-produk")dq=cart[sel.p]||1;
 if(id==="ulasan")rate={n:0,tags:{}};
 if(id==="konfirmasi")conf={photo:false,cold:true,w:true};
 if(id==="pembayaran")payState="";
 if(id==="detail-kasus"){const c=CASES[sel.kasus];if(!runs["k"+c.k])startRun("k"+c.k,KSTEP(c),()=>refresh("detail-kasus"))}
 if(id==="tracking")simTrack();
}
function go(to,o){o=o||{};const id=parse(to);if(!(id in byId))return;const g=GROUP_ACTOR[S[byId[id]][1]];if(g)actor=g;
 closeSheet();const root=isRoot(id)||id==="splash";
 if(root)stack=[];else if(!o.replace&&id!==cur)stack.push([cur,Object.assign({},sel),$("#scroll").scrollTop]);
 cur=id;enter(id);render(root||o.replace?"fade":"push")}
function back(){const b=stack.pop();if(!b)return;cur=b[0];sel=b[1];render("pop",b[2])}
/* isi form tetap ada saat layar digambar ulang */
const refresh=id=>{if(id&&cur!==id)return;const v={};$$("#scroll .fld [id]").forEach(e=>v[e.id]=e.value);render("",null);Object.keys(v).forEach(k=>{const e=$("#"+k);if(e)e.value=v[k]})};
let simT;
function simTrack(){clearTimeout(simT);const o=orders[sel.order];if(!o||o.st>=3)return;simT=setTimeout(()=>{if(cur!=="tracking"||orders[sel.order]!==o)return;o.st++;refresh();toast(["","Penjual mulai mengemas","Kurir membawa pesananmu","Barang sudah tiba"][o.st]);simTrack()},3200)}

/* ================= RENDER ================= */
const LIGHTIMG=["kembung","kakap","tongkol","ikan"];
const EMPTY={katalog:["search","Belum ada produk","Penjual biasanya mulai menerbitkan pukul 05.00."],beranda:["cart","Belum ada produk hari ini","Coba lagi setelah pukul 05.00."],riwayat:["clock","Belum ada pesanan","Pesanan yang kamu bayar muncul di sini."],notifikasi:["bell","Belum ada notifikasi","Kabar pesanan dan harga muncul di sini."],penawaran:["tag","Belum ada penawaran","Pembeli bisa menawar untuk 10 kg ke atas."],"produk-saya":["box","Belum ada produk","Buat listing pertama dari foto dan suara."],"anggota-binaan":["users","Belum ada anggota","Undang petani dan nelayan lewat WhatsApp."],"admin-dashboard":["check","Tidak ada kasus","Agen memeriksa lagi besok pukul 06.00."]};
const skel=()=>'<div aria-busy="true" aria-label="Memuat">'+'<div class="sk" style="height:48px;margin-top:16px;border-radius:24px"></div>'+'<div class="pg">'+'<div><div class="sk" style="aspect-ratio:1;border-radius:22px"></div><div class="sk" style="height:16px;margin-top:10px"></div><div class="sk" style="height:16px;width:60%;margin-top:8px"></div></div>'.repeat(4)+"</div></div>";
function render(anim,top){
 const sc=$("#scroll"),keep=anim===""?sc.scrollTop:(top||0);let p=(R[cur]||R.beranda)();const auth=AUTH.includes(cur);
 if(cond!=="normal"&&!auth&&!p.chat&&!p.raw){const e=EMPTY[cur]||["box","Belum ada data","Data akan muncul di sini setelah ada aktivitas."];p={root:p.root,t:p.t,b:cond==="memuat"?skel():cond==="kosong"?state(e[0],e[1],e[2]):state("wifi","Tidak bisa memuat","Sambungan terputus. Data terakhirmu tetap aman.",'<button class="btn" data-do="cond:normal">Coba lagi</button>')}}
 const root=p.root||isRoot(cur),a=ACTORS[actor],un=notesOf(actor).filter(n=>n.un).length;
 sc.className="scroll"+(root&&!p.raw?" root":"")+(p.hero||p.raw?" herotop":"")+(p.d?" docked":"")+(p.chat?" chat":"");
 sc.innerHTML=p.raw?p.b:'<div class="page '+anim+'">'+(p.hero?'<div class="hero"><img src="'+IMG[p.hero]+'" alt="'+p.t+'"></div>':'<div class="head"><h1 class="'+(root?"lt":"t1")+'">'+p.t+"</h1></div>"+(p.s?'<p class="sub">'+p.s+"</p>":""))+p.b+"</div>";
 $("#app").classList.toggle("raw",!!p.raw);
 const third={pembeli:["cart","keranjang","Keranjang",cartCount()],penjual:["tag","penawaran","Penawaran",offers[persona].filter(o=>!o.sent).length],koperasi:["doc","upload-panen","Catatan panen",0],admin:["spark","tindakan-ai","Daftar tindakan",execd?0:planActs().length]}[actor];
 $("#nav").innerHTML=p.raw?"":(root?"<span></span>":'<div class="round glass">'+(stack.length?'<button data-do="back" aria-label="Kembali">'+ic("back")+"</button>":'<button data-go="'+(auth?"splash":a.home)+'" aria-label="Ke beranda">'+ic("back")+"</button>")+"</div>")
  +'<div class="mid glass" aria-hidden="true">'+esc(p.t)+"</div>"
  +(auth?"":'<div class="caps glass">'+(cur==="ai-kebutuhan"?'<button data-do="newchat" aria-label="Obrolan baru">'+ic("refresh")+"</button>":cur===third[1]?"":'<button data-go="'+third[1]+'" aria-label="'+third[2]+(third[3]?", "+third[3]:"")+'">'+ic(third[0])+(third[3]?'<span class="bdg">'+third[3]+"</span>":"")+"</button>")+(cur==="notifikasi"?"":'<button data-go="notifikasi" aria-label="Notifikasi'+(un?", "+un+" baru":"")+'">'+ic("bell")+(un?'<span class="dot"></span>':"")+"</button>")+"</div>");
 const caps=$("#nav .caps");if(caps&&!caps.children.length)caps.remove();
 const ti=TAB_OF[cur],on=isRoot(cur)?cur:ti!==undefined?a.tabs[ti][2]:"";
 const hideTabs=auth||p.raw||!!p.d||p.chat==="seller";
 $("#tabs").classList.toggle("hide",hideTabs);$("#tabs").inert=hideTabs;
 $("#tabs").innerHTML=a.tabs.map(t=>'<button class="tab '+(t[0]==="spark"?"ai":"")+'" data-go="'+t[2]+'"'+(on===t[2]?' aria-current="page"':"")+">"+(t[0]==="spark"?'<span class="orb">'+ic("spark")+"</span>":ic(t[0]==="leaf"&&persona==="nelayan"?"fish":t[0]))+"<span>"+t[1]+"</span></button>").join("")+'<i class="lens"></i>';
 const dk=$("#dock");dk.classList.toggle("on",!!p.d);dk.innerHTML=p.d||"";dk.style.animation=anim===""?"none":"";if(p.d)sc.style.setProperty("--dock",dk.offsetHeight+28+"px");
 const cp=$("#comp");cp.classList.toggle("on",!!p.chat);cp.classList.toggle("low",p.chat==="seller");
 if(p.chat){cp.innerHTML=(p.chat==="ai"?'<div class="chips" id="cchips"></div>':"")+'<div class="box glass"><input id="ci" placeholder="'+(p.chat==="ai"?"Tulis kebutuhanmu":"Tulis pesan")+'" aria-label="Pesan" autocomplete="off"><button class="snd mic" id="cs" data-do="csend" aria-label="Bicara">'+ic(p.chat==="ai"?"mic":"send")+"</button></div>";if(p.chat==="ai")drawChat(sess().m.length<2)}
 else cp.innerHTML="";
 accs();if(!(p.chat==="ai"))sc.scrollTop=p.chat?sc.scrollHeight:keep;scrolled();
 const st=$("#status");st.classList.toggle("onph",!!(p.hero&&!LIGHTIMG.includes(p.hero))||!!p.raw);st.dataset.hero=p.hero?1:"";
 $$(".ix").forEach(e=>e.dataset.id===cur?e.setAttribute("aria-current","true"):e.removeAttribute("aria-current"));
 drawScen();liquid(anim);
}
function accs(){const n=cartCount(),t=totals(items()),on=actor==="pembeli"&&n>0&&["beranda","katalog","profil-penjual"].includes(cur)&&cond==="normal";$("#accs").classList.toggle("on",on);$("#scroll").classList.toggle("acc",on);if(on)$("#accs").innerHTML='<span class="num"><b class="hl">'+rp(t.sub)+'</b> <span class="sub">'+n+' produk</span></span><button class="go" data-go="keranjang">Keranjang</button>'}
let lastY=0;
function scrolled(){const sc=$("#scroll"),y=sc.scrollTop;{const a=$("#accs").classList.contains("on"),d=y-lastY,m=$("#tabs").classList.contains("min");if(!a||y<60){if(m)minTabs(false)}else if(d>6&&!m&&y>120)minTabs(true);else if(d<-10&&m)minTabs(false);if(Math.abs(d)>6||y<60)lastY=y}const h=$("#status").dataset.hero;const m=$("#nav .mid");if(m)m.classList.toggle("on",y>(h?300:44)&&cur!=="ai-kebutuhan");$("#status").classList.toggle("on",h?y>290:y>4);if(h)$("#status").classList.toggle("onph",y<=290&&!LIGHTIMG.includes((R[cur]()||{}).hero))}

/* ================= AKSI ================= */
function setCart(i,d){const p=PRODUCTS[i],was=cart[i]||0;let q=was+d;if(q>p.stock){toast("Stok "+p.n.toLowerCase()+" hanya "+qt(i,p.stock));q=p.stock}
 if(q<=0){delete cart[i];if(was)toast(p.n+" dikeluarkan",()=>{cart[i]=was;refresh()})}else{cart[i]=q}
 if(["keranjang"].includes(cur))return refresh();
 $$('[data-tile="'+i+'"]').forEach(t=>{t.classList.toggle("incart",!!cart[i]);t.querySelector(".addw").innerHTML=addCtl(i)});
 accs();const b=$("#nav [data-go=keranjang]");if(b)b.innerHTML=ic("cart")+(cartCount()?'<span class="bdg">'+cartCount()+"</span>":"")}
const clampStep=(v,d,mn,mx)=>Math.max(mn,Math.min(mx,v+d));
const D={
 x(){},back,undo(){const f=undoFn;$("#toast").classList.remove("on");if(f)f()},closesheet:closeSheet,
 msg:m=>toast(m),sheetmsg:m=>{closeSheet();toast(m)},sheet:(k,a)=>sheet(k,a),
 role(a,p){actor=a;if(p)persona=p;refresh()},
 logseg(v){logHp=v==="h";refresh()},
 login(){if(check([["em",isMail],["hp",isHp],["pw",v=>v.length>=8]]))go(ACTORS[actor].home)},
 signup(){if(check([["nm",v=>v.length>2],["hp",isHp],["em",isMail],["pw",v=>v.length>=8]]))go("otp")},
 otp(){const v=$$("#otp input").map(i=>i.value).join("");if(v==="261216")return go(ACTORS[actor].home);$("#otp").classList.add("bad");$("#otpe").textContent=v.length<6?"Isi 6 angka dulu.":"Kode salah. Periksa WhatsApp dan coba lagi."},
 forgot(){if(check([["em",isMail]])){go("masuk",{replace:1});toast("Tautan terkirim ke emailmu")}},
 addr(k){addr.forEach((a,j)=>a.m=j==k?1:0);refresh();toast(addr[k].n+" jadi alamat utama")},
 addaddr(){if(!check([["an",v=>v.length>1],["aa",v=>v.length>=10]]))return;addr.push({n:esc(val("an")),a:esc(val("aa")),x:""});closeSheet();refresh();toast("Alamat tersimpan")},
 diri(){if(check([["dn",v=>v.length>2],["dh",isHp],["de",isMail]])){closeSheet();toast("Data diri tersimpan")}},
 toadmin(){if(check([["ad",v=>v.length>=10]])){closeSheet();toast("Pesan terkirim ke admin")}},
 readall(){notes[actor].forEach(n=>n.un=0);refresh()},note(k){const n=notes[actor][k];n.un=0;go(n.go)},
 theme(v){theme=v;applyTheme();refresh()},solid(){solid=!solid;applyTheme();refresh()},tg(k){tg[k]=tg[k]?0:1;shCur?sheet(...shCur):refresh()},
 cond(v){cond=v;render("fade");drawPanel()},
 cart:(i,d)=>setCart(+i,+d),filt(v){filt=v;render("");},sort(v){sortBy=v;closeSheet();refresh()},
 dq(d){dq=clampStep(dq,+d,1,PRODUCTS[sel.p].stock);refresh()},
 buy(i){cart[i]=dq;toast(PRODUCTS[i].n+" "+qt(i,dq)+" di keranjang");stack.length?back():refresh()},
 chat(n){sel.seller=n;go("chat-penjual")},
 offer(){const p=PRODUCTS[sel.p],n=v=>+v.replace(/\D/g,"");if(!check([["tq",v=>n(v)>=10&&n(v)<=p.stock],["tv",v=>n(v)>=p.v*.6&&n(v)<=p.v]]))return;const q=n(val("tq")),v=n(val("tv"));["petani","nelayan"].forEach(s=>{const O=offers[s];if(O[0].p===sel.p&&!O[0].sent){let o=O.find(x=>x.who==="Warung Apip");if(!o){o={k:O.length,p:sel.p,who:"Warung Apip",ord:3,r:"4,8",rec:null,cv:0,why:"",sent:false};O.push(o)}o.q=q;o.v=v;o.when="Baru";prio[s]="";delete runs["of-"+s];O.forEach(x=>x.rec=null)}});{const d=deals.find(x=>x.p===sel.p&&x.st!=="sepakat");if(d)Object.assign(d,{q,v,ask:0,st:"menunggu"});else deals.unshift({p:sel.p,q,v,ask:0,st:"menunggu"})}push("penjual","tag","Tawaran dari Warung Apip",p.n+" "+q+" "+unit(sel.p)+", "+rp(v),"penawaran");closeSheet();toast("Penawaran terkirim ke "+p.seller)},
 deliv(v){delivery=v;closeSheet();refresh()},
 sayur(v){const d=lastDraft||(lastDraft=defaultDraft());d.items=d.items.filter(x=>x.i!==4);if(+v)d.items.push({i:4,q:1});refresh()},
 todraf(){stack.length&&stack[stack.length-1][0]==="ai-draf"?back():go("ai-draf");toast("Draf diperbarui")},
 cour(k){courier=k;closeSheet();refresh()},
 dqs(i,d){const x=lastDraft.items.find(y=>y.i==i);x.q=clampStep(x.q,+d,1,PRODUCTS[i].stock);refresh();sheet("dq",i)},
 dqdel(i){if(lastDraft.items.length<2)return toast("Draf butuh minimal satu produk");lastDraft.items=lastDraft.items.filter(x=>x.i!=i);if(courier==="kargo"&&kgOf(lastDraft.items)<20)courier="dingin";closeSheet();refresh()},
 okdraf(){const d=lastDraft;if(!d.added){d.items.forEach(x=>cart[x.i]=Math.min(PRODUCTS[x.i].stock,(cart[x.i]||0)+x.q));d.added=true;const s=ses.pembeli;if(s)s.m.push({r:"ai",h:"Draf kamu setujui dan sudah masuk keranjang. Belum ada yang dibayar.",acts:[["Checkout","go","checkout","solid"]]});toast("Draf masuk keranjang")}go("keranjang")},
 pay(k){payPick=pay[k][0];payState="";refresh()},payset(v){payPick=v;closeSheet();refresh()},
 paynow(){const m=pay.find(p=>p[0]===payPick);if(!items().length||payState==="proses")return;payState="proses";refresh();setTimeout(()=>{if(!m[2]){payState="gagal";return refresh()}
  const a=items(),t=totals(a),id="JLA-1612-"+(8900+orders.length);orders.unshift({id,items:a,on:t.on,st:1,d:"Hari ini",eta:delivery});a.forEach(x=>{PRODUCTS[x.i].stock-=x.q;Object.values(mine).flat().forEach(m=>{if(m.p===x.i&&m.q)m.q=PRODUCTS[x.i].stock});const s={"Pak Darman":"petani","H. Bahar":"nelayan"}[PRODUCTS[x.i].seller];if(s){inbox[s].unshift({id,who:"Warung Apip",p:x.i,q:x.q,v:price(x.i),st:"baru",by:"Besok 13.00"});push("penjual","box","Pesanan dibayar",PRODUCTS[x.i].n+" "+qt(x.i,x.q)+". Kemas dan isi resi.","pesanan-masuk")}delete cart[x.i]});
  payState="";sel.order=0;stack=[["riwayat",Object.assign({},sel),0]];if(cur==="pembayaran"){cur="tracking";enter(cur);render("push")}toast("Pembayaran berhasil")},1500)},
 arrive(){go("konfirmasi")},shot(k){if(k==="conf.photo")conf.photo=true;else if(k==="dispute.photo")dispute.photo=true;else if(k==="LD.img")LD.img=true;else if(k==="coop.photo")coop.photo=1;refresh();toast("Foto tersimpan")},
 cf(k){conf[k]=!conf[k];refresh()},
 received(){const o=orders[sel.order]||orders[0];if(!conf.cold||!conf.w){toast("Ada yang tidak sesuai, buka laporan");return go("sengketa")}o.st=4;logA("Sistem","Dana "+o.id+" cair setelah pembeli konfirmasi","wallet");stack=[["riwayat",Object.assign({},sel),0]];cur="ulasan";enter(cur);render("push");toast("Dana cair ke penjual")},
 star(k){rate.n=+k;refresh()},rtag(k){rate.tags[k]=!rate.tags[k];refresh()},
 review(){(orders[sel.order]||orders[0]).rate=rate.n;go("riwayat");toast("Ulasan terkirim")},
 dw(v){const t=val("ds");dispute.why=v;refresh();if($("#f-ds"))$("#f-ds").value=t},
 dispute(){if(!check([["ds",v=>v.length>=10]]))return;if(!dispute.photo)return toast("Tambahkan foto bukti dulu");const o=orders[sel.order]||orders[0];if(o.lapor)return toast("Pesanan ini sudah dilaporkan");o.lapor=1;o.lap={why:dispute.why,d:esc(val("ds"))};const sl=PRODUCTS[o.items[0].i].seller,k=CASES.length;CASES.push({k,o,t:"Laporan: "+dispute.why.toLowerCase(),s:o.id+", Warung Apip",lv:"Tinggi",ev:[["Keluhan",o.lap.d],["Foto bukti","Terlampir"],["Penjual",sl+", rating "+SELLERS[sl].r],["Dana",o.st===4?"Sudah cair ke penjual":rp(oTotal(o))+" di escrow"]],unsure:"Suhu kotak normal saat tiba, tetapi pembeli melampirkan foto. Kamu yang memutuskan.",act:[],dir:""});push("admin","alert","Laporan "+dispute.why.toLowerCase(),o.id,"detail-kasus:"+k);dispute.photo=false;go("riwayat");toast("Laporan terkirim ke admin")},
 hist(v){hist=v;refresh()},again(k){orders[k].items.forEach(x=>cart[x.i]=Math.min(PRODUCTS[x.i].stock,x.q));go("keranjang")},
 po(d){poQ=clampStep(poQ,+d*5,5,120);refresh()},preorder(){push("pembeli","leaf","Preorder tercatat","Cabai merah "+poQ+" kg, panen 19 Des","preorder");go("beranda");toast("Harga Rp44.000/kg dikunci")},
 sq(i,d){subs.q[i]=clampStep(subs.q[i],+d,1,20);refresh()},sday(v){subs.day=v;refresh()},sub(k){subs[k]=!subs[k];refresh()},subs(){subs.on=!subs.on;refresh();toast(subs.on?"Langganan aktif":"Langganan dijeda")},
 hp(k){sel.p=+k;alertOn=false;refresh()},alert(){alertOn=!alertOn;refresh();toast(alertOn?"Kami kabari saat harganya turun":"Pengingat dimatikan")},
 weight(){back();toast("Rp3.040 kembali ke DANA")},
 csend(){const i=$("#ci"),v=i.value.trim();if(cur==="chat-penjual"){if(!v)return i.focus();const sl=sel.seller;chatOf(sl).push(["me",v]);refresh();$("#ci").focus();const q=v.toLowerCase(),mineP=PRODUCTS.filter(p=>p.seller===sel.seller);setTimeout(()=>{chatOf(sl).push(["them",q.includes("stok")?"Stok hari ini: "+mineP.map(p=>p.n.toLowerCase()+" "+p.stock+" "+p.u.slice(1)).join(", ")+".":/harga|kurang|tawar/.test(q)?"Untuk 10 kg ke atas, kirim penawaran dari halaman produk.":/kirim|antar|sampai/.test(q)?"Kurir pendingin menjemput pukul 13.00.":"Baik, saya cek dulu."]);if(cur==="chat-penjual")refresh()},900);return}
  if(v){i.value="";morph();say(v);return}voice()},
 newchat(){delete ses[skey()];pend=null;refresh()},
 dealok(k){const d=deals[k];d.st="sepakat";agreed[d.p]=d.ask;cart[d.p]=Math.min(d.q,PRODUCTS[d.p].stock);markDeal(d,"Sepakat");push("penjual","tag","Warung Apip menerima harga",PRODUCTS[d.p].n+" "+qt(d.p,d.q)+", "+rp(d.ask),"penawaran");go("keranjang");toast("Masuk keranjang dengan harga sepakat")},
 dealno(k){const d=deals[k];d.st="tolak";markDeal(d,"Batal");push("penjual","tag","Warung Apip menolak harga",PRODUCTS[d.p].n,"penawaran");refresh();toast("Tawaran ditolak",()=>{d.st="balik";markDeal(d,"");refresh()})},
 dealdel(k){const d=deals[k],O=[...offers.petani,...offers.nelayan];deals.splice(k,1);O.filter(o=>o.who==="Warung Apip"&&o.p===d.p&&!o.sent).forEach(o=>o.batal=1);["petani","nelayan"].forEach(s=>{const n=offers[s].filter(o=>!o.batal);if(n.length!==offers[s].length){offers[s]=n;n.forEach((o,j)=>o.k=j);if(prio[s]){n.forEach(o=>o.rec=null);prio[s]=""}}});refresh();toast("Penawaran dibatalkan")},
 putus(v){const c=CASES[sel.kasus],o=c.o,t=oTotal(o);c.dir=v;if(v==="refund"){o.lapor=2;o.refund=t}else o.lapor=3;o.st=4;closeSheet();logA("Admin",(v==="refund"?"Mengembalikan "+rp(t)+" ke pembeli, ":"Meneruskan dana ke penjual, ")+o.id,"wallet");push("pembeli","wallet",v==="refund"?"Dana dikembalikan":"Laporan selesai ditinjau",v==="refund"?rp(t)+" untuk "+o.id:"Dana "+o.id+" diteruskan ke penjual","riwayat");refresh();toast(DECI[v])},
 /* penjual */
 newlist(){Object.assign(LD,{img:false,rec:0,unit:"",store:"",v:0,sl:0});delete runs.listing;go("buat-listing")},
 voice(){LD.rec=LD.rec===1?2:1;refresh()},
 readlist(){startRun("listing",LSTEP(),()=>{if(cur==="buat-listing"){logA("Agen","Membaca foto dan suara listing "+who());go("listing-klarifikasi")}});refresh()},
 lu(v){LD.unit=v;refresh()},ls(v,s){LD.store=v;LD.sl=+s;refresh()},mkdraft(){LD.v=LD_().v;go("draf-listing")},
 lp(d){const L=LD_();LD.v=clampStep(LD.v||L.v,+d*1000,L.bv*.6,L.bv*1.3);refresh()},
 publish(){const d=LD_(),v=LD.v||d.v,n=d.n;if(!mine[persona].some(m=>m.n===n))mine[persona].unshift({n,p:addProd({n,v,bv:d.bv,u:"/kg",seller:who(),f:d.t.split(",")[0],sl:slDate(LD.sl||3),stock:lkg(),img:d.img,cat:persona==="petani"?"sayur":"ikan",note:d.t+", "+d.place+". Disimpan: "+(LD.store||"standar").toLowerCase()+"."}),q:lkg(),sl:LD.sl||3,v,bv:d.bv,img:d.img});const np=mine[persona][0].p;logA(who(),"Menerbitkan "+n+" "+lkg()+" kg","leaf");push("pembeli","tag",n+" baru dari "+who(),rp(v)+"/kg","detail-produk:"+PRODUCTS.findIndex(p=>p.n===n&&p.seller===who()));go("produk-saya");toast("Terbit. "+d.buy+" pembeli dikabari",()=>{mine[persona]=mine[persona].filter(m=>m.n!==n);PRODUCTS.forEach((p,i)=>{if(p.n===n&&p.seller===who()){p.hid=1;delete cart[i]}});notes.pembeli=notes.pembeli.filter(x=>!x.t.startsWith(n+" baru"));refresh();toast("Listing ditarik")})},
 stk(k,d){const m=mine[persona][k];m.q=Math.max(0,m.q+ +d);syncStock(m);refresh();sheet("stok",k)},stkoff(k){const m=mine[persona][k],w=m.q;m.q=0;syncStock(m);closeSheet();refresh();toast(m.n+" ditandai habis",()=>{m.q=w;syncStock(m);refresh()})},
 swap(v){go(v,{replace:1})},
 evalof(){startRun("of-"+persona,OSTEP(),()=>refresh("penawaran"));refresh()},
 prio(k){prio[persona]=k;rekom();render("fade")},
 orec(v){const o=OF()[sel.offer];o.rec=v;o.why="Diputuskan olehmu";refresh()},
 ocv(d){const o=OF()[sel.offer],p=PRODUCTS[o.p];o.cv=clampStep(o.cv,+d*500,p.bv*.6,p.v);refresh()},
 orecok(){const o=OF()[sel.offer];if(!o.rec)o.rec="terima";const p=PRODUCTS[o.p],used=OF().filter(x=>x!==o&&x.rec&&x.rec!=="tolak").reduce((a,x)=>a+x.q,0);if(o.rec!=="tolak"&&used+o.q>p.stock){toast("Stok tersisa "+(p.stock-used)+" kg, permintaan "+o.q+" kg");return}
  if(prio[persona]){back();toast("Rekomendasi diperbarui")}else{sendOffer(o);back();toast("Jawaban terkirim ke "+o.who)}},
 sendof(){const O=OF(),p=PRODUCTS[O[0].p],u=O.filter(o=>o.rec!=="tolak").reduce((a,o)=>a+o.q,0);if(u>p.stock)return toast("Melebihi stok "+(u-p.stock)+" kg. Ubah salah satu jawaban.");O.forEach(sendOffer);logA("Agen","Mengirim "+O.length+" jawaban penawaran, disetujui "+who(),"tag");refresh();toast("Jawaban terkirim ke "+O.length+" pembeli")},
 ibx(v){ibx=v;refresh()},scan(){$("#f-rs").value="JNK-88120994";toast("Resi terbaca")},
 ship(){if(!check([["rs",v=>v.length>=8]]))return;const x=inbox[persona].find(o=>o.id===sel.job)||inbox[persona][0];x.resi=esc(val("rs"));x.st="terkirim";const o=orders.find(q=>q.id===x.id);if(o&&o.st<2)o.st=2;push("pembeli","truck","Pesanan dikirim","Resi "+x.resi,"riwayat");ibx="terkirim";go("pesanan-masuk");toast("Resi terkirim ke pembeli")},
 withdraw(){const n=v=>+v.replace(/\D/g,"");if(!check([["wd",v=>n(v)>=10000&&n(v)<=saldo[persona]]]))return;const v=n(val("wd"));saldo[persona]-=v;wlog.unshift(["Tarik ke BRI •••• 2210","Hari ini",-v]);closeSheet();refresh();toast("Penarikan "+rp(v)+" diproses")},
 sync(){startRun("sync",[1,2].map(()=>["","",""]),()=>{offl=[];delete runs.sync;refresh();toast("Semua draf terkirim")});refresh()},
 /* koperasi */
 readcoop(){startRun("coop",CSTEP,()=>{coop.read=true;logA("Agen","Membaca 2 foto catatan panen koperasi","doc");if(cur==="upload-panen")go("review-ekstraksi")});refresh()},
 exfix(k,j){EX[k].fix=EX[k].o[j][1];refresh()},exman(k){if(!check([["kt",v=>+v>0]]))return;EX[k].fix=+val("kt");closeSheet();refresh()},exmem(k,n){EX[k].fix=n;closeSheet();refresh()},
 exok(){go("draf-produk-binaan")},exoff(k){coop.off[k]=!coop.off[k];refresh()},
 pubcoop(){coop.pub=true;const on=EX.filter((x,k)=>!coop.off[k]),n=on.length;on.forEach(x=>{const b=PRODUCTS[x.p],w=exName(x),m=MEM.find(y=>y.n===w);if(!SELLERS[w])SELLERS[w]={role:"Binaan Tani Makmur",loc:m.l+", Batam",r:"4,8",n:m.ok?m.s:0,sales:m.s,ini:m.ini,reply:"20 menit"};addProd({n:b.n,v:b.v,bv:b.bv,u:b.u,seller:w,f:"Panen "+x.d,sl:b.sl,stock:exQty(x),img:b.img,cat:b.cat,note:"Hasil binaan Koperasi Tani Makmur, "+m.l+"."})});push("pembeli","leaf",n+" produk baru dari Tani Makmur","Langsung dari anggota binaan","katalog");logA("Tani Makmur","Menerbitkan "+n+" produk binaan","leaf");push("koperasi","box","Pesanan masuk untuk 3 binaan","Jadwal kumpul siap diperiksa","pesanan-binaan");refresh();$("#scroll").scrollTop=0;toast(n+" produk terbit")},
 verok(k){MEM[k].ok=true;go("anggota-binaan");toast(MEM[k].n+" terverifikasi",()=>{MEM[k].ok=false;refresh()})},verno(){go("anggota-binaan");toast("Permintaan berkas terkirim")},
 invite(){if(check([["ui",isHp]])){closeSheet();toast("Undangan terkirim")}},
 gd(k,d){stock[k][1]=Math.max(0,stock[k][1]+ +d*(stock[k][1]>=500?50:5));refresh();sheet("gudang",k)},remind(){toast("Pengingat terkirim ke Bu Ningsih dan Pak Rudi")},
 jam(k,v){JOBS[k].t=v;closeSheet();refresh()},plan(){coop.plan=true;logA("Agen","Mengirim jadwal kumpul ke 3 binaan, disetujui koperasi","truck");refresh();toast("Jadwal terkirim ke 3 binaan")},
 jresi(k){if(!check([["jr",v=>v.length>=8]]))return;JOBS[k].resi=esc(val("jr"));JOBS[k].st=1;closeSheet();refresh();toast("Resi "+JOBS[k].who+" tersimpan")},jst(k){JOBS[k].st=2;refresh();toast("Pesanan "+JOBS[k].who+" tiba")},
 dl(v){closeSheet();toast("Berkas "+v+" disiapkan")},
 /* admin */
 dir(v){const c=CASES[sel.kasus];c.dir=v;logA("Admin",(v==="pantau"?"Memantau: ":"Menindaklanjuti: ")+c.t.toLowerCase(),"shield");const n=CASES.find(x=>!x.dir);if(n){back();toast("Arahan tersimpan. "+CASES.filter(x=>!x.dir).length+" kasus lagi")}else if(planActs().length)go("tindakan-ai",{replace:1});else{back();toast("Semua kasus dipantau")}},
 aoff(id){actOff[id]=!actOff[id];refresh()},riskok(id){riskOk[id]=true;closeSheet();refresh();if(planActs().some(a=>a.risk&&!actOff[a.id]&&!riskOk[a.id]))sheet("risiko")},riskno(id){actOff[id]=true;closeSheet();refresh();if(planActs().some(a=>a.risk&&!actOff[a.id]&&!riskOk[a.id]))sheet("risiko")},
 exec(){XS=XSTEP();startRun("exec",XS,()=>{execd=true;XS.forEach(s=>logA("Agen",s[0]+", disetujui admin"));refresh();toast("Semua tindakan tercatat")});refresh()},
 mod(v){modTab=v;refresh()},modx(k,h){const l=MOD[modTab],x=l.splice(k,1)[0];const a={t:"09.41",w:"Admin",a:(+h?"Menyembunyikan: ":"Membiarkan: ")+x[0].toLowerCase(),ic:"shield"};audit.unshift(a);refresh();toast(+h?"Konten disembunyikan":"Laporan ditutup",()=>{l.splice(k,0,x);audit.splice(audit.indexOf(a),1);refresh()})},
 refsync(){startRun("ref",[["","",""],["","",""]],()=>{refT="09.41";logA("Admin","Memperbarui harga acuan Bapanas","tag");refresh();toast("Harga acuan sudah terbaru")});refresh()},af(v){af=v;refresh()}
};
const addProd=o=>{let i=PRODUCTS.findIndex(p=>p.n===o.n&&p.seller===o.seller);const x=Object.assign({r:"Baru",rv:0,sold:0},i<0?{}:PRODUCTS[i],o,{hid:0,baru:1,p:rp(o.v),b:"acuan "+rp(o.bv)});if(i<0){i=PRODUCTS.length;PRODUCTS.push(x)}else PRODUCTS[i]=x;return i};
const slDate=n=>["Rabu 16","Kamis 17","Jumat 18","Sabtu 19","Minggu 20","Senin 21","Selasa 22","Rabu 23"][n]+" Des";
const syncStock=m=>{const p=PRODUCTS[m.p];if(p&&p.seller===who())p.stock=m.q};
const markDeal=(d,t)=>[...offers.petani,...offers.nelayan].forEach(o=>{if(o.who==="Warung Apip"&&o.p===d.p)o.deal=t});
function sendOffer(o){if(o.sent)return;o.sent=true;if(o.who!=="Warung Apip")return;let d=deals.find(x=>x.p===o.p);if(!d)deals.unshift(d={p:o.p,q:o.q,v:o.v});Object.assign(d,{q:o.q,v:o.v,ask:o.rec==="counter"?o.cv:0,st:{terima:"sepakat",counter:"balik",tolak:"tolak"}[o.rec]});const n=PRODUCTS[o.p].n;if(o.rec==="terima"){agreed[o.p]=o.v;cart[o.p]=o.q;push("pembeli","tag","Tawaranmu diterima",n+" "+o.q+" kg, "+rp(o.v)+"/kg. Sudah di keranjang","keranjang")}else push("pembeli","tag",o.rec==="counter"?"Penjual menawar balik":"Tawaranmu belum diterima",n+(o.rec==="counter"?", "+rp(o.cv)+"/kg":", stok tidak cukup"),"riwayat")}
function morph(){const i=$("#ci"),b=$("#cs");if(!i||!b)return;const h=!!i.value.trim();b.classList.toggle("mic",!h);b.innerHTML=ic(h||cur!=="ai-kebutuhan"?"send":"mic");b.setAttribute("aria-label",h?"Kirim":"Bicara")}
function voice(){const SR=window.SpeechRecognition||window.webkitSpeechRecognition;if(!SR)return toast("Browser ini belum mendukung suara. Ketik saja.");if(rec){rec.stop();return}rec=new SR();rec.lang="id-ID";rec.interimResults=true;const b=$("#cs");b.classList.add("rec");toast("Mendengarkan");rec.onresult=e=>{const i=$("#ci");if(i){i.value=[...e.results].map(r=>r[0].transcript).join("");}};rec.onerror=()=>toast("Suara tidak tertangkap. Coba lagi atau ketik.");rec.onend=()=>{rec=null;const i=$("#ci"),c=$("#cs");if(c)c.classList.remove("rec");if(i&&i.value.trim()){const v=i.value;i.value="";morph();say(v)}};try{rec.start()}catch(e){rec=null}}
function applyTheme(){document.documentElement.dataset.theme=theme==="gelap"?"dark":"light";document.documentElement.dataset.solid=solid}

/* ---- satu pendengar untuk semua kontrol ---- */
document.addEventListener("click",e=>{
 const b=e.target.closest("[data-go],[data-do],[data-sh],[data-say],[data-act],[data-p]");if(!b||b.disabled)return;const s=b.dataset;
 if(s.go)return go(s.go);if(s.sh){const[k,...a]=s.sh.split(":");return sheet(k,a.join(":"))}
 if(s.say)return say(s.say);if(s.act){if(s.act==="send"||s.act==="trimdraft")b.disabled=true;return ACT[s.act](s.arg)}
 if(s.p)return P_(s.p);
 const[k,...a]=s.do.split(":");D[k]&&D[k](...(["msg","sheetmsg","deliv","chat"].includes(k)?[a.join(":")]:a));
});
document.addEventListener("input",e=>{const t=e.target;
 if(t.id==="ci")return morph();if(t.id==="q"){query=t.value;$("#cat").innerHTML=catHtml();return}
 if(t.id==="ixq")return drawIndex(t.value.toLowerCase());
 if(t.dataset.find!==undefined){const q=t.value.toLowerCase();let n=0;const rs=$$("#scroll .grp .row");rs.forEach(r=>{const h=r.textContent.toLowerCase().includes(q);r.style.display=h?"":"none";n+=h});let m=$("#nof");if(!n&&!m){t.closest(".srch").insertAdjacentHTML("afterend",'<p class="sub" id="nof" style="text-align:center;padding:30px 0">Tidak ada yang cocok.</p>')}else if(n&&m)m.remove();return}
 if(t.closest("#otp")){t.value=t.value.replace(/\D/g,"").slice(0,1);$("#otp").classList.remove("bad");$("#otpe").textContent="";if(t.value&&t.nextElementSibling)t.nextElementSibling.focus();return}
 const f=t.closest(".fld");if(f)f.classList.remove("bad")});
document.addEventListener("keydown",e=>{const t=e.target;
 if(e.key==="Escape")return closeSheet();
 if(e.key==="Enter"&&t.id==="ci")return D.csend();
 if(e.key==="Enter"&&t.tagName==="INPUT"&&(t.closest(".fld")||t.closest("#otp"))){const b=(t.closest("#sheet")||$("#dock")).querySelector(".btn:not(.sec)");if(b)b.click()}
 if(e.key==="Backspace"&&t.closest&&t.closest("#otp")&&!t.value&&t.previousElementSibling)t.previousElementSibling.focus();
 if(e.key==="Tab"&&shCur){const f=[...$("#sheet").querySelectorAll("button:not(:disabled),input,textarea")];if(!f.length)return;if(e.shiftKey&&document.activeElement===f[0]){e.preventDefault();f[f.length-1].focus()}else if(!e.shiftKey&&document.activeElement===f[f.length-1]){e.preventDefault();f[0].focus()}}});
new MutationObserver(()=>requestAnimationFrame(glassify)).observe($("#accs"),{attributes:true,childList:true});
$("#scroll").addEventListener("scroll",scrolled,{passive:true});
$("#scrim").onclick=closeSheet;
(()=>{let y=null,d=0;const s=$("#sheet");s.addEventListener("pointerdown",e=>{if(!e.target.closest(".grab,.shh")||e.target.closest("button"))return;y=e.clientY;d=0;s.setPointerCapture(e.pointerId)});s.addEventListener("pointermove",e=>{if(y===null)return;d=Math.max(0,e.clientY-y);s.style.transform="translateY("+d+"px)"});const end=()=>{if(y===null)return;y=null;d>90?closeSheet():s.style.transform=""};s.addEventListener("pointerup",end);s.addEventListener("pointercancel",end)})();

/* ================= LIQUID GLASS =================
   Peta pergeseran dihitung dari bentuk elemen: tengah jernih, tepi menarik konten ke dalam seperti lensa cembung. */
const CAN_LENS=/Chrom(e|ium)\//.test(navigator.userAgent)&&!/CriOS/.test(navigator.userAgent),LM={};let lmN=0;
function lensFor(w,h,rad){const key=[w,h,rad].join("x");if(LM[key])return LM[key];
 const s=.5,W=Math.max(2,Math.round(w*s)),H=Math.max(2,Math.round(h*s)),c=document.createElement("canvas");c.width=W;c.height=H;const x=c.getContext("2d"),im=x.createImageData(W,H),R=Math.min(rad,w/2,h/2),band=Math.min(24,Math.min(w,h)*.42),hx=w/2-R,hy=h/2-R;
 for(let j=0;j<H;j++)for(let i=0;i<W;i++){const px=(i+.5)/s-w/2,py=(j+.5)/s-h/2,qx=Math.abs(px)-hx,qy=Math.abs(py)-hy,ox=Math.max(qx,0),oy=Math.max(qy,0),l=Math.hypot(ox,oy),d=l+Math.min(Math.max(qx,qy),0)-R;
  let nx=0,ny=0;if(l>0){nx=ox/l;ny=oy/l}else if(qx>qy)nx=1;else ny=1;const t=Math.max(0,Math.min(1,1+d/band)),m=1-Math.sqrt(1-t*t),k=(j*W+i)*4;
  im.data[k]=128-Math.sign(px)*nx*m*127;im.data[k+1]=128-Math.sign(py)*ny*m*127;im.data[k+2]=128;im.data[k+3]=255}
 x.putImageData(im,0,0);const id="lg"+lmN++,ns="http://www.w3.org/2000/svg",f=document.createElementNS(ns,"filter"),a=(e,o)=>{for(const n in o)e.setAttribute(n,o[n]);return e};
 a(f,{id,x:0,y:0,width:w,height:h,filterUnits:"userSpaceOnUse",primitiveUnits:"userSpaceOnUse","color-interpolation-filters":"sRGB"});
 f.append(a(document.createElementNS(ns,"feImage"),{href:c.toDataURL(),x:0,y:0,width:w,height:h,preserveAspectRatio:"none",result:"m"}),a(document.createElementNS(ns,"feDisplacementMap"),{in:"SourceGraphic",in2:"m",scale:Math.min(64,Math.min(w,h)*.95),xChannelSelector:"R",yChannelSelector:"G"}));
 $("#lg").append(f);return LM[key]=id}
function glassify(){if(!CAN_LENS)return;$$("#app .glass,#dock .btn,#dock .step,#sheet.on").forEach(e=>{const w=Math.round(e.offsetWidth),h=Math.round(e.offsetHeight);if(!w||!h)return;const k=w+"x"+h;if(e.dataset.lk===k)return;e.dataset.lk=k;const r=parseFloat(getComputedStyle(e).borderTopLeftRadius)||0,sh=e.id==="sheet";e.style.setProperty("--lens","blur("+(sh?20:5)+"px) saturate(1.7) url(#"+lensFor(w,h,r)+")")})}
const SPR="cubic-bezier(.3,1.35,.5,1)",calm=()=>matchMedia("(prefers-reduced-motion:reduce)").matches;
let lensAt=null,lensWho="";
function placeLens(move){const t=$("#tabs"),c=t.querySelector("[aria-current]"),l=t.querySelector(".lens");if(!l)return;if(!c){l.style.opacity=0;lensAt=null;return}
 const x=c.offsetLeft,w=c.offsetWidth;l.style.opacity=1;l.style.width=w+"px";l.style.transform="translateX("+x+"px)";
 if(move&&lensAt!==null&&lensWho===actor&&Math.abs(lensAt-x)>2&&!calm()){const m=(lensAt+x)/2;l.animate([{transform:"translateX("+lensAt+"px)"},{transform:"translateX("+m+"px) scale(1.28,1.1)",offset:.4},{transform:"translateX("+x+"px)"}],{duration:460,easing:SPR})}
 lensAt=x;lensWho=actor}
function minTabs(on){$("#tabs").classList.toggle("min",on);$("#accs").classList.toggle("min",on);const f=()=>{placeLens(false);glassify()};f();[120,240,440].forEach(t=>setTimeout(f,t))}
const segAt={};
function segThumb(){$$("#app .seg").forEach(s=>{const on=s.querySelector("[aria-selected=true]");if(!on)return;let th=s.querySelector(".th-s");if(!th){th=document.createElement("i");th.className="th-s";s.prepend(th)}
 const k=[...s.querySelectorAll("button")].map(b=>b.dataset.do.split(":")[0]+b.textContent.replace(/\d/g,"")).join("|"),x=on.offsetLeft;th.style.width=on.offsetWidth+"px";th.style.transform="translateX("+(x)+"px)";th.style.left=0;
 if(segAt[k]!==undefined&&segAt[k]!==x&&!calm())th.animate([{transform:"translateX("+segAt[k]+"px)"},{transform:"translateX("+(segAt[k]+x)/2+"px) scale(1.12,1.08)",offset:.4},{transform:"translateX("+x+"px)"}],{duration:420,easing:SPR});segAt[k]=x})}
function liquid(anim){if(anim!==""){$("#tabs").classList.remove("min");$("#accs").classList.remove("min");lastY=0}placeLens(true);segThumb();glassify()}
/* tarik lensa antar tab */
(()=>{const t=$("#tabs");let st=null,hot=null,moved=false;
 const at=x=>[...t.querySelectorAll(".tab")].find(b=>{const r=b.getBoundingClientRect();return x>=r.left&&x<=r.right});
 t.addEventListener("pointerdown",e=>{if(t.classList.contains("min"))return;st=e.clientX;moved=false});
 addEventListener("pointermove",e=>{if(st===null)return;if(!moved&&Math.abs(e.clientX-st)<8)return;const l=t.querySelector(".lens"),r=t.getBoundingClientRect(),w=l.offsetWidth||60;if(!moved){moved=true;t.classList.add("drag");l.style.opacity=1}
  l.style.transform="translateX("+Math.max(0,Math.min(r.width-w,e.clientX-r.left-w/2))+"px)";const h=at(e.clientX);if(h!==hot){hot&&hot.classList.remove("hot");hot=h;hot&&hot.classList.add("hot")}});
 const end=()=>{if(st===null)return;st=null;t.classList.remove("drag");if(moved){const h=hot;hot=null;if(h){lensAt=h.offsetLeft;const eat=e=>{e.stopPropagation();e.preventDefault()};addEventListener("click",eat,{capture:true,once:true});setTimeout(()=>removeEventListener("click",eat,true),60);go(h.dataset.go)}else placeLens(true)}};
 addEventListener("pointerup",end);addEventListener("pointercancel",()=>{if(st===null)return;st=null;moved=false;t.classList.remove("drag");hot&&hot.classList.remove("hot");hot=null;placeLens(false)});
 t.addEventListener("click",e=>{if(t.classList.contains("min")){e.stopPropagation();minTabs(false)}},true)})();
addEventListener("resize",()=>{placeLens(false);segThumb();glassify()});

/* ================= PANEL PRESENTASI ================= */
function seed(id){
 if(["keranjang","checkout","pembayaran"].includes(id)&&!cartCount())Object.assign(cart,{0:2,1:1,2:1});
 if(id==="konfirmasi"&&(orders[0].st<3))orders[0].st=3;
 if(["draf-produk-binaan"].includes(id))EX.forEach(x=>{if(x.ask&&!x.fix)x.fix=x.o[0][1]});
 if(["review-ekstraksi","draf-produk-binaan"].includes(id))coop.photo=1,coop.read=true;
 if(id==="pengiriman-koperasi")coop.plan=true;
 if(id==="tindakan-ai"&&!planActs().length)CASES.forEach(c=>c.dir="tindak");
 if(id==="ulasan"&&orders[sel.order].st<4)sel.order=orders.findIndex(o=>o.st===4);
}
const LASTP={};
function jump(to){const id=to.split(":")[0];if(cond!=="normal")cond="normal";seed(id);stack=[];go(to);if(!isRoot(id)&&!AUTH.includes(id))stack=[[ACTORS[actor].home,Object.assign({},sel),0]];else stack=[];render("fade");drawPanel();$("#pl").classList.remove("open")}
const SCEN={
 pembeli:[["Tulis kebutuhan","!say"],["Agen membaca produk, jumlah, tenggat","!ai"],["Agen memeriksa katalog, stok, masa layak, acuan","!ai"],["Stok kurang, agen bertanya","!ai"],["Pembeli menjawab dua penjual","!ans"],["Agen menyusun draf dan kurir","ai-draf"],["Periksa dan setujui draf","ai-draf"],["Bayar lewat Midtrans","pembayaran"],["Pantau status dan resi","tracking:0"],["Konfirmasi barang diterima","konfirmasi"]],
 petani:[["Buka daftar penawaran","penawaran"],["Agen membaca jumlah dan harga","!eval"],["Bandingkan acuan, stok, masa layak","penawaran"],["Agen meminta prioritas","penawaran"],["Petani memilih prioritas","!prio"],["Rekomendasi, alasan, harga tawar balik","penawaran"],["Periksa dan setujui","detail-penawaran:1"],["Jawaban terkirim, masuk keranjang","penawaran"],["Kirim barang dan isi resi","kirim-resi"],["Pantau sampai selesai","pesanan-masuk"]],
 nelayan:[["Kirim foto dan suara","buat-listing"],["Agen membaca jenis, jumlah, waktu","buat-listing"],["Cocokkan katalog dan acuan","buat-listing"],["Agen bertanya satuan dan masa layak","listing-klarifikasi"],["Nelayan melengkapi","listing-klarifikasi"],["Draf dan saran harga","draf-listing"],["Periksa dan setujui","draf-listing"],["Terbit, pembeli dikabari","produk-saya"],["Pantau penawaran dan pesanan","penawaran"]],
 koperasi:[["Unggah foto catatan","upload-panen"],["Agen membaca tiap binaan","upload-panen"],["Cocokkan akun, katalog, acuan","upload-panen"],["Agen menandai yang ragu","review-ekstraksi"],["Pengurus mengonfirmasi","review-ekstraksi"],["Draf untuk tiap binaan","draf-produk-binaan"],["Periksa dan setujui semua","draf-produk-binaan"],["Pesanan dikelompokkan dan dijadwalkan","pesanan-binaan"],["Isi resi dan ubah status","pengiriman-koperasi"],["Pantau lewat beranda","koperasi-beranda"]],
 admin:[["Sistem mengumpulkan data","admin-dashboard"],["Agen menemukan anomali","admin-dashboard"],["Agen memeriksa riwayat","detail-kasus:0"],["Bukti kurang, agen minta arahan","detail-kasus:0"],["Admin memberi arahan","detail-kasus:2"],["Agen menyusun tindakan","tindakan-ai"],["Periksa dan setujui","tindakan-ai"],["Sistem menjalankan","tindakan-ai"],["Hasil dicatat","audit-log"]]};
const pkey=()=>actor==="penjual"?persona:actor;
let scenPick=0;
function P_(v){const[k,a,b]=v.split("|");
 if(k==="ix"){return jump(a)}
 if(k==="open"){$("#pl").classList.toggle("open");return}
 if(k==="actor"){if(a==="petani"||a==="nelayan"){persona=a;actor="penjual"}else actor=a;scenPick=0;return jump(ACTORS[actor].home)}
 if(k==="theme")return D.theme(a),drawPanel();
 if(k==="cond")return D.cond(a);
 if(k==="reset")return location.reload();
 if(k==="step"){scenPick=+a;const t=SCEN[pkey()][a][1];
  if(t==="!say"){actor="pembeli";ses.pembeli=null;pend=null;courier="dingin";aiBusy=false;jump("ai-kebutuhan");say(ACTORS.pembeli.ai[0][1])}
  else if(t==="!ai")jump("ai-kebutuhan");
  else if(t==="!ans"){jump("ai-kebutuhan");if(!pend){pend={q:20,rest:[{i:8,q:10}]}}say("Ya, dari dua penjual")}
  else if(t==="!eval"){jump("penawaran");if(!runs["of-"+persona])D.evalof()}
  else if(t==="!prio"){runs["of-"+persona]={at:4,done:true};if(!OF()[0].sent){prio[persona]="harga";rekom()}jump("penawaran")}
  else jump(t);drawScen()}}
function drawScen(){const el=$("#scen");if(!el)return;const L=SCEN[pkey()],m=L.findIndex(x=>x[1].split(":")[0]===cur);if(!L[scenPick]||(L[scenPick][1][0]!=="!"&&L[scenPick][1].split(":")[0]!==cur&&m>=0))scenPick=m;const vis=L[scenPick]&&(L[scenPick][1][0]==="!"?["ai-kebutuhan","penawaran"].includes(cur):L[scenPick][1].split(":")[0]===cur);
 el.innerHTML=L.map((x,k)=>'<button class="sc" data-p="step|'+k+'"'+(vis&&k===scenPick?' aria-current="step"':"")+"><b>"+(k+1)+"</b><span>"+x[0]+"</span></button>").join("");
 $$("#pact button").forEach(b=>b.setAttribute("aria-pressed",b.dataset.p==="actor|"+pkey()))}
function drawPanel(){$$("#pcond button").forEach(b=>b.setAttribute("aria-pressed",b.dataset.p==="cond|"+cond));$$("#pth button").forEach(b=>b.setAttribute("aria-pressed",b.dataset.p==="theme|"+theme))}
function drawIndex(q){const G={};S.forEach(s=>{if(!q||(s[2]+s[1]).toLowerCase().includes(q))(G[s[1]]=G[s[1]]||[]).push(s)});$("#ix").innerHTML=Object.keys(G).map(g=>"<h3><span>"+g+"</span><span>"+G[g].length+"</span></h3>"+G[g].map(s=>'<button class="ix" data-id="'+s[0]+'" data-p="ix|'+s[0]+'"'+(s[0]===cur?' aria-current="true"':"")+">"+s[2]+"</button>").join("")).join("")||'<p class="foot">Tidak ada halaman yang cocok.</p>'}
const pb=(k,a)=>a.map(x=>'<button data-p="'+k+"|"+x[1]+'">'+x[0]+"</button>").join("");
$("#pact").innerHTML=pb("actor",[["Pembeli","pembeli"],["Petani","petani"],["Nelayan","nelayan"],["Koperasi","koperasi"],["Admin","admin"]]);
$("#pcond").innerHTML=pb("cond",[["Normal","normal"],["Memuat","memuat"],["Kosong","kosong"],["Gagal","gagal"]]);
$("#pth").innerHTML=pb("theme",[["Terang","terang"],["Gelap","gelap"]]);
applyTheme();drawIndex("");drawPanel();render("fade");
