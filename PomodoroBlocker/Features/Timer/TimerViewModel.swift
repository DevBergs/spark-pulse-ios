import SwiftUI
import Combine
import AVFoundation
import WidgetKit

enum SessionType: String, CaseIterable {
    case work       = "work"
    case shortBreak = "short_break"
    case longBreak  = "long_break"

    var displayName: String {
        switch self {
        case .work:       return "WORK"
        case .shortBreak: return "SHORT BREAK"
        case .longBreak:  return "LONG BREAK"
        }
    }
    var defaultDuration: Int {
        switch self {
        case .work:       return 25 * 60
        case .shortBreak: return 5  * 60
        case .longBreak:  return 15 * 60
        }
    }
}

enum TimerState {
    case idle, running, paused, completed
}

@MainActor
final class TimerViewModel: ObservableObject {

    // MARK: — Timer state
    @Published var timerState:         TimerState  = .idle
    @Published var sessionType:        SessionType = .work
    @Published var timeRemaining:      Int         = 25 * 60
    @Published var totalDuration:      Int         = 25 * 60
    @Published var sessionCount:       Int         = 0
    @Published var totalSessionsToday: Int         = 0

    // MARK: — Settings
    @Published var workDuration:            Int = 25 * 60
    @Published var shortBreakDuration:      Int = 5  * 60
    @Published var longBreakDuration:       Int = 15 * 60
    @Published var sessionsBeforeLongBreak: Int = 4

    // MARK: — Active event
    @Published var activeEvent: Event? = nil

    // MARK: — Progress
    var progress: Double {
        guard totalDuration > 0 else { return 0 }
        return 1.0 - Double(timeRemaining) / Double(totalDuration)
    }

    var timeString: String {
        let m = timeRemaining / 60
        let s = timeRemaining % 60
        return String(format: "%02d:%02d", m, s)
    }

    var sessionBadge: String {
        "\(sessionType.displayName)  ·  \(sessionCount + 1)/\(sessionsBeforeLongBreak)"
    }

    // MARK: — Session save callback
    @Published var shouldAutoResume = false
    @Published var pendingSession:  PomodoroSession? = nil
    var onSessionSave: ((PomodoroSession) -> Void)?

    // MARK: — Private
    private var timerTask:   Task<Void, Never>?
    private var silentEngine: AVAudioEngine?
    private var silentPlayer: AVAudioPlayerNode?
    private var timerEndDate: Date?
    private let notificationService: NotificationService
    private let storeKitService:     StoreKitService
    private let gamificationService: GamificationService

    // MARK: — Debug helpers
    func simulateEnd() {
        #if DEBUG
        timeRemaining = 0
        sessionDidComplete()
        #endif
    }
    func simulatePause() {
        #if DEBUG
        if timerState == .running { pause() }
        #endif
    }

    init(
        notificationService: NotificationService,
        storeKitService:     StoreKitService,
        gamificationService: GamificationService
    ) {
        self.notificationService = notificationService
        self.storeKitService     = storeKitService
        self.gamificationService = gamificationService
        loadSettings()
        restoreStateIfNeeded()
        observeForeground()
        observeAudioInterruptions()
    }

    // MARK: — Controls

    func start() {
        guard timerState == .idle || timerState == .paused else { return }
        guard timeRemaining > 0 else { return }
        timerState   = .running
        timerEndDate = Date().addingTimeInterval(TimeInterval(timeRemaining))
        startSilentLoop()
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        notificationService.scheduleSessionEnd(
            in: timeRemaining,
            sessionType: sessionType,
            shortBreakDuration: shortBreakDuration / 60
        )
        saveBackgroundState()
        startCountdown()
    }

    func pause() {
        guard timerState == .running else { return }
        timerTask?.cancel()
        stopSilentLoop()
        timerState = .paused
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        notificationService.cancelPending()
        saveBackgroundState()
    }

    func resume() { start() }

    func endSession(interrupted: Bool = true) {
        timerTask?.cancel()
        stopSilentLoop()
        notificationService.cancelPending()
        pendingSession = nil
        resetToIdle()
    }

    func skipBreak() {
        timerTask?.cancel()
        notificationService.cancelPending()
        transitionToNext(forcedSkip: true)
    }

