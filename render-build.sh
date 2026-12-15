
#!/usr/bin/env bash

set -e

FLUTTER_DIR="$HOME/flutter"

echo "======================================"
echo " IKON ALLAH PASSPORT STUDIO"
echo " RENDER WEB DEPLOYMENT"
echo "======================================"

echo "CHECKING FLUTTER SDK..."

if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
    echo "Flutter SDK already installed."
else
    echo "Installing Flutter SDK..."

    git clone --depth 1 -b stable \
      https://github.com/flutter/flutter.git \
      "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

echo "======================================"
echo " FLUTTER VERSION"
echo "======================================"

flutter --version

echo "======================================"
echo " CLEANING OLD BUILD FILES"
echo "======================================"

flutter clean

echo "======================================"
echo " UPDATING PACKAGES"
echo "======================================"

flutter pub get

echo "======================================"
echo " CHECKING PROJECT FILES"
echo "======================================"

flutter analyze --no-pub || true

echo "======================================"
echo " BUILDING LATEST FLUTTER WEB APP"
echo "======================================"

flutter build web --release

echo "======================================"
echo " VERIFYING WEB OUTPUT"
echo "======================================"

if [ ! -f "build/web/index.html" ]; then
    echo "ERROR: Flutter web build failed."
    exit 1
fi

if [ ! -d "build/web/assets" ]; then
    echo "ERROR: Web assets directory is missing."
    exit 1
fi

echo "======================================"
echo " DEPLOYMENT BUILD SUCCESSFUL"
echo "======================================"

echo "Output directory: build/web"

echo "======================================"
echo " IKON ALLAH PASSPORT STUDIO READY"
echo "======================================"
