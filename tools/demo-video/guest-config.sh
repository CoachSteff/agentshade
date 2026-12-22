#!/bin/zsh
# Runs in the VM with Agentshade closed: a made-up vault and the demo's settings (stored as Settings stores them).
# The shade comes after 15 s without input, the shortest the slider allows. Notifications stay off.
# quietDisplayAwake is off because the recorder itself keeps the display awake.
~/demo/demo-agents vault /Users/Shared/Notebook
json='{"awayDelay":15,"vaultPath":"/Users/Shared/Notebook","notify":"off","chime":false,"quietDisplayAwake":false,"quietCalls":false,"frameRate":60,"checkForUpdates":false}'
defaults write io.github.coachsteff.agentshade settings.v1 -data "$(printf %s "$json" | xxd -p | tr -d '\n')"
