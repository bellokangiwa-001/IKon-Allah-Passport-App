
#!/usr/bin/env bash
set -e

echo "=================================="
echo " INSTALLING FLUTTER SDK"
echo "=================================="

git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$HOME/flutter"

export PATH="$HOME/flutter/bin:$PATH"

echo "Checking Flutter installation..."
flutter --version

echo "Getting Flutter dependencies..."
flutter pub get

echo "Building IKon Allah Passport Studio..."
flutter build web --release

echo "=================================="
echo " FLUTTER WEB BUILD SUCCESSFUL"
echo "=================================="
