import SwiftUI
import AppKit

struct ContentView: View {
    @StateObject private var appManager = AppManager()
    @State private var selectedApps: Set<pid_t> = []
    @State private var showingQuitAllConfirm = false
    @State private var sortOption: SortOption = .name
    
    enum SortOption: String, CaseIterable {
        case name = "名称"
        case pid = "进程 ID"
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // 头部统计信息
            headerView
            
            Divider()
            
            // 工具栏
            toolbarView
            
            Divider()
            
            // 应用程序列表
            if appManager.runningApps.isEmpty {
                emptyView
            } else {
                appListView
            }
            
            Divider()
            
            // 底部状态栏
            statusBarView
        }
        .padding(.horizontal)
        .frame(minWidth: 600, minHeight: 400)
        .onAppear {
            appManager.refreshApps()
        }
    }
    
    // MARK: - Header View
    private var headerView: some View {
        HStack {
            Image(systemName: "power.circle")
                .font(.system(size: 32))
                .foregroundColor(.red)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("应用管理器")
                    .font(.title)
                    .fontWeight(.bold)
                
                Text("管理并关闭正在运行的应用程序")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            // 统计信息
            VStack(alignment: .trailing, spacing: 4) {
                HStack {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                    Text("\(appManager.runningApps.count)")
                        .fontWeight(.semibold)
                    Text("个应用运行中")
                        .foregroundColor(.secondary)
                }
                
                if !appManager.quittingApps.isEmpty {
                    HStack {
                        ProgressView()
                            .scaleEffect(0.5)
                        Text("\(appManager.quittingApps.count) 个应用正在退出...")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }
            }
        }
        .padding(.vertical)
    }
    
    // MARK: - Toolbar View
    private var toolbarView: some View {
        HStack(spacing: 12) {
            // 刷新按钮
            Button(action: { appManager.refreshApps() }) {
                Label("刷新", systemImage: "arrow.clockwise")
                    .frame(width: 80)
            }
            .disabled(appManager.isLoading || !appManager.quittingApps.isEmpty)
            
            Spacer()
            
            // 排序选项
            Picker("排序:", selection: $sortOption) {
                ForEach(SortOption.allCases, id: \.self) { option in
                    Text(option.rawValue).tag(option)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
            
            Spacer()
            
            // 批量操作按钮
            if !selectedApps.isEmpty {
                Button(action: { quitSelectedApps() }) {
                    Label("退出选中 (\(selectedApps.count))", systemImage: "xmark.circle")
                        .frame(width: 120)
                }
                .buttonStyle(.borderedProminent)
                .tint(.orange)
            }
            
            // 一键退出所有按钮
            Button(action: { showingQuitAllConfirm = true }) {
                Label("一键退出所有", systemImage: "power.circle")
                    .frame(width: 120)
            }
            .buttonStyle(.borderedProminent)
            .tint(.red)
            .disabled(appManager.runningApps.isEmpty || !appManager.quittingApps.isEmpty)
        }
        .padding(.vertical, 12)
    }
    
    // MARK: - App List View
    private var appListView: some View {
        ScrollView {
            LazyVStack(spacing: 8) {
                ForEach(sortedApps) { app in
                    AppRowView(
                        app: app,
                        isSelected: selectedApps.contains(app.id),
                        isQuitting: appManager.quittingApps.contains(app.id),
                        onToggleSelect: { toggleSelection(for: app) },
                        onQuit: { Task { await appManager.quitApp(app) } },
                        onForceQuit: { Task { await appManager.forceQuitApp(app) } }
                    )
                }
            }
            .padding(.vertical, 8)
        }
    }
    
    private var sortedApps: [RunningApp] {
        switch sortOption {
        case .name:
            return appManager.runningApps.sorted { $0.name < $1.name }
        case .pid:
            return appManager.runningApps.sorted { $0.id < $1.id }
        }
    }
    
    // MARK: - Empty View
    private var emptyView: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 48))
                .foregroundColor(.green)
            
            Text("所有应用程序已关闭")
                .font(.title2)
                .fontWeight(.medium)
            
            Text("没有其他应用程序在运行")
                .font(.subheadline)
                .foregroundColor(.secondary)
            
            Button(action: { appManager.refreshApps() }) {
                Label("刷新列表", systemImage: "arrow.clockwise")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.vertical, 60)
    }
    
    // MARK: - Status Bar View
    private var statusBarView: some View {
        HStack {
            if appManager.isLoading {
                ProgressView()
                    .scaleEffect(0.7)
                Text("正在加载...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else if !appManager.statusMessage.isEmpty {
                Image(systemName: "info.circle")
                    .foregroundColor(.blue)
                Text(appManager.statusMessage)
                    .font(.caption)
                    .foregroundColor(.secondary)
            } else {
                Text("就绪")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            Button("强制退出模式") {
                // 可以添加强制退出模式的切换
            }
            .font(.caption)
            .foregroundColor(.secondary)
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

// MARK: - App Row View
struct AppRowView: View {
    let app: RunningApp
    let isSelected: Bool
    let isQuitting: Bool
    let onToggleSelect: () -> Void
    let onQuit: () -> Void
    let onForceQuit: () -> Void
    @State private var showingForceQuitMenu = false
    
    var body: some View {
        HStack(spacing: 12) {
            // 选择框
            Toggle("", isOn: Binding(
                get: { isSelected },
                set: { _ in onToggleSelect() }
            ))
            .toggleStyle(.checkbox)
            .labelsHidden()
            .frame(width: 20)
            
            // 应用图标
            if let icon = app.icon {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 32, height: 32)
            } else {
                Image(systemName: "app.dashed")
                    .resizable()
                    .frame(width: 32, height: 32)
                    .foregroundColor(.gray)
            }
            
            // 应用信息
            VStack(alignment: .leading, spacing: 2) {
                Text(app.name)
                    .font(.system(.body, design: .default))
                    .fontWeight(.medium)
                
                if let bundleId = app.bundleIdentifier {
                    Text(bundleId)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            // 状态指示
            if isQuitting {
                HStack(spacing: 4) {
                    ProgressView()
                        .scaleEffect(0.5)
                    Text("正在退出...")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            } else if !app.isResponsive {
                Text("无响应")
                    .font(.caption)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.2))
                    .foregroundColor(.orange)
                    .cornerRadius(4)
            }
            
            // 退出按钮组 - 两个并排的按钮
            if isQuitting {
                ProgressView()
                    .scaleEffect(0.5)
                    .frame(width: 60)
            } else {
                HStack(spacing: 6) {
                    // 退出按钮
                    Button(action: onQuit) {
                        Label("退出", systemImage: "xmark.circle")
                            .frame(width: 70)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    
                    // 强制退出按钮
                    Button(action: onForceQuit) {
                        Label("强制退出", systemImage: "exclamationmark.triangle")
                            .frame(width: 80)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.red)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(backgroundColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(borderColor, lineWidth: isSelected ? 2 : 1)
        )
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


