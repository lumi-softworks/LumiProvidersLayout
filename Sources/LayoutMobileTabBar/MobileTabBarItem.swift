import SwiftUI

/// 移动端底部标签页的一项入口。
///
/// 入口由插件自己声明：标题、图标、排序与内容闭包都属于贡献方。
/// 宿主只负责把注册表渲染成平台外壳（iOS 的 `TabView`），不关心
/// 这项能力在 macOS 上是否存在——没有插件贡献时，标签自然不出现。
@MainActor
public struct MobileTabBarItem: Identifiable {
    public let id: String
    public let title: String
    public let systemImage: String
    public let order: Int

    /// 贡献该入口的插件 id；nil 表示宿主自带入口。
    /// 插件被禁用或卸载时，内核按 owner 撤回贡献。
    public let ownerPluginID: String?

    /// 没有任何内容注入时是否仍然渲染。
    ///
    /// 宿主主标签设为 true；承载型标签设为 false，由 `MobileTabContribution`
    /// 的注入决定它是否出现在底部栏。
    public let isAlwaysVisible: Bool

    public let makeContent: @MainActor () -> AnyView

    /// 标签被选中时的副作用，例如把对应工作区同步到 Workspace 注册表。
    public let activate: @MainActor () -> Void

    /// 标签失去选中状态时的回滚。
    public let deactivate: @MainActor () -> Void

    public init(
        id: String,
        title: String,
        systemImage: String,
        order: Int = 0,
        ownerPluginID: String? = nil,
        isAlwaysVisible: Bool = true,
        makeContent: @escaping @MainActor () -> AnyView,
        activate: @escaping @MainActor () -> Void = {},
        deactivate: @escaping @MainActor () -> Void = {}
    ) {
        self.id = id
        self.title = title
        self.systemImage = systemImage
        self.order = order
        self.ownerPluginID = ownerPluginID
        self.isAlwaysVisible = isAlwaysVisible
        self.makeContent = makeContent
        self.activate = activate
        self.deactivate = deactivate
    }
}
