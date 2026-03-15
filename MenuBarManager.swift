import SwiftUI
import AppKit

/// 菜单栏管理器 - 管理菜单栏图标和菜单
@MainActor
class MenuBarManager: ObservableObject {
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    @Published var isPopoverVisible = false
    
    /// 初始化菜单栏
    func setup() {
        // 创建状态栏图标
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem?.button {
            // 设置图标 - 使用黄色电源图标
            let image = NSImage(systemSymbolName: "power.circle.fill", accessibilityDescription: "AppQuitter")
            image?.isTemplate = false // 不使用模板，保留原始颜色
            
            // 创建黄色版本的图标
            let yellowImage = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { rect in
                // 绘制黄色圆形背景
                let path = NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1))
                NSColor.systemYellow.setFill()
                path.fill()
                
                // 绘制电源符号（黑色）
                let powerPath = NSBezierPath()
                powerPath.lineWidth = 2.0
                powerPath.lineCapStyle = .round
                
                // 圆弧部分
                powerPath.appendArc(withCenter: CGPoint(x: rect.midX, y: rect.midY), radius: 4, startAngle: 140, endAngle: 40, clockwise: true)
                
                // 垂直线部分
                let linePath = NSBezierPath()
                linePath.lineWidth = 2.0
                linePath.lineCapStyle = .round
                linePath.move(to: CGPoint(x: rect.midX, y: rect.midY + 3))
                linePath.line(to: CGPoint(x: rect.midX, y: rect.midY - 1))
                
                NSColor.black.setStroke()
                powerPath.stroke()
                linePath.stroke()
                
                return true
            }
            yellowImage.isTemplate = false
            button.image = yellowImage
            
            // 点击事件
            button.action = #selector(togglePopover)
            button.target = self
            
            // 右键菜单
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        
        // 创建 Popover
        popover = NSPopover()
        popover?.contentSize = NSSize(width: 650, height: 500)
        popover?.behavior = .transient
        popover?.animates = true
        popover?.contentViewController = NSHostingController(rootView: MenuBarContentView(manager: self))
    }
    
    /// 切换 Popover 显示状态
    @objc func togglePopover() {
        guard let button = statusItem?.button else { return }
        
        if isPopoverVisible {
            closePopover()
        } else {
            openPopover(from: button)
        }
    }
    
    /// 打开 Popover
    func openPopover(from button: NSStatusBarButton) {
        popover?.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        isPopoverVisible = true
        
        // 监听 popover 关闭
        NotificationCenter.default.addObserver(
            forName: NSPopover.willCloseNotification,
            object: popover,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.isPopoverVisible = false
            }
        }
    }
    
    /// 关闭 Popover
    func closePopover() {
        popover?.performClose(nil)
        isPopoverVisible = false
    }
    
    /// 移除菜单栏图标
    func remove() {
        if let statusItem = statusItem {
            NSStatusBar.system.removeStatusItem(statusItem)
            self.statusItem = nil
        }
    }
}

/// 菜单栏内容视图
struct MenuBarContentView: View {
    @ObservedObject var manager: MenuBarManager
    @StateObject private var appManager = AppManager()
    @StateObject private var launchAgentManager = LaunchAgentManagerWrapper()
    @State private var selectedApps: Set<pid_t> = []
    @State private var showingQuitAllConfirm = false
    
