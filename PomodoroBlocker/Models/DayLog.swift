import Foundation
import SwiftData

// MARK: — DayLog — daily wellness snapshot
//
// Captures what actually matters for energy, mood, and performance:
// sleep, hydration, food quality, movement, stress, and reflection.

@Model
final class DayLog {

    // MARK: — Core
    var date:         Date    // stored as start-of-day midnight

    // MARK: — Sleep (previous night)
    var sleepHours:   Double  // 3.0–12.0  (0 = not logged)
    var sleepQuality: Int     // 1=restless  2=okay  3=refreshed

    // MARK: — Subjective state
    var overallMood:  Int     // 1–5  (1=terrible … 5=amazing)
    var energyLevel:  Int     // 1–5
    var stressLevel:  Int     // 1–5  (1=relaxed … 5=very stressed)

    // MARK: — Hydration
    var waterGlasses: Int     // 0–10+

    // MARK: — Food (per meal)
    var foodRating:        Int      // 1–5  (overall quality)
    var foodTypes:         [String] // midday / lunch  (FoodType rawValues)
    var morningFoodTypes:  [String] = []  // breakfast
    var eveningFoodTypes:  [String] = []  // dinner

    // MARK: — Movement & nature
    var activities:   [String] // see DayActivity enum
    var wentOutdoors: Bool

    // MARK: — Reflection
    var notes:        String

    // MARK: — Phase tracking (which check-in phases are completed)
    var morningChecked:  Bool     = false
    var middayChecked:   Bool     = false
    var eveningChecked:  Bool     = false
    var intentions:      [String] = []   // morning intentions (up to 3)

    init(
        date:         Date     = .now,
        sleepHours:   Double   = 0,
        sleepQuality: Int      = 2,
        overallMood:  Int      = 3,
        energyLevel:  Int      = 3,
        stressLevel:  Int      = 2,
        waterGlasses: Int      = 0,
        foodRating:   Int      = 3,
        foodTypes:    [String] = [],
        activities:   [String] = [],
        wentOutdoors: Bool     = false,
        notes:        String   = "",
        morningChecked: Bool   = false,
        middayChecked:  Bool   = false,
        eveningChecked: Bool   = false,
        intentions:    [String] = []
    ) {
        self.date            = Calendar.current.startOfDay(for: date)
        self.sleepHours      = sleepHours
        self.sleepQuality    = sleepQuality
        self.overallMood     = overallMood
        self.energyLevel     = energyLevel
        self.stressLevel     = stressLevel
        self.waterGlasses    = waterGlasses
        self.foodRating      = foodRating
        self.foodTypes       = foodTypes
        self.activities      = activities
        self.wentOutdoors    = wentOutdoors
        self.notes           = notes
        self.morningChecked  = morningChecked
        self.middayChecked   = middayChecked
        self.eveningChecked  = eveningChecked
        self.intentions      = intentions
    }
}

// MARK: — Display helpers

extension DayLog {
    var moodEmoji: String  { ["😞","😕","😐","🙂","😄"][clamp(overallMood-1, 0, 4)] }
    var moodLabel: String  { ["Rough","Low","Okay","Good","Great"][clamp(overallMood-1, 0, 4)] }
    var energyLabel: String { ["Drained","Low","Steady","High","Peak"][clamp(energyLevel-1, 0, 4)] }
    var stressLabel: String { ["Relaxed","Low","Moderate","High","Overwhelmed"][clamp(stressLevel-1, 0, 4)] }

    var sleepQualityLabel: String {
        switch sleepQuality { case 1: return "Restless"; case 3: return "Refreshed"; default: return "Okay" }
    }

    var isGoodDay: Bool { overallMood >= 4 && energyLevel >= 4 }

    private func clamp(_ v: Int, _ lo: Int, _ hi: Int) -> Int { max(lo, min(hi, v)) }
}

// MARK: — Food types

enum FoodType: String, CaseIterable {
    case vegetables  = "Vegetables"
    case protein     = "Protein"
    case fruit       = "Fruit"
    case wholeGrains = "Whole grains"
    case dairy       = "Dairy"
    case processed   = "Processed food"
    case sugar       = "Sugar / sweets"
    case alcohol     = "Alcohol"

