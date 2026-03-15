import SwiftUI
import AppKit

@main
struct AppQuitterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        // 不创建任何窗口，只保留菜单栏
        Settings {
            EmptyView()
        }
        .windowStyle(.hiddenTitleBar)
    }
}

/// 应用代理 - 处理菜单栏和生命周期
class AppDelegate: NSObject, NSApplicationDelegate {
    private var menuBarManager: MenuBarManager?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // 设置菜单栏图标
        menuBarManager = MenuBarManager()
        menuBarManager?.setup()
        
        // 隐藏 Dock 图标
        NSApp.setActivationPolicy(.accessory)
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        menuBarManager?.remove()
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // 关闭窗口时不退出应用，保留菜单栏图标
        return false
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // 点击 Dock 图标时不显示窗口
        return false
    }
}
