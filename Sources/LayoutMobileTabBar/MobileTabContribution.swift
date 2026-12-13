import SwiftUI

/// 插件注入到宿主预定义标签里的内容项。
///
/// 插件通过 `tabID` 决定自己出现在哪个标签下；宿主只负责把同一标签的
/// 内容项按 `order` 排序并渲染。承载型标签（`isAlwaysVisible == false`）
/// 是否出现由这里是否存在注入共同决定。
@MainActor
public struct MobileTabContribution: Identifiable {
    /// 稳定标识，全局唯一；重复注册同 id 会覆盖旧内容。
    public let id: String
    /// 目标标签 id。
    public let tabID: String
    public var order: Int
    /// 贡献方插件 id；宿主可据此批量撤回自己的注入。
    public let ownerPluginID: String?
    /// 列表行标题。
    public let title: String
    /// 列表行图标。
    public let systemImage: String
    /// 行被点击后展示的详情视图。
    public let makeDetailView: @MainActor () -> AnyView

    public init<Content: View>(
        id: String,
        tabID: String,
        title: String,
        systemImage: String,
        order: Int = 0,
        ownerPluginID: String? = nil,
        @ViewBuilder detail: @escaping @MainActor () -> Content
    ) {
        self.id = id
        self.tabID = tabID
        self.order = order
        self.ownerPluginID = ownerPluginID
        self.title = title
        self.systemImage = systemImage
        self.makeDetailView = { AnyView(detail()) }
    }
}
