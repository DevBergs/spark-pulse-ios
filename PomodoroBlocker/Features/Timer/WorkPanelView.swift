import SwiftUI
import QuickLook

// MARK: — WorkPanelView
// Slide-up panelis darba laikā — checklist + dokumenti pie aktīvā notikuma.

struct WorkPanelView: View {
    @Environment(\.dismiss) private var dismiss

    let event: Event

    @State private var previewURL: URL? = nil

    private var doneCount: Int { event.checklistDone.filter { $0 }.count }
    private var totalCount: Int { event.checklist.count }
    private var hasContent: Bool { totalCount > 0 || !event.documentFilenames.isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            // Handle
            Capsule()
                .fill(Color.dsOutlineVariant.opacity(0.3))
                .frame(width: 36, height: 4)
                .padding(.top, 12)
                .padding(.bottom, 4)

            // Header
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color(hex: event.color).opacity(0.15))
                        .frame(width: 40, height: 40)
                    Image(systemName: event.type.icon)
                        .font(.system(size: 16))
                        .foregroundStyle(Color(hex: event.color))
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(event.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color.dsOnBackground)
                        .lineLimit(1)
                    if totalCount > 0 {
                        Text("\(doneCount) of \(totalCount) done")
                            .font(.system(size: 12))
                            .foregroundStyle(doneCount == totalCount
                                ? Color.dsSuccess
                                : Color.dsOnSurfaceVariant.opacity(0.45))
                    }
                }
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(width: 32, height: 32)
                        .background(Color.dsSurfaceLow, in: Circle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 14)

            Divider()
                .background(Color.dsOutlineVariant.opacity(0.15))

            if !hasContent {
                emptyState
            } else {
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 24) {
                        // Checklist
                        if totalCount > 0 {
                            checklistSection
                        }

                        // Documents
                        if !event.documentFilenames.isEmpty {
                            documentsSection
                        }
                    }
                    .padding(20)
                    .padding(.bottom, 20)
                }
            }
        }
        .background(Color.dsBackground)
        .quickLookPreview($previewURL)
    }

    // MARK: — Checklist

    private var checklistSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.dsOutlineVariant.opacity(0.2))
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(doneCount == totalCount
                            ? Color.dsSuccess
                            : Color.dsPrimary)
                        .frame(width: totalCount > 0
                            ? geo.size.width * CGFloat(doneCount) / CGFloat(totalCount)
                            : 0,
                               height: 6)
                        .animation(.spring(response: 0.4), value: doneCount)
                }
            }
            .frame(height: 6)

            // Items
            VStack(spacing: 0) {
                ForEach(event.checklist.indices, id: \.self) { i in
                    let done = i < event.checklistDone.count && event.checklistDone[i]
                    Button {
                        withAnimation(.spring(response: 0.25)) {
                            while event.checklistDone.count <= i {
                                event.checklistDone.append(false)
                            }
                            event.checklistDone[i].toggle()
                        }
                        if !done { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
                    } label: {
                        HStack(spacing: 14) {
                            ZStack {
                                Circle()
                                    .strokeBorder(done
                                        ? Color.dsSuccess
                                        : Color.dsOutlineVariant.opacity(0.4),
                                                  lineWidth: 1.5)
                                    .frame(width: 24, height: 24)
                                if done {
                                    Circle()
                                        .fill(Color.dsSuccess)
                                        .frame(width: 24, height: 24)
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color.white)
                                }
                            }
                            Text(event.checklist[i])
                                .font(.system(size: 15))
                                .foregroundStyle(done
                                    ? Color.dsOnSurfaceVariant.opacity(0.35)
                                    : Color.dsOnBackground)
                                .strikethrough(done, color: Color.dsOnSurfaceVariant.opacity(0.3))
                            Spacer()
                        }
                        .padding(.vertical, 12)
                    }
                    .buttonStyle(.plain)
                    .animation(.easeInOut(duration: 0.2), value: done)

                    if i < event.checklist.count - 1 {
                        Divider()
                            .background(Color.dsOutlineVariant.opacity(0.1))
                    }
                }
            }
            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
        }
    }

    // MARK: — Documents

    private var documentsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("DOCUMENTS")
                .font(.system(size: 10, weight: .bold))
                .tracking(1.5)
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))

            VStack(spacing: 8) {
                ForEach(event.documentFilenames, id: \.self) { filename in
                    Button {
                        previewURL = event.documentURL(filename)
                    } label: {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.dsPrimary.opacity(0.1))
                                    .frame(width: 44, height: 44)
                                Image(systemName: docIcon(filename))
                                    .font(.system(size: 18))
                                    .foregroundStyle(Color.dsPrimary)
                            }
                            VStack(alignment: .leading, spacing: 3) {
                                Text(filename)
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(Color.dsOnBackground)
                                    .lineLimit(1)
                                Text(fileSizeLabel(filename))
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                            }
                            Spacer()
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 16))
                                .foregroundStyle(Color.dsPrimary.opacity(0.5))
                        }
                        .padding(14)
                        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14)
                            .strokeBorder(Color.dsOutlineVariant.opacity(0.1), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: — Empty state

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray")
                .font(.system(size: 32))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.15))
            Text("No work plan attached")
                .font(.system(size: 14))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
            Text("Add a checklist or documents in the Calendar event")
                .font(.system(size: 12))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.18))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.horizontal, 40)
        .padding(.vertical, 40)
    }

    // MARK: — Helpers

    private func docIcon(_ filename: String) -> String {
        switch (filename as NSString).pathExtension.lowercased() {
        case "pdf":             return "doc.richtext"
        case "doc", "docx":    return "doc.text"
        case "xls", "xlsx":    return "tablecells"
        case "ppt", "pptx":    return "rectangle.on.rectangle"
        case "csv":             return "tablecells"
        case "txt", "md":      return "doc.plaintext"
        default:               return "doc"
        }
    }

    private func fileSizeLabel(_ filename: String) -> String {
        let url  = event.documentURL(filename)
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              let size  = attrs[.size] as? Int else { return "" }
        if size < 1024        { return "\(size) B" }
        if size < 1024 * 1024 { return String(format: "%.1f KB", Double(size) / 1024) }
        return String(format: "%.1f MB", Double(size) / 1_048_576)
    }
}
