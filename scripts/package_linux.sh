#!/usr/bin/env bash
set -euo pipefail

bundle="$1"
output="$2"
version="$3"
script_directory="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
staging="$(mktemp -d)"
trap 'rm -r -- "$staging"' EXIT

install -d "$staging/DEBIAN" "$staging/opt/flight-app" "$staging/usr/bin" "$staging/usr/share/applications"
cp -R "$bundle/." "$staging/opt/flight-app/"
ln -s /opt/flight-app/flight_app "$staging/usr/bin/flight-app"
install -Dm644 "$script_directory/../apps/flight_app/web/icons/Icon-192.png" \
  "$staging/usr/share/icons/hicolor/192x192/apps/flight-app.png"

cat > "$staging/DEBIAN/control" <<EOF
Package: flight-app
Version: $version
Architecture: amd64
Maintainer: DontKwo
Depends: libgtk-3-0t64 | libgtk-3-0
Description: Offline-first flight planning preview
EOF

cat > "$staging/usr/share/applications/flight-app.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Flight App
Exec=flight-app
Icon=flight-app
Terminal=false
Categories=Utility;
EOF

dpkg-deb --root-owner-group --build "$staging" "$output"
