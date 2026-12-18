#!/bin/bash
set -euo pipefail
sw_vers
[[ "$(sw_vers -productVersion)" == 26.* ]]
xcode-select -p
xcodebuild -version
agent=$(realpath /opt/homebrew/bin/tart-guest-agent)
echo "Checking $agent"
echo "e0c6de0f326f938fa7b354f4f89890daf4cd90eed72f9a4d7fb2c5c16725903b  $agent" | shasum -a 256 -c -
codesign --verify --strict --all-architectures "$agent"
version=$("$agent" --version)
echo "$version"
[[ "$version" == 'tart-guest-agent version 0.16.0-9feaf9a' ]]
sudo launchctl print system/org.cirruslabs.tart-guest-daemon | grep -F 'state = running'
launchctl print "gui/$(id -u)/org.cirruslabs.tart-guest-agent" | grep -F 'state = running'
for db in "/Library/Application Support/com.apple.TCC/TCC.db" "$HOME/Library/Application Support/com.apple.TCC/TCC.db"; do
  sudo test -f "$db"
  grants=$(sudo sqlite3 -readonly "$db" "SELECT count(DISTINCT service) FROM access
    WHERE client='$agent' AND auth_value=2 AND service IN
    ('kTCCServiceAccessibility','kTCCServiceScreenCapture','kTCCServiceMicrophone','kTCCServicePostEvent');")
  echo "$db has $grants required grants"
  [[ "$grants" == 4 ]]
done
