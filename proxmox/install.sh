#!/bin/bash
# ============================================================
#  Zeiterfassung - Installer für Debian/Ubuntu/Proxmox LXC
#  Verwendung: curl -sL https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/proxmox/install.sh | bash
# ============================================================
set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

info()    { echo -e "${GREEN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }

echo ""
echo "================================================"
echo "     Zeiterfassung - Installer"
echo "================================================"
echo ""

# Root-Check
[ "$EUID" -ne 0 ] && error "Bitte als root ausführen"

# Abhängigkeiten
info "Installiere Abhängigkeiten..."
apt-get update -qq
apt-get install -y -qq python3 python3-venv python3-pip git sqlite3 curl

# Verzeichnis
INSTALL_DIR="/opt/zeiterfassung"
info "Installiere nach $INSTALL_DIR..."
mkdir -p "$INSTALL_DIR"
cd "$INSTALL_DIR"

# Repo klonen oder updaten
if [ -d ".git" ]; then
    info "Update vorhandene Installation..."
    git pull origin main
else
    info "Klone Zeiterfassung..."
    git clone https://github.com/Ustrike69/Zeiterfassung.git .
fi

# Virtualenv
info "Erstelle Python-Umgebung..."
python3 -m venv .venv
.venv/bin/pip install -q --upgrade pip
.venv/bin/pip install -q -r requirements.txt

# Backup-Verzeichnis
mkdir -p "$INSTALL_DIR/backups"

# DB initialisieren wenn nicht vorhanden
if [ ! -f "$INSTALL_DIR/zeiterfassung.db" ]; then
    info "Initialisiere Datenbank..."
    ZEITERFASSUNG_DB="$INSTALL_DIR/zeiterfassung.db" \
        .venv/bin/python3 init_db.py
fi

# Secret Key generieren
SECRET=$(python3 -c "import secrets; print(secrets.token_hex(32))")

# Systemd Service
info "Erstelle Systemd-Service..."
cat > /etc/systemd/system/zeiterfassung.service << EOF
[Unit]
Description=Zeiterfassung Webserver
After=network.target

[Service]
WorkingDirectory=/opt/zeiterfassung
ExecStart=/opt/zeiterfassung/.venv/bin/gunicorn \
    --bind 0.0.0.0:5000 \
    --workers 2 \
    --timeout 120 \
    app:app
Restart=always
RestartSec=10
Environment="ZEITERFASSUNG_DB=/opt/zeiterfassung/zeiterfassung.db"
Environment="BACKUPS_DIR=/opt/zeiterfassung/backups"
Environment="SECRET_KEY=$SECRET"

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable zeiterfassung
systemctl restart zeiterfassung

sleep 2

if systemctl is-active --quiet zeiterfassung; then
    IP=$(hostname -I | awk '{print $1}')
    echo ""
    echo "================================================"
    echo -e "  ${GREEN}Installation erfolgreich!${NC}"
    echo "================================================"
    echo ""
    echo -e "  Zeiterfassung läuft auf:"
    echo -e "  ${GREEN}http://$IP:5000${NC}"
    echo ""
    echo -e "  Erster Aufruf → Setup-Assistent:"
    echo -e "  ${GREEN}http://$IP:5000/setup${NC}"
    echo ""
    echo "  Service verwalten:"
    echo "    systemctl status zeiterfassung"
    echo "    systemctl restart zeiterfassung"
    echo "    journalctl -u zeiterfassung -f"
    echo ""
else
    error "Service konnte nicht gestartet werden. Prüfe: journalctl -u zeiterfassung -n 50"
fi
