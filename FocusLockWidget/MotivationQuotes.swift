import Foundation

// MARK: — Motivational Quotes
// Used by both widget and main app. One quote per day, seeded by date.

struct MotivationQuotes {

    static let all: [String] = [
        // Raw energy — get up NOW
        "Get up. Move. Go attack it.",
        "It's not gonna happen in bed dreaming about it.",
        "Right now. Not in 5 minutes. Now.",
        "Nobody's coming. It's you. Let's go.",
        "The alarm was the last decision you had to make today.",
        "Stop waiting to feel ready. You never will. Do it anyway.",
        "Your bed is lying to you. Get out of it.",
        "Every second you wait, someone else is working.",

        // Again and again
        "Do it again. No matter how hard it was.",
        "Again. Again. Again. That's the whole plan.",
        "You didn't come this far to only come this far.",
        "Fall down seven times. Get up eight.",
        "The man who gets up one more time always wins.",
        "Champions keep going when the tank is empty.",

        // No excuses
        "Your excuses can't pay your bills.",
        "Pain is temporary. Quitting lasts forever.",
        "Stop advertising your struggle. Start attacking it.",
        "No one is responsible for your life. That's great news.",
        "Own it. Fix it. Move.",

        // Identity
        "Be phenomenal or be forgotten.",
        "You were built for this. Act like it.",
        "There's a warrior in you. Wake it up.",
        "You are not your worst day.",
        "Nobody else has your blueprint. Use it.",
        "You were designed for this moment.",

        // Discipline = freedom
        "Discipline is just freedom you can trust.",
        "Hard now. Easy later. Soft now. Hard forever.",
        "Show me your habits. I'll show you your future.",
        "The work you do in private shows up in public.",
        "One hour of real work beats ten hours of thinking about it.",

        // Momentum
        "When you have nothing left — that's showtime.",
        "Momentum starts with one rep, one page, one email. Go.",
        "Small moves, compounded daily, become unstoppable.",
        "Start before you're ready. Adjust while moving.",
        "Action is the antidote to everything.",

        // ADHD-tuned
        "Pick one thing. Do it for 10 minutes. Start there.",
        "The task isn't hard. Starting is hard. You've started.",
        "Your brain needs motion to find focus. Move first.",
        "Don't think. Do. Think later.",
        "The resistance you feel is proof this matters. Push through.",
        "Ten minutes of actual work > three hours of planning to work.",

        // Ali energy
        "Float like a butterfly. Sting like a bee. Go.",
        "I am the greatest — and so are you when you show up.",
        "Shake up your world today.",
        "Impossible is just an opinion.",

        // Purpose
        "You didn't survive everything you've been through to play small.",
        "Your future self is watching. Show them something.",
        "The version of you that quits? That's not you.",
        "It's your time. It's your turn.",
        "Every day you don't start is a day you delay becoming who you can be.",
        "Legacy is built rep by rep, day by day. Start the rep.",
    ]

    /// Returns today's quote — same all day, changes at midnight.
    static var today: String {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return all[day % all.count]
    }

    /// Returns a random quote different from today's (for Spark refresh).
    static func random(excluding current: String? = nil) -> String {
        let pool = all.filter { $0 != current }
        return pool.randomElement() ?? all[0]
    }
}
