import Foundation

// MARK: — Motivational Quotes
// Dienas motivācija — Spark cilne + widget rīta skats.

struct MotivationQuotes {

    static let all: [String] = [
        "Get up. Move. Go attack it.",
        "It's not gonna happen in bed dreaming about it.",
        "Right now. Not in 5 minutes. Now.",
        "Nobody's coming. It's you. Let's go.",
        "The alarm was the last decision you had to make today.",
        "Stop waiting to feel ready. You never will. Do it anyway.",
        "Your bed is lying to you. Get out of it.",
        "Every second you wait, someone else is working.",
        "Do it again. No matter how hard it was.",
        "Again. Again. Again. That's the whole plan.",
        "You didn't come this far to only come this far.",
        "Fall down seven times. Get up eight.",
        "The man who gets up one more time always wins.",
        "Champions keep going when the tank is empty.",
        "Your excuses can't pay your bills.",
        "Pain is temporary. Quitting lasts forever.",
        "Stop advertising your struggle. Start attacking it.",
        "No one is responsible for your life. That's great news.",
        "Own it. Fix it. Move.",
        "Be phenomenal or be forgotten.",
        "You were built for this. Act like it.",
        "There's a warrior in you. Wake it up.",
        "You are not your worst day.",
        "Nobody else has your blueprint. Use it.",
        "You were designed for this moment.",
        "Discipline is just freedom you can trust.",
        "Hard now. Easy later. Soft now. Hard forever.",
        "Show me your habits. I'll show you your future.",
        "The work you do in private shows up in public.",
        "One hour of real work beats ten hours of thinking about it.",
        "When you have nothing left — that's showtime.",
        "Momentum starts with one rep, one page, one email. Go.",
        "Small moves, compounded daily, become unstoppable.",
        "Start before you're ready. Adjust while moving.",
        "Action is the antidote to everything.",
        "Pick one thing. Do it for 10 minutes. Start there.",
        "The task isn't hard. Starting is hard. You've started.",
        "Your brain needs motion to find focus. Move first.",
        "Don't think. Do. Think later.",
        "The resistance you feel is proof this matters. Push through.",
        "Ten minutes of actual work beats three hours of planning to work.",
        "Float like a butterfly. Sting like a bee. Go.",
        "Shake up your world today.",
        "Impossible is just an opinion.",
        "You didn't survive everything you've been through to play small.",
        "Your future self is watching. Show them something.",
        "The version of you that quits? That's not you.",
        "It's your time. It's your turn.",
        "Every day you don't start is a day you delay your destiny.",
        "Legacy is built rep by rep, day by day. Start the rep.",
    ]

    static var today: String {
        let day = Calendar.current.ordinality(of: .day, in: .era, for: Date()) ?? 0
        return all[day % all.count]
    }

    static func random(excluding current: String? = nil) -> String {
        let pool = all.filter { $0 != current }
        return pool.randomElement() ?? all[0]
    }
}
