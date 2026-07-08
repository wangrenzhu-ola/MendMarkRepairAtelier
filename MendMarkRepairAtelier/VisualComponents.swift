import SwiftUI

struct MendMarkPalette {
    static let denim = Color(red: 0.16, green: 0.29, blue: 0.43)
    static let canvas = Color(red: 0.96, green: 0.92, blue: 0.84)
    static let rust = Color(red: 0.72, green: 0.31, blue: 0.18)
    static let thread = Color(red: 0.84, green: 0.66, blue: 0.45)
}

struct FabricTag<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased())
                .font(.caption.weight(.bold))
                .foregroundStyle(MendMarkPalette.rust)
                .tracking(1.4)
            content
        }
        .padding(16)
        .background(MendMarkPalette.canvas)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(MendMarkPalette.rust)
                .frame(width: 5)
                .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
                .foregroundStyle(MendMarkPalette.thread.opacity(0.8))
        }
    }
}

struct RepairBenchHero: View {
    var body: some View {
        ZStack(alignment: .leading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: [MendMarkPalette.canvas, Color(red: 0.91, green: 0.84, blue: 0.72)], startPoint: .topLeading, endPoint: .bottomTrailing))
            HStack(spacing: 18) {
                StitchPatchIllustration()
                    .frame(width: 120, height: 110)
                    .accessibilityLabel("Needle and thread over a fabric repair patch")
                VStack(alignment: .leading, spacing: 8) {
                    Text("Repair Bench")
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(MendMarkPalette.denim)
                    Text("Diagnose, stitch, wear-test, and remember one small garment repair.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(20)
        }
        .frame(minHeight: 150)
        .accessibilityElement(children: .combine)
    }
}

struct StitchPatchIllustration: View {
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(MendMarkPalette.denim.opacity(0.18))
                .rotationEffect(.degrees(-5))
            RoundedRectangle(cornerRadius: 14)
                .stroke(MendMarkPalette.denim, style: StrokeStyle(lineWidth: 3, dash: [7, 5]))
                .padding(18)
                .rotationEffect(.degrees(4))
            Path { path in
                path.move(to: CGPoint(x: 24, y: 84))
                path.addCurve(to: CGPoint(x: 96, y: 28), control1: CGPoint(x: 42, y: 35), control2: CGPoint(x: 72, y: 96))
            }
            .stroke(MendMarkPalette.rust, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [3, 8]))
            Image(systemName: "needle")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(MendMarkPalette.rust)
                .rotationEffect(.degrees(35))
                .offset(x: 24, y: -28)
        }
    }
}

struct StageRailView: View {
    let current: Stage
    let changedStage: Stage?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Stitch-node stage rail")
                .font(.headline)
            HStack(spacing: 0) {
                ForEach(Stage.allCases) { stage in
                    VStack(spacing: 8) {
                        Circle()
                            .fill(color(for: stage))
                            .frame(width: 24, height: 24)
                            .overlay(Circle().stroke(.white, lineWidth: 3))
                            .accessibilityLabel("\(stage.title) stage")
                        Text(stage.title)
                            .font(.caption2.weight(.semibold))
                            .multilineTextAlignment(.center)
                    }
                    if stage != Stage.allCases.last {
                        Rectangle()
                            .fill(MendMarkPalette.thread)
                            .frame(height: 3)
                            .overlay(alignment: .center) {
                                Rectangle().stroke(style: StrokeStyle(lineWidth: 1, dash: [4, 4])).foregroundStyle(MendMarkPalette.rust)
                            }
                    }
                }
            }
        }
        .padding()
        .background(.white.opacity(0.7), in: RoundedRectangle(cornerRadius: 20))
    }

    private func color(for stage: Stage) -> Color {
        if stage == changedStage { return MendMarkPalette.rust }
        guard let currentIndex = Stage.allCases.firstIndex(of: current), let index = Stage.allCases.firstIndex(of: stage) else { return .gray }
        return index <= currentIndex ? MendMarkPalette.denim : .gray.opacity(0.35)
    }
}

struct DamagePhotoSlot: View {
    let isFilled: Bool

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: isFilled ? "photo.fill" : "camera.macro")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(MendMarkPalette.denim)
            Text(isFilled ? "Damage photo slot attached" : "Add a damage photo slot")
                .font(.headline)
            Text("Photos stay local on this device.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 140)
        .background(Color.white.opacity(0.55), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(style: StrokeStyle(lineWidth: 2, dash: [8, 6])).foregroundStyle(MendMarkPalette.denim.opacity(0.45)))
        .accessibilityLabel(isFilled ? "Damage photo slot attached" : "Empty damage photo slot")
    }
}
