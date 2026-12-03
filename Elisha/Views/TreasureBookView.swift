import SwiftUI

/// The collection of treasures found on the journey.
struct TreasureBookView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.horizontalSizeClass) private var hSize

    var body: some View {
        let columns = hSize == .regular ? 5 : 2
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0xFFD6E8), Color(hex: 0xC3B5FF)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            ScrollView {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: columns), spacing: 16) {
                    ForEach(Journey.regions) { region in
                        let found = progress.isRegionComplete(region.id)
                        Button {
                            Speaker.shared.say(found ? region.treasureName : "Finish \(region.name) to find this treasure!")
                        } label: {
                            VStack(spacing: 8) {
                                Text(found ? region.treasure : "❓")
                                    .font(.system(size: 64))
                                    .grayscale(found ? 0 : 1)
                                    .opacity(found ? 1 : 0.5)
                                Text(found ? region.treasureName : region.name)
                                    .font(.kid(17))
                                    .foregroundStyle(Palette.ink.opacity(found ? 1 : 0.5))
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity, minHeight: 150)
                        }
                        .buttonStyle(TileButtonStyle(color: found ? region.bottom : .gray.opacity(0.5)))
                        .accessibilityLabel(found ? region.treasureName : "Not found yet")
                    }
                }
                .padding()
                .padding(.top, 80)
            }
            TopBar(title: "Treasures", onBack: router.pop) {
                StarBadge(text: "\(progress.regionsComplete)/\(Journey.regions.count)")
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}
