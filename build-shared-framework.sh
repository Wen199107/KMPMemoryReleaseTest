#!/bin/bash

# KMP Shared Framework Build Script for iOS
# This script compiles the Kotlin Multiplatform shared module for iOS

set -e

echo "🚀 Building KMP Shared Framework..."

# Check if we're in the right directory
if [ ! -f "shared/build.gradle.kts" ]; then
    echo "❌ Error: shared/build.gradle.kts not found. Make sure you're in the project root."
    exit 1
fi

# Clean previous build
echo "🧹 Cleaning previous builds..."
./gradlew clean

# Build the shared framework for iOS
echo "🔨 Building shared framework..."
./gradlew :shared:embedAndSignAppleFrameworkForXcode

echo "✅ KMP Shared Framework build completed!"

