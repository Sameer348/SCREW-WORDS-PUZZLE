import SwiftUI

/// The word-building rail. Unscrewed letters fly here; tap a letter to screw it back.
struct WordTrayView: View {
    let engine: PuzzleEngine
    let namespace: Namespace.ID
    let shakeCount: Int
    let onReturn: (Int) -> Void
    let onClear: () -> Void
    let onSubmit: () -> Void

    private var slotCount: Int {
        max(engine.tray.count, engine.remainingWords.map(\.count).max() ?? 3, 3)
    }

    var body: some View {
        HStack(spacing: 10) {
            RoundIcon(symbol: "arrow.uturn.backward", tint: Palette.coral, enabled: !engine.tray.isEmpty, action: onClear)
                .accessibilityLabel("Return all letters")

            GeometryReader { geo in
                let spacing: CGFloat = 5
                let tile = min(46, (geo.size.width - spacing * CGFloat(slotCount - 1)) / CGFloat(slotCount))
                HStack(spacing: spacing) {
                    ForEach(Array(engine.tray.enumerated()), id: \.element) { index, id in
                        if let screw = engine.screw(id) {
                            Button { onReturn(index) } label: {
                                ScrewHead(letter: screw.letter, colorIndex: screw.color, size: tile)
                                    .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
                            }
                            .buttonStyle(PressableStyle())
                            .matchedGeometryEffect(id: id, in: namespace)
                            .frame(width: tile, height: tile)
                            .transition(.asymmetric(insertion: .identity,
                                                    removal: .scale(scale: 1.6).combined(with: .opacity)))
                            .accessibilityLabel("Letter \(screw.letter). Tap to return it")
                        }
                    }
                    ForEach(engine.tray.count..<slotCount, id: \.self) { _ in
                        Circle()
                            .strokeBorder(.white.opacity(0.22), style: StrokeStyle(lineWidth: 2, dash: [4, 4]))
                            .frame(width: tile * 0.8, height: tile * 0.8)
                            .frame(width: tile, height: tile)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .modifier(Shake(animatableData: CGFloat(shakeCount)))
            }
            .frame(height: 50)

            RoundIcon(symbol: "checkmark", tint: Palette.mint, enabled: engine.tray.count >= 2, action: onSubmit)
                .accessibilityLabel("Check word")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 26, style: .continuous)
                .fill(.black.opacity(0.28))
                .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.12), lineWidth: 1.5))
        )
    }
}

private struct RoundIcon: View {
    let symbol: String
    let tint: Color
    let enabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 18, weight: .black))
                .foregroundStyle(.white)
                .frame(width: 44, height: 44)
                .background(Circle().fill(LinearGradient(colors: [tint.blend(.white, 0.2), tint.blend(.black, 0.15)],
                                                         startPoint: .top, endPoint: .bottom)))
                .overlay(Circle().strokeBorder(.white.opacity(0.35), lineWidth: 1.5))
        }
        .buttonStyle(PressableStyle())
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.4)
    }
}

/// Horizontal shake for rejected words.
struct Shake: GeometryEffect {
    var animatableData: CGFloat
    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(animatableData * .pi * 6), y: 0))
    }
}

/// The list of words to find. Found words fill in; hinted letters show in gold.
struct TargetWordsView: View {
    let engine: PuzzleEngine
    let celebrateCount: Int

    var body: some View {
        let total = engine.level.words.reduce(0) { $0 + $1.count }
        let box: CGFloat = total > 26 ? 20 : total > 16 ? 24 : 28
        FlowLayout(spacing: 10, lineSpacing: 8) {
            ForEach(engine.level.words, id: \.self) { word in
                TargetWordRow(word: word,
                              found: engine.foundWords.contains(word),
                              revealed: engine.revealed[word] ?? 0,
                              box: box,
                              justFound: engine.foundWords.last == word && celebrateCount > 0 ? celebrateCount : 0)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(.black.opacity(0.22))
        )
        .accessibilityElement(children: .contain)
    }
}

private struct TargetWordRow: View {
    let word: String
    let found: Bool
    let revealed: Int
    let box: CGFloat
    let justFound: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(Array(word.enumerated()), id: \.offset) { index, ch in
                let show = found || index < revealed
                ZStack {
                    RoundedRectangle(cornerRadius: box * 0.25, style: .continuous)
                        .fill(found ? AnyShapeStyle(LinearGradient(colors: [Palette.mint, Palette.mintDark],
                                                                     startPoint: .top, endPoint: .bottom))
                                    : AnyShapeStyle(Color.white.opacity(0.12)))
                    if show {
                        Text(String(ch))
                            .font(.system(size: box * 0.6, weight: .black, design: .rounded))
                            .foregroundStyle(found ? .white : Palette.gold)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .frame(width: box, height: box)
                .animation(.spring(response: 0.4, dampingFraction: 0.6).delay(Double(index) * 0.05), value: found)
            }
        }
        .phaseAnimator([1.0, 1.18, 1.0], trigger: justFound) { view, scale in view.scaleEffect(scale) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(found ? "Found \(word)" : "\(word.count) letter word, \(revealed) letters revealed")
    }
}

/// Simple wrapping layout for the target word list.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    var lineSpacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        let rows = arrange(subviews: subviews, width: width)
        let height = rows.reduce(0) { $0 + $1.height } + lineSpacing * CGFloat(max(0, rows.count - 1))
        let used = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? used, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = arrange(subviews: subviews, width: bounds.width)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX + (bounds.width - row.width) / 2
            for index in row.items {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y + (row.height - size.height) / 2), proposal: .unspecified)
                x += size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row { var items: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(subviews: Subviews, width: CGFloat) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            let extra = rows[rows.count - 1].items.isEmpty ? size.width : size.width + spacing
            if rows[rows.count - 1].width + extra > width && !rows[rows.count - 1].items.isEmpty {
                rows.append(Row())
            }
            let isFirst = rows[rows.count - 1].items.isEmpty
            rows[rows.count - 1].items.append(index)
            rows[rows.count - 1].width += isFirst ? size.width : size.width + spacing
            rows[rows.count - 1].height = max(rows[rows.count - 1].height, size.height)
        }
        return rows
    }
}
