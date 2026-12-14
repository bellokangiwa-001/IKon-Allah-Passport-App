
#!/usr/bin/env bash

set -e

FLUTTER_DIR="$HOME/flutter"

echo "======================================"
echo " IKON ALLAH PASSPORT STUDIO"
echo " RENDER WEB BUILD"
echo "======================================"

echo "Checking Flutter SDK..."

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
echo " CLEANING PREVIOUS BUILD"
echo "======================================"

flutter clean

echo "======================================"
echo " UPDATING DEPENDENCIES"
echo "======================================"

flutter pub get

echo "======================================"
echo " CHECKING PROJECT"
echo "======================================"

flutter analyze --no-pub || true

echo "======================================"
echo " BUILDING LATEST FLUTTER WEB FILES"
echo "======================================"

flutter build web --release

echo "======================================"
echo " VERIFYING BUILD"
echo "======================================"

if [ ! -f "build/web/index.html" ]; then
    echo "ERROR: Web build failed."
    exit 1
fi

echo "SUCCESS: Latest Flutter web build generated."

echo "======================================"
echo " IKON ALLAH BUILD COMPLETED"
echo "======================================"
