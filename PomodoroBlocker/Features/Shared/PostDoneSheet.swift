import SwiftUI
import PhotosUI

// MARK: — PostDoneSheet
// Minimal post-completion prompt after Done or Pomodoro finish.
// "Nice. What did you do?" → Photo | Note | Skip

struct PostDoneSheet: View {
    @Environment(\.dismiss) private var dismiss

    let eventTitle: String
    var onSave: ((_ photo: UIImage?, _ note: String) -> Void)?

    @State private var note:          String = ""
    @State private var selectedPhoto: PhotosPickerItem? = nil
    @State private var pickedImage:   UIImage? = nil
    @State private var showPhoto      = false
    @State private var showNote       = false
    @FocusState private var noteFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {

            // Header
            VStack(alignment: .leading, spacing: 6) {
                Text("Nice.")
                    .font(.system(size: 28, weight: .bold, design: .serif))
                    .foregroundStyle(Color.dsOnBackground)
                Text("What did you do?")
                    .font(.system(size: 15))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.5))
            }
            .padding(.horizontal, 24)
            .padding(.top, 32)
            .padding(.bottom, 24)

            // Optional photo preview
            if let img = pickedImage {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 160)
                    .clipped()
                    .clipShape(RoundedRectangle(cornerRadius: 14))
                    .overlay(alignment: .topTrailing) {
                        Button { pickedImage = nil; selectedPhoto = nil } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(Color.white)
                                .shadow(radius: 4)
                        }
                        .buttonStyle(.plain)
                        .padding(10)
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
            }

            // Optional note
            if showNote {
                TextField("What went well, what you noticed…", text: $note, axis: .vertical)
                    .font(.system(size: 15))
                    .foregroundStyle(Color.dsOnBackground)
                    .lineLimit(3...)
                    .focused($noteFocused)
                    .padding(14)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.15), lineWidth: 1))
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            Spacer(minLength: 0)

            // Actions
            VStack(spacing: 10) {

                // Photo picker
                PhotosPicker(selection: $selectedPhoto, matching: .images) {
                    HStack(spacing: 10) {
                        Image(systemName: pickedImage == nil ? "camera" : "checkmark")
                            .font(.system(size: 15, weight: .semibold))
                        Text(pickedImage == nil ? "Add Photo" : "Photo added")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                    }
                    .foregroundStyle(Color.dsOnBackground)
                    .padding(.horizontal, 18)
                    .frame(height: 50)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
                }
                .onChange(of: selectedPhoto) { _, item in
                    Task {
                        if let data = try? await item?.loadTransferable(type: Data.self),
                           let img = UIImage(data: data) {
                            pickedImage = img
                        }
                    }
                }

                // Note toggle / field trigger
                Button {
                    withAnimation(.spring(response: 0.3)) {
                        showNote.toggle()
                        if showNote { noteFocused = true }
                    }
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: showNote ? "checkmark" : "pencil")
                            .font(.system(size: 15, weight: .semibold))
                        Text(showNote ? "Note added" : "Add Note")
                            .font(.system(size: 15, weight: .semibold))
                        Spacer()
                    }
                    .foregroundStyle(Color.dsOnBackground)
                    .padding(.horizontal, 18)
                    .frame(height: 50)
                    .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 14))
                    .overlay(RoundedRectangle(cornerRadius: 14)
                        .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1))
                }
                .buttonStyle(.plain)

                // Save if has content, else Skip
                let hasContent = pickedImage != nil || !note.trimmingCharacters(in: .whitespaces).isEmpty
                Button {
                    if hasContent {
                        onSave?(pickedImage, note.trimmingCharacters(in: .whitespaces))
                    }
                    dismiss()
                } label: {
                    Text(hasContent ? "Save" : "Skip")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(hasContent ? Color.dsOnPrimary : Color.dsOnSurfaceVariant.opacity(0.4))
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(
                            hasContent ? Color.dsPrimary : Color.dsSurfaceLow,
                            in: RoundedRectangle(cornerRadius: 14)
                        )
                }
                .buttonStyle(.plain)
                .animation(.spring(response: 0.2), value: hasContent)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 36)
        }
        .background(Color.dsBackground)
    }
}
