import SwiftUI

// MARK: — BulkChecklistSheet
// Ielīmē sarakstu vienā reizē — katrs punkts jaunā rindā.
// Ja ir esošs saraksts — piedāvā papildināt vai aizstāt.

struct BulkChecklistSheet: View {
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focused: Bool

    var existingCount: Int = 0
    var onAppend:  ([String]) -> Void
    var onReplace: ([String]) -> Void

    @State private var text = ""

    private var hasExisting: Bool { existingCount > 0 }

    private var parsedLines: [String] {
        text
            .components(separatedBy: .newlines)
            .map { line -> String in
                var t = line.trimmingCharacters(in: .whitespaces)
                let prefixes = ["- ", "• ", "* ", "· ", "– ", "— "]
                for p in prefixes { if t.hasPrefix(p) { t = String(t.dropFirst(p.count)); break } }
                if let range = t.range(of: #"^\d+[\.\)]\s+"#, options: .regularExpression) {
                    t = String(t[range.upperBound...])
                }
                return t.trimmingCharacters(in: .whitespaces)
            }
            .filter { !$0.isEmpty }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // Paste area
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("Paste your list here…\n\nFor example:\n- Set up lighting\n- Check batteries\n- Prepare bag")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.35))
                            .padding(.top, 8)
                            .padding(.leading, 4)
                            .allowsHitTesting(false)
                    }
                    TextEditor(text: $text)
                        .font(.system(size: 15))
                        .foregroundStyle(Color.dsOnBackground)
                        .scrollContentBackground(.hidden)
                        .focused($focused)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()
                    .background(Color.dsOutlineVariant.opacity(0.15))

                // Preview
                if !parsedLines.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("\(parsedLines.count) ITEMS")
                            .font(.system(size: 9, weight: .bold))
                            .tracking(1.5)
                            .foregroundStyle(Color.dsPrimary.opacity(0.6))
                            .padding(.horizontal, 20)
                            .padding(.top, 14)
                            .padding(.bottom, 8)

                        ScrollView(showsIndicators: false) {
                            VStack(alignment: .leading, spacing: 0) {
                                ForEach(parsedLines.prefix(6).indices, id: \.self) { i in
                                    HStack(spacing: 10) {
                                        Circle()
                                            .fill(Color.dsPrimary.opacity(0.3))
                                            .frame(width: 5, height: 5)
                                        Text(parsedLines[i])
                                            .font(.system(size: 13))
                                            .foregroundStyle(Color.dsOnBackground)
                                            .lineLimit(1)
                                    }
                                    .padding(.horizontal, 20)
                                    .padding(.vertical, 4)
                                }
                                if parsedLines.count > 6 {
                                    Text("+ \(parsedLines.count - 6) more…")
                                        .font(.system(size: 12))
                                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 4)
                                }
                            }
                        }
                        .frame(maxHeight: 140)
                        .background(Color.dsSurfaceLow)
                    }
                }

                // Action buttons
                VStack(spacing: 8) {
                    if parsedLines.isEmpty {
                        // Disabled placeholder
                        Text("Paste a list above")
                            .font(.system(size: 15))
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
                    } else if hasExisting {
                        // Two options
                        Button {
                            onAppend(parsedLines)
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 15))
                                Text("Append (+\(parsedLines.count), total \(existingCount + parsedLines.count))")
                                    .font(.system(size: 15, weight: .semibold))
                            }
                            .foregroundStyle(Color.dsOnPrimary)
                            .frame(maxWidth: .infinity)
                            .frame(height: 52)
                            .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)

                        Button {
                            onReplace(parsedLines)
                            dismiss()
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                    .font(.system(size: 14))
                                Text("Replace existing (\(existingCount) → \(parsedLines.count))")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.6))
                            .frame(maxWidth: .infinity)
                            .frame(height: 46)
                            .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                            .overlay(RoundedRectangle(cornerRadius: 14)
                                .strokeBorder(Color.dsOutlineVariant.opacity(0.2), lineWidth: 1))
                        }
                        .buttonStyle(.plain)
                    } else {
                        // No existing — just add
                        Button {
                            onAppend(parsedLines)
                            dismiss()
                        } label: {
                            Text("Add \(parsedLines.count) items")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(Color.dsOnPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 52)
                                .background(Color.dsPrimary, in: RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 14)
                .padding(.bottom, 36)
            }
            .background(Color.dsBackground)
            .navigationTitle("Paste Checklist")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
            }
            .onAppear { focused = true }
        }
        .presentationBackground(Color.dsBackground)
    }
}
