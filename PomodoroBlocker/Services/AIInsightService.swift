import Foundation

// MARK: — AIInsightService
//
// Calls Claude Haiku for three purposes:
//   1. insight(topic:fallback:)    — science-backed fact per topic, refreshed daily
//   2. ideaStarters(count:)        — "what could I do today?" prompts for Ideas tab
//   3. coachAdvice(analysis:)      — personalised daily routine from DayLog patterns
//
// All results cached per calendar day. Falls back silently to static content.

@MainActor
final class AIInsightService: ObservableObject {

    static let shared = AIInsightService()

    private var cache: [String: String] = [:]
    private init() { loadCache() }

    // MARK: — Cache helpers

    private var todayStamp: String {
        let f = ISO8601DateFormatter(); f.formatOptions = [.withFullDate]
        return f.string(from: Date())
    }

    private func cKey(_ ns: String, _ slug: String) -> String {
        "\(ns)_\(slug.lowercased().replacingOccurrences(of: " ", with: "_"))_\(todayStamp)"
    }

    private func loadCache() {
        guard let raw = UserDefaults.standard.dictionary(forKey: "ai_cache") as? [String: String] else { return }
        cache = raw.filter { $0.key.hasSuffix(todayStamp) }
    }

    private func saveCache() {
        UserDefaults.standard.set(cache, forKey: "ai_cache")
    }

    // MARK: — Public API

    /// Actionable "idea starter" prompts for the Ideas Inbox.
    func ideaStarters(count: Int = 4, moodContext: String? = nil) async -> [String] {
        let k = cKey("ideas", "\(count)_\(moodContext ?? "neutral")")
        if let c = cache[k] { return c.components(separatedBy: "||").filter { !$0.isEmpty } }
        let moodLine = moodContext.map { "User feels \($0) today." } ?? ""
        let prompt = """
        \(moodLine)
        Generate \(count) short creative "what could I do today?" idea starters. \
        Each: a concrete achievable micro-action, max 8 words. \
        Mix topics: creative, social, physical, learning, self-care. \
        Separate each with || only. No numbering, no intro, no emoji.
        """
        guard let r = await claude(prompt: prompt, maxTokens: 130) else { return [] }
        let list = r.components(separatedBy: "||").map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        cache[k] = list.joined(separator: "||"); saveCache()
        return list
    }

    /// Personalised daily routine from a rich 30-day wellness analysis.
    func coachAdvice(analysis: DayPatternAnalysis) async -> String? {
        let k = cKey("coach", "routine")
        if let c = cache[k] { return c }
        let prompt = buildCoachPrompt(analysis: analysis)
        guard let r = await claude(prompt: prompt, maxTokens: 280) else { return nil }
        cache[k] = r; saveCache()
        return r
    }

    // MARK: — Coach prompt

    private func buildCoachPrompt(analysis a: DayPatternAnalysis) -> String {
        var lines: [String] = []
        lines.append("You are a personal wellness coach with expertise in psychology, nutrition, and exercise science.")
        lines.append("Based on this person's last \(a.dayCount) days of tracked data:")
        lines.append("")
        lines.append("SLEEP")
        lines.append("• Average: \(String(format: "%.1f", a.avgSleep)) hrs/night")
        if a.avgSleepQuality > 0 {
            let ql = ["poor","fair","good"][min(2, a.avgSleepQuality - 1)]
            lines.append("• Quality: mostly \(ql)")
        }
        lines.append("")
        lines.append("MOOD & ENERGY")
        lines.append("• Average mood: \(String(format: "%.1f", a.avgMood))/5, energy: \(String(format: "%.1f", a.avgEnergy))/5")
        lines.append("• Average stress: \(String(format: "%.1f", a.avgStress))/5")
        if a.goodDaysCount > 0 {
            lines.append("• High-performance days (mood ≥ 4 + energy ≥ 4): \(a.goodDaysCount) of \(a.dayCount)")
        }
        lines.append("")
        lines.append("HYDRATION")
        lines.append("• Average water: \(String(format: "%.1f", a.avgWater)) glasses/day (recommended: ≥ 8)")
        lines.append("")
        lines.append("NUTRITION (frequency across all logged days)")
        for (food, pct) in a.foodFrequency.sorted(by: { $0.value > $1.value }) {
            lines.append("• \(food): \(pct)% of days")
        }
        if !a.unhealthyFoods.isEmpty {
            lines.append("• Frequent problematic choices: \(a.unhealthyFoods.joined(separator: ", "))")
        }
        lines.append("")
        lines.append("MOVEMENT")
        lines.append("• Days with physical activity: \(a.activeDays) of \(a.dayCount) (\(Int(Double(a.activeDays)/Double(a.dayCount)*100))%)")
        if a.wentOutdoorsDays > 0 {
            lines.append("• Days outdoors: \(a.wentOutdoorsDays)")
        }
        if !a.topActivities.isEmpty {
            lines.append("• Favourite activities: \(a.topActivities.joined(separator: ", "))")
        }
        if !a.bestDayActivities.isEmpty {
            lines.append("• Activities on best days: \(a.bestDayActivities.joined(separator: ", "))")
        }
        lines.append("")
        lines.append("CORRELATIONS OBSERVED")
        for corr in a.correlations { lines.append("• \(corr)") }
        lines.append("")
        lines.append("""
        Write a personalised daily routine recommendation using exactly 5 bullet points (• prefix). \
        Each point: one specific, actionable habit (max 18 words). \
        Reference THIS person's actual data — not generic advice. \
        Address their biggest gaps (sleep, water, movement, stress, food) in priority order. \
        Tone: warm, direct, like a coach who knows them well. \
        After the 5 bullets, write one encouraging sentence (max 20 words, no bullet).
        """)
        return lines.joined(separator: "\n")
    }

