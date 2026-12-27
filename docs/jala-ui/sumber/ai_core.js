/* ----- pemahaman kalimat ----- */
const normAi=s=>" "+String(s).toLowerCase().replace(/(\d)\.(?=\d{3}\b)/g,"$1").replace(/cab[ae]i? rawit/g,"rawit").replace(/[!?.;:()"']/g," ").replace(/\s+/g," ")+" ";
const hasAny=(t,words)=>words.some(w=>t.includes(w));
const WORD_NUM={setengah:.5,seperempat:.25,satu:1,dua:2,tiga:3,empat:4,lima:5,enam:6,tujuh:7,delapan:8,sembilan:9,sepuluh:10,sebelas:11};
function parseQtyFor(t,keys){
 const k=keys.join("|"),num="(\\d+(?:[.,]\\d+)?|setengah|seperempat|satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh)";
 let m=t.match(new RegExp("(?:"+k+")\\s*(?:sebanyak\\s*|sekitar\\s*|kira kira\\s*)?"+num+"\\s*(kg|kilo|sak|paket)?\\b"));
 if(!m)m=t.match(new RegExp(num+"\\s*(kg|kilo|sak|paket)?\\s*(?:"+k+")\\b"));
 if(!m)return null;
 let q=WORD_NUM[m[1]]!==undefined?WORD_NUM[m[1]]:parseFloat(m[1].replace(",","."));
 return {q:q,unit:m[2]||""};
}
function convertQty(i,parsed){
 if(!parsed)return 1;
 let q=parsed.q;
 if(i===2){ if(parsed.unit==="kg"||parsed.unit==="kilo"||(q>=5&&parsed.unit!=="sak"))q=Math.max(1,Math.round(q/5)); }
 if(i===4)q=Math.max(1,Math.round(q));
 return Math.max(.5,Math.round(q*2)/2);
}
function parseItems(t){
 /* daftar belanja dipecah per klausa (koma / dan / sama) supaya jumlah
    satu item tidak ketarik jadi jumlah item berikutnya */
 const clauses=t.split(/,(?!\d)|\bdan\b|\bsama\b|\bplus\b/).map(c=>" "+c.trim()+" ").filter(c=>c.trim());
 const items=[];let genericFish=false;
 const add=(i,q,explicit)=>{
   const ex=items.find(x=>x.i===i);
   if(ex){ex.q=q;ex.explicit=ex.explicit||explicit}else items.push({i:i,q:q,explicit:explicit});
 };
 (clauses.length?clauses:[t]).forEach(cl=>{
   let found=false;
   AI_PROD.forEach(ap=>{
     if(ap.keys.some(k=>cl.includes(" "+k)||cl.includes(k+" "))){
       found=true;
       const parsed=parseQtyFor(cl,ap.keys);
       add(ap.i,convertQty(ap.i,parsed),!!parsed);
     }
   });
   if(!found&&/\bikan\b/.test(cl)){
     genericFish=true;
     const parsed=parseQtyFor(cl,["ikan"]);
     add(0,convertQty(0,parsed),!!parsed);
   }
 });
 return {items:items,genericFish:genericFish};
}
function parseBudget(t){
 let m=t.match(/rp\s?([\d.]{4,})/);
 if(m)return parseInt(m[1].replace(/\./g,""),10);
 m=t.match(/(?:budget|bujet|maksimal|maks|di bawah|punya uang|uangku|dana)\D{0,14}(\d+(?:[.,]\d+)?)\s*(ribu|rb|juta|jt|k)?/);
 if(!m)m=t.match(/(\d+(?:[.,]\d+)?)\s*(ribu|rb|juta|jt)\b/);
 if(!m)return null;
 let v=parseFloat(m[1].replace(",","."));
 if(m[2]==="juta"||m[2]==="jt")v*=1000000; else if(m[2])v*=1000;
 return v>=10000?Math.round(v):null;
}
function trimDraftToBudget(d){
 const items=d.items.map(x=>({i:x.i,q:x.q}));
 const total=()=>items.reduce((a,x)=>a+price(x.i)*x.q,0)+shipFor(items);
 let guard=0;
 while(total()>d.budget&&guard++<60){
   const cand=items.filter(x=>x.q>(x.i===2||x.i===4?1:.5)).sort((a,b)=>PRODUCTS[b.i].v*b.q-PRODUCTS[a.i].v*a.q)[0];
   if(!cand)break;
   cand.q-=(cand.i===2||cand.i===4?1:.5);
 }
 while(total()>d.budget&&items.length>1){
   const drop=[4,3,1,5,0,2].find(i=>items.some(x=>x.i===i));
   if(drop===undefined)break;
   items.splice(items.findIndex(x=>x.i===drop),1);
 }
 return makeDraft(items,d.budget,d.note);
}
function priceReply(i){
 const p=PRODUCTS[i];
 return {r:"ai",h:"<b>"+p.n+"</b> hari ini <b>"+p.p+p.u+"</b> dari "+p.seller+", di bawah acuan Bapanas "+rp(p.bv)+p.u+". Stoknya "+qt(i,PRODUCTS[i].stock)+", "+p.f.toLowerCase()+".",
  card:productCard(i),
  acts:[["Detail produk","go","detail-produk:"+i],["Pasang pengingat harga","reminder",String(i)]],
  chips:[["Harga yang lain?","Harga semua produk berapa?"],["Yang lagi turun?","Harga apa yang lagi turun hari ini?"],["Susun belanja","Susun belanja buat 3 hari"]]};
}
/* ----- otak utama ----- */
function aiReply(raw){
 const t=normAi(raw);
 const {items,genericFish}=parseItems(t);
 const budget=parseBudget(t);
 /* ganti peran eksplisit */
 const roleMap=[["pembeli","pembeli"],["penjual","penjual"],["petani","penjual"],["nelayan","penjual"],["koperasi","koperasi"],["admin","admin"]];
 if(hasAny(t,["ganti peran","pindah peran","jadi peran","sebagai peran"])||/^ (jadi|sebagai) /.test(t)){
   const hit=roleMap.find(r=>t.includes(r[0]));
   if(hit&&hit[1]!==actor)return {r:"ai",h:"Siap, pindah ke peran <b>"+ACTORS[hit[1]].label+"</b>. Percakapan peran ini tetap tersimpan kalau kamu balik lagi.",
     acts:[["Pindah ke "+ACTORS[hit[1]].label,"switch",hit[1],"solid"]]};
   if(hit)return {r:"ai",h:"Kamu memang sedang berperan sebagai <b>"+ACTORS[actor].label+"</b>. Mau kubantu apa?",chips:ACTORS[actor].ai.slice()};
 }
 /* sapaan, kemampuan, terima kasih */
 if(/^\s*(halo|hai|hei|pagi|siang|sore|malam|assalamualaikum|permisi|tes|test|ping)\b/.test(t)&&t.trim().split(" ").length<=4)
   return {r:"ai",h:"Halo Apip. Mau kubantu apa hari ini? Tulis bebas saja, atau pilih salah satu di bawah.",chips:ACTORS[actor].ai.slice()};
 if(hasAny(t,["kamu bisa apa","bisa apa saja","kemampuan","fitur","siapa kamu","kamu siapa","help","bantuan ai","ngapain aja","bisa ngapain"]))
   return capabilitiesReply();
 if(hasAny(t,["terima kasih","makasih","thanks","mantap","keren","bagus"]))
   return {r:"ai",h:"Sama-sama, Apip. Kalau ada yang lain, belanja, harga, pesanan, komplain, tulis saja di sini.",chips:ACTORS[actor].ai.slice()};
 if(hasAny(t,["cuaca","berita","presiden","politik","bola","film"])&&actor!=="penjual")
   return {r:"ai",h:"Itu di luar wilayahku, aku khusus urusan pangan di JALA: belanja, harga, pesanan, listing, stok, sampai komplain. Yang itu aku bisa bantu sampai tuntas.",chips:ACTORS[actor].ai.slice()};
 /* skenario khusus aktor aktif */
 const actorHit=actor==="penjual"?penjualReply(t,raw):actor==="koperasi"?koperasiReply(t,raw):actor==="admin"?adminReply(t,raw):null;
 if(actorHit)return actorHit;
 /* lintas peran */
 if(actor!=="penjual"&&hasAny(t,["buat listing","mau jual","jual hasil","jual ikan","jual panen"]))
   return switchOffer("penjual","Mau jualan hasil panen atau tangkapan?");
 if(actor!=="koperasi"&&hasAny(t,["upload catatan","catatan panen anggota","anggota binaan saya"]))
   return switchOffer("koperasi","Mau mengurus catatan dan anggota binaan?");
 if(actor!=="admin"&&hasAny(t,["anomali","tindakan ai menunggu","bekukan akun"]))
   return switchOffer("admin","Itu data pengawasan platform.");
 if(actor!=="pembeli"&&hasAny(t,["belanja buat","kebutuhan dapur","susun belanja","budget belanja"]))
   return switchOffer("pembeli","Mau belanja kebutuhan dapur?");
 /* harga acuan Bapanas (semua aktor) */
 if(hasAny(t,["harga acuan","acuan bapanas","bapanas hari ini","daftar bapanas"]))
   return {r:"ai",h:"Acuan Bapanas hari ini (Panel Harga Pangan, diperbarui 06.00 WIB):<ul><li>Cabai merah besar <b>Rp51.000/kg</b></li><li>Beras premium <b>Rp14.500/kg</b></li><li>Telur ayam negeri <b>Rp29.000/kg</b></li><li>Ikan kembung <b>Rp42.000/kg</b></li><li>Bawang merah <b>Rp38.000/kg</b></li></ul>Harga di katalog JALA dibandingkan otomatis ke acuan ini.",
    acts:[["Halaman harga Bapanas","go","harga-bapanas"]],
    chips:[["Harga di JALA?","Harga semua produk berapa?"],["Yang lagi turun?","Harga apa yang lagi turun hari ini?"]]};
 /* ubah draf yang sedang berjalan */
 if(lastDraft&&actor==="pembeli"){
   const ganti=t.match(/ganti\s+(.+?)\s+(?:jadi|dengan|ke)\s+(.+)/);
   if(ganti){
     const from=parseItems(normAi(ganti[1])).items[0],to=parseItems(normAi(ganti[2])).items[0];
     if(from&&to){
       const items=lastDraft.items.map(x=>x.i===from.i?{i:to.i,q:x.q}:x);
       if(!items.some(x=>x.i===to.i))items.push({i:to.i,q:1});
       const d=makeDraft(items,lastDraft.budget);
       return draftReply(d,"Sudah kuganti <b>"+PRODUCTS[from.i].n+"</b> jadi <b>"+PRODUCTS[to.i].n+"</b> dengan jumlah yang sama.");
     }
   }
   if(hasAny(t,["tambah","nambah","masukkan","masukin"])&&items.length&&!hasAny(t,["keranjang"])){
     const merged=lastDraft.items.map(x=>({i:x.i,q:x.q}));
     items.forEach(x=>{const ex=merged.find(y=>y.i===x.i);if(ex)ex.q+=x.q;else merged.push({i:x.i,q:x.q})});
     const d=makeDraft(merged,lastDraft.budget);
     return draftReply(d,"Kutambahkan "+items.map(x=>"<b>"+PRODUCTS[x.i].n+" "+qtyText(x)+"</b>").join(", ")+" ke draf.");
   }
   if(hasAny(t,["kurangi","kurangin","kurang"])&&items.length){
     const merged=lastDraft.items.map(x=>({i:x.i,q:x.q})).map(x=>{
       const hit=items.find(y=>y.i===x.i); if(hit)x.q=Math.max(0,x.q-hit.q); return x;
     }).filter(x=>x.q>0);
     if(merged.length){const d=makeDraft(merged,lastDraft.budget);
       return draftReply(d,"Sudah kukurangi. Ini draf terbarunya:");}
   }
   if(hasAny(t,["hapus","buang","coret","tidak usah","ga usah","nggak usah","tanpa"])&&items.length){
     const merged=lastDraft.items.filter(x=>!items.some(y=>y.i===x.i));
     if(merged.length){const d=makeDraft(merged,lastDraft.budget);
       return draftReply(d,"Sudah kuhapus "+items.map(x=>"<b>"+PRODUCTS[x.i].n+"</b>").join(", ")+" dari draf.");}
     return {r:"ai",h:"Kalau itu kuhapus, drafnya kosong. Mau mulai susun dari awal saja?",chips:[["Susun ulang","Susun belanja buat 3 hari"],["Lihat katalog","Buka katalog"]]};
   }
   const setQty=items.find(x=>x.explicit)&&hasAny(t,["jadikan","jadi","ubah jadi","set"]);
   if(setQty&&items.length===1){
     const merged=lastDraft.items.map(x=>x.i===setQty.i?{i:x.i,q:setQty.q}:x);
     if(!merged.some(x=>x.i===setQty.i))merged.push({i:setQty.i,q:setQty.q});
     const d=makeDraft(merged,lastDraft.budget);
     return draftReply(d,"Jumlah <b>"+PRODUCTS[setQty.i].n+"</b> kuubah jadi "+qtyText(setQty)+".");
   }
 }
 /* komplain & garansi */
 if(hasAny(t,["tidak segar","ga segar","nggak segar","busuk","layu","rusak","berat kurang","kurang berat","komplain","kecewa","refund","uang kembali","sengketa","klaim"]))
   return {r:"ai",h:"Maaf, itu tidak seharusnya terjadi. Dana pesananmu masih ditahan escrow, jadi belum lepas ke penjual. Foto barangnya dalam 2 jam setelah diterima, lalu ajukan klaim: pilih <b>ganti barang</b> atau <b>refund</b>. Admin meninjau maksimal 1×24 jam dan refund kembali ke metode pembayaranmu.",
    acts:[["Ajukan klaim / sengketa","go","sengketa","solid"],["Cara garansi kualitas","go","garansi"],["Chat penjual","go","chat-penjual"]],
    chips:[["Pesanan lain aman?","Pesananku di mana sekarang?"]]};
 if(hasAny(t,["garansi"]))
   return {r:"ai",h:"Garansi segar JALA: kalau barang tiba tidak segar, foto dalam 2 jam setelah diterima lalu ajukan klaim, ganti barang atau refund penuh, tanpa ribet. Dana escrow belum cair ke penjual sebelum kamu konfirmasi, jadi posisimu aman.",
    acts:[["Lihat garansi kualitas","go","garansi","solid"]],
    chips:[["Barangku tidak segar","Ikan yang datang tidak segar, gimana?"]]};
 /* lacak pesanan */
 if(hasAny(t,["pesananku","pesanan saya","lacak","tracking","resi","kapan sampai","di mana pesanan","status pesanan","sudah sampai mana"]))
   return {r:"ai",h:"Pesanan terakhirmu <b>sedang di jalan</b>: ikan kembung 2 kg + 2 item, resi JLA-1612-8841, kurir berpendingin suhu box 2,8°C, estimasi tiba <b>hari ini 15.45</b>. Ada penyesuaian berat juga: timbang akhir 1,92 kg dari 2 kg, selisih Rp3.040 otomatis dikembalikan.",
    acts:[["Lacak pesanan","go","tracking","solid"],["Penyesuaian berat","go","penyesuaian-berat"],["Chat penjual","go","chat-penjual"]],
    chips:[["Riwayat pesananku","Lihat riwayat pesanan"],["Belanja lagi","Susun belanja buat 3 hari"]]};
 if(hasAny(t,["riwayat pesanan","pesanan sebelumnya","pernah beli","beli lagi"]))
   return {r:"ai",h:"Di riwayatmu ada pesanan yang sedang berjalan dan 3 yang selesai, terakhir cabai dan sayur dapur 12 Des, kamu kasih bintang 5. Bulan ini kamu sudah hemat <b>Rp96.500</b> dibanding acuan Bapanas. Dari riwayat kamu bisa lacak, ulasan, beli lagi, atau ajukan sengketa per pesanan.",
    acts:[["Buka riwayat pesanan","go","riwayat","solid"]],
    chips:[["Beli yang sama lagi","Susun belanja buat 3 hari"]]};
 /* keranjang, checkout, pembayaran */
 if(hasAny(t,["isi keranjang","keranjangku","keranjang saya","total keranjang","lihat keranjang"])){
   if(!cartCount())return {r:"ai",h:"Keranjangmu masih kosong. Mau kususunkan belanja, atau lihat yang lagi turun harganya dulu?",
     chips:[["Susun belanja 3 hari","Susun belanja buat 3 hari"],["Yang lagi turun?","Harga apa yang lagi turun hari ini?"]]};
   const lines=Object.keys(cart).map(i=>"<li>"+PRODUCTS[i].n+", "+cart[i]+" "+PRODUCTS[i].u.replace("/","")+" · "+rp(PRODUCTS[i].v*cart[i])+"</li>").join("");
   return {r:"ai",h:"Isi keranjangmu:<ul>"+lines+"</ul>Total <b>"+rp(cartTotal())+"</b> (belum ongkir), hemat "+rp(cartSaving())+" dari Bapanas.",
    acts:[["Checkout","go","checkout","solid"],["Lihat keranjang","go","keranjang"]],
    chips:[["Tambah belanjaan","Mau belanja apa lagi?"]]};
 }
 if(hasAny(t,["checkout","bayar sekarang","lanjut bayar","selesaikan pesanan"])){
   if(!cartCount())return {r:"ai",h:"Keranjangmu masih kosong, belum ada yang bisa di-checkout. Kususunkan dulu ya?",chips:[["Susun belanja 3 hari","Susun belanja buat 3 hari"]]};
   return {r:"ai",h:"Siap checkout. Total belanja "+rp(totals(items()).sub)+", ongkir "+rp(totals(items()).on)+", biaya layanan Rp2.000. Jumlahnya <b>"+rp(totals(items()).total)+"</b>. Dana ditahan escrow Midtrans dan baru cair ke penjual setelah kamu konfirmasi terima. Kirim "+delivery+" ke Warung Apip, Batam Center.",
    acts:[["Ke checkout","go","checkout","solid"],["Lihat keranjang dulu","go","keranjang"]]};
 }
 if(hasAny(t,["cara bayar","metode bayar","pembayaran","cod","bayar di tempat","ewallet","e wallet","qris","transfer","escrow"]))
   return {r:"ai",h:"Pembayaran lewat <b>Midtrans</b>: e-wallet (DANA, OVO, GoPay), virtual account bank, atau QRIS. COD tidak ada, karena danamu ditahan <b>escrow</b> dulu, penjual baru menerima setelah kamu konfirmasi barang diterima dan segar. Itu yang melindungimu kalau ada masalah.",
    acts:[["Ke pembayaran","go","pembayaran"]],
    chips:[["Checkout sekarang","checkout"],["Garansi gimana?","Garansi kualitas gimana?"]]};
 if(hasAny(t,["ongkir","ongkos kirim","biaya kirim","gratis ongkir","jangkauan","antar ke","kirim ke mana","pengiriman"]))
   return {r:"ai",h:"Ongkir berpendingin <b>Rp12.000</b> per penjual, box es gel suhu 0–4°C sampai dapurmu. Kurir berpendingin menjangkau Batam, Tanjungpinang, dan Bintan; di luar itu kirim reguler 1–2 hari. Kalau box tiba hangat, foto dan klaim garansi, ongkir box dikembalikan.",
    acts:[["Atur pengiriman","go","checkout"]],
    chips:[["Jadwal antar?","Kirim besok pagi bisa?"]]};
 if(hasAny(t,["kirim besok","antar besok","besok pagi","besok siang","besok sore","jadwal antar","jam berapa diantar"])){
   delivery=t.includes("siang")?"Kamis 17 Des, 11.00 sampai 13.00":t.includes("sore")?"Kamis 17 Des, 15.00 sampai 17.00":"Kamis 17 Des, 07.00 sampai 09.00";
   return {r:"ai",h:"Bisa, kujadwalkan kirim <b>"+delivery+"</b> dengan box berpendingin. Jadwal ini kupakai juga di draf dan checkout berikutnya.",
    acts:[["Ke checkout","go","checkout"]],
    chips:[["Susun belanja dulu","Susun belanja buat 3 hari"]]};
 }
 /* preorder & langganan */
 if(hasAny(t,["preorder","pre order","panen nanti","harga dikunci"]))
   return {r:"ai",h:"Preorder yang lagi dibuka: <b>cabai merah panen 3 hari lagi</b>, harga dikunci <b>Rp44.000/kg</b> padahal acuan Bapanas sekarang Rp51.000. Kuota tersisa 120 kg dari 500 kg. Preorder membantu petani merencanakan panen, kamu dapat harga pasti, petani dapat kepastian pembeli.",
    acts:[["Ikut preorder","go","preorder","solid"]],
    chips:[["Harga cabai sekarang?","Harga cabai berapa hari ini?"]]};
 if(hasAny(t,["langganan","tiap minggu","setiap minggu","rutin"]))
   return {r:"ai",h:"Langganan mingguan: paket dapur (ikan 2 kg, sayur, telur, cabai) <b>Rp189.000/minggu</b>, antar tiap Senin 07.00–09.00, bisa jeda kapan saja. Ada opsi AI menyesuaikan isi, item yang lagi mahal diganti yang di bawah Bapanas.",
    acts:[["Lihat langganan","go","langganan","solid"]],
    chips:[["Susun belanja sekali dulu","Susun belanja buat 3 hari"]]};
 /* menu & resep */
 if(hasAny(t,["resep","cara masak","masak kembung","balado"]))
   return {r:"ai",h:"<b>Kembung balado</b> yang simpel: lumuri kembung dengan jeruk nipis dan garam 10 menit, goreng sampai kering. Tumis cabai merah, bawang, dan tomat sampai matang dan berminyak, bumbui garam-gula, masukkan ikan, aduk sebentar. Sajikan dengan nasi hangat dan sayur bening. Bahan-bahannya semua ada di katalog dan lagi di bawah Bapanas.",
    acts:[["Susun bahan balado","send","Belanja ikan kembung 1 kg, cabai setengah kilo, beras 5 kg"]],
    chips:[["Menu 3 hari","Kasih ide menu masak 3 hari dong"]]};
 if(hasAny(t,["menu","masak apa","ide masak","makan apa","lauk"])){
   const hari=(t.match(/(\d+)\s*hari/)||[])[1]||3;
   return {r:"ai",h:"Ide menu "+hari+" hari dari bahan yang lagi murah:<ul><li><b>Hari 1:</b> kembung balado + sayur bening</li><li><b>Hari 2:</b> tongkol suwir cabai hijau + telur dadar</li><li><b>Hari 3:</b> sayur lodeh + telur balado</li></ul>Semua bahannya dari petani dan nelayan Batam, total belanjaannya sekitar Rp210 ribu buat 4 orang. Mau kususunkan draf belanjanya sekalian?",
    acts:[["Susun belanjaannya","send","Buat 4 orang, 3 hari, budget 250 ribu","solid"]],
    chips:[["Resep kembung balado","Resep kembung balado dong"],["Budget lebih kecil","Belanja budget 150 ribu"]]};
 }
 /* yang lagi turun / termurah / semua harga */
 if(hasAny(t,["lagi turun","turun harga","promo","diskon","termurah","paling hemat","paling murah"])){
   const sorted=PRODUCTS.map((p,i)=>({p:p,i:i,hemat:(1-p.v/p.bv)*100})).sort((a,b)=>b.hemat-a.hemat).slice(0,3);
   return {r:"ai",h:"Yang paling hemat hari ini dibanding acuan Bapanas:<ul>"+sorted.map(x=>"<li><b>"+x.p.n+"</b> "+x.p.p+x.p.u+", hemat "+String(Math.round(x.hemat*10)/10).replace(".",",")+"%</li>").join("")+"</ul>Cabai juga lagi turun 8% dari kemarin. Mau kususunkan belanja dari yang lagi murah ini?",
    acts:[["Susun belanja hemat","send","Susun belanja buat 3 hari budget 200 ribu","solid"],["Riwayat harga","go","riwayat-harga"]]};
 }
 if(hasAny(t,["semua harga","daftar harga","harga produk","harga semua","katalog harga"])){
   return {r:"ai",h:"Harga JALA hari ini, semuanya di bawah acuan Bapanas:<ul>"+PRODUCTS.map(p=>"<li><b>"+p.n+"</b>, "+p.p+p.u+" <span class='mut'>(Bapanas "+rp(p.bv)+")</span></li>").join("")+"</ul>Sebut saja mau yang mana dan berapa, nanti kususunkan.",
    acts:[["Buka katalog","go","katalog"]],
    chips:[["Belanja 3 hari","Susun belanja buat 3 hari"]]};
 }
 /* produk di luar katalog */
 const unknown=["ayam","daging","sapi","udang","cumi","bawang","tomat","kentang","buah","apel","susu","keju","minyak","gula","kopi","tempe","tahu","kepiting","kerang"];
 const unk=unknown.find(u=>t.includes(u));
 if(unk&&!items.length)
   return {r:"ai",h:"<b>"+unk.charAt(0).toUpperCase()+unk.slice(1)+"</b> belum ada di katalog JALA hari ini, kami mulai dari hasil petani dan nelayan Batam: ikan, cabai, beras, telur, dan paket sayur. Mau kugantikan dengan yang paling dekat, atau kupasangkan pengingat kalau nanti ada?",
    acts:[["Lihat katalog","go","katalog"]],
    chips:[["Harga ikan?","Harga ikan berapa?"],["Susun belanja","Susun belanja buat 3 hari"]]};
 /* info produk: harga, stok, penjual, kesegaran */
 const askInfo=hasAny(t,["berapa","harga","mahal","murah","stok","masih ada","penjual","siapa yang jual","segar","kualitas","rating"]);
 if(items.length===1&&askInfo&&!items[0].explicit)return priceReply(items[0].i);
 if(genericFish&&askInfo)
   return {r:"ai",h:"Ikan segar hari ini ada dua, sama-sama baru mendarat di Barelang:<ul><li><b>Kembung</b> Rp38.000/kg (Bapanas Rp42.000), ukuran sedang 4–5 ekor/kg</li><li><b>Tongkol utuh</b> Rp34.000/kg (Bapanas Rp37.500)</li></ul>Yang mana yang kamu mau?",
    chips:[["Kembung 2 kg","Belanja ikan kembung 2 kg"],["Tongkol 2 kg","Belanja ikan tongkol 2 kg"],["Menu ikan","Kasih ide menu masak 3 hari dong"]]};
 if(items.length===1&&!items[0].explicit&&hasAny(t,["mau","beli","ambil","pesan"])&&t.trim().split(" ").length<=5)
   return {r:"ai",h:"Boleh. <b>"+PRODUCTS[items[0].i].n+"</b> "+PRODUCTS[items[0].i].p+PRODUCTS[items[0].i].u+". Mau berapa? Ketuk + buat langsung masuk keranjang, atau sebut jumlahnya.",
    card:productCard(items[0].i),
    chips:[["1 "+PRODUCTS[items[0].i].u.replace("/",""),"Belanja "+PRODUCTS[items[0].i].n.toLowerCase()+" 1 "+PRODUCTS[items[0].i].u.replace("/","")],["Susun paket sekalian","Susun belanja buat 3 hari"]]};
 /* susun belanja */
 const orangM=t.match(/(\d+)\s*orang/),hariM=t.match(/(\d+)\s*hari/);
 const orang=orangM?+orangM[1]:null;
 const hari=hariM?+hariM[1]:(t.includes("seminggu")?7:null);
 const mauBelanja=hasAny(t,["belanja","kebutuhan","susun","paket","stok warung","warung","acara","kantin","katering","vegetarian","budget","bujet"])||items.some(x=>x.explicit)||(orang&&hari);
 if(mauBelanja&&actor==="pembeli"){
   let draftItems=items.map(x=>({i:x.i,q:x.q})),intro="";
   if(hasAny(t,["warung"])){
     draftItems=[{i:0,q:10},{i:5,q:5},{i:1,q:5},{i:2,q:4},{i:3,q:10},{i:4,q:7}];
     intro="Buat stok warung seminggu, kususunkan dari harga grosir koperasi dan nelayan langsung. ";
   }else if(orang&&orang>=10){
     draftItems=[{i:0,q:Math.max(2,Math.round(orang/5))},{i:1,q:Math.max(.5,Math.round(orang/20)*.5)},{i:2,q:Math.max(1,Math.ceil(orang/10))},{i:3,q:Math.max(1,Math.ceil(orang/10))},{i:4,q:Math.max(1,Math.ceil(orang/8))}];
     intro="Buat acara "+orang+" orang, ini perkiraan bahannya. ";
   }else if(hasAny(t,["vegetarian","tanpa ikan","tanpa daging"])){
     draftItems=[{i:4,q:2},{i:3,q:1},{i:1,q:.5},{i:2,q:1}];
     intro="Siap, tanpa ikan dan daging. Ini drafnya: ";
   }else if(!draftItems.length&&budget){
     if(budget<=120000)draftItems=[{i:1,q:.5},{i:4,q:1},{i:3,q:1}];
     else if(budget<=180000)draftItems=[{i:0,q:1},{i:1,q:.5},{i:3,q:1},{i:4,q:1}];
     else if(budget<=280000)draftItems=[{i:0,q:2},{i:1,q:.5},{i:2,q:1},{i:3,q:1}];
     else draftItems=[{i:0,q:2},{i:5,q:1},{i:1,q:1},{i:2,q:1},{i:3,q:2},{i:4,q:1}];
     intro="Dengan budget "+rp(budget)+", ini susunan yang paling masuk akal dari bahan yang lagi di bawah Bapanas. ";
   }else if(!draftItems.length){
     const o=orang||4,h=hari||3;
     draftItems=[{i:0,q:Math.max(1,Math.round(o*h/6))},{i:1,q:o*h>=12?1:.5},{i:2,q:Math.max(1,Math.round(o*h/12))},{i:3,q:Math.max(1,Math.round(o*h/12))}];
     intro="Kususunkan buat "+o+" orang, "+h+" hari: ikan, cabai, beras, telur. Sayur belum kumasukkan, kalau mau, bilang saja “tambah sayur”. ";
   }else{
     intro="Siap, ini draf dari yang kamu sebut"+(genericFish?", ikannya kupakai kembung yang lagi di bawah Bapanas":"")+". ";
   }
   const d=makeDraft(draftItems,budget);
   return draftReply(d,intro);
 }
 if(mauBelanja&&actor!=="pembeli")return switchOffer("pembeli","Mau menyusun belanja kebutuhan dapur?");
 /* hal lain yang sering ditanyakan */
 if(hasAny(t,["voucher","poin","kupon","cashback"]))
   return {r:"ai",h:"JALA belum pakai voucher atau poin. Hematmu datang langsung dari harga: rata-rata 7,9% di bawah acuan Bapanas karena tanpa perantara, dan bulan ini kamu sudah hemat Rp96.500. Yang lagi paling hemat hari ini cabai dan kembung.",
    chips:[["Yang lagi turun?","Harga apa yang lagi turun hari ini?"]]};
 if(hasAny(t,["halal","organik","sertifikat","alergi"]))
   return {r:"ai",h:"Penjual di JALA terverifikasi identitas dan asal hasilnya, tapi label halal atau organik per produk belum kami tampilkan, aku tidak mau mengklaim yang belum terverifikasi. Buat alergi atau kebutuhan khusus, paling aman tanya langsung ke penjualnya lewat chat, mereka balas sekitar 15 menit.",
    acts:[["Chat penjual","go","chat-penjual"]]};
 if(hasAny(t,["alamat","lokasi saya","rumah saya"]))
   return {r:"ai",h:"Alamat utamamu <b>Warung Apip, Batam Center</b>, patokan dekat pasar pagi. Ada juga alamat Kantor di Politeknik Negeri Batam. Mau ubah atau tambah alamat?",
    acts:[["Alamat saya","go","alamat","solid"]]};
 if(hasAny(t,["notifikasi","pengingat harga","kabari kalau"]))
   return {r:"ai",h:"Bisa. Aku kabari lewat notifikasi kalau harga turun di bawah acuan Bapanas, misalnya cabai di bawah Rp45.000/kg. Sebut produknya, atau pasang dari halaman riwayat harga.",
    acts:[["Riwayat harga","go","riwayat-harga"]],
    chips:[["Ingatkan harga cabai","Harga cabai berapa hari ini?"]]};
 /* perintah buka halaman */
 const navMap=[["katalog","katalog"],["keranjang","keranjang"],["profil","profil"],["beranda","beranda"],["preorder","preorder"],["langganan","langganan"],["garansi","garansi"],["bantuan","bantuan"],["alamat","alamat"],["notifikasi","notifikasi"],["pengaturan","pengaturan"],["riwayat harga","riwayat-harga"],["dompet","dompet"],["statistik","statistik-penjual"],["produk saya","produk-saya"],["penawaran","penawaran"],["anggota","anggota-binaan"],["stok gudang","stok-gudang"],["laporan","laporan-koperasi"],["moderasi","moderasi"],["transaksi","transaksi"],["audit","audit-log"],["chat penjual","chat-penjual"]];
 if(hasAny(t,["buka","ke halaman","lihat halaman","tampilkan","pergi ke"])){
   const hit=navMap.find(n=>t.includes(n[0]));
   if(hit)return {r:"ai",h:"Siap, kubukakan halaman <b>"+hit[0]+"</b>. Percakapan ini tetap tersimpan, balik saja ke tab AI kapan pun.",
     acts:[["Buka "+hit[0],"go",hit[1],"solid"]]};
 }
 if(items.length)return priceReply(items[0].i);
 /* di luar kemampuan: mengaku, tawarkan yang terdekat */
 return {r:"ai",h:"Hmm, yang itu belum bisa kubantu, aku tidak mau mengarang jawaban. Yang aku bisa buat peran <b>"+ACTORS[actor].label+"</b> ada di bawah ini. Coba tulis dengan kata lain, misalnya sebut produk, jumlah, atau hal yang kamu cari.",
  chips:ACTORS[actor].ai.slice()};
}