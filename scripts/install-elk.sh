#!/usr/bin/env bash
# =============================================================================
# install-elk.sh — Elasticsearch 9.2.2 + Logstash 9.2.2
# Ubuntu 24.04 LTS — native (Docker-siz) o'rnatish
#
# Ishlatish:
#   chmod +x scripts/install-elk.sh
#   sudo ./scripts/install-elk.sh
# =============================================================================
set -euo pipefail

# --- Ranglar ---
BLUE='\033[0;34m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'
RED='\033[0;31m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'

log()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
ok()   { echo -e "${GREEN}[ OK ]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
fail() { echo -e "${RED}[FAIL]${NC}  $*"; exit 1; }
title(){ echo -e "\n${BOLD}${CYAN}$*${NC}"; }
hr()   { echo -e "${CYAN}$(printf '─%.0s' {1..60})${NC}"; }

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
ES_VERSION="9.2.2"
LS_VERSION="9.2.2"

# --- Root tekshiruvi ---
[[ $EUID -eq 0 ]] || fail "Scriptni root yoki sudo bilan ishga tushiring: sudo $0"

# =============================================================================
# INTERAKTIV MENYU
# =============================================================================
clear
echo ""
hr
echo -e "  ${BOLD}SIEM-CORE — ELK Stack O'rnatish${NC}"
echo -e "  Elasticsearch ${ES_VERSION}  |  Logstash ${LS_VERSION}"
echo -e "  Ubuntu 24.04 LTS"
hr
echo ""

# --- 1. Komponent tanlash ---
title "▶  Nima o'rnatilsin?"
echo "   1) Elasticsearch + Logstash (ikkalasi)"
echo "   2) Faqat Elasticsearch"
echo "   3) Faqat Logstash"
echo ""
while true; do
    read -rp "   Tanlovingiz [1/2/3] (standart: 1): " CHOICE
    CHOICE="${CHOICE:-1}"
    case "$CHOICE" in
        1) INSTALL_ES=true;  INSTALL_LS=true;  break ;;
        2) INSTALL_ES=true;  INSTALL_LS=false; break ;;
        3) INSTALL_ES=false; INSTALL_LS=true;  break ;;
        *) echo "   Iltimos 1, 2 yoki 3 ni tanlang." ;;
    esac
done
echo ""