    // MARK: — Claude API

    private func claude(prompt: String, maxTokens: Int) async -> String? {
        guard let apiKey = Config.claudeAPIKey else { return nil }
        let url = URL(string: "https://api.anthropic.com/v1/messages")!
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "content-type")
        req.setValue(apiKey,             forHTTPHeaderField: "x-api-key")
        req.setValue("2023-06-01",       forHTTPHeaderField: "anthropic-version")
        req.httpBody = try? JSONSerialization.data(withJSONObject: [
            "model":      "claude-haiku-4-5-20251001",
            "max_tokens": maxTokens,
            "messages":   [["role": "user", "content": prompt]]
        ])
        guard let (data, resp) = try? await URLSession.shared.data(for: req),
              (resp as? HTTPURLResponse)?.statusCode == 200,
              let json  = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let text  = (json["content"] as? [[String: Any]])?.first?["text"] as? String
        else { return nil }
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: — DayPatternAnalysis

struct DayPatternAnalysis {
    let dayCount:          Int
    let avgMood:           Double
    let avgEnergy:         Double
    let avgStress:         Double
    let avgSleep:          Double
    let avgSleepQuality:   Int        // 1–3 average
    let avgWater:          Double
    let goodDaysCount:     Int        // mood ≥ 4 AND energy ≥ 4
    let activeDays:        Int        // days with ≥ 1 physical activity
    let wentOutdoorsDays:  Int
    let topActivities:     [String]   // most frequent overall
    let bestDayActivities: [String]   // activities on good days
    let foodFrequency:     [String: Int] // food type → % of days logged
    let unhealthyFoods:    [String]   // processed/sugar/alcohol when frequent
    let correlations:      [String]   // derived insight strings

