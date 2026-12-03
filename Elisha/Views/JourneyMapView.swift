import SwiftUI

/// The adventure map: ten regions along a winding trail.
struct JourneyMapView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false

    private var big: Bool { hSize == .regular }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .top) {
                LinearGradient(colors: [Palette.sky, Color(hex: 0xC8F0B4), Color(hex: 0xFFE9A8)],
                               startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()

                ScrollViewReader { proxy in
                    ScrollView(.vertical, showsIndicators: false) {
                        VStack(spacing: 0) {
                            WindingTrail(count: Journey.regions.count,
                                         spacing: big ? 230 : 200,
                                         width: geo.size.width) { i in
                                node(for: i)
                            }
                            if progress.isJourneyComplete {
                                finale
                            }
                        }
                        .padding(.top, 90)
                        .padding(.bottom, 40)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                            withAnimation(.easeInOut(duration: 0.8)) {
                                proxy.scrollTo(progress.currentRegion, anchor: .center)
                            }
                        }
                    }
                }

                TopBar(title: "Adventure Map", onBack: router.pop) {
                    StarBadge(text: "\(progress.totalStars)")
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) { bob = true }
        }
    }

    @ViewBuilder
    private func node(for i: Int) -> some View {
        let region = Journey.regions[i]
        let unlocked = progress.isUnlocked(region: i)
        let isCurrent = i == progress.currentRegion && !progress.isJourneyComplete
        ZStack {
            RegionNode(region: region,
                       unlocked: unlocked,
                       stars: progress.totalStars(region: i),
                       complete: progress.isRegionComplete(i),
                       size: big ? 140 : 116) {
                if unlocked {
                    Speaker.shared.say(region.name)
                    router.push(.region(i))
                } else {
                    Speaker.shared.say("Finish the place before this one to fly here!")
                }
            }
            if isCurrent {
                BalloonView(size: big ? 70 : 56)
                    .offset(x: big ? 110 : 88, y: (big ? -70 : -58) + (bob ? -8 : 8))
                    .allowsHitTesting(false)
            }
        }
    }

    private var finale: some View {
        VStack(spacing: 8) {
            Text("👑🎉").font(.system(size: 70))
            Text("You finished the whole adventure!")
                .font(.kid(26))
                .foregroundStyle(Palette.ink)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .background(RoundedRectangle(cornerRadius: 30).fill(.white.opacity(0.9)))
        .padding()
    }
}

struct RegionNode: View {
    let region: Region
    let unlocked: Bool
    let stars: Int
    let complete: Bool
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                ZStack {
                    Circle()
                        .fill(LinearGradient(colors: [region.top, region.bottom], startPoint: .top, endPoint: .bottom))
                        .overlay(Circle().strokeBorder(.white, lineWidth: 6))
                        .shadow(color: .black.opacity(0.2), radius: 6, y: 5)
                    Text(region.emoji).font(.system(size: size * 0.48))
                    if !unlocked {
                        Circle().fill(.black.opacity(0.35))
                        Image(systemName: "lock.fill")
                            .font(.system(size: size * 0.28, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    if complete {
                        Text(region.treasure)
                            .font(.system(size: size * 0.24))
                            .padding(6)
                            .background(Circle().fill(.white))
                            .offset(x: size * 0.38, y: -size * 0.38)
                    }
                }
                .frame(width: size, height: size)

                Text(region.name)
                    .font(.kid(size * 0.15))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.white))
                if unlocked {
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill").foregroundStyle(Palette.sun)
                        Text("\(stars)/\(region.maxStars)")
                    }
                    .font(.kid(size * 0.12))
                    .foregroundStyle(Palette.ink.opacity(0.8))
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(unlocked ? "\(region.name), \(stars) stars" : "\(region.name), locked")
        .accessibilityAddTraits(.isButton)
    }
}
