#!/bin/bash

# AppQuitter 快速编译脚本
# 不需要 Xcode，只需要 Swift 编译器

set -e

cd "$(dirname "$0")"

echo "🚀 AppQuitter 编译器"
echo "=================="
echo ""

# 检查 Swift
if ! command -v swiftc &> /dev/null; then
    echo "❌ 未找到 Swift 编译器 (swiftc)"
    echo ""
    echo "安装方法:"
    echo "  1. Homebrew: brew install swift"
    echo "  2. 官网下载：https://www.swift.org/install/"
    exit 1
fi

SWIFT_VERSION=$(swift --version | head -n1)
echo "✓ $SWIFT_VERSION"
echo ""

# 创建目录结构
APP_NAME="AppQuitter"
BUILD_DIR="build"
APP_DIR="$BUILD_DIR/$APP_NAME.app/Contents/MacOS"

mkdir -p "$APP_DIR"

# 清理旧文件
rm -f "$APP_DIR/$APP_NAME"

# 编译
echo "⚙️  编译中..."
swiftc \
    -O \
    -emit-executable \
    -o "$APP_DIR/$APP_NAME" \
    -framework SwiftUI \
    -framework AppKit \
    -framework Foundation \
    AppQuitterApp.swift \
    MenuBarManager.swift \
    LaunchAgentManager.swift \
    ContentView.swift \
    RunningApp.swift \
    AppManager.swift

# 复制资源文件
cp Info.plist "$BUILD_DIR/$APP_NAME.app/Contents/"
cp AppQuitter.entitlements "$BUILD_DIR/$APP_NAME.app/Contents/"

# 签名
codesign --force --deep --sign - "$BUILD_DIR/$APP_NAME.app" 2>/dev/null || true

echo ""
echo "✅ 编译完成!"
echo "📦 位置：$BUILD_DIR/$APP_NAME.app"
echo ""
echo "运行应用:"
echo "  open $BUILD_DIR/$APP_NAME.app"
