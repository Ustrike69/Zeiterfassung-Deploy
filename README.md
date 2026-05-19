# Zeiterfassung

Mehrbenutzer-Zeiterfassungs-Web-App auf Basis von Flask + SQLite.

Funktionen: Zeitblöcke, Abwesenheiten, Dienstreisen, Gleitzeitkonto, Kontierung, Monats-/Jahresabschluss, CSV-Export, E-Mail-Export, Telegram-Bot, Backup & Restore.

---

## Schnellstart

### Docker

```bash
docker run -d \
  -p 5000:5000 \
  -v zeiterfassung_data:/data \
  -e SECRET_KEY=$(openssl rand -hex 32) \
  --name zeiterfassung \
  --restart unless-stopped \
  ghcr.io/ustrike69/zeiterfassung:latest
```

Oder mit docker-compose:

```bash
curl -O https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/docker/docker-compose.yml
# docker-compose.yml anpassen (SECRET_KEY setzen)
docker-compose up -d
```

### Proxmox LXC / Debian / Ubuntu

```bash
curl -sL https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/proxmox/install.sh | bash
```

### Erste Schritte nach Installation

1. `http://SERVER_IP:5000/setup` aufrufen
2. Admin-Account anlegen
3. Einloggen und loslegen

---

## Umgebungsvariablen

| Variable | Pflicht | Beschreibung |
|---|---|---|
| `SECRET_KEY` | **Ja** | Zufälliger String für Session-Sicherheit (`openssl rand -hex 32`) |
| `ZEITERFASSUNG_DB` | Nein | Pfad zur SQLite-DB (Default: `/data/zeiterfassung.db`) |
| `BACKUPS_DIR` | Nein | Pfad für lokale Backups (Default: `/data/backups`) |
| `MAIL_SERVER` | Nein | SMTP-Server für E-Mail-Export |
| `MAIL_PORT` | Nein | SMTP-Port (Default: `587`) |
| `MAIL_USERNAME` | Nein | SMTP-Benutzername |
| `MAIL_PASSWORD` | Nein | SMTP-Passwort |
| `MAIL_FROM` | Nein | Absender-Adresse (z.B. `Zeiterfassung <ze@firma.de>`) |
| `TELEGRAM_BOT_TOKEN` | Nein | Token für Telegram-Bot (siehe unten) |
| `ANTHROPIC_API_KEY` | Nein | API-Key für Bot-Spracheingabe (claude.ai) |
| `TELEGRAM_ADMIN_IDS` | Nein | Telegram-IDs der Admins, kommagetrennt |

---

## Telegram-Bot einrichten

Der Telegram-Bot ist optional. Er ermöglicht Zeiterfassung per Chat, Abfrage des Gleitzeitkontos, Abend-Erinnerungen und mehr.

### Schritt 1: Bot bei BotFather erstellen

1. Telegram öffnen und `@BotFather` suchen
2. `/newbot` eingeben
3. Bot-Namen eingeben (z.B. `Meine Zeiterfassung`)
4. Bot-Username eingeben (muss auf `_bot` enden, z.B. `MeineFirma_Zeiterfassung_bot`)
5. BotFather antwortet mit einem **Token** wie:
   ```
   7123456789:AAF_deinToken_hierXYZ
   ```
6. Diesen Token als `TELEGRAM_BOT_TOKEN` Umgebungsvariable setzen

### Schritt 2: Bot-Icon setzen (optional)

1. BotFather: `/setuserpic`
2. Bot auswählen
3. Eigenes Icon hochladen

### Schritt 3: Bot-Beschreibung setzen (optional)

```
/setdescription → Zeiterfassungs-Bot für dein Unternehmen
/setabouttext → Erfasse Zeiten, frage deinen Saldo ab und lass dich erinnern.
```

### Schritt 4: Admin-Telegram-ID ermitteln

1. Telegram öffnen und `@userinfobot` suchen
2. `/start` eingeben
3. Die angezeigte **ID** (z.B. `123456789`) als `TELEGRAM_ADMIN_IDS` setzen

### Schritt 5: Bot starten (nur Proxmox/Linux)

