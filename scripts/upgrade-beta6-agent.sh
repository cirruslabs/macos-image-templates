#!/bin/bash
set -eo pipefail
source ~/.zprofile
sw_vers
[[ "$(sw_vers -productVersion)" == 26.* ]]
xcode-select -p
xcodebuild -version
agent=/opt/homebrew/bin/tart-guest-agent
"$agent" --version
export HOMEBREW_NO_INSTALL_CLEANUP=1 HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1
brew update
brew upgrade --formula openai/tools/tart-guest-agent
[[ "$("$agent" --version)" == 'tart-guest-agent version 0.16.0-9feaf9a' ]]
# The repository's TCC provisioning script follows in the same guest.
