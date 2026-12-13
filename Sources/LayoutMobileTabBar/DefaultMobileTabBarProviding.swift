import Combine
import SwiftUI

/// `MobileTabBarProviding` 的默认实现：内存注册表 + 观察者通知。
///
/// 激活语义与 Workspace / ActivityBar 保持一致：切换时先失活旧标签，
/// 再激活新标签；重复选中同一个 id 不产生任何回调。注册项时不会自动
/// 选中第一个标签——底部标签的选中态由宿主壳决定，避免插件启动阶段
/// 误激活某个工作区。
@MainActor
public final class DefaultMobileTabBarProviding: MobileTabBarProviding, ObservableObject {
    @Published public private(set) var items: [MobileTabBarItem] = []
    @Published public private(set) var contributions: [MobileTabContribution] = []
    @Published public private(set) var activeTabID: String?

    private var observers: [UUID: (MobileTabBarEvent) -> Void] = [:]

    public init() {}

    public var visibleItems: [MobileTabBarItem] {
        items.filter { isVisible($0) }
    }

    public func contributions(forTabID tabID: String) -> [MobileTabContribution] {
        contributions.filter { $0.tabID == tabID }
    }

    @discardableResult
    public func addMobileTabBarObserver(
        _ callback: @escaping (MobileTabBarEvent) -> Void
    ) -> any MobileTabBarObserverHandle {
        let id = UUID()
        observers[id] = callback
        return ObserverHandle { [weak self] in
            self?.observers.removeValue(forKey: id)
        }
    }

    public func registerItems(_ newItems: [MobileTabBarItem]) {
        let previousItems = items
        items = Self.sorted(newItems)
        reconcileActiveItem(previousItems: previousItems)
        notify(.itemsChanged)
    }

    public func addItems(_ newItems: [MobileTabBarItem]) {
        guard !newItems.isEmpty else { return }

        let previousItems = items
        var merged = items
        var replacedActiveItem = false
        for item in newItems {
            if let index = merged.firstIndex(where: { $0.id == item.id }) {
                if activeTabID == item.id {
                    replacedActiveItem = true
                }
                merged[index] = item
            } else {
                merged.append(item)
            }
        }
        items = Self.sorted(merged)

        if replacedActiveItem, let activeTabID, isVisible(items: items, id: activeTabID) {
            // 选中项被重新注册（插件重新启用等场景）：旧闭包已失效，
            // 重新走一次失活/激活，并把选中态广播给宿主。
            previousItems.first(where: { $0.id == activeTabID })?.deactivate()
            items.first(where: { $0.id == activeTabID })?.activate()
            notify(.activeTabChanged(activeTabID))
        } else {
            reconcileActiveItem(previousItems: previousItems)
        }
        notify(.itemsChanged)
    }

    public func removeItems(ids: Set<String>) {
        guard items.contains(where: { ids.contains($0.id) }) else { return }

        let previousItems = items
        items.removeAll { ids.contains($0.id) }
        reconcileActiveItem(previousItems: previousItems)
        notify(.itemsChanged)
    }

    public func removeItems(ownedBy ownerPluginID: String) {
        removeItems(ids: Set(items.filter { $0.ownerPluginID == ownerPluginID }.map(\.id)))
    }

    public func addContributions(_ newContributions: [MobileTabContribution]) {
        guard !newContributions.isEmpty else { return }

        var merged = contributions
        for contribution in newContributions {
            if let index = merged.firstIndex(where: { $0.id == contribution.id }) {
                merged[index] = contribution
            } else {
                merged.append(contribution)
            }
        }
        contributions = Self.sortedContributions(merged)
        reconcileActiveItem(previousItems: items)
        notify(.contributionsChanged)
    }

    public func removeContributions(ids: Set<String>) {
        guard contributions.contains(where: { ids.contains($0.id) }) else { return }

        contributions.removeAll { ids.contains($0.id) }
        reconcileActiveItem(previousItems: items)
        notify(.contributionsChanged)
    }

    public func removeContributions(ownedBy ownerPluginID: String) {
        removeContributions(
            ids: Set(contributions.filter { $0.ownerPluginID == ownerPluginID }.map(\.id))
        )
    }

    public func activateTab(id: String?) {
        if let id, !isVisible(items: items, id: id) { return }
        guard activeTabID != id else { return }

        let previousID = activeTabID
        activeTabID = id

        if let previousID, let previous = items.first(where: { $0.id == previousID }) {
            previous.deactivate()
        }
        if let id, let next = items.first(where: { $0.id == id }) {
            next.activate()
        }
        notify(.activeTabChanged(id))
    }

    // MARK: - 可见性

    private func isVisible(_ item: MobileTabBarItem) -> Bool {
        item.isAlwaysVisible || contributions.contains { $0.tabID == item.id }
    }

    private func isVisible(items: [MobileTabBarItem], id: String) -> Bool {
        guard let item = items.first(where: { $0.id == id }) else { return false }
        return isVisible(item)
    }

    /// 标签被移除、替换或注入撤回后，确保选中项仍然可见；否则失活并清空。
    private func reconcileActiveItem(previousItems: [MobileTabBarItem]) {
        guard let activeTabID else { return }
        guard !isVisible(items: items, id: activeTabID) else { return }

        self.activeTabID = nil
        previousItems.first(where: { $0.id == activeTabID })?.deactivate()
        notify(.activeTabChanged(nil))
    }

    /// 同 `order` 时保持注册先后；重排不会让已有标签跳动。
    private static func sorted(_ items: [MobileTabBarItem]) -> [MobileTabBarItem] {
        items.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.order != rhs.element.order {
                    return lhs.element.order < rhs.element.order
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    private static func sortedContributions(
        _ contributions: [MobileTabContribution]
    ) -> [MobileTabContribution] {
        contributions.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.order != rhs.element.order {
                    return lhs.element.order < rhs.element.order
                }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }

    private func notify(_ event: MobileTabBarEvent) {
        observers.values.forEach { $0(event) }
    }

    private final class ObserverHandle: MobileTabBarObserverHandle {
        private var cancellation: (() -> Void)?

        init(cancellation: @escaping () -> Void) {
            self.cancellation = cancellation
        }

        func cancel() {
            cancellation?()
            cancellation = nil
        }
    }
}
