import AVFoundation
import Foundation

@MainActor
@Observable final class IdeaRecorder: NSObject {
    var isRecording = false
    var duration: TimeInterval = 0
    var savedFilename: String? = nil

    private var recorder: AVAudioRecorder?
    private var displayLink: CADisplayLink?
    private var startedAt: Date?

    func startRecording() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true, options: [])

        let filename = "idea_\(Int(Date().timeIntervalSince1970)).m4a"
        let url = documentsURL(for: filename)

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
        ]

        guard let rec = try? AVAudioRecorder(url: url, settings: settings) else { return }
        rec.delegate = self
        rec.record()

        recorder = rec
        savedFilename = filename
        startedAt = Date()
        isRecording = true

        displayLink = CADisplayLink(target: self, selector: #selector(tick))
        displayLink?.add(to: .main, forMode: .common)
    }

    /// Returns the saved filename (or nil if nothing recorded).
    func stopRecording() -> String? {
        displayLink?.invalidate()
        displayLink = nil
        recorder?.stop()
        recorder = nil
        isRecording = false

        try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
        try? AVAudioSession.sharedInstance().setActive(true)

        return savedFilename
    }

    @objc private func tick() {
        guard let start = startedAt else { return }
        duration = Date().timeIntervalSince(start)
    }

    private func documentsURL(for filename: String) -> URL {
        FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(filename)
    }
}

extension IdeaRecorder: AVAudioRecorderDelegate {
    nonisolated func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {}
}
