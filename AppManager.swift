import Foundation
import AppKit

/// 应用程序管理器 - 管理所有运行中的应用程序
@MainActor
class AppManager: ObservableObject {
    @Published var runningApps: [RunningApp] = []
    @Published var isLoading: Bool = false
    @Published var quittingApps: Set<pid_t> = []
    @Published var statusMessage: String = ""
    
    /// 刷新应用程序列表
    func refreshApps() {
        isLoading = true
        runningApps = RunningApp.getAllRunningApps()
        isLoading = false
    }
    
    /// 退出单个应用程序
    func quitApp(_ app: RunningApp) async {
        await MainActor.run {
            self.quittingApps.insert(app.id)
            self.statusMessage = "正在退出 \(app.name)..."
        }
        
        let success = await app.quit()
        
        await MainActor.run {
            self.quittingApps.remove(app.id)
            
            if success {
                self.statusMessage = "\(app.name) 已退出"
            } else {
                self.statusMessage = "\(app.name) 退出失败"
            }
        }
        
        // 延迟清除状态消息
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        await MainActor.run {
            if self.statusMessage == "\(app.name) 已退出" || self.statusMessage == "\(app.name) 退出失败" {
                self.statusMessage = ""
            }
        }
        
        // 刷新列表
        refreshApps()
    }
    
    /// 强制退出单个应用程序
    func forceQuitApp(_ app: RunningApp) async {
        await MainActor.run {
            self.quittingApps.insert(app.id)
            self.statusMessage = "正在强制退出 \(app.name)..."
        }
        
        let success = await app.forceQuit()
        
        await MainActor.run {
            self.quittingApps.remove(app.id)
            
            if success {
                self.statusMessage = "\(app.name) 已强制退出"
            } else {
                self.statusMessage = "\(app.name) 强制退出失败"
            }
        }
        
        try? await Task.sleep(nanoseconds: 2_000_000_000)
        await MainActor.run {
            if self.statusMessage == "\(app.name) 已强制退出" || self.statusMessage == "\(app.name) 强制退出失败" {
                self.statusMessage = ""
            }
        }
        
        refreshApps()
    }
    
    /// 一键退出所有应用程序
    func quitAllApps() async {
        let appsToQuit = runningApps.filter { !$0.ownProcess }
        guard !appsToQuit.isEmpty else {
            statusMessage = "没有其他应用程序需要退出"
            return
        }
        
        let totalCount = appsToQuit.count
        
        await MainActor.run {
            self.statusMessage = "正在退出 \(totalCount) 个应用程序..."
        }
        
        // 顺序退出所有应用（避免并发问题）
        var successCount = 0
        var failedCount = 0
        
        for app in appsToQuit {
            self.quittingApps.insert(app.id)
            
            let success = await app.quit()
            
            self.quittingApps.remove(app.id)
            if success {
                successCount += 1
            } else {
                failedCount += 1
            }
        }
        
        await MainActor.run {
            if failedCount == 0 {
                self.statusMessage = "已成功退出所有 \(successCount) 个应用程序"
            } else {
                self.statusMessage = "退出完成：\(successCount) 个成功，\(failedCount) 个失败"
            }
        }
        
        // 刷新列表
        refreshApps()
        
        // 延迟清除状态消息
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        await MainActor.run {
            if self.statusMessage.contains("退出完成") || self.statusMessage.contains("已成功退出") {
                self.statusMessage = ""
            }
        }
    }
    
    /// 批量退出选中的应用程序
    func quitSelectedApps(_ apps: [RunningApp]) async {
        guard !apps.isEmpty else { return }
        
        let totalCount = apps.count
        
        await MainActor.run {
            self.statusMessage = "正在退出 \(totalCount) 个应用程序..."
        }
        
        // 顺序退出所有应用（避免并发问题）
        var successCount = 0
        var failedCount = 0
        
        for app in apps {
            self.quittingApps.insert(app.id)
            
            let success = await app.quit()
            
            self.quittingApps.remove(app.id)
            if success {
                successCount += 1
            } else {
                failedCount += 1
            }
        }
        
        await MainActor.run {
            if failedCount == 0 {
                self.statusMessage = "已成功退出 \(successCount) 个应用程序"
            } else {
                self.statusMessage = "退出完成：\(successCount) 个成功，\(failedCount) 个失败"
            }
        }
        
        refreshApps()
        
        try? await Task.sleep(nanoseconds: 3_000_000_000)
        await MainActor.run {
            if self.statusMessage.contains("退出完成") || self.statusMessage.contains("已成功退出") {
                self.statusMessage = ""
            }
        }
    }
}
