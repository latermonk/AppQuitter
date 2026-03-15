import Foundation
import AppKit

/// 表示一个正在运行的应用程序
struct RunningApp: Identifiable {
    let id: pid_t
    let name: String
    let bundleIdentifier: String?
    let icon: NSImage?
    let isResponsive: Bool
    let ownProcess: Bool
    
    /// 获取所有正在运行的应用程序（排除 Finder 和自身）
    static func getAllRunningApps() -> [RunningApp] {
        var runningApps: [RunningApp] = []
        
        // 获取所有应用程序
        for app in NSWorkspace.shared.runningApplications {
                // 跳过没有名称的应用
                guard let appName = app.localizedName, !appName.isEmpty else { continue }
                
                // 跳过 Finder
                if app.bundleIdentifier == "com.apple.finder" { continue }
                
                // 跳过自身
                if app.bundleIdentifier == Bundle.main.bundleIdentifier { continue }
                
                // 跳过系统关键应用
                if isSystemCriticalApp(app.bundleIdentifier) { continue }
                
                let icon = app.appIcon
                let isResponsive = app.isFinishedLaunching && !app.isHidden
                
                let runningApp = RunningApp(
                    id: app.processIdentifier,
                    name: appName,
                    bundleIdentifier: app.bundleIdentifier,
                    icon: icon,
                    isResponsive: isResponsive,
                    ownProcess: (app.bundleIdentifier == Bundle.main.bundleIdentifier)
                )
                
                runningApps.append(runningApp)
        }
        
        // 按名称排序
        return runningApps.sorted { $0.name < $1.name }
    }
    
    /// 判断是否为系统关键应用（不应该被关闭）
    private static func isSystemCriticalApp(_ bundleIdentifier: String?) -> Bool {
        guard let identifier = bundleIdentifier else { return false }
        
        // 系统关键应用列表
        let criticalApps = [
            "com.apple.systempreferences",      // 系统偏好设置
            "com.apple.ActivityMonitor",         // 活动监视器
            "com.apple.loginwindow",             // 登录窗口
            "com.apple.dock",                    // Dock
            "com.apple.Safari",                  // Safari (用户可能正在使用)
            "com.apple.MobileSMS",               // 信息
            "com.apple.Mail",                    // 邮件
        ]
        
        // 检查是否在关键应用列表中
        if criticalApps.contains(identifier) { return true }
        
        // 检查是否是系统进程（以 com.apple. 开头但不包括常见应用）
        if identifier.hasPrefix("com.apple.") {
            // 允许关闭一些常见的 Apple 应用
            let allowedAppleApps = [
                "com.apple.dt.Xcode",            // Xcode
                "com.apple.iWork.Pages",         // Pages
                "com.apple.iWork.Numbers",       // Numbers
                "com.apple.iWork.Keynote",       // Keynote
                "com.apple.Photos",              // 照片
                "com.apple.iMovieApp",           // iMovie
                "com.apple.garageband10",        // GarageBand
            ]
            return !allowedAppleApps.contains(identifier)
        }
        
        return false
    }
    
    /// 退出应用程序
    func quit() async -> Bool {
        guard let app = NSRunningApplication(processIdentifier: id) else {
            return false
        }
        
        // 首先尝试正常退出
        app.terminate()
        
        // 等待一段时间看是否成功退出
        var waitCount = 0
        while !app.isTerminated && waitCount < 50 { // 最多等待 5 秒
            try? await Task.sleep(nanoseconds: 100_000_000) // 100ms
            waitCount += 1
        }
        
        return app.isTerminated
    }
    
    /// 强制退出应用程序
    func forceQuit() async -> Bool {
        guard let app = NSRunningApplication(processIdentifier: id) else {
            return false
        }
        
        app.forceTerminate()
        
        // 等待退出
        var waitCount = 0
        while !app.isTerminated && waitCount < 50 {
            try? await Task.sleep(nanoseconds: 100_000_000)
            waitCount += 1
        }
        
        return app.isTerminated
    }
}

// MARK: - NSRunningApplication Extension
extension NSRunningApplication {
    var appIcon: NSImage? {
        return self.icon ?? (bundleIdentifier.flatMap { NSWorkspace.shared.icon(forFile: NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0)?.path ?? "") })
    }
}
