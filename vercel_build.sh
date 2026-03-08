#!/bin/bash

# Exit on error
set -e

echo "Starting Flutter installation and build process..."

# Define Flutter version/branch
FLUTTER_BRANCH="stable"

# Clone Flutter SDK if not present
if [ ! -d "flutter" ]; then
    echo "Cloning Flutter SDK ($FLUTTER_BRANCH branch)..."
    git clone https://github.com/flutter/flutter.git -b $FLUTTER_BRANCH --depth 1
fi

# Add Flutter to path
export PATH="$PATH:`pwd`/flutter/bin"

# Pre-download development binaries
echo "Downloading Flutter dependencies..."
flutter precache --web

# Check Flutter version
flutter --version

# Build for web
echo "Building Flutter Web (release mode)..."
flutter build web --release

echo "Build completed successfully."
