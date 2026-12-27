"use strict";
const $=s=>document.querySelector(s), $$=s=>[...document.querySelectorAll(s)];
const rp=n=>(n<0?"−":"")+"Rp"+Math.abs(Math.round(n)).toLocaleString("id-ID");
const esc=s=>String(s).replace(/[&<>"']/g,c=>({"&":"&amp;","<":"&lt;",">":"&gt;",'"':"&quot;","'":"&#39;"}[c]));
const qf=q=>String(Math.round(q*100)/100).replace(".",",");
const pct=(v,b)=>Math.round(Math.abs(1-v/b)*100);
const vs=(v,b)=>v===b?"Sama dengan acuan":pct(v,b)+"% di "+(v<b?"bawah":"atas")+" acuan";
/* Semua angka, nama, dan resi di prototipe ini adalah data contoh. Hari simulasi: Rabu 16 Des 2026. */
const PRODUCTS=[
 {n:"Ikan Kembung",v:38000,bv:42000,u:"/kg",seller:"H. Bahar",r:"4,9",rv:312,f:"Mendarat 05.40",sl:"Jumat 18 Des",stock:46,sold:1240,img:"kembung",cat:"ikan",note:"Ukuran sedang, 4 sampai 5 ekor per kilo. Disimpan di es sejak mendarat."},
 {n:"Cabai Merah Besar",v:46500,bv:51000,u:"/kg",seller:"Koperasi Tani Makmur",r:"4,8",rv:204,f:"Panen kemarin",sl:"Minggu 20 Des",stock:84,sold:860,img:"cabai",cat:"sayur",note:"Sortiran tangan, tangkai utuh."},
 {n:"Beras Premium 5 kg",v:68000,bv:72500,u:"/sak",seller:"Koperasi Tani Makmur",r:"4,9",rv:187,f:"Giling 14 Des",sl:"Maret 2027",stock:240,sold:640,img:"beras",cat:"pokok",note:"Pulen, kemasan 5 kg."},
 {n:"Telur Ayam Negeri",v:27500,bv:29000,u:"/kg",seller:"Koperasi Tani Makmur",r:"4,7",rv:143,f:"Ambil pagi ini",sl:"30 Des",stock:30,sold:520,img:"telur",cat:"pokok",note:"Sekitar 16 butir per kilo."},
 {n:"Paket Sayur Dapur",v:35000,bv:39000,u:"/paket",seller:"Koperasi Tani Makmur",r:"4,8",rv:96,f:"Petik subuh",sl:"Kamis 17 Des",stock:46,sold:430,img:"sayur",cat:"sayur",note:"Sawi, kangkung, terong, dan kacang panjang."},
 {n:"Ikan Tongkol",v:34000,bv:37500,u:"/kg",seller:"H. Bahar",r:"4,8",rv:155,f:"Mendarat 05.40",sl:"Jumat 18 Des",stock:18,sold:980,img:"tongkol",cat:"ikan",note:"Utuh, sekitar 8 ons per ekor."},
 {n:"Kakap Merah",v:78000,bv:85000,u:"/kg",seller:"H. Bahar",r:"4,9",rv:88,f:"Mendarat 05.40",sl:"Jumat 18 Des",stock:12,sold:310,img:"kakap",cat:"ikan",note:"1 sampai 1,5 kg per ekor, sisik dibersihkan atas permintaan."},
 {n:"Kakap Merah",v:80000,bv:85000,u:"/kg",seller:"Pak Samsul",r:"4,7",rv:61,f:"Mendarat 04.50",sl:"Jumat 18 Des",stock:14,sold:190,img:"ikan",cat:"ikan",note:"Tangkapan Galang, 1 kg per ekor."},
 {n:"Cabai Rawit",v:56000,bv:62000,u:"/kg",seller:"Pak Darman",r:"4,9",rv:118,f:"Panen kemarin",sl:"Sabtu 19 Des",stock:40,sold:470,img:"rawit",cat:"sayur",note:"Rawit merah, dipetik matang."}
];
PRODUCTS.forEach(p=>{p.p=rp(p.v);p.b="acuan "+rp(p.bv)});
const unit=i=>PRODUCTS[i].u.slice(1), qt=(i,q)=>qf(q)+" "+unit(i);
const SELLERS={
 "H. Bahar":{role:"Nelayan",loc:"Barelang, Batam",r:"4,9",n:312,sales:1240,ini:"HB",reply:"15 menit"},
 "Pak Samsul":{role:"Nelayan",loc:"Galang, Batam",r:"4,7",n:61,sales:190,ini:"PS",reply:"30 menit"},
 "Pak Darman":{role:"Petani",loc:"Sembulang, Batam",r:"4,9",n:118,sales:470,ini:"PD",reply:"20 menit"},
 "Koperasi Tani Makmur":{role:"Koperasi",loc:"Sekupang, Batam",r:"4,8",n:630,sales:2450,ini:"TM",reply:"10 menit"}
};
const IC={
 home:'<path d="M4 11.5 12 4l8 7.5V19a1.8 1.8 0 0 1-1.8 1.8H5.8A1.8 1.8 0 0 1 4 19Z"/><path d="M9.5 20.8v-5.6h5v5.6"/>',
 grid:'<rect x="4" y="4" width="7" height="7" rx="2"/><rect x="13" y="4" width="7" height="7" rx="2"/><rect x="4" y="13" width="7" height="7" rx="2"/><rect x="13" y="13" width="7" height="7" rx="2"/>',
 spark:'<path d="M11 4l1.9 5.6 5.6 1.9-5.6 1.9L11 19l-1.9-5.6L3.5 11.5l5.6-1.9Z"/><path d="M18.5 16.5v4M16.5 18.5h4"/>',
 cart:'<path d="M5.6 8h15L19 15.2a1.8 1.8 0 0 1-1.8 1.4H9.4a1.8 1.8 0 0 1-1.8-1.4L5.4 4H3"/><circle cx="10" cy="20.2" r="1.2"/><circle cx="17" cy="20.2" r="1.2"/>',
 user:'<circle cx="12" cy="8" r="4"/><path d="M4.5 20.5c1.4-3.4 4.2-5 7.5-5s6.1 1.6 7.5 5"/>',
 bell:'<path d="M6 16v-5a6 6 0 0 1 12 0v5l1.5 2.5h-15Z"/><path d="M10 21a2.2 2.2 0 0 0 4 0"/>',
 search:'<circle cx="11" cy="11" r="6.5"/><path d="m20 20-4.3-4.3"/>',chev:'<path d="m9 5 7 7-7 7"/>',back:'<path d="m15 5-7 7 7 7"/>',
 star:'<path d="m12 3.5 2.6 5.3 5.9.9-4.3 4.1 1 5.8-5.2-2.7-5.2 2.7 1-5.8L3.5 9.7l5.9-.9Z"/>',
 leaf:'<path d="M5 19C5 11 10 5 20 4c0 10-6 15-13 15"/><path d="M5 19c2-5 5-8.5 9-11"/>',
 shield:'<path d="M12 3 5 5.8v5.4c0 4.6 3 7.9 7 9.8 4-1.9 7-5.2 7-9.8V5.8Z"/><path d="m9 11.8 2.2 2.2L15.4 9.6"/>',
 truck:'<path d="M3 7h11v9H3zM14 10h4l3 3v3h-7"/><circle cx="7" cy="18" r="1.8"/><circle cx="17" cy="18" r="1.8"/>',
 pin:'<path d="M12 21s-6.5-5.4-6.5-10.5a6.5 6.5 0 0 1 13 0C18.5 15.6 12 21 12 21Z"/><circle cx="12" cy="10.5" r="2.3"/>',
 mail:'<rect x="3" y="5.5" width="18" height="13" rx="2.5"/><path d="m4 7 8 6 8-6"/>',
 lock:'<rect x="5" y="10.5" width="14" height="9.5" rx="2.5"/><path d="M8 10.5V8a4 4 0 0 1 8 0v2.5"/>',
 cam:'<path d="M4 8h3l2-2.5h6L17 8h3a1 1 0 0 1 1 1v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V9a1 1 0 0 1 1-1Z"/><circle cx="12" cy="13.5" r="3.4"/>',
 mic:'<rect x="9" y="3" width="6" height="11" rx="3"/><path d="M5.5 11a6.5 6.5 0 0 0 13 0M12 17.5V21"/>',
 send:'<path d="M12 19V5M5.5 11.5 12 5l6.5 6.5"/>',wallet:'<rect x="3" y="6" width="18" height="13" rx="3"/><path d="M3 10h18M16.5 15h.01"/>',
 chart:'<path d="M4 17l5-5 4 3 7-8"/><path d="M4 21h16"/>',box:'<path d="m12 3 8 4v10l-8 4-8-4V7Z"/><path d="m4 7 8 4 8-4M12 11v10"/>',
 users:'<circle cx="9" cy="8.5" r="3.5"/><path d="M3 20c.9-3.2 3.1-4.8 6-4.8s5.1 1.6 6 4.8M16 5.4a3.5 3.5 0 0 1 0 6.2M18.4 15.6c1.5.7 2.4 2.1 2.9 4.4"/>',
 doc:'<path d="M7 3h7l4 4v14H7Z"/><path d="M14 3v4h4M10 12h5M10 16h5"/>',check:'<path d="m4.5 12.5 5 5L19.5 7"/>',
 clock:'<circle cx="12" cy="12" r="8.5"/><path d="M12 7.5V12l3 2"/>',tag:'<path d="M3.5 12.5v-9h9L21 12l-8.5 8.5Z"/><circle cx="8" cy="8" r="1.4"/>',
 gear:'<path d="M4 7h9M17 7h3M4 17h3M11 17h9"/><circle cx="15" cy="7" r="2"/><circle cx="9" cy="17" r="2"/>',
 fish:'<path d="M6 12.5c2-3.6 5-5.5 8-5.5 3 0 5.4 1.9 7 4.7-2 3-4.8 4.8-7.8 4.8-2.9 0-5.6-1.3-7.2-4Zm0 0L3 9v7Z"/><path d="M16.6 11h.01"/>',
 scale:'<path d="M12 4v16M7 20h10M5 7h14M5 7l-2.5 6h5ZM19 7l-2.5 6h5Z"/>',
 snow:'<path d="M12 3v18M4.2 7.5l15.6 9M19.8 7.5l-15.6 9"/>',alert:'<path d="M12 4 2.8 20h18.4Z"/><path d="M12 10v4.5M12 17.4h.01"/>',
 refresh:'<path d="M20 12a8 8 0 1 1-2.3-5.6M20 3.5V8h-4.5"/>',cal:'<rect x="3.5" y="5" width="17" height="16" rx="3"/><path d="M3.5 10h17M8 3v4M16 3v4"/>',
 eye:'<path d="M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12Z"/><circle cx="12" cy="12" r="3"/>',
 plus:'<path d="M12 5v14M5 12h14"/>',minus:'<path d="M5 12h14"/>',close:'<path d="M6 6l12 12M18 6 6 18"/>',chat:'<path d="M4 5h16v11H11l-4.5 3.5V16H4Z"/>',
 sort:'<path d="M7 5v14M7 19l-3-3M7 19l3-3M17 19V5M17 5l-3 3M17 5l3 3"/>',moon:'<path d="M19.5 14.5A8 8 0 0 1 9.5 4.5a8 8 0 1 0 10 10Z"/>',wifi:'<path d="M3 3l18 18M8.5 15.5a5 5 0 0 1 5-1M5 12a10 10 0 0 1 4-2.4M14 9.2a10 10 0 0 1 5 2.8M12 19h.01"/>'
};
const ic=n=>'<svg class="i" viewBox="0 0 24 24" aria-hidden="true">'+(IC[n]||IC.grid)+'</svg>';
const LOGO='<span class="logo"><svg viewBox="0 0 34 22" aria-hidden="true"><path d="M1 13h32" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"/><path d="M12 13c2.6-5 6.2-7.6 9.6-7.6S27.500 8 30 11" stroke="#20B2AA" stroke-width="2.4" fill="none" stroke-linecap="round"/><circle cx="12" cy="13" r="4.200" fill="#20B2AA"/></svg>JALA</span>';

/* ---------- 62 halaman: id, kelompok, nama ---------- */
const S=[
["splash","Umum","Splash"],["pilih-peran","Umum","Pilih peran"],["masuk","Umum","Masuk"],["daftar","Umum","Daftar"],["otp","Umum","Verifikasi OTP"],["lupa-sandi","Umum","Lupa kata sandi"],["profil","Umum","Profil"],["alamat","Umum","Alamat"],["notifikasi","Umum","Notifikasi"],["pengaturan","Umum","Pengaturan"],["bantuan","Umum","Bantuan"],["ai-kebutuhan","Umum","JALA AI"],
["beranda","Pembeli","Beranda"],["katalog","Pembeli","Katalog"],["detail-produk","Pembeli","Detail produk"],["profil-penjual","Pembeli","Profil penjual"],["ai-klarifikasi","Pembeli","Klarifikasi agen"],["ai-draf","Pembeli","Draf pesanan"],["keranjang","Pembeli","Keranjang"],["checkout","Pembeli","Checkout"],["pembayaran","Pembeli","Pembayaran"],["tracking","Pembeli","Lacak pesanan"],["konfirmasi","Pembeli","Konfirmasi terima"],["ulasan","Pembeli","Ulasan"],["sengketa","Pembeli","Sengketa"],["chat-penjual","Pembeli","Chat penjual"],["riwayat","Pembeli","Pesanan"],["preorder","Pembeli","Preorder panen"],["langganan","Pembeli","Langganan"],["riwayat-harga","Pembeli","Riwayat harga"],["penyesuaian-berat","Pembeli","Penyesuaian berat"],["garansi","Pembeli","Garansi segar"],
["penjual-beranda","Petani/Nelayan","Beranda"],["buat-listing","Petani/Nelayan","Listing baru"],["listing-klarifikasi","Petani/Nelayan","Lengkapi listing"],["draf-listing","Petani/Nelayan","Draf listing"],["produk-saya","Petani/Nelayan","Produk"],["penawaran","Petani/Nelayan","Penawaran"],["detail-penawaran","Petani/Nelayan","Detail penawaran"],["pesanan-masuk","Petani/Nelayan","Pesanan"],["kirim-resi","Petani/Nelayan","Kirim pesanan"],["dompet","Petani/Nelayan","Dompet"],["statistik-penjual","Petani/Nelayan","Statistik"],["draf-offline","Petani/Nelayan","Draf offline"],
["koperasi-beranda","Koperasi","Beranda"],["anggota-binaan","Koperasi","Anggota"],["upload-panen","Koperasi","Catatan panen"],["review-ekstraksi","Koperasi","Periksa bacaan"],["draf-produk-binaan","Koperasi","Draf per binaan"],["verifikasi-anggota","Koperasi","Verifikasi anggota"],["stok-gudang","Koperasi","Stok gudang"],["pesanan-binaan","Koperasi","Pesanan"],["pengiriman-koperasi","Koperasi","Pengiriman"],["laporan-koperasi","Koperasi","Laporan"],
["admin-dashboard","Admin","Kasus"],["detail-kasus","Admin","Detail kasus"],["tindakan-ai","Admin","Daftar tindakan"],["moderasi","Admin","Moderasi"],["transaksi","Admin","Transaksi"],["harga-bapanas","Admin","Harga acuan"],["audit-log","Admin","Audit log"],["laporan-admin","Admin","Laporan"]
];
const byId={};S.forEach((s,i)=>byId[s[0]]=i);
const GROUP_ACTOR={"Pembeli":"pembeli","Petani/Nelayan":"penjual","Koperasi":"koperasi","Admin":"admin"};

/* ---------- state ---------- */
let actor="pembeli",persona="petani",cur="beranda",stack=[],sel={p:0,seller:"H. Bahar",offer:0,kasus:0,order:0,member:0,job:0};
let theme="terang",solid=false,cond="normal",sortBy="hemat",filt="semua",query="",payPick="DANA",payState="",courier="dingin",delivery="Kamis 17 Des, 07.00 sampai 09.00";
const cart={},agreed={};
const price=i=>agreed[i]||PRODUCTS[i].v;
const items=()=>Object.keys(cart).map(i=>({i:+i,q:cart[i]}));
const sumV=a=>a.reduce((s,x)=>s+price(x.i)*x.q,0), sumB=a=>a.reduce((s,x)=>s+PRODUCTS[x.i].bv*x.q,0);
const sellersOf=a=>[...new Set(a.map(x=>PRODUCTS[x.i].seller))];
const COUR={dingin:["Kurir pendingin JALA","Diantar terpisah per penjual",a=>12000*sellersOf(a).length],kargo:["Kargo pendingin gabungan","Satu kedatangan, minimal 20 kg",a=>35000],reguler:["Kurir reguler","Tanpa pendingin, per penjual",a=>8000*sellersOf(a).length],ambil:["Ambil di titik kumpul","Dermaga Barelang, buka 06.00",a=>0]};
const needCold=a=>!!tg.c&&a.some(x=>["ikan","sayur"].includes(PRODUCTS[x.i].cat));
const ship=a=>{if(courier==="reguler"&&needCold(a))courier="dingin";if(courier==="kargo"&&a.length&&kgOf(a)<20)courier="dingin";return a.length?COUR[courier][2](a):0};
const totals=a=>{const sub=sumV(a),on=ship(a),fee=a.length?2000:0;return{sub,on,fee,save:sumB(a)-sub,total:sub+on+fee}};
const kgOf=a=>a.reduce((s,x)=>s+(x.i===2?x.q*5:x.q),0);
const STG=["Dibayar","Diproses","Dikirim","Tiba","Selesai"];
const orders=[
 {id:"JLA-1612-8841",items:[{i:0,q:2},{i:1,q:1},{i:2,q:1}],on:24000,st:2,d:"Hari ini",eta:"Hari ini, 15.45"},
 {id:"JLA-1212-7310",items:[{i:1,q:1},{i:4,q:1}],on:12000,st:4,d:"12 Des",rate:5},
 {id:"JLA-0512-6921",items:[{i:2,q:2}],on:12000,st:4,d:"5 Des",rate:5},
 {id:"JLA-2811-6108",items:[{i:3,q:2}],on:12000,st:4,d:"28 Nov",refund:13750}
];
const oTotal=o=>sumV(o.items)+o.on+2000;
const LISTDATA={
 petani:{who:"Pak Darman",ini:"PD",prod:8,say:"Cabai merah keriting, kira-kira dua puluh lima, dipanen kemarin sore di Sembulang.",n:"Cabai Merah Keriting",q:25,v:45000,bv:49000,img:"cabai",t:"Dipanen 15 Des, sore",buy:6,place:"Sembulang"},
 nelayan:{who:"H. Bahar",ini:"HB",prod:0,say:"Selar kuning, kira-kira tiga puluh, ditangkap tadi subuh di Barelang.",n:"Selar Kuning",q:30,v:33000,bv:36000,img:"ikan",t:"Ditangkap 16 Des, subuh",buy:8,place:"Barelang"}
};
const mine={petani:[{n:"Cabai Rawit",p:8,q:40,sl:3},{n:"Cabai Merah Besar",p:1,q:12,sl:4}],nelayan:[{n:"Ikan Kembung",p:0,q:46,sl:2},{n:"Ikan Tongkol",p:5,q:18,sl:2},{n:"Kakap Merah",p:6,q:12,sl:2}]};
const mkOffers=(p,a)=>a.map((x,k)=>({k,p,who:x[0],q:x[1],v:x[2],ord:x[3],r:x[4],when:x[5],rec:null,cv:0,why:"",sent:false}));
const offers={petani:mkOffers(8,[["Warung Apip",10,54000,3,"4,8","08.10"],["Kantin Polibatam",25,47000,14,"4,9","07.32"],["Resto Seafood Barelang",30,50000,9,"4,7","06.55"]]),
 nelayan:mkOffers(0,[["Warung Bu Sari",20,35000,14,"4,9","08.20"],["Resto Seafood Barelang",30,36000,9,"4,7","07.45"],["Kantin Polibatam",15,33000,8,"4,8","07.02"]])};
let prio={petani:"",nelayan:""};
const inbox={
 petani:[{id:"JLA-1612-8850",who:"Bu Sari",p:8,q:5,st:"baru",by:"Hari ini 13.00"},{id:"JLA-1612-8847",who:"Rumah Makan Pesisir",p:1,q:8,st:"baru",by:"Hari ini 13.00"},{id:"JLA-1512-8790",who:"Kantin Polibatam",p:8,q:10,st:"terkirim",by:"Kemarin",resi:"JNK-88120931"}],
 nelayan:[{id:"JLA-1612-8841",who:"Warung Apip",p:0,q:2,st:"baru",by:"Hari ini 13.00"},{id:"JLA-1612-8839",who:"Bu Sari",p:0,q:8,st:"baru",by:"Hari ini 13.00"},{id:"JLA-1512-8788",who:"Resto Seafood Barelang",p:5,q:12,st:"terkirim",by:"Kemarin",resi:"JNK-88120877"}]};
const saldo={petani:1840000,nelayan:2418500};
const LD={img:false,rec:0,tx:"",unit:"",store:"",v:0,done:false};
let offl=[{n:"Listing baru, 18 kg",d:"Disimpan 05.52",go:"draf-listing",ic:"doc"},{n:"3 foto hasil panen",d:"Disimpan 06.10",go:"buat-listing",ic:"cam"}];
/* koperasi */
const MEM=[["Pak Darman","Cabai","Sembulang",470,1],["Bu Lastri","Sayur","Marina",430,1],["Pak Umar","Beras","Sekupang",640,1],["Pak Rudi","Telur","Sekupang",0,0],["Bu Sani","Cabai","Tembesi",122,1],["Pak Samsul","Ikan","Galang",190,1],["Bu Wati","Sayur","Marina",210,1],["Pak Joko","Cabai","Sembulang",96,1],["Bu Ningsih","Telur","Tembesi",178,1],["Pak Asep","Sayur","Rempang",84,1],["Pak Yanto","Ikan","Barelang",256,1],["Bu Rahma","Sayur","Rempang",73,1],["Pak Dedi","Ikan","Galang",141,1],["Bu Tuti","Cabai","Tembesi",65,1],["Pak Hasan","Beras","Sekupang",112,1]].map((m,k)=>({k,n:m[0],c:m[1],l:m[2],s:m[3],ok:!!m[4],ini:m[0].split(" ").map(w=>w[0]).join("")}));
const EX=[{n:"Pak Darman",c:"Cabai Rawit",q:40,u:"kg",d:"15 Des",p:8,raw:"Darman  rawit 40"},{n:"Bu Lastri",c:"Paket Sayur Dapur",q:46,u:"paket",d:"16 Des",p:4,raw:"Lastri  sayur 46 pkt"},{n:"Pak Umar",c:"Beras Premium 5 kg",q:240,u:"sak",d:"14 Des",p:2,raw:"Umar  beras 240 sak"},{n:"Pak Rudi",c:"Telur Ayam Negeri",q:0,u:"kg",d:"16 Des",p:3,raw:"Rudi  telur ?0",ask:"Angka pertama tidak terbaca. Berapa kilo telurnya?",o:[["30 kg",30],["80 kg",80]]},{n:"",c:"Cabai Merah Besar",q:22,u:"kg",d:"15 Des",p:1,raw:"Sari  cbi mrh 22",ask:"Tidak ada binaan bernama Sari. Siapa pemilik catatan ini?",o:[["Bu Sani","Bu Sani"],["Bu Tuti","Bu Tuti"]]}];
let coop={photo:0,read:false,off:{},pub:false,plan:false};
const JOBS=[{who:"Pak Darman",items:"Cabai rawit 15 kg",to:"Warung Apip, Bu Sari",v:840000,t:"06.30",pl:"Sembulang",resi:"",st:0},{who:"Bu Lastri",items:"Sayur 18 paket",to:"Kantin Polibatam",v:630000,t:"07.10",pl:"Marina",resi:"",st:0},{who:"Pak Umar",items:"Beras 10 sak",to:"Kantin Polibatam, Warung Apip",v:680000,t:"07.40",pl:"Sekupang",resi:"",st:0}];
const JST=["Dijadwalkan","Dikirim","Tiba"];
const stock=[["Beras",1200,300,"kg"],["Cabai",106,40,"kg"],["Sayur",46,30,"paket"],["Telur",30,50,"kg"]];
/* admin */
const CASES=[
 {k:0,t:"Harga cabai jauh di atas acuan",s:"Cabai Merah, Toko Segar Jaya",lv:"Tinggi",v:122000,bv:51000,ev:[["Akun penjual","Umur 2 hari, belum diverifikasi"],["Riwayat jual","0 pesanan"],["Riwayat penawaran","Tidak ada"],["Pembeli terdampak","Belum ada"]],unsure:"Penjual bisa saja salah ketik angka. Belum ada transaksi untuk memastikan niatnya.",act:[["Nonaktifkan produk sementara","Produk hilang dari katalog, bisa dipulihkan",1],["Minta penjual memperbaiki harga","Notifikasi dengan batas 24 jam",0]],dir:""},
 {k:1,t:"Sayur mendekati kedaluwarsa",s:"Paket Sayur, 12 paket tersisa",lv:"Sedang",ev:[["Masa layak","Habis Kamis 17 Des"],["Stok tersisa","12 dari 46 paket"],["Laju jual","4 paket per hari"],["Penjual","Bu Lastri, rating 4,8"]],unsure:"Sisa 8 paket kemungkinan tidak terjual. Penjual belum menurunkan harga.",act:[["Sarankan potongan harga ke penjual","Penjual yang memutuskan",0],["Tutup listing setelah masa layak habis","Kamis 17 Des, 23.59",0]],dir:""},
 {k:2,t:"Pesanan tertahan di Diproses",s:"JLA-1412-8702, sudah 46 jam",lv:"Tinggi",ev:[["Dibayar","14 Des, 09.12"],["Resi","Belum diisi"],["Riwayat penjual","3 dari 40 pesanan terlambat"],["Dana","Rp412.000 di escrow"]],unsure:"Data kurir kosong. Barang bisa saja sudah diambil tanpa resi.",act:[["Hubungi kurir untuk cek penjemputan","Pesan ke Kurir JALA",0],["Kembalikan dana jika resi kosong","Rp412.000 ke pembeli, 24 jam lagi",1]],dir:""}
];
let actOff={},riskOk={},execd=false;
const MOD={listing:[["Foto tidak sesuai produk","Dilaporkan 3 pembeli"],["Klaim organik tanpa bukti","Perlu sertifikat"]],ulasan:[["Ulasan memuat nomor HP","Mengajak transaksi di luar JALA"],["Ulasan sama dari 4 akun","Pola kata identik"]],chat:[["Ajakan bayar di luar JALA","Dana pembeli tidak terlindungi"],["Tautan mencurigakan","Dilaporkan 2 pengguna"]]};
let modTab="listing";
const audit=[{t:"07.45",w:"Sistem",a:"Dana JLA-1212-7310 cair setelah pembeli konfirmasi",ic:"wallet"},{t:"06.05",w:"Agen",a:"Memeriksa 214 produk terhadap harga acuan baru",ic:"spark"},{t:"06.00",w:"Sistem",a:"Harga acuan Bapanas diperbarui",ic:"tag"}];
const logA=(w,a,i)=>audit.unshift({t:"09.41",w,a,ic:i||"spark"});
const REF=[["Cabai Rawit",62000,"kg"],["Cabai Merah Besar",51000,"kg"],["Beras Premium",14500,"kg"],["Telur Ayam",29000,"kg"],["Ikan Kembung",42000,"kg"],["Ikan Tongkol",37500,"kg"],["Bawang Merah",38000,"kg"]];
const notes={
 pembeli:[{ic:"truck",t:"Pesananmu di jalan",s:"Tiba hari ini, 15.45",w:"09.12",go:"tracking:0",un:1},{ic:"tag",t:"Cabai merah turun 8%",s:"Sekarang Rp46.500/kg",w:"06.05",go:"detail-produk:1",un:1,harga:1},{ic:"wallet",t:"Pengembalian dana selesai",s:"Rp13.750 untuk telur",w:"30 Nov",go:"riwayat"}],
 penjual:[{ic:"tag",t:"3 penawaran masuk",s:"Total permintaan melebihi stokmu",w:"08.20",go:"penawaran",un:1},{ic:"box",t:"2 pesanan perlu dikemas",s:"Kurir datang 13.00",w:"07.50",go:"pesanan-masuk",un:1}],
 koperasi:[{ic:"doc",t:"2 foto catatan menunggu",s:"Dikirim Bu Lastri dan Pak Umar",w:"08.05",go:"upload-panen",un:1},{ic:"users",t:"Pak Rudi minta verifikasi",s:"Berkas lengkap",w:"Kemarin",go:"verifikasi-anggota",un:1}],
 admin:[{ic:"alert",t:"3 kasus butuh arahan",s:"2 prioritas tinggi",w:"06.10",go:"admin-dashboard",un:1}]};
const push=(a,ic,t,s,go)=>notes[a].unshift({ic,t,s,w:"Baru saja",go,un:1});
const addr=[{n:"Warung Apip",a:"Jl. Ahmad Yani, Batam Center, Batam 29432",x:"Dekat pasar pagi",m:1},{n:"Rumah",a:"Tiban Indah, Sekupang, Batam 29425",x:""}];
const pay=[["DANA","Saldo Rp3.120.000",1],["OVO","Belum terhubung",0],["Virtual Account BRI","Bayar dari ATM atau BRImo",1],["Virtual Account BCA","Bayar dari ATM atau m-BCA",1],["QRIS","Semua e-wallet dan m-banking",1]];
const chats={"H. Bahar":[["them","Pagi, kembung hari ini ukuran sedang, 4 sampai 5 ekor per kilo."],["me","Saya ambil 2 kg ya Pak, kirim pakai pendingin."],["them","Siap, saya kemas sekarang."]]};
const chatOf=n=>chats[n]||(chats[n]=[["them","Halo, ada yang bisa saya bantu?"]]);
/* tawaran pembeli: menunggu, balik, sepakat, tolak */
const deals=[{p:8,q:10,v:54000,ask:0,st:"menunggu"}];
const notesOf=a=>notes[a].filter(n=>!n.harga||tg.n);
const subs={on:false,q:{0:5,4:2,3:2},day:"Senin 07.00",ai:true,rem:true};
let alertOn=false,draftQ=null,dispute={why:"Tidak segar",photo:false},conf={photo:false,cold:true,w:true},rate={n:0,tags:{}},poQ=10;
const ACTORS={
 pembeli:{label:"Pembeli",home:"beranda",tabs:[["home","Beranda","beranda"],["grid","Katalog","katalog"],["spark","AI","ai-kebutuhan"],["clock","Pesanan","riwayat"],["user","Profil","profil"]],
  ai:[["20 kg kakap, 10 kg rawit","Saya butuh 20 kg kakap dan 10 kg cabai rawit untuk hari Jumat"],["Belanja 3 hari, 250 ribu","Belanja buat 4 orang, 3 hari, budget 250 ribu"],["Pesananku di mana?","Pesananku di mana sekarang?"],["Harga yang turun","Harga apa yang lagi turun hari ini?"]]},
 penjual:{label:"Petani / Nelayan",home:"penjual-beranda",tabs:[["home","Beranda","penjual-beranda"],["leaf","Produk","produk-saya"],["spark","AI","ai-kebutuhan"],["box","Pesanan","pesanan-masuk"],["user","Profil","profil"]],
  ai:[["Nilai penawaran masuk","Ada penawaran masuk?"],["Buat listing","Buat listing baru"],["Pesanan hari ini","Pesanan apa yang harus kusiapkan?"],["Saldo","Saldo dompetku berapa?"]]},
 koperasi:{label:"Koperasi",home:"koperasi-beranda",tabs:[["home","Beranda","koperasi-beranda"],["users","Anggota","anggota-binaan"],["spark","AI","ai-kebutuhan"],["truck","Pesanan","pesanan-binaan"],["user","Profil","profil"]],
  ai:[["Catatan yang ragu","Catatan panen mana yang perlu diperiksa?"],["Stok menipis","Stok gudang apa yang menipis?"],["Jadwal kumpul","Jadwal kumpul hari ini gimana?"],["Belum verifikasi","Anggota siapa yang belum verifikasi?"]]},
 admin:{label:"Admin",home:"admin-dashboard",tabs:[["alert","Kasus","admin-dashboard"],["shield","Moderasi","moderasi"],["spark","AI","ai-kebutuhan"],["wallet","Transaksi","transaksi"],["user","Profil","profil"]],
  ai:[["Kasus hari ini","Anomali hari ini apa saja?"],["Tindakan menunggu","Tindakan apa yang menunggu persetujuan?"],["Dana di escrow","Escrow yang tertahan berapa?"],["Antrean moderasi","Antrean moderasi isinya apa?"]]}
};
const TAB_OF={"detail-produk":1,"profil-penjual":1,preorder:0,langganan:0,"riwayat-harga":0,tracking:3,"chat-penjual":3,garansi:3,"penyesuaian-berat":3,"draf-offline":1,penawaran:3,"detail-penawaran":3,"kirim-resi":3,dompet:4,"statistik-penjual":4,"verifikasi-anggota":1,"pengiriman-koperasi":3,"laporan-koperasi":4,"laporan-admin":4,"harga-bapanas":4,"audit-log":4,alamat:4,pengaturan:4,bantuan:4,"tindakan-ai":0,"detail-kasus":0};
const AUTH=["splash","pilih-peran","masuk","daftar","otp","lupa-sandi"];
