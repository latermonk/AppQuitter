#!/bin/bash

# AppQuitter 编译脚本 - 不使用 Xcode
# 只需要安装 Swift 工具链即可编译

set -e

echo "🚀 开始编译 AppQuitter..."

# 进入项目目录
cd "$(dirname "$0")"

# 检查 Swift 是否安装
if ! command -v swift &> /dev/null; then
    echo "❌ 错误：未找到 Swift 编译器"
    echo ""
    echo "💡 请安装 Swift:"
    echo "   1. 从 https://www.swift.org/install/ 下载并安装 Swift"
    echo "   2. 或者使用 Homebrew: brew install swift"
    exit 1
fi

# 显示 Swift 版本
echo "📌 Swift 版本:"
swift --version
echo ""

# 创建构建目录
BUILD_DIR="build"
RELEASE_DIR="$BUILD_DIR/Release"
APP_CONTENTS="$RELEASE_DIR/AppQuitter.app/Contents"
MACOS_DIR="$APP_CONTENTS/MacOS"
RESOURCES_DIR="$APP_CONTENTS/Resources"

mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

# 复制 Info.plist
echo "📋 复制 Info.plist..."
cp Info.plist "$APP_CONTENTS/"

# 复制 entitlements
echo "🔐 复制 Entitlements..."
cp AppQuitter.entitlements "$APP_CONTENTS/"

# 编译 Swift 文件
echo "⚙️  正在编译 Swift 代码..."

# 获取所有 Swift 源文件
SWIFT_FILES="AppQuitterApp.swift ContentView.swift RunningApp.swift AppManager.swift"

# 使用 swiftc 编译
swiftc \
    -O \
    -whole-module-optimization \
    -emit-executable \
    -o "$MACOS_DIR/AppQuitter" \
    -target arm64-apple-macos13.0 \
    -framework SwiftUI \
    -framework AppKit \
    -framework Foundation \
    $SWIFT_FILES \
    2>&1 || {
        # 如果 arm64 失败，尝试 x86_64 (Intel Mac)
        echo "⚠️  arm64 编译失败，尝试 x86_64..."
        swiftc \
            -O \
            -whole-module-optimization \
            -emit-executable \
            -o "$MACOS_DIR/AppQuitter" \
            -target x86_64-apple-macos13.0 \
            -framework SwiftUI \
            -framework AppKit \
            -framework Foundation \
            $SWIFT_FILES
    }

# 签名应用（开发模式）
echo "✍️  签名应用..."
codesign --force --deep --sign - "$RELEASE_DIR/AppQuitter.app" 2>/dev/null || true

echo ""
echo "✅ 编译成功！"
echo "📦 应用位置：$RELEASE_DIR/AppQuitter.app"
echo ""
echo "💡 使用方法:"
echo "   1. 打开应用：open $RELEASE_DIR/AppQuitter.app"
echo "   2. 或者拖动到 /Applications 文件夹安装"
echo ""
echo "🔧 如需删除构建文件，运行：rm -rf $BUILD_DIR"
