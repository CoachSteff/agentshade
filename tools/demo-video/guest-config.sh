#!/bin/zsh
# Runs in the VM with Agentshade closed: a made-up vault and the demo's settings (stored as Settings stores them).
# The shade comes after 15 s without input, the shortest the slider allows. Notifications stay off.
# quietDisplayAwake is off because the recorder itself keeps the display awake.
~/demo/demo-agents vault /Users/Shared/Notebook
json='{"awayDelay":15,"vaultPath":"/Users/Shared/Notebook","notify":"off","chime":false,"quietDisplayAwake":false,"quietCalls":false,"frameRate":60,"checkForUpdates":false}'
defaults write io.github.coachsteff.agentshade settings.v1 -data "$(printf %s "$json" | xxd -p | tr -d '\n')"
# APPEARANCE=dark or light (the default, the first film) sets the macOS appearance. Apps opened after this follow it;
# the menu bar and Dock only after a restart, so a change prints a reminder.
was=$(defaults read -g AppleInterfaceStyle 2>/dev/null || echo Light)
if [ "${APPEARANCE:-light}" = dark ]; then defaults write -g AppleInterfaceStyle Dark; else defaults delete -g AppleInterfaceStyle 2>/dev/null; fi
now=$(defaults read -g AppleInterfaceStyle 2>/dev/null || echo Light); echo "appearance $now"
[ "$was" = "$now" ] || echo "appearance changed from $was: restart the VM before a take that shows the menu bar or Dock"
