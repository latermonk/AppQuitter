# AppQuitter - macOS 应用管理器

一个简洁的 macOS 应用程序，用于管理和关闭正在运行的应用程序。**不需要 Xcode 即可编译！**

![macOS](https://img.shields.io/badge/macOS-13.0+-blue.svg)
![Swift](https://img.shields.io/badge/Swift-5.8+-orange.svg)
![License](https://img.shields.io/badge/License-MIT-green.svg)
![Stars](https://img.shields.io/github/stars/wei/AppQuitter.svg)

## ✨ 功能特点

- 📋 **实时查看** - 显示所有正在运行的应用程序列表
- 🎯 **单个退出** - 可以选择退出单个应用程序
- ⚡ **一键退出** - 支持一键关闭所有应用程序
- 🔀 **批量选择** - 支持多选并批量退出
- 🛡️ **智能保护** - 自动排除系统关键应用（Finder、系统偏好设置等）
- 📊 **状态显示** - 实时显示应用程序退出状态
- 🍎 **菜单栏图标** - 在菜单栏显示黄色电源图标，快速访问应用
- 🚀 **开机启动** - 可选开机自动启动
- 💻 **纯 Swift 编译** - 不需要 Xcode，只需 Swift 编译器

## 🖥️ 系统要求

- macOS 13.0 或更高版本
- Swift 编译器（不需要 Xcode）

## 📦 安装 Swift 编译器

如果还没有安装 Swift，可以选择以下任一方式：

### 方式 1: 使用 Homebrew（推荐）
```bash
brew install swift
```

### 方式 2: 从官网下载
访问 [https://www.swift.org/install/](https://www.swift.org/install/) 下载安装

## 🔧 编译方法

### 快速编译（推荐）
```bash
cd AppQuitter
./compile.sh
```

### 手动编译
```bash
cd AppQuitter

# 创建应用目录
mkdir -p build/AppQuitter.app/Contents/MacOS

# 编译
swiftc -O -emit-executable \
    -o build/AppQuitter.app/Contents/MacOS/AppQuitter \
    -framework SwiftUI -framework AppKit -framework Foundation \
    AppQuitterApp.swift MenuBarManager.swift LaunchAgentManager.swift ContentView.swift RunningApp.swift AppManager.swift

# 复制配置文件
cp Info.plist build/AppQuitter.app/Contents/
cp AppQuitter.entitlements build/AppQuitter.app/Contents/

# 签名
codesign --force --deep --sign - build/AppQuitter.app
```

## 🚀 运行应用

编译完成后，应用位于 `build/AppQuitter.app`

```bash
# 直接运行
open build/AppQuitter.app

# 或者拖动到 /Applications 文件夹
mv build/AppQuitter.app /Applications/
```

**注意：** 应用启动后不会显示任何窗口，只会在 macOS **顶部菜单栏** 显示一个黄色电源图标 ⚡。

### 解除安全限制（首次运行时可能需要）

macOS 可能会提示"无法验证开发者"，可以使用以下命令解除限制：

```bash
xattr -rd com.apple.quarantine build/AppQuitter.app
```

或者在 系统偏好设置 → 安全性与隐私 中点击"仍要打开"。

## 📖 使用说明

### 菜单栏模式

应用启动后，会在 **macOS 顶部菜单栏** 显示一个黄色电源图标 ⚡：

1. **点击图标** - 打开应用面板，查看和管理应用
2. **查看状态** - 实时显示运行中的应用数量
3. **快速退出** - 在面板中可以直接退出应用（橙色按钮）或强制退出（红色按钮）
4. **关闭窗口** - 点击窗口外的区域自动关闭

**注意：** 应用没有 Dock 图标，也不显示主窗口，只在菜单栏运行。

### 开机自动启动

在应用面板底部，可以打开"开机自动启动"开关，实现开机自动启动应用。

## ⚠️ 注意事项

- 应用只在菜单栏运行，没有 Dock 图标，不显示主窗口
- 本应用不会关闭 Finder 和系统关键进程
- 某些应用可能会在退出前提示保存未保存的文档
- 建议先保存所有工作再使用"一键退出所有"功能

## 📁 项目结构

```
AppQuitter/
├── AppQuitterApp.swift       # 应用入口和代理
├── MenuBarManager.swift      # 菜单栏管理器和 UI ⭐
├── LaunchAgentManager.swift  # 开机启动管理器 ⭐
├── ContentView.swift         # 主界面 UI
├── RunningApp.swift          # 运行中应用的数据模型和管理
├── AppManager.swift          # 应用管理逻辑
├── Info.plist                # 应用配置信息
├── AppQuitter.entitlements   # 权限配置
├── compile.sh                # 快速编译脚本
├── .gitignore                # Git 忽略文件
├── LICENSE                   # MIT 许可证
└── README.md                 # 说明文档
```

## 🛠️ 技术实现

- **UI 框架**: SwiftUI
- **系统 API**: NSWorkspace, NSStatusItem, NSRunningApplication
- **架构模式**: MVVM
- **并发处理**: async/await, Task
- **编译方式**: 纯 Swift 编译（swiftc）
- **开机启动**: LaunchAgent

## ❓ 常见问题

**Q: 应用启动后看不到界面？**  
A: 这是正常行为！应用只在顶部菜单栏显示黄色电源图标 ⚡，点击图标即可打开管理面板。

**Q: 找不到菜单栏图标？**  
A: 检查 macOS 顶部右侧区域，可能需要点击系统图标查看隐藏的图标。

**Q: 提示找不到 swiftc？**  
A: 使用 Homebrew 安装：`brew install swift`

**Q: 应用无法打开？**  
A: 运行 `xattr -rd com.apple.quarantine build/AppQuitter.app` 解除隔离

**Q: 编译错误？**  
A: 确保 macOS 版本 >= 13.0，Swift 版本 >= 5.8

**Q: 如何完全退出应用？**  
A: 点击菜单栏图标，在 popover 中点击右上角的 X 按钮，或者在 Activity Monitor 中强制退出。

**Q: 如何卸载应用？**  
A: 删除 `/Applications/AppQuitter.app`，如果启用了开机启动，还需删除 `~/Library/LaunchAgents/com.example.AppQuitter.plist`

## 📸 截图

应用界面预览：

- **菜单栏图标**: 黄色电源符号 ⚡
- **管理面板**: 显示所有运行中的应用，每个应用有退出（橙色）和强制退出（红色）两个按钮
- **底部状态栏**: 显示操作状态和开机启动开关

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件

## 🙏 致谢

感谢所有为此项目做出贡献的开发者！

---

**Made with ❤️ for macOS**
