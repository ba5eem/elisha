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
    }
}
