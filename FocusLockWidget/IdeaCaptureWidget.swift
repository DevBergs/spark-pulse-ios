import WidgetKit
import SwiftUI

// MARK: — Idea Capture Widget

struct IdeaEntry: TimelineEntry {
    let date: Date
}

struct IdeaProvider: TimelineProvider {
    func placeholder(in context: Context) -> IdeaEntry { IdeaEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (IdeaEntry) -> Void) {
        completion(IdeaEntry(date: .now))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<IdeaEntry>) -> Void) {
        completion(Timeline(entries: [IdeaEntry(date: .now)], policy: .never))
    }
}

struct IdeaCaptureWidgetView: View {
    var body: some View {
        Button(intent: CaptureIdeaIntent()) {
            ZStack {
                Color.black
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .fill(Color.red.opacity(0.18))
                            .frame(width: 52, height: 52)
                        Image(systemName: "mic.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                    }
                    Text("IDEA")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(2.5)
                        .foregroundStyle(.white.opacity(0.55))
                }
            }
        }
        .buttonStyle(.plain)
    }
}

struct IdeaCaptureWidget: Widget {
    let kind: String = "IdeaCaptureWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: IdeaProvider()) { _ in
            IdeaCaptureWidgetView()
                .containerBackground(.fill.tertiary, for: .widget)
        }
        .configurationDisplayName("Capture Idea")
        .description("Tap to instantly record a voice idea.")
        .supportedFamilies([.systemSmall, .accessoryCircular])
    }
}
