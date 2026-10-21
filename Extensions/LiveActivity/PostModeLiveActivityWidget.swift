import ActivityKit
import SwiftUI
import WidgetKit

struct PostModeLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PostModeAttributes.self) { context in
            LockScreenView(context: context)
                .activityBackgroundTint(LAColor.background)
                .activitySystemActionForegroundColor(LAColor.amber)
        } dynamicIsland: { context in
            let interval = context.attributes.interval(endsAt: context.state.endsAt)
            let stale = context.isStale
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    LeafGlyph(size: 40, tint: LAColor.amberOnBlack)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(LAText.title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Group {
                        if stale {
                            Image(systemName: "lock.fill")
                                .font(.title2)
                        } else {
                            Text(timerInterval: interval, countsDown: true)
                                .font(.system(.title2, design: .rounded, weight: .semibold).monospacedDigit())
                                .multilineTextAlignment(.trailing)
                        }
                    }
                    .foregroundStyle(LAColor.amberOnBlack)
                    .frame(maxWidth: 90, alignment: .trailing)
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(stale ? LAText.stale : LAText.caption)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.75))
                        if !stale {
                            ProgressView(timerInterval: interval, countsDown: true) {
                                EmptyView()
                            } currentValueLabel: {
                                EmptyView()
                            }
                            .progressViewStyle(.linear)
                            .tint(LAColor.amberOnBlack)
                        }
                    }
                    .padding(.horizontal, 4)
                    .padding(.top, 2)
                }
            } compactLeading: {
                Image(systemName: "leaf.fill")
                    .foregroundStyle(LAColor.amberOnBlack)
            } compactTrailing: {
                Group {
                    if stale {
                        Image(systemName: "lock.fill")
                    } else {
                        Text(timerInterval: interval, countsDown: true)
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                    }
                }
                .font(.system(.body, design: .rounded, weight: .semibold))
                .foregroundStyle(LAColor.amberOnBlack)
                .frame(width: 44, alignment: .trailing)
            } minimal: {
                Image(systemName: stale ? "lock.fill" : "leaf.fill")
                    .foregroundStyle(LAColor.amberOnBlack)
            }
            .keylineTint(LAColor.amberOnBlack)
        }
    }
}

/// Schermata di blocco e banner.
private struct LockScreenView: View {
    let context: ActivityViewContext<PostModeAttributes>

    var body: some View {
        let interval = context.attributes.interval(endsAt: context.state.endsAt)
        HStack(alignment: .center, spacing: 14) {
            LeafGlyph(size: 48)
            VStack(alignment: .leading, spacing: 4) {
                Text(LAText.title)
                    .font(.headline)
                    .foregroundStyle(.primary)
                if context.isStale {
                    Text(LAText.stale)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(LAText.caption)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    Text(timerInterval: interval, countsDown: true)
                        .font(.system(size: 34, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(LAColor.amber)
                        .contentTransition(.numericText(countsDown: true))
                    ProgressView(timerInterval: interval, countsDown: true) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .progressViewStyle(.linear)
                    .tint(LAColor.amber)
                    .scaleEffect(x: 1, y: 0.7, anchor: .center)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
    }
}
