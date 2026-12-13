import SwiftUI
import Testing
@testable import LayoutMobileTabBar

@Suite("ProviderMobileTabBar")
@MainActor
struct MobileTabBarProvidingTests {

    private func item(
        _ id: String,
        order: Int = 0,
        owner: String? = nil
    ) -> MobileTabBarItem {
        MobileTabBarItem(
            id: id,
            title: id,
            systemImage: "circle",
            order: order,
            ownerPluginID: owner
        ) {
            AnyView(EmptyView())
        }
    }

    @Test("按 order 排序，同 order 保持注册先后")
    func itemsAreSortedStably() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([
            item("c", order: 20),
            item("a", order: 10),
            item("b", order: 10),
        ])

        #expect(provider.items.map(\.id) == ["a", "b", "c"])
    }

    @Test("重复 id 原位替换，不产生重复标签")
    func duplicateIDReplacesInPlace() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([item("a", order: 10), item("b", order: 20)])
        provider.addItems([item("a", order: 10)])

        #expect(provider.items.map(\.id) == ["a", "b"])
    }

    @Test("按 id 与 owner 撤回贡献")
    func removesByIDAndOwner() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([
            item("a", owner: "plugin.a"),
            item("b", owner: "plugin.b"),
            item("c", owner: "plugin.a"),
        ])

        provider.removeItems(ids: ["b"])
        #expect(provider.items.map(\.id) == ["a", "c"])

        provider.removeItems(ownedBy: "plugin.a")
        #expect(provider.items.isEmpty)
    }

    @Test("内容闭包按需构建")
    func contentIsBuiltLazily() {
        var didBuild = false
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([
            MobileTabBarItem(id: "a", title: "A", systemImage: "circle") {
                didBuild = true
                return AnyView(Text("A"))
            }
        ])

        #expect(didBuild == false)
        _ = provider.items[0].makeContent()
        #expect(didBuild == true)
    }

    private func contribution(
        _ id: String,
        tab: String,
        order: Int = 0,
        owner: String? = nil
    ) -> MobileTabContribution {
        MobileTabContribution(
            id: id,
            tabID: tab,
            title: id,
            systemImage: "circle",
            order: order,
            ownerPluginID: owner
        ) {
            EmptyView()
        }
    }

    @Test("承载型标签无注入时不可见，有注入后才出现")
    func carrierTabNeedsContributionToShow() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([
            item("main"),
            MobileTabBarItem(
                id: "carrier",
                title: "carrier",
                systemImage: "circle",
                isAlwaysVisible: false
            ) {
                AnyView(EmptyView())
            },
        ])

        #expect(provider.visibleItems.map(\.id) == ["main"])
        #expect(provider.showsTabBar == false)

        provider.addContributions([contribution("row", tab: "carrier")])

        #expect(provider.visibleItems.map(\.id) == ["main", "carrier"])
        #expect(provider.showsTabBar == true)
    }

    @Test("内容项按标签过滤、按 order 排序、同 id 覆盖")
    func contributionsAreFilteredSortedAndOverwritten() {
        let provider = DefaultMobileTabBarProviding()

        provider.addContributions([
            contribution("b", tab: "t", order: 20),
            contribution("a", tab: "t", order: 10),
            contribution("other", tab: "x"),
        ])
        provider.addContributions([contribution("b", tab: "t", order: 5)])

        #expect(provider.contributions(forTabID: "t").map(\.id) == ["b", "a"])
        #expect(provider.contributions(forTabID: "x").map(\.id) == ["other"])
        #expect(provider.contributions.count == 3)
    }

    @Test("内容项按 id 与 owner 撤回")
    func contributionsAreRemovedByIDAndOwner() {
        let provider = DefaultMobileTabBarProviding()

        provider.addContributions([
            contribution("a", tab: "t", owner: "plugin.a"),
            contribution("b", tab: "t", owner: "plugin.b"),
        ])

        provider.removeContributions(ids: ["a"])
        #expect(provider.contributions.map(\.id) == ["b"])

        provider.removeContributions(ownedBy: "plugin.b")
        #expect(provider.contributions.isEmpty)
    }

    @Test("切换标签先失活旧标签再激活新标签")
    func switchingTabsDeactivatesThenActivates() {
        let provider = DefaultMobileTabBarProviding()
        var events: [String] = []

        provider.addItems([
            MobileTabBarItem(
                id: "a",
                title: "A",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                activate: { events.append("activate-a") },
                deactivate: { events.append("deactivate-a") }
            ),
            MobileTabBarItem(
                id: "b",
                title: "B",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                activate: { events.append("activate-b") },
                deactivate: { events.append("deactivate-b") }
            ),
        ])

        provider.activateTab(id: "a")
        provider.activateTab(id: "b")

        #expect(events == ["activate-a", "deactivate-a", "activate-b"])
        #expect(provider.activeTabID == "b")
    }

    @Test("重复选中与未知 / 不可见 id 不产生回调")
    func redundantActivationIsIgnored() {
        let provider = DefaultMobileTabBarProviding()
        var activations = 0

        provider.addItems([
            MobileTabBarItem(
                id: "a",
                title: "A",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                activate: { activations += 1 }
            ),
            MobileTabBarItem(
                id: "carrier",
                title: "carrier",
                systemImage: "circle",
                isAlwaysVisible: false,
                makeContent: { AnyView(EmptyView()) }
            ),
        ])

        provider.activateTab(id: "a")
        provider.activateTab(id: "a")
        provider.activateTab(id: "missing")
        provider.activateTab(id: "carrier")

        #expect(activations == 1)
        #expect(provider.activeTabID == "a")
    }

    @Test("撤回选中标签会失活并清空选中态")
    func removingActiveTabClearsSelection() {
        let provider = DefaultMobileTabBarProviding()
        var events: [String] = []

        provider.addItems([
            MobileTabBarItem(
                id: "a",
                title: "A",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                deactivate: { events.append("deactivate-a") }
            ),
        ])
        provider.activateTab(id: "a")

        provider.removeItems(ids: ["a"])

        #expect(events == ["deactivate-a"])
        #expect(provider.activeTabID == nil)
    }

    @Test("撤回注入使选中标签不可见时清空选中态")
    func withdrawingContributionClearsSelection() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([
            MobileTabBarItem(
                id: "carrier",
                title: "carrier",
                systemImage: "circle",
                isAlwaysVisible: false,
                makeContent: { AnyView(EmptyView()) }
            ),
        ])
        provider.addContributions([contribution("row", tab: "carrier")])
        provider.activateTab(id: "carrier")
        #expect(provider.activeTabID == "carrier")

        provider.removeContributions(ids: ["row"])

        #expect(provider.activeTabID == nil)
    }

    @Test("观察者收到注册表与选中态事件，cancel 后不再收到")
    func observersReceiveEventsUntilCancelled() {
        let provider = DefaultMobileTabBarProviding()
        var events: [MobileTabBarEvent] = []

        let handle = provider.addMobileTabBarObserver { events.append($0) }

        provider.addItems([item("a")])
        provider.addContributions([contribution("row", tab: "a")])
        provider.activateTab(id: "a")

        #expect(events == [.itemsChanged, .contributionsChanged, .activeTabChanged("a")])

        handle.cancel()
        provider.addItems([item("b")])

        #expect(events.count == 3)
    }

    @Test("宿主段注册表可沿同一通道上报 sectionsChanged")
    func hostSectionRegistrySharesObserverChannel() {
        // 本契约不持有段；事件保留给宿主自己维护的段注册表上报。
        let event: MobileTabBarEvent = .sectionsChanged
        switch event {
        case .itemsChanged, .contributionsChanged, .activeTabChanged:
            Issue.record("宿主上报的段事件不应落入其他分支")
        case .sectionsChanged:
            break
        }
    }

    @Test("registerItems 替换全部标签并保留仍可见的选中态")
    func registerItemsReplacesAll() {
        let provider = DefaultMobileTabBarProviding()

        provider.addItems([item("a", order: 10), item("b", order: 20)])
        provider.activateTab(id: "b")

        provider.registerItems([item("b", order: 5), item("c", order: 30)])

        #expect(provider.items.map(\.id) == ["b", "c"])
        #expect(provider.activeTabID == "b")
    }

    @Test("激活 nil 会失活当前标签并清空选中态")
    func activatingNilClearsSelection() {
        let provider = DefaultMobileTabBarProviding()
        var events: [String] = []

        provider.addItems([
            MobileTabBarItem(
                id: "a",
                title: "A",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                activate: { events.append("activate-a") },
                deactivate: { events.append("deactivate-a") }
            ),
        ])
        provider.activateTab(id: "a")
        provider.activateTab(id: nil)

        #expect(events == ["activate-a", "deactivate-a"])
        #expect(provider.activeTabID == nil)
    }

    @Test("重新注册选中标签会重放失活与激活并保留选中态")
    func reregisteringActiveItemReplaysActivation() {
        let provider = DefaultMobileTabBarProviding()
        var events: [String] = []

        func makeItem(title: String) -> MobileTabBarItem {
            MobileTabBarItem(
                id: "a",
                title: title,
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                activate: { events.append("activate-a") },
                deactivate: { events.append("deactivate-a") }
            )
        }

        provider.addItems([makeItem(title: "A")])
        provider.activateTab(id: "a")

        provider.addItems([makeItem(title: "A2")])

        #expect(events == ["activate-a", "deactivate-a", "activate-a"])
        #expect(provider.activeTabID == "a")
        #expect(provider.items.count == 1)
        #expect(provider.items.first?.title == "A2")
    }

    @Test("撤回不存在的标签不产生事件与回调")
    func removingUnknownItemsIsIgnored() {
        let provider = DefaultMobileTabBarProviding()
        var events: [MobileTabBarEvent] = []
        var deactivations = 0

        provider.addItems([
            MobileTabBarItem(
                id: "a",
                title: "A",
                systemImage: "circle",
                makeContent: { AnyView(EmptyView()) },
                deactivate: { deactivations += 1 }
            ),
        ])
        provider.activateTab(id: "a")
        let handle = provider.addMobileTabBarObserver { events.append($0) }

        provider.removeItems(ids: ["missing"])

        #expect(provider.items.map(\.id) == ["a"])
        #expect(provider.activeTabID == "a")
        #expect(events.isEmpty)
        #expect(deactivations == 0)
        handle.cancel()
    }

    @Test("底部栏只在两个及以上标签时渲染")
    func showsTabBarOnlyWithMultipleTabs() {
        let provider = DefaultMobileTabBarProviding()

        #expect(provider.showsTabBar == false)

        provider.addItems([item("a")])
        #expect(provider.showsTabBar == false)

        provider.addItems([item("b")])
        #expect(provider.showsTabBar == true)

        provider.removeItems(ids: ["b"])
        #expect(provider.showsTabBar == false)
    }
}