    var body: some View {
        VStack(spacing: 0) {
            // 头部
            headerView
            
            Divider()
            
            // 工具栏
            toolbarView
            
            Divider()
            
            // 应用列表
            if appManager.runningApps.isEmpty {
                emptyView
            } else {
                appListView
            }
            
            Divider()
            
            // 底部按钮和设置
            bottomBarView
        }
        .padding(.horizontal)
        .frame(width: 650, height: 500)
        .onAppear {
            appManager.refreshApps()
            launchAgentManager.checkStatus()
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Image(systemName: "power.circle")
                .font(.system(size: 28))
                .foregroundColor(.red)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("应用管理器")
                    .font(.headline)
                
                Text("\(appManager.runningApps.count) 个应用运行中")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button(action: { 
                manager.closePopover()
                NSApp.terminate(nil)
            }) {
                Image(systemName: "xmark.circle")
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 12)
    }
    
    // MARK: - Toolbar View
    private var toolbarView: some View {
        HStack(spacing: 8) {
            Button(action: { appManager.refreshApps() }) {
                Label("刷新", systemImage: "arrow.clockwise")
                    .frame(width: 70)
            }
            .disabled(appManager.isLoading || !appManager.quittingApps.isEmpty)
            
            Spacer()
            
            if !selectedApps.isEmpty {
                Button(action: { quitSelectedApps() }) {
                    Label("退出选中 (\(selectedApps.count))", systemImage: "xmark.circle")
                        .frame(width: 110)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            
            Button(action: { showingQuitAllConfirm = true }) {
                Label("一键退出所有", systemImage: "power.circle")
                    .frame(width: 100)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(appManager.runningApps.isEmpty || !appManager.quittingApps.isEmpty)
        }
        .padding(.vertical, 10)
    }
    
    // MARK: - App List View
    private var appListView: some View {
        ScrollView {
            LazyVStack(spacing: 6) {
                ForEach(appManager.runningApps.sorted { $0.name < $1.name }) { app in
                    CompactAppRowView(
                        app: app,
                        isSelected: selectedApps.contains(app.id),
                        isQuitting: appManager.quittingApps.contains(app.id),
                        onToggleSelect: { toggleSelection(for: app) },
                        onQuit: { Task { await appManager.quitApp(app) } },
                        onForceQuit: { Task { await appManager.forceQuitApp(app) } }
                    )
                }
            }
            .padding(.vertical, 6)
        }
    }
    
    // MARK: - Empty View
    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 40))
                .foregroundColor(.green)
            
            Text("所有应用程序已关闭")
                .font(.subheadline)
            
            Button(action: { appManager.refreshApps() }) {
                Label("刷新列表", systemImage: "arrow.clockwise")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 40)
    }
    
    // MARK: - Bottom Bar View
    private var bottomBarView: some View {
        VStack(spacing: 8) {
            // 开机启动开关
            HStack {
                Image(systemName: launchAgentManager.isEnabled ? "checkmark.circle.fill" : "circle")
                    .foregroundColor(launchAgentManager.isEnabled ? .green : .gray)
                
                Text("开机自动启动")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Toggle("", isOn: $launchAgentManager.isEnabled)
                    .toggleStyle(.switch)
                    .onChange(of: launchAgentManager.isEnabled) { _, newValue in
                        Task {
                            await launchAgentManager.toggleLaunchAtLogin()
                        }
                    }
            }
            
            Divider()
            
            // 状态栏
            HStack {
                if appManager.isLoading {
                    ProgressView()
                        .scaleEffect(0.6)
                    Text("正在加载...")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else if !appManager.statusMessage.isEmpty {
                    Text(appManager.statusMessage)
                        .font(.caption)
                        .foregroundColor(.secondary)
                } else {
                    Text("就绪")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Button(action: { manager.closePopover() }) {
                    Text("关闭")
                        .font(.caption)
                }
            }
        }
        .padding(.vertical, 8)
    }
    
    // MARK: - Actions
    private func toggleSelection(for app: RunningApp) {
        if selectedApps.contains(app.id) {
            selectedApps.remove(app.id)
        } else {
            selectedApps.insert(app.id)
        }
    }
    
    private func quitSelectedApps() {
        let appsToQuit = appManager.runningApps.filter { selectedApps.contains($0.id) }
        Task {
            await appManager.quitSelectedApps(appsToQuit)
            selectedApps.removeAll()
        }
    }
}

/// 紧凑版应用行视图（用于菜单栏 popover）
struct CompactAppRowView: View {
    let app: RunningApp
    let isSelected: Bool
    let isQuitting: Bool
    let onToggleSelect: () -> Void
    let onQuit: () -> Void
    let onForceQuit: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            Toggle("", isOn: Binding(
                get: { isSelected },
                set: { _ in onToggleSelect() }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 16)
            
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 24, height: 24)
            } else {
                Image(systemName: "app.dashed")
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundColor(.gray)
            }
            
            Text(app.name)
                .font(.system(size: 13))
                .fontWeight(.medium)
            
            Spacer()
            
            if isQuitting {
                ProgressView()
                    .scaleEffect(0.4)
                    .frame(width: 50)
            } else {
                HStack(spacing: 4) {
                    // 退出按钮
                    Button(action: onQuit) {
                        Image(systemName: "xmark.circle")
                            .font(.system(size: 14, weight: .semibold))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.bordered)
                    .tint(.orange)
                    .help("退出 \(app.name)")
                    
                    // 强制退出按钮
                    Button(action: onForceQuit) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 12, weight: .bold))
                            .frame(width: 24, height: 24)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                    .help("强制退出 \(app.name)")
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(borderColor, lineWidth: isSelected ? 1.5 : 1)
        )
        .disabled(isQuitting)
    }
    
    private var backgroundColor: Color {
        if isQuitting {
            return Color.gray.opacity(0.1)
        } else if isSelected {
            return Color.blue.opacity(0.1)
        } else {
            return Color.clear
        }
    }
    
    private var borderColor: Color {
        if isQuitting {
            return Color.orange.opacity(0.5)
        } else if isSelected {
            return Color.blue
        } else {
            return Color.gray.opacity(0.2)
        }
    }
}
