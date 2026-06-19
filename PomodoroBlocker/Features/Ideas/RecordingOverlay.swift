import SwiftUI
import SwiftData
import AVFoundation

struct RecordingOverlay: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var recorder = IdeaRecorder()
    @State private var saved = false
    @State private var pulse = false
    @State private var micPermission: AVAudioApplication.recordPermission = .undetermined

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            switch micPermission {
            case .denied:
                noPermissionView
            default:
                recordingView
            }
        }
        .onAppear {
            checkPermissionAndStart()
        }
        .onChange(of: saved) { _, isSaved in
            if isSaved {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { dismiss() }
            }
        }
    }

    // MARK: — Recording UI

    private var recordingView: some View {
        VStack(spacing: 0) {
            Spacer()

            // Mic pulse
            ZStack {
                ForEach(0..<3, id: \.self) { i in
                    Circle()
                        .fill(Color.red.opacity(0.12 - Double(i) * 0.03))
                        .frame(width: CGFloat(80 + i * 40), height: CGFloat(80 + i * 40))
                        .scaleEffect(pulse ? 1.18 : 1.0)
                        .animation(
                            .easeInOut(duration: 1.3)
                                .repeatForever(autoreverses: true)
                                .delay(Double(i) * 0.15),
                            value: pulse
                        )
                }
                Circle()
                    .fill(saved ? Color.green : Color.red)
                    .frame(width: 80, height: 80)
                    .animation(.easeInOut(duration: 0.3), value: saved)
                Image(systemName: saved ? "checkmark" : "mic.fill")
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white)
                    .animation(.easeInOut(duration: 0.2), value: saved)
            }

            Spacer().frame(height: 36)

            Text(durationLabel)
                .font(.system(size: 48, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
                .monospacedDigit()
                .animation(nil, value: recorder.duration)

            Spacer().frame(height: 10)

            Text(saved ? "Idea saved" : "Recording...")
                .font(.system(size: 14, weight: .medium))
                .foregroundStyle(.white.opacity(0.45))
                .animation(.easeInOut(duration: 0.2), value: saved)

            Spacer()

            Button {
                saveIdea()
            } label: {
                Text(saved ? "Done" : "Stop & Save")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .frame(height: 60)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
            }
            .buttonStyle(.plain)
            .disabled(saved)
            .padding(.horizontal, 32)

            Button {
                _ = recorder.stopRecording()
                dismiss()
            } label: {
                Text("Cancel")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .buttonStyle(.plain)
            .padding(.top, 14)
            .padding(.bottom, 52)
        }
    }

    // MARK: — No permission

    private var noPermissionView: some View {
        VStack(spacing: 20) {
            Image(systemName: "mic.slash")
                .font(.system(size: 40))
                .foregroundStyle(.white.opacity(0.4))
            Text("Microphone access needed")
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            } label: {
                Text("Open Settings")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 12)
                    .background(.white)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            Button { dismiss() } label: {
                Text("Cancel")
                    .font(.system(size: 14))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: — Logic

    private var durationLabel: String {
        let total = Int(recorder.duration)
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    private func checkPermissionAndStart() {
        micPermission = AVAudioApplication.shared.recordPermission
        switch micPermission {
        case .granted:
            startPulseAndRecord()
        case .undetermined:
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    self.micPermission = granted ? .granted : .denied
                    if granted { self.startPulseAndRecord() }
                }
            }
        case .denied:
            break
        @unknown default:
            break
        }
    }

    private func startPulseAndRecord() {
        pulse = true
        recorder.startRecording()
    }

    private func saveIdea() {
        guard !saved else { return }
        let filename = recorder.stopRecording()
        pulse = false

        let idea = IdeaItem()
        idea.audioFilename = filename
        context.insert(idea)

        UINotificationFeedbackGenerator().notificationOccurred(.success)
        saved = true
    }
}