    func finalizeSession(quality: Int?) {
        guard let session = pendingSession else { return }
        session.quality = quality
        onSessionSave?(session)
        pendingSession = nil
        transitionToNext()   // always move to next state (idle break or idle work)
        if UserDefaults.standard.bool(forKey: "autoStartBreaks") {
            start()
        }
    }

    func transitionToNext(forcedSkip: Bool = false) {  // internal — called from view (skip break) and internally
        switch sessionType {
        case .work:
            let cycleComplete = !forcedSkip
                && totalSessionsToday > 0
                && sessionsBeforeLongBreak > 1
                && totalSessionsToday % sessionsBeforeLongBreak == 0
            sessionType = cycleComplete ? .longBreak : .shortBreak
        case .shortBreak, .longBreak:
            sessionType = .work
        }
        timeRemaining = currentDuration
        totalDuration = currentDuration
        timerState    = .idle
    }

    // MARK: — Private

    private func startCountdown() {
        timerTask?.cancel()
        timerTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 500_000_000)
                guard !Task.isCancelled, let end = timerEndDate else { break }
                let remaining = max(0, Int(end.timeIntervalSinceNow))
                timeRemaining = remaining
                if remaining == 0 { break }
            }
            if !Task.isCancelled { sessionDidComplete() }
        }
    }

    private func sessionDidComplete() {
        guard timerState == .running || timerState == .paused else { return }
        timerState = .completed
        UINotificationFeedbackGenerator().notificationOccurred(.success)
        playCompletionSound()

        if sessionType == .work {
            totalSessionsToday += 1
            sessionCount = (sessionCount + 1) % sessionsBeforeLongBreak

            let session = PomodoroSession(duration: totalDuration, sessionType: "work")
            session.completedAt    = Date()
            session.wasInterrupted = false
            session.event          = activeEvent
            pendingSession         = session

            let hour = Calendar.current.component(.hour, from: Date())
            gamificationService.onSessionCompleted(
                sessionsToday: totalSessionsToday,
                hour: hour,
                hasActiveProfile: false
            )
        }
        saveBackgroundState()
    }

    private var currentDuration: Int {
        switch sessionType {
        case .work:       return workDuration
        case .shortBreak: return shortBreakDuration
        case .longBreak:  return longBreakDuration
        }
    }

    private func resetToIdle() {
        timeRemaining = currentDuration
        totalDuration = currentDuration
        timerState    = .idle
        saveBackgroundState()
    }

    // MARK: — Silent audio loop (keeps timer running in background)

    private func startSilentLoop() {
        let engine = AVAudioEngine()
        let player = AVAudioPlayerNode()
        engine.attach(player)
        let format = engine.mainMixerNode.outputFormat(forBus: 0)
        engine.connect(player, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0.01
        let frameCount = AVAudioFrameCount(format.sampleRate)
        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
        buffer.frameLength = frameCount
        try? engine.start()
        player.scheduleBuffer(buffer, at: nil, options: .loops)
        player.play()
        silentEngine = engine
        silentPlayer = player
    }

    private func stopSilentLoop() {
        silentPlayer?.stop(); silentEngine?.stop()
        silentEngine = nil;   silentPlayer = nil
    }

    private func playCompletionSound() {
        stopSilentLoop()
        Task.detached {
            let engine = AVAudioEngine()
            let player = AVAudioPlayerNode()
            engine.attach(player)
            let format     = engine.mainMixerNode.outputFormat(forBus: 0)
            engine.connect(player, to: engine.mainMixerNode, format: format)
            let sampleRate = format.sampleRate
            let channels   = Int(format.channelCount)
            let frameCount = AVAudioFrameCount(sampleRate * 0.6)
            guard let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount) else { return }
            buffer.frameLength = frameCount
            for ch in 0..<channels {
                guard let data = buffer.floatChannelData?[ch] else { continue }
                for i in 0..<Int(frameCount) {
                    let t    = Double(i) / sampleRate
                    let fade = min(1.0, (Double(frameCount) - Double(i)) / (sampleRate * 0.12))
                    data[i]  = Float(sin(2 * .pi * 880.0 * t) * 0.55 * fade)
                }
            }
            try? engine.start()
            await withCheckedContinuation { (cont: CheckedContinuation<Void, Never>) in
                player.scheduleBuffer(buffer) { cont.resume() }
                player.play()
            }
            engine.stop()
        }
    }

    // MARK: — Background state

    private func saveBackgroundState() {
        let d = UserDefaults.standard
        if timerState == .running, let end = timerEndDate {
            d.set(end,  forKey: "timerEndDate")
            d.set(true, forKey: "timerWasRunning")
        } else {
            d.removeObject(forKey: "timerEndDate")
            d.set(false, forKey: "timerWasRunning")
        }
        // Widget sync
        let shared = UserDefaults(suiteName: "group.lv.devberg.sparkpulse") ?? d
        shared.set(timerState == .running,       forKey: "timerIsRunning")
        shared.set(timerState == .paused,        forKey: "timerIsPaused")
        shared.set(timeRemaining,                forKey: "currentTimerSeconds")
        shared.set(totalDuration,                forKey: "totalDuration")
        shared.set(sessionType.rawValue,         forKey: "sessionType")
        shared.set(totalSessionsToday,           forKey: "sessionsToday")
        if timerState == .running, let end = timerEndDate {
            shared.set(end, forKey: "timerEndDate")
        } else {
            shared.removeObject(forKey: "timerEndDate")
        }

        WidgetCenter.shared.reloadAllTimelines()
    }

    private func restoreStateIfNeeded() {
        let d = UserDefaults.standard
        guard let endDate = d.object(forKey: "timerEndDate") as? Date,
              d.bool(forKey: "timerWasRunning") else { return }
        let remaining = Int(endDate.timeIntervalSinceNow)
        if remaining > 0 {
            timeRemaining  = remaining
            timerState     = .idle
            shouldAutoResume = true
        } else {
            sessionDidComplete()
        }
    }

    private func observeForeground() {
        NotificationCenter.default.addObserver(
            forName: UIApplication.willEnterForegroundNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                guard self.timerState == .running, let end = self.timerEndDate else { return }
                let remaining = max(0, Int(end.timeIntervalSinceNow))
                if remaining == 0 {
                    self.timerTask?.cancel()
                    self.sessionDidComplete()
                } else {
                    self.timeRemaining = remaining
                    self.timerTask?.cancel()
                    self.startCountdown()
                }
            }
        }
    }

    private func observeAudioInterruptions() {
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.interruptionNotification,
            object: nil, queue: .main
        ) { [weak self] notification in
            guard let self,
                  let typeVal = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: typeVal) else { return }
            Task { @MainActor [weak self] in
                guard let self else { return }
                if type == .ended, self.timerState == .running {
                    self.stopSilentLoop()
                    try? AVAudioSession.sharedInstance().setActive(true)
                    self.startSilentLoop()
                }
            }
        }
        NotificationCenter.default.addObserver(
            forName: AVAudioSession.mediaServicesWereResetNotification,
            object: nil, queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self, self.timerState == .running else { return }
                self.stopSilentLoop()
                try? AVAudioSession.sharedInstance().setCategory(.playback, options: .mixWithOthers)
                try? AVAudioSession.sharedInstance().setActive(true)
                self.startSilentLoop()
            }
        }
    }

    // MARK: — Settings

    private func loadSettings() {
        let d = UserDefaults.standard
        workDuration            = d.integer(forKey: "workDuration").nonZeroOr(25 * 60)
        shortBreakDuration      = d.integer(forKey: "shortBreakDuration").nonZeroOr(5 * 60)
        longBreakDuration       = d.integer(forKey: "longBreakDuration").nonZeroOr(15 * 60)
        sessionsBeforeLongBreak = d.integer(forKey: "sessionsBeforeLongBreak").nonZeroOr(4)
        timeRemaining = workDuration
        totalDuration = workDuration
    }

    func saveSettings() {
        let d = UserDefaults.standard
        d.set(workDuration,            forKey: "workDuration")
        d.set(shortBreakDuration,      forKey: "shortBreakDuration")
        d.set(longBreakDuration,       forKey: "longBreakDuration")
        d.set(sessionsBeforeLongBreak, forKey: "sessionsBeforeLongBreak")
    }
}

private extension Int {
    func nonZeroOr(_ fallback: Int) -> Int { self == 0 ? fallback : self }
}
