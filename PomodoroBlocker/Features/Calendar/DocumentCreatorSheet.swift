import SwiftUI

// MARK: — DocumentCreatorSheet
// Izveido jaunu teksta dokumentu vai tabulu (CSV) tieši lietotnē.

struct DocumentCreatorSheet: View {
    @Environment(\.dismiss) private var dismiss

    var onSave: (String) -> Void   // atdod saglabāto faila nosaukumu

    enum DocType: String, CaseIterable {
        case text  = "Text"
        case table = "Table"
        var icon: String { self == .text ? "doc.text" : "tablecells" }
    }

    @State private var docType:   DocType = .text
    @State private var filename:  String  = ""
    @State private var textBody:  String  = ""

    // Table state — 2D array of cells
    @State private var rows:      [[String]] = [["", ""], ["", ""]]
    @State private var colCount:  Int        = 2

    @FocusState private var textFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {

                // Type picker
                Picker("", selection: $docType.animation()) {
                    ForEach(DocType.allCases, id: \.self) { t in
                        Label(t.rawValue, systemImage: t.icon).tag(t)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 20)

                // Filename
                HStack(spacing: 10) {
                    Image(systemName: docType.icon)
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsPrimary)
                    TextField("File name", text: $filename)
                        .font(.system(size: 15))
                    Text(docType == .text ? ".txt" : ".csv")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.dsOutlineVariant.opacity(0.2), lineWidth: 1))
                .padding(.horizontal, 20)
                .padding(.bottom, 16)

                Divider()
                    .background(Color.dsOutlineVariant.opacity(0.15))

                // Editor
                if docType == .text {
                    textEditor
                } else {
                    tableEditor
                }
            }
            .background(Color.dsBackground)
            .navigationTitle("New Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { saveDocument() }
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(canSave ? Color.dsPrimary : Color.dsOnSurfaceVariant.opacity(0.3))
                        .disabled(!canSave)
                }
            }
        }
        .presentationBackground(Color.dsBackground)
    }

    // MARK: — Text editor

    private var textEditor: some View {
        TextEditor(text: $textBody)
            .font(.system(size: 14, design: .monospaced))
            .foregroundStyle(Color.dsOnBackground)
            .scrollContentBackground(.hidden)
            .background(Color.dsBackground)
            .padding(.horizontal, 16)
            .padding(.top, 12)
    }

    // MARK: — Table editor

    private var tableEditor: some View {
        VStack(spacing: 0) {
            // Column controls
            HStack(spacing: 8) {
                Text("\(rows.count) rows · \(colCount) cols")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.4))
                Spacer()
                Button {
                    if colCount > 1 {
                        colCount -= 1
                        rows = rows.map { Array($0.prefix(colCount)) }
                    }
                } label: {
                    Image(systemName: "minus.rectangle")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
                }
                .buttonStyle(.plain)
                .disabled(colCount <= 1)

                Button {
                    if colCount < 8 {
                        colCount += 1
                        rows = rows.map { $0 + [""] }
                    }
                } label: {
                    Image(systemName: "plus.rectangle")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.dsPrimary)
                }
                .buttonStyle(.plain)
                .disabled(colCount >= 8)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color.dsSurfaceLow)

            Divider().background(Color.dsOutlineVariant.opacity(0.15))

            ScrollView([.vertical, .horizontal], showsIndicators: true) {
                VStack(spacing: 0) {
                    ForEach(rows.indices, id: \.self) { r in
                        tableRow(r)
                        Divider().background(Color.dsOutlineVariant.opacity(0.12))
                    }

                    // Add row
                    Button {
                        rows.append(Array(repeating: "", count: colCount))
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))
                            Text("Add row")
                                .font(.system(size: 13))
                        }
                        .foregroundStyle(Color.dsPrimary.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func tableRow(_ r: Int) -> some View {
        HStack(spacing: 0) {
            // Row number
            Text("\(r + 1)")
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                .frame(width: 28, alignment: .center)
                .background(r == 0 ? Color.dsSurfaceLow : Color.clear)

            Divider().background(Color.dsOutlineVariant.opacity(0.15))

            ForEach(0..<colCount, id: \.self) { c in
                let isHeader = r == 0
                TextField(isHeader ? "Column \(c + 1)" : "", text: Binding(
                    get: { (c < rows[r].count) ? rows[r][c] : "" },
                    set: { val in
                        while rows[r].count <= c { rows[r].append("") }
                        rows[r][c] = val
                    }
                ))
                .font(.system(size: 13, weight: isHeader ? .semibold : .regular, design: .monospaced))
                .foregroundStyle(isHeader ? Color.dsPrimary : Color.dsOnBackground)
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(minWidth: 100, maxWidth: 160, alignment: .leading)
                .background(isHeader ? Color.dsPrimary.opacity(0.05) : Color.clear)

                if c < colCount - 1 {
                    Divider().background(Color.dsOutlineVariant.opacity(0.15))
                }
            }

            // Delete row (not for header)
            if r > 0 {
                Divider().background(Color.dsOutlineVariant.opacity(0.15))
                Button {
                    rows.remove(at: r)
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.25))
                        .frame(width: 28)
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: — Logic

    private var canSave: Bool {
        !filename.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func saveDocument() {
        let name = filename.trimmingCharacters(in: .whitespaces)
        let ext  = docType == .text ? "txt" : "csv"
        var finalName = "\(name).\(ext)"

        // Avoid name collision
        var dst = Event.documentDirectory().appendingPathComponent(finalName)
        if FileManager.default.fileExists(atPath: dst.path) {
            finalName = "\(name)_\(UUID().uuidString.prefix(6)).\(ext)"
            dst = Event.documentDirectory().appendingPathComponent(finalName)
        }

        let content: String
        if docType == .text {
            content = textBody
        } else {
            // CSV — escape cells containing comma/quote/newline
            content = rows.map { row in
                row.map { cell -> String in
                    let needsQuote = cell.contains(",") || cell.contains("\"") || cell.contains("\n")
                    if needsQuote { return "\"\(cell.replacingOccurrences(of: "\"", with: "\"\""))\"" }
                    return cell
                }.joined(separator: ",")
            }.joined(separator: "\n")
        }

        try? content.write(to: dst, atomically: true, encoding: .utf8)
        onSave(finalName)
        dismiss()
    }
}
