#!/bin/bash

# KMP Framework 編譯腳本
# 類似 morpheus 專案的 KMP 整合

set -e

echo "🔨 Building KMP Framework for iOS..."

# 進入專案根目錄
cd "$(dirname "$0")"

# 清理之前的 build
echo "🧹 Cleaning previous builds..."
./gradlew clean

# 編譯 iOS Framework
echo "📱 Building iOS Framework..."
./gradlew :shared:embedAndSignAppleFrameworkForXcode

echo "✅ KMP Framework build completed!"

# 顯示 framework 位置
FRAMEWORK_PATH="shared/build/xcode-frameworks"
if [ -d "$FRAMEWORK_PATH" ]; then
    echo "📦 Framework location: $FRAMEWORK_PATH"
    ls -la "$FRAMEWORK_PATH"
else
    echo "⚠️  Framework directory not found at $FRAMEWORK_PATH"
fi
