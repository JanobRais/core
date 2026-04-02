# SIEM-CORE Native ELK (9.2.2) O'rnatuvchi

Bu papka (`core/`) orqali har qanday Ubuntu 24.04 (Noble) tizimiga **Elasticsearch va Logstash 9.2.2** ni Docker'siz, butunlay native ravishda o'rnatish mumkin. Skriptlar sizning kompyuteringiz RAM va CPU resurslarini tahlil qilib, o'zlari moslashib oladilar va xavfsiz Elasticsearch klasterini (parollar bilan birga) to'liq avtomatik quramiz. Barcha Logstash pipeline'lar ham "Live-Reload" (o'zgarishni darhol sezadigan) holatda bog'lanadi.

---

## 🚀 Qanday o'rnatiladi?

`core` papkangizni (masalan: `/home/user/core`) serverga joylaganingizdan so'ng, terminalda ushbu `core` papkasiga kiring:

```bash
cd /home/user/core
```

Va 1-skriptni ishga tushiring:

```bash
sudo make install-elk
# yoki: sudo ./scripts/install-elk.sh
```

O'rnatish paytida u sizdan quyidagilarni so'raydi:
1. Nimalarni o'rnatay? (1. `ES+LS`, 2. `Faqat ES` 3. `Faqat LS`). Standard: `1` deb kiriting.
2. Elasticsearch tizim paroli (Elastic akkaunti uchun xavfsiz maxfiy parol kiriting).
3. Heap Xotiralarini tanlash. (Masalan ES uchun kompyuteringiz RAM isiga qarab avtomat `4g`, LS uchun esa `2g` tavsiya qilishi mumkin. Shunchaki Enter bosaversangiz ham standart qabul qiladi).
4. Ishga tushiraymi deb so'raydi -> `Y` bosing.

O'rnatish avtomatlashib, yakunida statuslar ekranga yashil ("OK") bo'lib chiqadi. 

*Qo'shimcha usul:*
O'rnatishni so'rashlarsiz (bitta qatorda) ishga tushirmoqchi bo'lsangiz `Makefile` orqali ham barcha qiymatlarni darhol argument qilib berib yuborish mumkin:
```bash
sudo make install-custom PASS=MySecret123 ES_HEAP=16g LS_HEAP=4g
```

---

## 🛠 Pipeline'larga (Configlarga) O'zgartirish Kiritilganda

Deylik, siz kun kelib `pipelines/filebeat/99-outputs.conf` fayliga qanaqadir yozuv qo'shdingiz yoxud ESET uchun qo'shimcha parsing qoidalari qo'shdingiz. Endi u qoidalarni server Logstash'ga "edirish" (singdirish) kerak:

U holda siz faqat mana buni yozasiz xolos:

```bash
cd /home/user/core
sudo make deploy-pipelines
# yoki: sudo ./scripts/deploy-pipelines.sh
```

Bu buyruq sizning barcha o'zgartirgan fayllaringizni `pipelines.yml` bilan ishonchli ulangani borasida "Test tekshiruv" (dry-run) qiladi (Logstashni buzmaydi!), agar siz xato qilmagan bo'lsangiz `Konfiguratsiya Sintaksisi to'gri!` deb Logstashni sekingina qayta (restart) ishga tushirib qo'yadi. Agar configsda sintaksiz xato qilsangiz, eski ishlab turgan Logstash umuman to'xtamaydi!

## 🔭 Monitoring xolati va Loglar

Hozir tizim nima qilmoqda, ES ishlayaptimi deb so'ramoqchi bo'lsangiz:
```bash
make status
```
Elasticsearch qa'rida nima ketyapti desangiz:
```bash
make logs-es
```
Logstash qa'rida nima ketyapti desangiz:
```bash
make logs-ls
```

---

## 📡 Tizimlar (Qurilmalar) qaysi Port orqali Logstashga ulangan?

Logstash o'ziga kelayotgan loglarni har bir tizim uchun alohida e'lon qilingan va tayyor ochilgan "Grek-quloqlari" (Portlari) orqali tinglaydi:

| Tizim (Qurilma) nomi | Keladigan log turi | Ulanadigan Logstash Porti | IP protokoli |
|---|---|:---:|:---:|
| **Fortinet FortiGate** | Xavfsizlik va Firewall loglari | `5000` | UDP |
| **ESET Protect** | Antivirus voqealari | `5001` | UDP |
| **Beats agentlari** | (Eski Filebeat holati uchun) | `5044` | TCP |
| **UpDive** | Agent loglari (Metrika/Packet) | `5045` | TCP |
| **SiEM-Core Filebeat** | Maxsus konfiguratsiyali Filebeat | `5046` | TCP |
| **Palo Alto** | Xavfsizlik loglari | `5047` | TCP/UDP |
| **VMware ESXi** | Virtualizatsiya hypervisor loglari | `5048` | TCP/UDP |
| **Kerio Control** | Firewall / Proxy voqeliklari | `5049` | TCP/UDP |
| **Eltex Switch** | Tarmoq apparatlari (Syslog) | `5144` | TCP/UDP |
| **NetFlow** | Tarmoq trafigi statistikasi | `2055` | UDP |

### Maxsus eslatmalar:

1. Agar ruxsat xatosi (Permission denied) yoki Logstash joriy `core` papkasidan `.conf` larni o'qiy olmasa shunchaki Linux serverning Home papkalarini (`/home/` yoxud `/home/user`) Logstash (`logstash` xavfsiz useri) ko'ra olishi uchun bir marta kirish ruxsati (`chmod o+x /home/user/`) taqdim etilganiga ishonch xosil qiling. Eng yaxshi optimal variant, ushbu loyiha tizimнинг bosh `/opt/core` kabi joylaridan xizmatlarni yuritsa.
2. Tizim IP sifatida barcha ulamalarni Logstashta "Tashkent/Asia" taymzouniga muvofiqlashtirgan. Maxsus Elastic paroli qo'shilgan va har qanday external xavflardan u yopiq (`localhost:9200` yozilishi ta'minlangan).
# core