```bash
# Systemd-Service für Bot erstellen
cat > /etc/systemd/system/zeiterfassung-bot.service << 'BOTEOF'
[Unit]
Description=Zeiterfassung Telegram Bot
After=network.target zeiterfassung.service

[Service]
WorkingDirectory=/opt/zeiterfassung
ExecStart=/opt/zeiterfassung/.venv/bin/python3 /opt/zeiterfassung/bot.py
Restart=always
RestartSec=10
Environment="ZEITERFASSUNG_DB=/opt/zeiterfassung/zeiterfassung.db"
Environment="TELEGRAM_BOT_TOKEN=DEIN_TOKEN_HIER"
Environment="ANTHROPIC_API_KEY=DEIN_API_KEY_HIER"
Environment="TELEGRAM_ADMIN_IDS=DEINE_TELEGRAM_ID"

[Install]
WantedBy=multi-user.target
BOTEOF

systemctl daemon-reload
systemctl enable zeiterfassung-bot
systemctl start zeiterfassung-bot
```

### Schritt 6: User mit Bot verbinden

Jeder User trägt seine Telegram-ID in den App-Einstellungen ein:
1. App aufrufen → Einstellungen → Persönliche Einstellungen
2. Telegram-ID eingeben (eigene ID bei `@userinfobot` erfragen)
3. Speichern
4. Bot in Telegram mit `/start` starten

### Bot-Befehle

| Befehl | Beschreibung |
|---|---|
| `/start` | Begrüßung und Befehlsübersicht |
| `/saldo` | Aktuelles Gleitzeitkonto |
| `/urlaub` | Urlaubsübersicht |
| `/heute` | Heutige Zeiteinträge |
| `/fehlend` | Fehlende Einträge |
| `/kontierung` | Kontierungsübersicht |
| `/abwesenheiten` | Abwesenheitsliste aktuelles Jahr |
| `/bericht` | Gleitzeitkonto aktueller Monat |
| `/bericht jahr` | Ganzes Jahr als RTF-Datei |
| `/bericht 5` | Bestimmter Monat (z.B. Mai) |
| `/rente` | Countdown bis zur Rente |
| `/user` | Aktiver Benutzer |
| `/erinnerung` | Erinnerungsstatus anzeigen |
| `/erinnerung an` | Abend-Erinnerung aktivieren |
| `/erinnerung aus` | Abend-Erinnerung deaktivieren |
| `/erinnerung 19:30` | Uhrzeit ändern |

**Freitext-Eingabe** (natürliche Sprache):
```
Heute von 7:30 bis 13 gearbeitet
Am 15.5. von 8 bis 16 Uhr
Urlaub vom 1.7. bis 15.7.
Urlaub 1.7.-15.7.
Am 3.8. Flextag
Krank von 10.6. bis 12.6.
```

**Admin-Befehle:**
```
/users              - Alle User anzeigen
/als steffi         - Kontext zu Steffi wechseln
/als ich            - Zurück zum eigenen Account
/alssaldo steffi    - Saldo von Steffi anzeigen
/testwizard         - Abend-Wizard testen
```

### Anthropic API Key (für Freitext-Eingabe)

Die natürliche Spracheingabe nutzt die Claude API:
1. Account anlegen auf https://console.anthropic.com
2. API-Key erstellen unter Settings → API Keys
3. Key als `ANTHROPIC_API_KEY` Umgebungsvariable setzen

Ohne API-Key funktioniert der Bot, aber keine Freitext-Eingabe.

---

## Update

### Docker
```bash
docker pull ghcr.io/ustrike69/zeiterfassung:latest
docker-compose up -d
```

### Proxmox/Linux
```bash
curl -sL https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/proxmox/install.sh | bash
```

---

## Backup & Restore

Die App bietet unter Admin → Backup & Restore:
- Manueller Download als `.db.gz`
- Automatisches tägliches Backup (lokal)
- Restore durch Hochladen einer Backup-Datei

---

## Docker Image neu bauen

Das Image wird automatisch über GitHub Actions gebaut. Manuell triggern:

GitHub → Zeiterfassung-Deploy → Actions → Docker Build & Push → Run workflow

Voraussetzung: GitHub Secret `PAT_TOKEN` mit `repo` und `packages` Rechten setzen.
