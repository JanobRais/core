# Qurilmalar va Portlar Ro'yxati

Logstash pipeline lari uchun barcha `input` fayllari tahlil qilindi. Quyida har bir log manbasi (qurilma yoki servis) va ularga xizmat ko'rsatadigan Logstash portlari ro'yxati berilgan:

| Qurilma / Tizim | Port | Protokol | Fayl Manzili |
|---|---|---|---|
| **NetFlow** | `2055` | `UDP` | `pipelines/netflow/01-input-netflow.conf` |
| **Fortinet (FortiGate)** | `5000` | `UDP` | `pipelines/fortinet_fortigate/01-input-fortigate.conf` |
| **ESET** | `5001` | `UDP` | `pipelines/eset/01-eset-input.conf` |
| **Updive** | `5045` | `Beats (TCP)` | `pipelines/updive/00-input.conf` |
| **Filebeat** | `5046` | `Beats (TCP)` | `pipelines/filebeat/00-inputs.conf` |
| **Palo Alto** | `5047` | `Syslog (TCP & UDP)` | `pipelines/poloalto/01-input-poloalto.conf` |
| **VMware EXSI** | `5048` | `Syslog (TCP & UDP)` | `pipelines/exsi/01-input.conf` |
| **Kerio Control** | `5049` | `TCP & UDP` | `pipelines/kerio_control/01-input-kerio.conf` |
| **Eltex** | `5144` | `TCP & UDP` | `pipelines/eltex/00-input.conf` |

Ushbu MD fayl joriy `core/pipelines` papkasidagi mavjud datchik konfiguratsiyalari asosida yaratildi.
