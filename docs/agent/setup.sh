#!/bin/bash
# Cloud environment setup script for the Hika agent (pasted into the environment on claude.ai/code).
# Runs as root on Ubuntu 24.04 before the session starts. No secrets here.
set -e
FLUTTER_VERSION=3.47.7
if [ ! -x /opt/flutter/bin/flutter ]; then
  curl -fsSL "https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_${FLUTTER_VERSION}-stable.tar.xz" \
    | tar -xJ -C /opt
fi
git config --system --add safe.directory /opt/flutter
ln -sf /opt/flutter/bin/flutter /usr/local/bin/flutter
ln -sf /opt/flutter/bin/dart /usr/local/bin/dart
flutter config --no-analytics || true
flutter --version || true
