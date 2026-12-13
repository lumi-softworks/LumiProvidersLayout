/// 底部标签页注册表事件。
///
/// `sectionsChanged` 由宿主自己维护的段注册表上报：本契约只管标签与注入，
/// 段（语言分区、Feed 数据源等）属于各宿主的内容域，但沿用同一条观察通道，
/// 宿主壳不必再开第二套监听。
@MainActor
public enum MobileTabBarEvent: Equatable {
    case itemsChanged
    case contributionsChanged
    case sectionsChanged
    case activeTabChanged(String?)
}

/// 底部标签页观察句柄。
@MainActor
public protocol MobileTabBarObserverHandle: AnyObject {
    func cancel()
}

@MainActor
final class NoopMobileTabBarObserverHandle: MobileTabBarObserverHandle {
    func cancel() {}
}
