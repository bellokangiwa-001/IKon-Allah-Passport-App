
#!/usr/bin/env bash

set -e

FLUTTER_DIR="$HOME/flutter"

echo "=================================="
echo " CHECKING FLUTTER SDK"
echo "=================================="

if [ -x "$FLUTTER_DIR/bin/flutter" ]; then
    echo "Flutter SDK already exists."
else
    echo "Installing Flutter SDK..."

    rm -rf "$FLUTTER_DIR"

    git clone --depth 1 -b stable \
      https://github.com/flutter/flutter.git \
      "$FLUTTER_DIR"
fi

export PATH="$FLUTTER_DIR/bin:$PATH"

echo "=================================="
echo " FLUTTER VERSION"
echo "=================================="

flutter --version

echo "=================================="
echo " CLEANING OLD BUILD"
echo "=================================="

flutter clean

echo "=================================="
echo " GETTING DEPENDENCIES"
echo "=================================="

flutter pub get

echo "=================================="
echo " CHECKING FLUTTER CODE"
echo "=================================="

flutter analyze

echo "=================================="
echo " BUILDING FLUTTER WEB"
echo "=================================="

flutter build web --release

echo "=================================="
echo " VERIFYING WEB BUILD"
echo "=================================="

if [ ! -f "build/web/index.html" ]; then
    echo "ERROR: Flutter web build was not generated."
    exit 1
fi

echo "=================================="
echo " BUILD COMPLETED SUCCESSFULLY"
echo "=================================="
