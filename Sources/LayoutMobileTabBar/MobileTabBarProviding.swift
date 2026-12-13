import SwiftUI

/// 移动端底部标签页注册表。
///
/// 只负责「有哪些标签」「每个标签有哪些插件注入」与「当前是哪一个」，
/// 不渲染任何视图：iOS 宿主壳观察本注册表后自行构建 `TabView`。
/// macOS 宿主不注册本能力，插件的注册调用因此自动变成 no-op，
/// 与 `MenuBarProviding` 同构。
///
/// 标签有两种来源：
/// - 宿主预定义标签（`registerItems` / `addItems`），可设置
///   `isAlwaysVisible = false`，由 `MobileTabContribution` 决定是否显示；
/// - 插件把内容注入到预定义标签（`addContributions`），并通过 `tabID`
///   选择目标标签。
@MainActor
public protocol MobileTabBarProviding: AnyObject {
    /// 已注册的全部标签（包含当前没有注入、暂时不渲染的标签）。
    var items: [MobileTabBarItem] { get }

    /// 当前实际渲染的标签：常驻标签 + 已有插件注入的标签。
    var visibleItems: [MobileTabBarItem] { get }

    /// 已注入的全部内容项。
    var contributions: [MobileTabContribution] { get }

    /// 当前选中的标签；没有选中时为 nil。
    var activeTabID: String? { get }

    /// 某个标签下的内容项，按 `order` 升序排列。
    func contributions(forTabID tabID: String) -> [MobileTabContribution]

    /// 注册表与选中态变化观察者。
    @discardableResult
    func addMobileTabBarObserver(
        _ callback: @escaping (MobileTabBarEvent) -> Void
    ) -> any MobileTabBarObserverHandle

    /// 替换当前全部标签。
    func registerItems(_ items: [MobileTabBarItem])

    /// 追加标签（保留已有项）；同 id 重复注册时覆盖旧项。
    func addItems(_ items: [MobileTabBarItem])

    /// 按 id 撤回标签。
    func removeItems(ids: Set<String>)

    /// 按贡献方撤回标签。
    func removeItems(ownedBy ownerPluginID: String)

    /// 追加或覆盖内容项；同 id 重复注册时覆盖旧内容。
    func addContributions(_ contributions: [MobileTabContribution])

    /// 按 id 撤回内容项。
    func removeContributions(ids: Set<String>)

    /// 按贡献方撤回内容项。
    func removeContributions(ownedBy ownerPluginID: String)

    /// 选中标签：先失活旧标签，再激活新标签。未知或不可见的 id 忽略。
    /// 传 nil 表示清除选中态。
    func activateTab(id: String?)
}

public extension MobileTabBarProviding {
    var visibleItems: [MobileTabBarItem] { items }

    var contributions: [MobileTabContribution] { [] }

    var activeTabID: String? { nil }

    /// 底部栏只在两个及以上标签时渲染：单标签时内容直接铺满。
    var showsTabBar: Bool { visibleItems.count > 1 }

    func contributions(forTabID tabID: String) -> [MobileTabContribution] { [] }

    @discardableResult
    func addMobileTabBarObserver(
        _ callback: @escaping (MobileTabBarEvent) -> Void
    ) -> any MobileTabBarObserverHandle {
        NoopMobileTabBarObserverHandle()
    }

    func registerItems(_ newItems: [MobileTabBarItem]) {
        removeItems(ids: Set(items.map(\.id)))
        addItems(newItems)
    }

    func addContributions(_ contributions: [MobileTabContribution]) {}

    func removeContributions(ids: Set<String>) {}

    func removeContributions(ownedBy ownerPluginID: String) {}

    func activateTab(id: String?) {}
}