    static func from(logs: [DayLog]) -> DayPatternAnalysis? {
        guard !logs.isEmpty else { return nil }
        let n = Double(logs.count)

        let avgMood    = logs.map { Double($0.overallMood) }.reduce(0, +) / n
        let avgEnergy  = logs.map { Double($0.energyLevel) }.reduce(0, +) / n
        let avgStress  = logs.map { Double($0.stressLevel) }.reduce(0, +) / n
        let avgSleep   = logs.map { $0.sleepHours }.reduce(0, +) / n
        let avgSleepQ  = Int((logs.map { Double($0.sleepQuality) }.reduce(0, +) / n).rounded())
        let avgWater   = logs.map { Double($0.waterGlasses) }.reduce(0, +) / n
        let goodDays   = logs.filter { $0.isGoodDay }
        let activeDays = logs.filter { $0.activities.contains(where: { DayActivity(rawValue: $0)?.isPhysical == true }) }.count
        let outdoors   = logs.filter { $0.wentOutdoors }.count

        // Activity frequency
        var actFreq: [String: Int] = [:]
        for log in logs { for a in log.activities { actFreq[a, default: 0] += 1 } }
        let top = actFreq.sorted { $0.value > $1.value }.prefix(5).map(\.key)

        var bestActFreq: [String: Int] = [:]
        for log in goodDays { for a in log.activities { bestActFreq[a, default: 0] += 1 } }
        let bestActs = bestActFreq.sorted { $0.value > $1.value }.prefix(4).map(\.key)

        // Food frequency (% of days)
        var foodFreq: [String: Int] = [:]
        for log in logs { for f in log.foodTypes { foodFreq[f, default: 0] += 1 } }
        let foodPct = Dictionary(uniqueKeysWithValues: foodFreq.map { ($0.key, Int(Double($0.value) / n * 100)) })

        // Flag unhealthy patterns
        let bad = ["Processed food", "Sugar / sweets", "Alcohol"]
        let unhealthy = bad.filter { (foodPct[$0] ?? 0) >= 40 }

        // Derive correlations
        var corr: [String] = []

        // Sleep vs mood
        let highSleepLogs = logs.filter { $0.sleepHours >= 7 }
        let lowSleepLogs  = logs.filter { $0.sleepHours < 7 }
        if highSleepLogs.count >= 3 && lowSleepLogs.count >= 3 {
            let moodHigh = highSleepLogs.map { Double($0.overallMood) }.reduce(0, +) / Double(highSleepLogs.count)
            let moodLow  = lowSleepLogs.map  { Double($0.overallMood) }.reduce(0, +) / Double(lowSleepLogs.count)
            if moodHigh - moodLow > 0.4 {
                corr.append(String(format: "Mood is %.1f pts higher on days with ≥ 7h sleep", moodHigh - moodLow))
            }
        }

        // Movement vs mood
        let physicalLogs = logs.filter { $0.activities.contains(where: { DayActivity(rawValue: $0)?.isPhysical == true }) }
        let sedentaryLogs = logs.filter { !$0.activities.contains(where: { DayActivity(rawValue: $0)?.isPhysical == true }) }
        if physicalLogs.count >= 3 && sedentaryLogs.count >= 3 {
            let moodA = physicalLogs.map { Double($0.overallMood) }.reduce(0, +) / Double(physicalLogs.count)
            let moodS = sedentaryLogs.map { Double($0.overallMood) }.reduce(0, +) / Double(sedentaryLogs.count)
            if moodA - moodS > 0.3 {
                corr.append(String(format: "Mood is %.1f pts higher on active days", moodA - moodS))
            }
        }

        // Water vs energy
        let hydrated   = logs.filter { $0.waterGlasses >= 6 }
        let dehydrated = logs.filter { $0.waterGlasses < 4 }
        if hydrated.count >= 3 && dehydrated.count >= 3 {
            let engH = hydrated.map   { Double($0.energyLevel) }.reduce(0, +) / Double(hydrated.count)
            let engD = dehydrated.map { Double($0.energyLevel) }.reduce(0, +) / Double(dehydrated.count)
            if engH - engD > 0.3 {
                corr.append(String(format: "Energy is %.1f pts higher on well-hydrated days (≥ 6 glasses)", engH - engD))
            }
        }

        // Stress vs sleep
        let highStress = logs.filter { $0.stressLevel >= 4 }
        if highStress.count >= 2 {
            let sleepHS = highStress.map { $0.sleepHours }.reduce(0, +) / Double(highStress.count)
            if avgSleep - sleepHS > 0.5 {
                corr.append(String(format: "High-stress days have %.1f fewer hours of sleep on average", avgSleep - sleepHS))
            }
        }

        // Outdoors vs mood
        if outdoors >= 3 && outdoors < logs.count {
            let outLogs = logs.filter { $0.wentOutdoors }
            let inLogs  = logs.filter { !$0.wentOutdoors }
            let moodOut = outLogs.map { Double($0.overallMood) }.reduce(0, +) / Double(outLogs.count)
            let moodIn  = inLogs.isEmpty ? 0 : inLogs.map { Double($0.overallMood) }.reduce(0, +) / Double(inLogs.count)
            if moodOut - moodIn > 0.3 {
                corr.append(String(format: "Mood is %.1f pts higher on days spent outdoors", moodOut - moodIn))
            }
        }

        return DayPatternAnalysis(
            dayCount:          logs.count,
            avgMood:           avgMood,
            avgEnergy:         avgEnergy,
            avgStress:         avgStress,
            avgSleep:          avgSleep,
            avgSleepQuality:   avgSleepQ,
            avgWater:          avgWater,
            goodDaysCount:     goodDays.count,
            activeDays:        activeDays,
            wentOutdoorsDays:  outdoors,
            topActivities:     Array(top),
            bestDayActivities: Array(bestActs),
            foodFrequency:     foodPct,
            unhealthyFoods:    unhealthy,
            correlations:      corr
        )
    }
}
