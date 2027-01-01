#!/bin/sh
# Installs the latest pomodoro.blood into /Applications and opens it. Run it again to update.
#
#   curl -fsSL https://diachkow.github.io/pomodoro.blood/install.sh | sh
#
# macOS blocks an app that isn't registered with Apple if a browser or Homebrew downloaded it. It doesn't check what curl
# downloads, so the app opens right away.
set -eu

die() { echo "pomodoro.blood: $*" >&2; exit 1; }

# A function, so that nothing runs if the download of this script breaks off halfway.
main() {
  apps=/Applications
  app=$apps/pomodoro.blood.app
  [ "$(uname -s)" = Darwin ] || die "it is only for Macs."
  [ "$(sysctl -n hw.optional.arm64 2> /dev/null)" = 1 ] || die "it needs a Mac with Apple silicon."
  [ "$(sw_vers -productVersion | cut -d . -f 1)" -ge 15 ] || die "it needs macOS 15 or later."
  [ ! -d /opt/homebrew/Caskroom/pomodoro-blood ] ||
    die "Homebrew installed it. Update it with 'brew upgrade', or remove it with 'brew uninstall --cask pomodoro-blood' and run this again. Your settings stay."
  ! pgrep -f "^$app/Contents/MacOS/pomodoro" > /dev/null ||
    die "it is running. Quit it from its icon in the menu bar, and run this again."

  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp" "$app.new"' EXIT
  echo "Downloading pomodoro.blood..."
  curl -fsSL -o "$tmp/app.zip" https://github.com/diachkow/pomodoro.blood/releases/latest/download/pomodoro-blood.zip
  ditto -x -k "$tmp/app.zip" "$tmp"
  # Whether it arrived whole.
  codesign --verify --strict "$tmp/pomodoro.blood.app"

  # Copies first and swaps then, so a failed copy changes nothing.
  rm -rf "$app.new"
  ditto "$tmp/pomodoro.blood.app" "$app.new"
  rm -rf "$app"
  mv "$app.new" "$app"
  # Without this shell's XDG folders: the app won't get them when it opens at login, and would look for your settings elsewhere.
  env -u XDG_CONFIG_HOME -u XDG_DATA_HOME open "$app"
  echo "Installed $(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist"). It is in your menu bar: look for the moon."
}

main
