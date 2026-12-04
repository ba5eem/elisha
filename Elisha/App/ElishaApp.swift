import SwiftUI

@main
struct ElishaApp: App {
    @StateObject private var progress = ProgressStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(progress)
        }
    }
}

enum Route: Hashable {
    case map
    case region(Int)
    case game(region: Int, game: Int)
    case treasures
}

final class Router: ObservableObject {
    @Published var path: [Route] = []

    func pop() {
        if !path.isEmpty { path.removeLast() }
    }

    func push(_ route: Route) { path.append(route) }
}

struct RootView: View {
    @StateObject private var router = Router()

    var body: some View {
        NavigationStack(path: $router.path) {
            HomeView()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .map:
                        JourneyMapView()
                    case .region(let r):
                        RegionView(regionIndex: r)
                    case .game(let r, let g):
                        GameHost(regionIndex: r, gameIndex: g)
                    case .treasures:
                        TreasureBookView()
                    }
                }
        }
        .environmentObject(router)
        #if DEBUG
        .onAppear { router.path = DebugLaunch.initialPath }
        #endif
    }
}

#if DEBUG
/// Debug-only launch arguments used by CI to screenshot any screen:
/// `-route map`, `-route region:3`, `-route game:0:8`, `-route treasures`, plus `-showHint`.
enum DebugLaunch {
    static var arguments: [String] { ProcessInfo.processInfo.arguments }

    static var showHint: Bool { arguments.contains("-showHint") }

    static var initialPath: [Route] {
        guard let i = arguments.firstIndex(of: "-route"), i + 1 < arguments.count else { return [] }
        let parts = arguments[i + 1].split(separator: ":").map(String.init)
        switch parts.first {
        case "map": return [.map]
        case "treasures": return [.treasures]
        case "region":
            guard parts.count == 2, let r = Int(parts[1]) else { return [] }
            return [.map, .region(r)]
        case "game":
            guard parts.count == 3, let r = Int(parts[1]), let g = Int(parts[2]) else { return [] }
            return [.map, .region(r), .game(region: r, game: g)]
        default: return []
        }
    }
}
#endif
