#!/bin/bash
# WiFi watchdog: iwlwifi sometimes stalls under heavy load (Steam downloads)
# while NetworkManager still reports "connected", so NM never reconnects by itself.
# Pings the gateway; after 3 misses reconnects, and if that fails reloads the driver.

set -e

IFACE=wlp0s20f3

sudo tee /usr/local/bin/wifi-watchdog > /dev/null << EOF
#!/bin/bash
fails=0
while sleep 10; do
    gw=\$(ip -4 route show default dev $IFACE | awk '{print \$3; exit}')
    [ -z "\$gw" ] && { fails=0; continue; }   # not connected / user disconnected: leave it alone
    if ping -c1 -W2 -I $IFACE "\$gw" > /dev/null 2>&1; then fails=0; continue; fi
    fails=\$((fails + 1))
    if [ \$fails -eq 3 ]; then
        echo "gateway \$gw unreachable, reconnecting $IFACE"
        nmcli device reconnect $IFACE
    elif [ \$fails -eq 6 ]; then
        echo "still unreachable, reloading iwlwifi"
        modprobe -r iwlmvm iwlwifi && modprobe iwlwifi
        fails=0
    fi
done
EOF
sudo chmod +x /usr/local/bin/wifi-watchdog

sudo tee /etc/systemd/system/wifi-watchdog.service > /dev/null << 'EOF'
[Unit]
Description=Reconnect WiFi when the gateway stops answering
After=NetworkManager.service
Requires=NetworkManager.service

[Service]
ExecStart=/usr/local/bin/wifi-watchdog
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable --now wifi-watchdog

echo "wifi-watchdog running. Logs: journalctl -u wifi-watchdog -f"
