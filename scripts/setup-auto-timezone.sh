#!/bin/bash
# Timezone follows where the laptop is: on every WiFi or cable connection
# NetworkManager runs a hook that looks the zone up from the public IP
# (ipinfo.io) and sets it. A running VPN is bypassed.

set -e

HOOK=/etc/NetworkManager/dispatcher.d/50-timezone

sudo tee $HOOK > /dev/null << 'EOF'
#!/bin/bash
[ "$2" = up ] || exit 0
# Hardware only: no VPN, bridge or container interface
[ -e "/sys/class/net/$1/device" ] || exit 0

for wait in 0 3 10; do
    sleep $wait
    zone=$(curl -sf -m 5 --interface "$1" https://ipinfo.io/timezone) && break
done
# A captive portal answers with anything: only a zone that exists
[[ $zone =~ ^[A-Za-z_]+(/[A-Za-z0-9_+-]+)+$ && -f /usr/share/zoneinfo/$zone ]] || exit 0
[ "$zone" = "$(timedatectl show -p Timezone --value)" ] && exit 0
timedatectl set-timezone "$zone" && echo "timezone set to $zone"
EOF
sudo chmod 755 $HOOK
sudo systemctl enable NetworkManager-dispatcher.service

# Now, too
for dev in $(nmcli -t -f DEVICE,TYPE,STATE device | awk -F: '$2 ~ /^(wifi|ethernet)$/ && $3 == "connected" {print $1}'); do
    sudo $HOOK "$dev" up
done
timedatectl show -p Timezone --value
