#!/bin/bash
# Make libinput ignore game controller touchpads (Sony DualShock/DualSense),
# so they never move the cursor. Matches by vendor id, works over USB and BT.
sudo tee /etc/udev/rules.d/70-controller-touchpad.rules > /dev/null << 'RULE'
ACTION=="add|change", SUBSYSTEM=="input", KERNEL=="event*", ATTRS{id/vendor}=="054c", ENV{ID_INPUT_TOUCHPAD}=="1", ENV{LIBINPUT_IGNORE_DEVICE}="1"
RULE
sudo udevadm control --reload-rules && sudo udevadm trigger --subsystem-match=input --action=change
