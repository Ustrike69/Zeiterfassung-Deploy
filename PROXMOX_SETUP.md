# Zeiterfassung auf Proxmox installieren

## Schritt 1: LXC Container anlegen

In der Proxmox Web-Oberfläche:

1. **"CT erstellen"** klicken
2. **Allgemein:**
   - Hostname: `zeiterfassung`
   - Passwort setzen
3. **Template:**
   - Debian 12 (bookworm) auswählen
   - Falls nicht vorhanden: Datacenter → Storage → CT Templates → Templates → Debian 12 herunterladen
4. **Datenträger:** min. 4 GB
5. **CPU:** min. 1 Core
6. **Arbeitsspeicher:** min. 512 MB (empfohlen: 1024 MB)
7. **Netzwerk:** DHCP oder feste IP
8. **Fertigstellen** → Container starten

## Schritt 2: Installation

Im Container einloggen (Proxmox Konsole oder SSH) und folgenden Befehl ausführen:

```bash
curl -sL https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/proxmox/install.sh | bash
```

Der Installer erledigt automatisch:
- Abhängigkeiten installieren (Python, Git, SQLite)
- App aus GitHub klonen
- Python-Umgebung einrichten
- Datenbank initialisieren (NRW-Feiertage 2026)
- Systemd-Service einrichten und starten

## Schritt 3: Setup aufrufen

Nach der Installation im Browser aufrufen:

```
http://CONTAINER_IP:5000/setup
```

IP des Containers anzeigen lassen:
```bash
hostname -I
```

Dann:
1. Admin-Benutzername und Passwort festlegen
2. Einloggen
3. Fertig!

---

## Optionaler Schritt 4: Telegram Bot einrichten

Siehe [README.md](README.md#telegram-bot-einrichten) für die vollständige Bot-Anleitung.

Kurzfassung:
1. Bei `@BotFather` in Telegram neuen Bot anlegen → Token kopieren
2. In `/etc/systemd/system/zeiterfassung.service` eintragen:
   ```
   Environment="TELEGRAM_BOT_TOKEN=DEIN_TOKEN"
   Environment="ANTHROPIC_API_KEY=DEIN_API_KEY"
   Environment="TELEGRAM_ADMIN_IDS=DEINE_TELEGRAM_ID"
   ```
3. Bot-Service anlegen:
   ```bash
   cat > /etc/systemd/system/zeiterfassung-bot.service << 'BOTEOF'
   [Unit]
   Description=Zeiterfassung Telegram Bot
   After=network.target zeiterfassung.service

   [Service]
   WorkingDirectory=/opt/zeiterfassung
   ExecStart=/opt/zeiterfassung/.venv/bin/python3 /opt/zeiterfassung/bot.py
   Restart=always
   RestartSec=10
   EnvironmentFile=/etc/zeiterfassung.env

   [Install]
   WantedBy=multi-user.target
   BOTEOF

   systemctl daemon-reload
   systemctl enable zeiterfassung-bot
   systemctl start zeiterfassung-bot
   ```

---

## Optionaler Schritt 5: Backup einspielen

Um einen bestehenden Datenstand (z.B. vom Produktivsystem) einzuspielen:

1. Auf dem Produktivsystem: Admin → Backup & Restore → "Jetzt sichern & herunterladen"
2. Im Dev-System aufrufen: `http://CONTAINER_IP:5000`
3. Admin → Backup & Restore → Datei hochladen → "Wiederherstellen"

---

## Service verwalten

```bash
# Status prüfen
systemctl status zeiterfassung

# Neustart
systemctl restart zeiterfassung

# Logs anzeigen
journalctl -u zeiterfassung -f

# Bot-Status
systemctl status zeiterfassung-bot
```

## Update

```bash
curl -sL https://raw.githubusercontent.com/Ustrike69/Zeiterfassung-Deploy/main/proxmox/install.sh | bash
```

Der Installer erkennt eine vorhandene Installation und führt nur ein `git pull` + Neustart durch.
