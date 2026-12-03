import SwiftUI

/// One region: ten game stops along a trail, ending with the treasure.
struct RegionView: View {
    let regionIndex: Int

    @EnvironmentObject private var router: Router
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.horizontalSizeClass) private var hSize
    @State private var greeted = false

    private var region: Region { Journey.regions[regionIndex] }
    private var big: Bool { hSize == .regular }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: [region.top, region.bottom], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                Text(region.emoji)
                    .font(.system(size: 220))
                    .opacity(0.12)
                    .position(x: geo.size.width * 0.8, y: geo.size.height * 0.75)
                    .accessibilityHidden(true)

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        WindingTrail(count: Journey.gamesPerRegion,
                                     spacing: big ? 170 : 145,
                                     width: geo.size.width) { g in
                            stop(g)
                        }
                        .padding(.top, 90)
                        .padding(.bottom, 40)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            withAnimation(.easeInOut(duration: 0.7)) {
                                proxy.scrollTo(progress.nextGame(region: regionIndex), anchor: .center)
                            }
                        }
                    }
                }

                TopBar(title: region.name, onBack: router.pop) {
                    StarBadge(text: "\(progress.totalStars(region: regionIndex))/\(region.maxStars)")
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard !greeted else { return }
            greeted = true
            Speaker.shared.say("Welcome to \(region.name)! \(region.tagline)")
        }
    }

    @ViewBuilder
    private func stop(_ g: Int) -> some View {
        let kind = GameKind.allCases[g]
        let unlocked = progress.isUnlocked(region: regionIndex, game: g)
        let stars = progress.stars(region: regionIndex, game: g)
        GameStop(kind: kind,
                 icon: kind == .treasure ? region.treasure : kind.icon,
                 number: g + 1,
                 stars: stars,
                 unlocked: unlocked,
                 isNext: unlocked && stars == 0,
                 color: region.bottom,
                 size: big ? 100 : 84) {
            if unlocked {
                router.push(.game(region: regionIndex, game: g))
            } else {
                Speaker.shared.say("Finish the stop before this one first!")
            }
        }
    }
}

struct GameStop: View {
    let kind: GameKind
    let icon: String
    let number: Int
    let stars: Int
    let unlocked: Bool
    let isNext: Bool
    let color: Color
    let size: CGFloat
    let action: () -> Void

    @State private var pulse = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                ZStack {
                    Circle().fill(.white.opacity(unlocked ? 1 : 0.55))
                    Circle().strokeBorder(color, lineWidth: 6)
                    Text(icon)
                        .font(.system(size: size * 0.46))
                        .opacity(unlocked ? 1 : 0.4)
                    if !unlocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: size * 0.24, weight: .bold))
                            .foregroundStyle(Palette.ink.opacity(0.7))
                            .offset(x: size * 0.3, y: size * 0.3)
                    }
                    Text("\(number)")
                        .font(.kid(size * 0.18))
                        .foregroundStyle(.white)
                        .frame(width: size * 0.32, height: size * 0.32)
                        .background(Circle().fill(color))
                        .offset(x: -size * 0.38, y: -size * 0.36)
                }
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.18), radius: 5, y: 4)
                .scaleEffect(isNext && pulse ? 1.1 : 1)

                Text(kind.title)
                    .font(.kid(size * 0.16))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(.white.opacity(0.92)))
                StarsRow(filled: stars, size: size * 0.17)
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unlocked ? "\(kind.title), \(stars) stars" : "\(kind.title), locked")
        .accessibilityAddTraits(.isButton)
        .onAppear {
            guard isNext, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}
