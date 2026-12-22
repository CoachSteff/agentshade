#!/bin/zsh
# Runs once in the throwaway VM: a neutral, quiet macOS desktop with Gatekeeper on.
sudo spctl --global-enable 2>/dev/null || sudo spctl --master-enable; spctl --status
sw_vers -productVersion
sudo systemsetup -setusingnetworktime off >/dev/null 2>&1; sudo systemsetup -settimezone Europe/Brussels >/dev/null 2>&1
sudo pmset -a displaysleep 0 sleep 0; defaults -currentHost write com.apple.screensaver idleTime 0
defaults write com.apple.dock autohide -bool true
defaults write com.apple.dock show-recents -bool false
defaults write -g AppleLocale en_GB; defaults write -g AppleLanguages -array en-GB
defaults write -g AppleICUForce24HourTime -bool true
defaults write com.apple.WindowManager EnableStandardClickToShowDesktop -bool false
for k in ShowHardDrivesOnDesktop ShowExternalHardDrivesOnDesktop ShowRemovableMediaOnDesktop; do defaults write com.apple.finder $k -bool false; done
defaults write com.apple.controlcenter "NSStatusItem Visible WiFi" -bool false
defaults write -g AppleKeyboardUIMode -int 0   # the image turns keyboard navigation on, which draws a focus ring on buttons