    var icon: String {
        switch self {
        case .vegetables:  return "leaf.fill"
        case .protein:     return "fish.fill"
        case .fruit:       return "apple.logo"
        case .wholeGrains: return "horn.blast.fill"
        case .dairy:       return "drop.fill"
        case .processed:   return "bag.fill"
        case .sugar:       return "birthday.cake.fill"
        case .alcohol:     return "wineglass.fill"
        }
    }

    var color: String {
        switch self {
        case .vegetables:  return "82C91E"
        case .protein:     return "FF8C00"
        case .fruit:       return "E05C5C"
        case .wholeGrains: return "E8A838"
        case .dairy:       return "4A9EFF"
        case .processed:   return "9B9EC7"
        case .sugar:       return "E05C5C"
        case .alcohol:     return "9B9EC7"
        }
    }

    var examples: String {
        switch self {
        case .vegetables:  return "Salad, broccoli, carrots, spinach, cucumber, peppers"
        case .protein:     return "Chicken, fish, eggs, beef, beans, lentils, tofu, nuts"
        case .fruit:       return "Apple, banana, berries, orange, grapes, mango"
        case .wholeGrains: return "Oats, brown rice, whole wheat bread, quinoa, rye"
        case .dairy:       return "Milk, yogurt, cheese, butter, kefir, cream"
        case .processed:   return "Fast food, chips, ready meals, sausages, instant noodles"
        case .sugar:       return "Chocolate, candy, cake, cookies, soda, juice with sugar"
        case .alcohol:     return "Beer, wine, spirits, cocktails"
        }
    }

    // What this food does for brain & energy — educational insight
    var brainEffect: String {
        switch self {
        case .vegetables:
            return "Rich in magnesium, folate & antioxidants. Lowers cortisol, supports dopamine production and sustained mental clarity."
        case .protein:
            return "Provides tyrosine — the direct precursor to dopamine. Stabilises blood sugar and reduces hunger hormones for 4+ hours."
        case .fruit:
            return "Natural sugars with fibre digest slowly, giving steady glucose to the brain. Berries also boost BDNF — the brain's growth hormone."
        case .wholeGrains:
            return "Complex carbs release glucose gradually. The brain uses 20% of your total energy — steady fuel means steady focus."
        case .dairy:
            return "Contains tryptophan (precursor to serotonin) and calcium, which supports nerve signal transmission and mood regulation."
        case .processed:
            return "Spikes blood sugar fast, then crashes it — causing the energy dip and brain fog typically felt 1–2 hours after eating."
        case .sugar:
            return "Triggers a rapid dopamine hit followed by a drop. Repeated sugar spikes reduce dopamine receptor sensitivity over time."
        case .alcohol:
            return "Suppresses glutamate and boosts GABA — slowing the brain. Even small amounts reduce working memory and REM sleep quality."
        }
    }

    // Whether this food type is a "positive" choice
    var isHealthy: Bool {
        switch self {
        case .vegetables, .protein, .fruit, .wholeGrains, .dairy: return true
        case .processed, .sugar, .alcohol: return false
        }
    }
}

// MARK: — Activity catalogue

enum DayActivity: String, CaseIterable {
    case walk      = "Walk"
    case run       = "Run"
    case gym       = "Gym"
    case yoga      = "Yoga"
    case swim      = "Swim"
    case bike      = "Bike"
    case meditate  = "Meditate"
    case stretch   = "Stretch"
    case dance     = "Dance"
    case read      = "Read"
    case cook      = "Cook"
    case social    = "Social"
    case rest      = "Rest"
    case creative  = "Creative"
    case learning  = "Learning"

    var icon: String {
        switch self {
        case .walk:     return "figure.walk"
        case .run:      return "figure.run"
        case .gym:      return "dumbbell.fill"
        case .yoga:     return "figure.mind.and.body"
        case .swim:     return "figure.pool.swim"
        case .bike:     return "bicycle"
        case .meditate: return "sparkles"
        case .stretch:  return "figure.cooldown"
        case .dance:    return "music.note"
        case .read:     return "book.fill"
        case .cook:     return "fork.knife"
        case .social:   return "person.2.fill"
        case .rest:     return "moon.zzz.fill"
        case .creative: return "paintbrush.fill"
        case .learning: return "graduationcap.fill"
        }
    }

    var isPhysical: Bool {
        switch self {
        case .walk, .run, .gym, .yoga, .swim, .bike, .dance, .stretch: return true
        default: return false
        }
    }
}
