#!/usr/bin/env bash
set -e

# -------------------------------------------
# Auto Reboot Setup Script (Auto Update Mode)
# Reboots server if RAM usage > threshold
# Cron interval is user-configurable
# -------------------------------------------

SCRIPT_PATH="/usr/local/bin/auto-reboot-ram.sh"
LOG_FILE="/var/log/auto-reboot.log"

echo "🔧 Auto-Reboot Setup / Update"
echo

# Ask for RAM threshold
read -p "Enter RAM usage threshold % (default: 95): " THRESHOLD
THRESHOLD=${THRESHOLD:-95}

# Ask for cron duration interval
read -p "Enter check interval in minutes (default: 5): " INTERVAL
INTERVAL=${INTERVAL:-5}

echo
echo "➡️  RAM Threshold : ${THRESHOLD}%"
echo "➡️  Check Interval: Every ${INTERVAL} minutes"
echo

# Create/Update monitoring script
cat << EOF | sudo tee $SCRIPT_PATH > /dev/null
#!/bin/bash

THRESHOLD=${THRESHOLD}
USED=\$(free | awk '/Mem/{printf("%.0f"), \$3/\$2 * 100}')

if [ "\$USED" -gt "\$THRESHOLD" ]; then
    echo "\$(date): RAM usage \${USED}% > \${THRESHOLD}%, rebooting..." >> /var/log/auto-reboot.log
    /usr/sbin/reboot
else
    echo "\$(date): RAM usage \${USED}% — OK" >> /var/log/auto-reboot.log
fi
EOF

# Fix permissions
sudo chmod +x $SCRIPT_PATH
sudo touch $LOG_FILE
sudo chmod 644 $LOG_FILE

# Update cron
CRON_JOB="*/${INTERVAL} * * * * $SCRIPT_PATH"
CRON_BOOT="@reboot $SCRIPT_PATH"

# Remove all previous cron entries for this script
sudo crontab -l 2>/dev/null | grep -v "auto-reboot-ram.sh" > /tmp/newcron || true

# Add updated cron rules
echo "$CRON_JOB" | sudo tee -a /tmp/newcron > /dev/null
echo "$CRON_BOOT" | sudo tee -a /tmp/newcron > /dev/null

# Apply cron
sudo crontab /tmp/newcron
rm /tmp/newcron

echo
echo "✅ Setup/Update Complete!"
echo "-------------------------------------------"
echo "Script  : $SCRIPT_PATH"
echo "Log     : $LOG_FILE"
echo "Runs    : Every ${INTERVAL} minutes + On boot"
echo "Threshold: ${THRESHOLD}% RAM"
echo "-------------------------------------------"
echo "🧾 View logs: sudo tail -f $LOG_FILE"