# --- 2. Parol ---
if [[ "$INSTALL_ES" == true ]] || [[ "$INSTALL_LS" == true ]]; then
    title "▶  Elasticsearch 'elastic' foydalanuvchi paroli"
    warn "   Kamida 6 ta belgi bo'lsin. Bo'sh qo'ysangiz 'elasticpassword' ishlatiladi."
    echo ""
    while true; do
        read -rsp "   Parol: " ELASTIC_PASSWORD
        echo ""
        if [[ -z "$ELASTIC_PASSWORD" ]]; then
            ELASTIC_PASSWORD="elasticpassword"
            warn "   Bo'sh qoldi — standart ishlatiladi: elasticpassword"
            break
        elif [[ ${#ELASTIC_PASSWORD} -lt 6 ]]; then
            echo "   Parol juda qisqa, qaytadan kiriting."
        else
            read -rsp "   Tasdiqlash: " ELASTIC_PASSWORD_CONFIRM
            echo ""
            if [[ "$ELASTIC_PASSWORD" == "$ELASTIC_PASSWORD_CONFIRM" ]]; then
                ok "   Parol qabul qilindi"
                break
            else
                echo "   Parollar mos kelmadi, qaytadan kiriting."
            fi
        fi
    done
    echo ""
fi

# --- 3. Elasticsearch heap ---
if [[ "$INSTALL_ES" == true ]]; then
    title "▶  Elasticsearch JVM Heap xotirasi"
    TOTAL_RAM_GB=$(awk '/MemTotal/ {printf "%.0f", $2/1024/1024}' /proc/meminfo 2>/dev/null || echo "?")
    echo "   Tizim RAM: ~${TOTAL_RAM_GB}GB"
    warn "   Tavsiya: RAMning yarmi (max 32g). Masalan: 4g, 8g, 16g"
    echo ""
    read -rp "   ES heap (standart: 4g): " ES_HEAP
    ES_HEAP="${ES_HEAP:-4g}"
    # Validate format
    [[ "$ES_HEAP" =~ ^[0-9]+[gGmM]$ ]] || { warn "Noto'g'ri format, 4g ishlatiladi"; ES_HEAP="4g"; }
    ok "   ES heap: ${ES_HEAP}"
    echo ""
fi

# --- 4. Logstash heap ---
if [[ "$INSTALL_LS" == true ]]; then
    title "▶  Logstash JVM Heap xotirasi"
    warn "   Tavsiya: 1g–4g. Masalan: 2g, 4g"
    echo ""
    read -rp "   LS heap (standart: 2g): " LS_HEAP
    LS_HEAP="${LS_HEAP:-2g}"
    [[ "$LS_HEAP" =~ ^[0-9]+[gGmM]$ ]] || { warn "Noto'g'ri format, 2g ishlatiladi"; LS_HEAP="2g"; }
    ok "   LS heap: ${LS_HEAP}"
    echo ""
fi

# --- 5. Pipeline workers (Logstash) ---
if [[ "$INSTALL_LS" == true ]]; then
    NCPU=$(nproc 2>/dev/null || echo "2")
    title "▶  Logstash Pipeline ishchi oqimlar soni"
    echo "   Tizim CPU yadrolari: ${NCPU}"
    warn "   Tavsiya: CPU yadrolari soni (${NCPU})"
    echo ""
    read -rp "   Pipeline workers (standart: ${NCPU}): " LS_WORKERS
    LS_WORKERS="${LS_WORKERS:-$NCPU}"
    [[ "$LS_WORKERS" =~ ^[0-9]+$ ]] || { warn "Noto'g'ri qiymat, ${NCPU} ishlatiladi"; LS_WORKERS="$NCPU"; }
    ok "   Pipeline workers: ${LS_WORKERS}"
    echo ""
fi

# --- 6. Pipeline fayllar yo'li ---
if [[ "$INSTALL_LS" == true ]]; then
    title "▶  Pipeline konfiguratsiya manba papkasi"
    DEFAULT_PIPELINE_SRC="${PROJECT_DIR}/pipelines"
    echo "   Standart manba: ${DEFAULT_PIPELINE_SRC}"
    echo ""
    read -rp "   Pipeline manba yo'li (Enter = standart): " PIPELINE_SRC
    PIPELINE_SRC="${PIPELINE_SRC:-$DEFAULT_PIPELINE_SRC}"
    if [[ -d "$PIPELINE_SRC" ]]; then
        ok "   Manba papkasi: ${PIPELINE_SRC}"
    else
        warn "   Papka topilmadi: ${PIPELINE_SRC}"
        warn "   Pipeline fayllar keyinroq qo'lda nusxalanadi"
        PIPELINE_SRC=""
    fi
    echo ""
fi

# --- Tasdiqlash ---
hr
echo -e "  ${BOLD}O'RNATISH REJASI:${NC}"
hr
[[ "$INSTALL_ES" == true ]] && echo "  ✔  Elasticsearch ${ES_VERSION}  (heap: ${ES_HEAP})"
[[ "$INSTALL_LS" == true ]] && echo "  ✔  Logstash ${LS_VERSION}       (heap: ${LS_HEAP}, workers: ${LS_WORKERS})"
echo "  ✔  Elastic parol: ${ELASTIC_PASSWORD}"
[[ "$INSTALL_LS" == true ]] && echo "  ✔  Pipeline manba: ${PIPELINE_SRC:-"(qo'lda)"}"
hr
echo ""
read -rp "  Davom etilsinmi? [Y/n]: " CONFIRM
CONFIRM="${CONFIRM:-Y}"
[[ "${CONFIRM,,}" == "y" ]] || { echo "  Bekor qilindi."; exit 0; }

echo ""
log "O'rnatish boshlanmoqda..."
echo ""

# =============================================================================
# 1. TIZIM YANGILASH
# =============================================================================
title "[ 1/7 ]  Tizim yangilash"
apt-get update -qq
apt-get upgrade -y -qq
apt-get install -y -qq \
    ca-certificates curl gnupg lsb-release \
    apt-transport-https software-properties-common \
    net-tools htop wget unzip jq
ok "Asosiy paketlar o'rnatildi"

# Java
if [[ "$INSTALL_ES" == true ]] || [[ "$INSTALL_LS" == true ]]; then
    if ! java -version &>/dev/null 2>&1; then
        log "OpenJDK 21 o'rnatilmoqda..."
        apt-get install -y -qq openjdk-21-jdk-headless
        ok "OpenJDK 21 o'rnatildi"
    else
        ok "Java mavjud: $(java -version 2>&1 | head -1)"
    fi
fi

# =============================================================================
# 2. ELASTIC APT REPO
# =============================================================================
title "[ 2/7 ]  Elastic APT repo"
install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://artifacts.elastic.co/GPG-KEY-elasticsearch \
    | gpg --dearmor -o /etc/apt/keyrings/elasticsearch.gpg
chmod a+r /etc/apt/keyrings/elasticsearch.gpg

echo "deb [signed-by=/etc/apt/keyrings/elasticsearch.gpg] \
https://artifacts.elastic.co/packages/9.x/apt stable main" \
  | tee /etc/apt/sources.list.d/elastic-9.x.list > /dev/null

apt-get update -qq
ok "Elastic 9.x APT repo qo'shildi"

# =============================================================================
# 3. ELASTICSEARCH O'RNATISH
# =============================================================================
if [[ "$INSTALL_ES" == true ]]; then
    title "[ 3/7 ]  Elasticsearch ${ES_VERSION}"
    apt-get install -y -qq elasticsearch="${ES_VERSION}"
    ok "Elasticsearch ${ES_VERSION} o'rnatildi"

    # --- elasticsearch.yml ---
    log "elasticsearch.yml yozilmoqda..."
    cat > /etc/elasticsearch/elasticsearch.yml << EOF
# Elasticsearch ${ES_VERSION} — SIEM-CORE native config
# Yaratilgan: $(date '+%Y-%m-%d %H:%M:%S')

cluster.name: siem-cluster
node.name: siem-node-1

path.data: /var/lib/elasticsearch
path.logs: /var/log/elasticsearch

network.host: 0.0.0.0
http.port: 9200
transport.port: 9300

discovery.type: single-node

xpack.security.enabled: true
xpack.security.enrollment.enabled: true
xpack.security.http.ssl.enabled: false
xpack.security.transport.ssl.enabled: false
xpack.license.self_generated.type: basic
xpack.monitoring.collection.enabled: true

bootstrap.memory_lock: true
EOF

    # --- JVM heap ---
    mkdir -p /etc/elasticsearch/jvm.options.d
    cat > /etc/elasticsearch/jvm.options.d/heap.options << EOF
-Xms${ES_HEAP}
-Xmx${ES_HEAP}
EOF
    ok "ES JVM heap: ${ES_HEAP}"

    # --- systemd memlock override ---
    mkdir -p /etc/systemd/system/elasticsearch.service.d
    cat > /etc/systemd/system/elasticsearch.service.d/override.conf << 'EOF'
[Service]
LimitMEMLOCK=infinity
LimitNOFILE=65536
LimitNPROC=4096
EOF

    # --- vm.max_map_count ---
    if ! grep -q "vm.max_map_count" /etc/sysctl.conf 2>/dev/null; then
        printf '\n# Elasticsearch\nvm.max_map_count=262144\n' >> /etc/sysctl.conf
    fi
    sysctl -w vm.max_map_count=262144 > /dev/null
    ok "vm.max_map_count=262144 qo'yildi"
else
    title "[ 3/7 ]  Elasticsearch — o'tkazildi"
fi

# =============================================================================
# 4. LOGSTASH O'RNATISH
# =============================================================================
if [[ "$INSTALL_LS" == true ]]; then
    title "[ 4/7 ]  Logstash ${LS_VERSION}"
    apt-get install -y -qq logstash="${LS_VERSION}"
    ok "Logstash ${LS_VERSION} o'rnatildi"

    # --- logstash.yml ---
    log "logstash.yml yozilmoqda..."
    cat > /etc/logstash/logstash.yml << EOF
# Logstash ${LS_VERSION} — SIEM-CORE native config
# Yaratilgan: $(date '+%Y-%m-%d %H:%M:%S')

node.name: siem-logstash

path.data: /var/lib/logstash
path.logs: /var/log/logstash
path.settings: /etc/logstash

pipeline.ecs_compatibility: v8
pipeline.workers: ${LS_WORKERS}
pipeline.batch.size: 250
pipeline.batch.delay: 50

xpack.monitoring.enabled: true
xpack.monitoring.elasticsearch.hosts: ["http://localhost:9200"]
xpack.monitoring.elasticsearch.username: elastic
xpack.monitoring.elasticsearch.password: "${ELASTIC_PASSWORD}"

http.host: 0.0.0.0
http.port: 9600

log.level: info
log.format: plain
EOF

    # --- JVM heap ---
    sed -i "s|^-Xms.*|-Xms${LS_HEAP}|" /etc/logstash/jvm.options
    sed -i "s|^-Xmx.*|-Xmx${LS_HEAP}|" /etc/logstash/jvm.options
    ok "LS JVM heap: ${LS_HEAP}"

    # --- pipelines.yml ---
    log "pipelines.yml yozilmoqda..."
    mkdir -p /etc/logstash/pipeline
    cat > /etc/logstash/pipelines.yml << 'EOF'
- pipeline.id: firewall
  path.config: "${PIPELINE_SRC}/fortinet_fortigate/*.conf"

- pipeline.id: updive
  path.config: "${PIPELINE_SRC}/updive/*.conf"

- pipeline.id: eset
  path.config: "${PIPELINE_SRC}/eset/*.conf"

- pipeline.id: filebeat
  path.config: "${PIPELINE_SRC}/filebeat/**/*.conf"

- pipeline.id: exsi
  path.config: "${PIPELINE_SRC}/exsi/*.conf"

- pipeline.id: poloalto
  path.config: "${PIPELINE_SRC}/poloalto/*.conf"

- pipeline.id: netflow
  path.config: "${PIPELINE_SRC}/netflow/*.conf"

- pipeline.id: eltex
  path.config: "${PIPELINE_SRC}/eltex/*.conf"

- pipeline.id: kerio_control
  path.config: "${PIPELINE_SRC}/kerio_control/*.conf"
EOF
    ok "pipelines.yml yozildi"

    # --- Pipeline fayllar nusxalash ---
    title "[ 5/7 ]  Pipeline konfiguratsiyalar"
    if [[ -n "${PIPELINE_SRC:-}" ]] && [[ -d "$PIPELINE_SRC" ]]; then
        log "Pipeline fayllar nusxalanmaydi, to'g'ridan-to'g'ri ${PIPELINE_SRC} dan o'qiladi."
        
        # 1. Ruxsatlarni berish (hamma o'qiy olishi/kirishi uchun)
        chmod -R a+rx "${PIPELINE_SRC}"
        
        # Ota papkaga ham execute ruxsati kerak (masalan /root bo'lsa Logstash kirmaydi)
        PARENT_DIR="$(dirname "$PIPELINE_SRC")"
        chmod a+x "$PARENT_DIR" 2>/dev/null || true
        
        # 2. Logstash useri haqiqatan o'qiy oladimi tekshirish
        log "Logstash foydalanuvchisi ruxsatlari tekshirilmoqda..."
        if sudo -u logstash test -r "${PIPELINE_SRC}" && sudo -u logstash test -x "${PIPELINE_SRC}"; then
            ok "Ruxsatlar joyida: logstash foydalanuvchisi papkaga kira oladi."
        else
            warn "DIQQAT: logstash foydalanuvchisi ${PIPELINE_SRC} ga kira olmayapti!"
            warn "Katta ehtimol bilan papka /root/ yoki /home/username/ ichida yopiq holda."
            warn "Yechim: core papkasini /opt/ ko'chirib, skriptni qayta ishga tushiring."
        fi

        # GeoLite2 .mmdb
        MMDB_SRC="$(dirname "$PIPELINE_SRC")/GeoLite2-City.mmdb"
        if [[ -f "$MMDB_SRC" ]]; then
            cp "$MMDB_SRC" /etc/logstash/GeoLite2-City.mmdb
            chown logstash:logstash /etc/logstash/GeoLite2-City.mmdb
            ok "GeoLite2-City.mmdb nusxalandi"
        fi

        # log4j2.properties
        LOG4J_SRC="$(dirname "$PIPELINE_SRC")/log4j2.properties"
        if [[ -f "$LOG4J_SRC" ]]; then
            cp "$LOG4J_SRC" /etc/logstash/log4j2.properties
            ok "log4j2.properties nusxalandi"
        fi
    else
        warn "Pipeline manba ko'rsatilmadi. Keyinroq qo'lda nusxalang:"
        warn "  sudo scripts/deploy-pipelines.sh"
    fi
else
    title "[ 4/7 ]  Logstash — o'tkazildi"
    title "[ 5/7 ]  Pipeline konfiguratsiyalar — o'tkazildi"
fi

# =============================================================================
# 6. ELASTICSEARCH ISHGA TUSHIRISH + PAROL
# =============================================================================
title "[ 6/7 ]  Servislarni ishga tushirish"
systemctl daemon-reload

if [[ "$INSTALL_ES" == true ]]; then
    log "Elasticsearch ishga tushirilmoqda..."
    systemctl enable elasticsearch
    systemctl start elasticsearch

    # Tayyor bo'lguncha kutish (max 120 son)
    log "Elasticsearch tayyor bo'lguncha kutilyapti..."
    RETRIES=24
    until curl -s -o /dev/null http://localhost:9200 2>/dev/null || [[ $RETRIES -eq 0 ]]; do
        sleep 5; RETRIES=$((RETRIES - 1))
        echo -ne "  Kutilmoqda... ($((24-RETRIES))/24)\r"
    done
    echo ""
    [[ $RETRIES -gt 0 ]] || fail "Elasticsearch 120 soniyada ishga tushmadi! journalctl -u elasticsearch -n 30"
    ok "Elasticsearch ishga tushdi"

    # Parol o'rnatish
    log "Elastic paroli o'rnatilmoqda..."
    /usr/share/elasticsearch/bin/elasticsearch-reset-password \
        -u elastic \
        --password "${ELASTIC_PASSWORD}" \
        --url http://localhost:9200 \
        --batch 2>/dev/null \
        && ok "Elastic paroli o'rnatildi" \
        || warn "Parol o'rnatishda xatolik — qo'lda uring: elasticsearch-reset-password -u elastic"

    # Status tekshirish
    ES_STATUS=$(curl -s -u "elastic:${ELASTIC_PASSWORD}" \
        "http://localhost:9200/_cluster/health" \
        | jq -r .status 2>/dev/null || echo "tekshirilmadi")
    ok "ES cluster status: ${ES_STATUS}"
fi

if [[ "$INSTALL_LS" == true ]]; then
    log "Logstash ishga tushirilmoqda..."
    systemctl enable logstash
    systemctl start logstash
    ok "Logstash ishga tushirildi"
fi

# =============================================================================
# 7. TUGATISH HISOBOTI
# =============================================================================
title "[ 7/7 ]  Natija"
hr
echo -e "  ${GREEN}${BOLD}O'rnatish muvaffaqiyatli yakunlandi! 🎉${NC}"
hr
echo ""
[[ "$INSTALL_ES" == true ]] && echo "  Elasticsearch:  http://localhost:9200"
[[ "$INSTALL_ES" == true ]] && echo "  Elastic parol:  ${ELASTIC_PASSWORD}"
[[ "$INSTALL_LS" == true ]] && echo "  Logstash API:   http://localhost:9600"
echo ""
if [[ "$INSTALL_LS" == true ]]; then
echo "  Portlar (Logstash):"
echo "    5000/udp     — Fortinet FortiGate"
echo "    5001/udp     — ESET Protect"
echo "    5044/tcp     — Beats"
echo "    5045/tcp     — UpDive"
echo "    5046/tcp     — Filebeat"
echo "    5047/tcp|udp — Palo Alto"
echo "    5048/tcp|udp — VMware ESXi"
echo "    5049/tcp|udp — Kerio Control"
echo "    5144/tcp|udp — Eltex Switch"
echo "    2055/udp     — NetFlow"
echo "    9600/tcp     — Logstash API"
echo ""
fi
echo -e "${YELLOW}Foydali buyruqlar:${NC}"
[[ "$INSTALL_ES" == true ]] && echo "  systemctl status elasticsearch"
[[ "$INSTALL_LS" == true ]] && echo "  systemctl status logstash"
[[ "$INSTALL_ES" == true ]] && echo "  journalctl -u elasticsearch -f"
[[ "$INSTALL_LS" == true ]] && echo "  journalctl -u logstash -f"
echo ""
echo -e "${YELLOW}Konfiguratsiya joylari:${NC}"
[[ "$INSTALL_ES" == true ]] && echo "  /etc/elasticsearch/elasticsearch.yml"
[[ "$INSTALL_LS" == true ]] && echo "  /etc/logstash/logstash.yml"
[[ "$INSTALL_LS" == true ]] && echo "  /etc/logstash/pipelines.yml"
[[ "$INSTALL_LS" == true ]] && echo "  ${PIPELINE_SRC}/"
echo ""
