import Foundation

/// 开机启动管理器
class LaunchAgentManager {
    private let agentLabel = "com.example.AppQuitter"
    private let launchAgentsDir: String
    
    init() {
        // 获取用户的 LaunchAgents 目录
        if let homeDir = FileManager.default.homeDirectoryForCurrentUser.path as String? {
            launchAgentsDir = "\(homeDir)/Library/LaunchAgents"
        } else {
            launchAgentsDir = "\(NSHomeDirectory())/Library/LaunchAgents"
        }
    }
    
    /// 检查是否已启用开机启动
    var isEnabled: Bool {
        let agentPath = "\(launchAgentsDir)/\(agentLabel).plist"
        return FileManager.default.fileExists(atPath: agentPath)
    }
    
    /// 启用开机启动
    func enable() throws {
        guard !isEnabled else { return }
        
        // 确保 LaunchAgents 目录存在
        try FileManager.default.createDirectory(atPath: launchAgentsDir, withIntermediateDirectories: true)
        
        // 创建 LaunchAgent plist 内容
        let currentAppPath = Bundle.main.bundlePath
        let plistContent = """
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>\(agentLabel)</string>
    <key>ProgramArguments</key>
    <array>
        <string>\(currentAppPath)/Contents/MacOS/AppQuitter</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>LimitLoadToSessionType</key>
    <array>
        <string>Aqua</string>
    </array>
    <key>StandardOutPath</key>
    <string>/tmp/AppQuitter.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/AppQuitter.error.log</string>
</dict>
</plist>
"""
        
        // 写入文件
        let agentPath = "\(launchAgentsDir)/\(agentLabel).plist"
        try plistContent.write(toFile: agentPath, atomically: true, encoding: .utf8)
        
        // 设置文件权限
        try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: agentPath)
        
        // 加载 LaunchAgent
        let task = Process()
        task.launchPath = "/bin/launchctl"
        task.arguments = ["load", agentPath]
        try task.run()
        task.waitUntilExit()
    }
    
    /// 禁用开机启动
    func disable() throws {
        guard isEnabled else { return }
        
        let agentPath = "\(launchAgentsDir)/\(agentLabel).plist"
        
        // 卸载 LaunchAgent
        let task = Process()
        task.launchPath = "/bin/launchctl"
        task.arguments = ["unload", agentPath]
        try task.run()
        task.waitUntilExit()
        
        // 删除文件
        try FileManager.default.removeItem(atPath: agentPath)
    }
    
    /// 切换开机启动状态
    func toggle() throws {
        if isEnabled {
            try disable()
        } else {
            try enable()
        }
    }
}

/// 包装类 - 用于 SwiftUI 绑定
@MainActor
class LaunchAgentManagerWrapper: ObservableObject {
    private let manager = LaunchAgentManager()
    @Published var isEnabled = false
    
    func checkStatus() {
        isEnabled = manager.isEnabled
    }
    
    func toggleLaunchAtLogin() async {
        do {
            try manager.toggle()
            isEnabled = manager.isEnabled
        } catch {
            print("切换开机启动失败：\(error)")
            isEnabled = manager.isEnabled
        }
    }
}
