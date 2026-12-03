import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var router: Router
    @EnvironmentObject private var progress: ProgressStore
    @Environment(\.horizontalSizeClass) private var hSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false
    @State private var showGrownUps = false

    private var big: Bool { hSize == .regular }

    var body: some View {
        ZStack {
            SkyBackground()

            VStack(spacing: big ? 26 : 16) {
                Spacer()
                BalloonView(size: big ? 220 : 160)
                    .offset(y: bob ? -14 : 14)
                Text("Elisha")
                    .font(.kid(big ? 104 : 76))
                    .foregroundStyle(.white)
                    .shadow(color: Palette.ink.opacity(0.3), radius: 0, x: 0, y: 5)
                Text("Word Adventure")
                    .font(.kid(big ? 36 : 26, weight: .bold))
                    .foregroundStyle(Palette.ink.opacity(0.75))
                Spacer()

                Button {
                    Speaker.shared.say("Let's go on an adventure!")
                    router.push(.map)
                } label: {
                    Label("Play", systemImage: "play.fill")
                        .font(.kid(big ? 48 : 38))
                        .padding(.horizontal, 20)
                }
                .buttonStyle(ChunkyButtonStyle(color: Palette.orange, corner: 34))
                .accessibilityHint("Opens the adventure map")

                Button {
                    router.push(.treasures)
                } label: {
                    Label("Treasures", systemImage: "gift.fill")
                        .font(.kid(big ? 28 : 22))
                }
                .buttonStyle(ChunkyButtonStyle(color: Palette.berry))
                .padding(.top, 8)
                Spacer()
            }
            .padding()

            VStack {
                HStack {
                    Spacer()
                    CircleIconButton(systemName: "gearshape.fill", label: "For grown-ups", size: 44) {
                        showGrownUps = true
                    }
                }
                Spacer()
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
        .sheet(isPresented: $showGrownUps) {
            GrownUpArea().environmentObject(progress)
        }
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.2).repeatForever(autoreverses: true)) { bob = true }
        }
    }
}
