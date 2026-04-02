#!/usr/bin/env bash
# =============================================================================
# deploy-pipelines.sh — core papkasidan to'g'ridan-to'g'ri o'qish uchun Logstashni sozlash
# Ishlatish: sudo ./scripts/deploy-pipelines.sh
# =============================================================================
set -euo pipefail

BLUE='\033[0;34m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; RED='\033[0;31m'; BOLD='\033[1m'; NC='\033[0m'
log()  { echo -e "${BLUE}[INFO]${NC}  $*"; }
ok()   { echo -e "${GREEN}[ OK ]${NC}  $*"; }
warn() { echo -e "${YELLOW}[WARN]${NC}  $*"; }
fail() { echo -e "${RED}[FAIL]${NC}  $*"; exit 1; }
hr()   { echo -e "${BLUE}$(printf '─%.0s' {1..60})${NC}"; }

[[ $EUID -eq 0 ]] || fail "sudo bilan ishga tushiring: sudo $0"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CORE_DIR="$(dirname "$SCRIPT_DIR")"
PIPELINES_DIR="${CORE_DIR}/pipelines"

# Logstash o'rnatilganini tekshirish
command -v logstash &>/dev/null || fail "Logstash topilmadi. Avval: sudo ./scripts/install-elk.sh"

echo ""
hr
echo -e "  ${BOLD}SIEM-CORE — Pipeline yangilash (Live Reload)${NC}"
echo -e "  Pipeline papkasi: ${PIPELINES_DIR}"
hr
echo ""

[[ -d "$PIPELINES_DIR" ]] || fail "${PIPELINES_DIR} topilmadi!"

log "Logstash foydalanuvchisiga o'qish huquqi berilmoqda..."
chmod -R a+rx "${PIPELINES_DIR}"

# Ota papkaga ham execute ruxsati kerak (masalan /root bo'lsa Logstash kirmaydi)
PARENT_DIR="$(dirname "$PIPELINES_DIR")"
chmod a+x "$PARENT_DIR" 2>/dev/null || true

# Logstash useri haqiqatan o'qiy oladimi tekshirish
log "Logstash ruxsatlari tekshirilmoqda..."
if sudo -u logstash test -r "${PIPELINES_DIR}" && sudo -u logstash test -x "${PIPELINES_DIR}"; then
    ok "Ruxsatlar joyida: logstash foydalanuvchisi papkaga kira oladi."
else
    warn "DIQQAT: logstash foydalanuvchisi ${PIPELINES_DIR} ga kira olmayapti!"
    warn "Sabab: Papka /root/ yoki yopiq /home/user/ ichida bo'lishi mumkin."
    warn "Yechim: core papkasini /opt/ ko'chirib turib, qayta ishlating."
fi

# GeoLite2 mmdb nusxasi
if [[ -f "${CORE_DIR}/GeoLite2-City.mmdb" ]]; then
    cp "${CORE_DIR}/GeoLite2-City.mmdb" /etc/logstash/GeoLite2-City.mmdb
    chown logstash:logstash /etc/logstash/GeoLite2-City.mmdb 2>/dev/null || true
    ok "GeoLite2-City.mmdb yangilandi"
fi

# pipelines.yml yaratish (to'g'ridan-to'g'ri core papkasiga yo'naltirilgan)
log "pipelines.yml moslashtirilmoqda..."
cat > /etc/logstash/pipelines.yml << EOF
- pipeline.id: firewall
  path.config: "${PIPELINES_DIR}/fortinet_fortigate/*.conf"

- pipeline.id: updive
  path.config: "${PIPELINES_DIR}/updive/*.conf"

- pipeline.id: eset
  path.config: "${PIPELINES_DIR}/eset/*.conf"

- pipeline.id: filebeat
  path.config: "${PIPELINES_DIR}/filebeat/**/*.conf"

- pipeline.id: exsi
  path.config: "${PIPELINES_DIR}/exsi/*.conf"

- pipeline.id: poloalto
  path.config: "${PIPELINES_DIR}/poloalto/*.conf"

- pipeline.id: netflow
  path.config: "${PIPELINES_DIR}/netflow/*.conf"

- pipeline.id: eltex
  path.config: "${PIPELINES_DIR}/eltex/*.conf"

- pipeline.id: kerio_control
  path.config: "${PIPELINES_DIR}/kerio_control/*.conf"
