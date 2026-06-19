import SwiftUI

// MARK: — DailyInsight
//
// Static fact pool — 20 facts per topic × 10 topics = 200 total.
// Rotates by day-of-year so the user sees something new every day.
// To expand: add more entries to any topic array below.
// AI generation removed — no API key needed, works offline, zero cost.

struct DailyInsight {
    let icon:     String
    let category: String
    let color:    Color
    let headline: String
    let body:     String
}

// MARK: — Fact pools (20 per topic)

private enum FactPool {

    static let focus: [DailyInsight] = [
        DailyInsight(icon: "bolt.fill",          category: "Focus", color: Color(hex: "FF8C00"), headline: "Start with the hardest task", body: "Tackle your most demanding work first — willpower and concentration are highest in the first 90 minutes after waking."),
        DailyInsight(icon: "timer",              category: "Focus", color: Color(hex: "FF8C00"), headline: "Work in 25-minute bursts", body: "Short focused sessions consistently outperform long, distracted hours. Your brain needs a finish line."),
        DailyInsight(icon: "bell.slash.fill",    category: "Focus", color: Color(hex: "FF8C00"), headline: "Silence all notifications", body: "A single notification costs an average of 23 minutes of deep focus to recover from. Silence first, check later."),
        DailyInsight(icon: "eye.slash.fill",     category: "Focus", color: Color(hex: "FF8C00"), headline: "One tab. One task.", body: "Every open tab is a cognitive tax. Close what isn't relevant to right now."),
        DailyInsight(icon: "target",             category: "Focus", color: Color(hex: "FF8C00"), headline: "Define the next action", body: "Vague goals cause procrastination. Replace 'work on project' with 'write the intro paragraph'."),
        DailyInsight(icon: "hourglass",          category: "Focus", color: Color(hex: "FF8C00"), headline: "Time-box your tasks", body: "Assign a fixed time slot to each task. Work expands to fill available time — box it in."),
        DailyInsight(icon: "nosign",             category: "Focus", color: Color(hex: "FF8C00"), headline: "Say no to protect focus", body: "Every yes to something unimportant is a no to your real priorities."),
        DailyInsight(icon: "music.note.list",    category: "Focus", color: Color(hex: "FF8C00"), headline: "Use sound strategically", body: "Instrumental music or white noise can improve focus by masking unpredictable distractions."),
        DailyInsight(icon: "rectangle.stack",    category: "Focus", color: Color(hex: "FF8C00"), headline: "Batch similar tasks", body: "Context-switching burns mental energy. Group emails, calls, and admin into dedicated blocks."),
        DailyInsight(icon: "moon.stars.fill",    category: "Focus", color: Color(hex: "FF8C00"), headline: "Your peak window is 90 min", body: "Ultradian rhythms give you roughly 90 minutes of peak focus followed by a natural rest dip. Ride the wave."),
        DailyInsight(icon: "pencil.and.ruler",   category: "Focus", color: Color(hex: "FF8C00"), headline: "Plan tomorrow tonight", body: "Spending 10 minutes the night before saves 60 minutes of morning confusion."),
        DailyInsight(icon: "checkmark.square",   category: "Focus", color: Color(hex: "FF8C00"), headline: "The 2-minute rule", body: "If a task takes less than 2 minutes, do it immediately. Deferring small tasks costs more than doing them."),
        DailyInsight(icon: "arrow.down.circle",  category: "Focus", color: Color(hex: "FF8C00"), headline: "Reduce decision fatigue", body: "Routinize low-stakes decisions — meals, clothing, morning routine — to preserve mental energy for what matters."),
        DailyInsight(icon: "wifi.slash",         category: "Focus", color: Color(hex: "FF8C00"), headline: "Work offline when possible", body: "Disconnecting from the internet removes the single largest source of self-interruption."),
        DailyInsight(icon: "scope",              category: "Focus", color: Color(hex: "FF8C00"), headline: "Single-task, always", body: "Multitasking reduces efficiency by up to 40% and increases error rates. Pick one thing."),
        DailyInsight(icon: "hand.raised.fill",   category: "Focus", color: Color(hex: "FF8C00"), headline: "Block distracting sites", body: "Willpower alone isn't enough. Use app blockers during deep work — remove the option, not just the temptation."),
        DailyInsight(icon: "sunrise.fill",       category: "Focus", color: Color(hex: "FF8C00"), headline: "Protect your morning", body: "The first 60 minutes set the tone for the whole day. Guard them fiercely — no social media, no news."),
        DailyInsight(icon: "deskclock",          category: "Focus", color: Color(hex: "FF8C00"), headline: "End sessions with a shutdown ritual", body: "A clear end to your workday (review, close tabs, write tomorrow's first task) prevents mental carry-over."),
        DailyInsight(icon: "bolt.horizontal",    category: "Focus", color: Color(hex: "FF8C00"), headline: "ADHD tip: body doubling", body: "Working in the presence of another person — even on video — dramatically increases focus and task completion."),
        DailyInsight(icon: "sparkle",            category: "Focus", color: Color(hex: "FF8C00"), headline: "Reward completion, not effort", body: "Your brain is motivated by closure. Break tasks small enough that you feel the win of finishing often."),
    ]

    static let movement: [DailyInsight] = [
        DailyInsight(icon: "figure.walk",         category: "Movement", color: Color(hex: "82C91E"), headline: "Walk 10 minutes now", body: "A short walk raises dopamine and serotonin. It clears mental fog faster than caffeine and without the crash."),
        DailyInsight(icon: "figure.run",          category: "Movement", color: Color(hex: "82C91E"), headline: "Exercise = natural Ritalin", body: "30 minutes of aerobic exercise raises dopamine, serotonin, and norepinephrine — the same neurotransmitters targeted by ADHD medication."),
        DailyInsight(icon: "figure.cooldown",     category: "Movement", color: Color(hex: "82C91E"), headline: "Stretch between sessions", body: "30 seconds of shoulder rolls and neck stretches after each focus block resets your posture and nervous system."),
        DailyInsight(icon: "figure.stand",        category: "Movement", color: Color(hex: "82C91E"), headline: "Stand up every 45 minutes", body: "Sitting for more than 45 minutes reduces blood flow to the brain and drops alertness. Set a timer."),
        DailyInsight(icon: "figure.strengthtraining.traditional", category: "Movement", color: Color(hex: "82C91E"), headline: "Strength training lifts mood", body: "Resistance training 2× per week reduces anxiety by 20% and improves sleep quality independently of cardio."),
        DailyInsight(icon: "figure.yoga",         category: "Movement", color: Color(hex: "82C91E"), headline: "Yoga lowers cortisol", body: "Even a single 20-minute yoga session measurably reduces cortisol and activates the parasympathetic nervous system."),
        DailyInsight(icon: "figure.mind.and.body", category: "Movement", color: Color(hex: "82C91E"), headline: "Movement is medicine", body: "Physical inactivity is linked to higher rates of depression, anxiety, and cognitive decline than most dietary risks combined."),
        DailyInsight(icon: "bicycle",             category: "Movement", color: Color(hex: "82C91E"), headline: "Bike instead of drive", body: "Active commuting adds movement naturally — no gym time required. The best exercise is the one you actually do."),
        DailyInsight(icon: "figure.dance",        category: "Movement", color: Color(hex: "82C91E"), headline: "Dance for 5 minutes", body: "Dancing combines movement, rhythm, and emotion. It's one of the fastest ways to shift a negative mood state."),
        DailyInsight(icon: "bolt.fill",           category: "Movement", color: Color(hex: "82C91E"), headline: "Exercise before a hard task", body: "A 10-minute brisk walk before cognitively demanding work improves performance, creativity, and sustained attention."),
        DailyInsight(icon: "figure.pool.swim",    category: "Movement", color: Color(hex: "82C91E"), headline: "Swimming is total recovery", body: "Swimming engages every muscle group and has the lowest injury rate of any exercise. It's also deeply calming."),
        DailyInsight(icon: "arrow.up.and.down",   category: "Movement", color: Color(hex: "82C91E"), headline: "Take the stairs", body: "Small movement habits accumulate. People who take the stairs daily have measurably better cardiovascular health."),
        DailyInsight(icon: "figure.outdoor.cycle", category: "Movement", color: Color(hex: "82C91E"), headline: "Morning movement sets tone", body: "People who exercise in the morning are more consistent long-term — fewer competing priorities can interrupt it."),
        DailyInsight(icon: "lungs.fill",          category: "Movement", color: Color(hex: "82C91E"), headline: "Deep breathing is movement too", body: "Diaphragmatic breathing exercises the core, massages internal organs, and activates the vagus nerve."),
        DailyInsight(icon: "hand.thumbsup",       category: "Movement", color: Color(hex: "82C91E"), headline: "Any movement beats none", body: "The research is clear: even 5 minutes of movement is vastly better than zero. Perfectionism is the enemy here."),
        DailyInsight(icon: "map.fill",            category: "Movement", color: Color(hex: "82C91E"), headline: "Walking meetings work", body: "Walking side-by-side reduces social tension and stimulates lateral thinking — great for creative problem-solving."),
        DailyInsight(icon: "flame.fill",          category: "Movement", color: Color(hex: "82C91E"), headline: "Move when restless", body: "Restlessness and agitation are your body's request for movement, not a flaw. Honour it."),
        DailyInsight(icon: "figure.rolling",      category: "Movement", color: Color(hex: "82C91E"), headline: "Foam roll your tension", body: "5 minutes of foam rolling reduces muscle tension and lowers perceived stress as effectively as a short massage."),
        DailyInsight(icon: "waveform.path.ecg",   category: "Movement", color: Color(hex: "82C91E"), headline: "Exercise builds brain volume", body: "Regular aerobic exercise increases the size of the hippocampus — the brain's memory and learning centre."),
        DailyInsight(icon: "person.2.fill",       category: "Movement", color: Color(hex: "82C91E"), headline: "Find a movement buddy", body: "Social accountability doubles exercise consistency. A partner who expects you raises your completion rate significantly."),
    ]

    static let hydration: [DailyInsight] = [
        DailyInsight(icon: "drop.fill",           category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Drink water now", body: "Even mild dehydration (1–2% body weight) reduces concentration, increases fatigue, and causes headaches."),
        DailyInsight(icon: "sunrise",             category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Start with a full glass", body: "You lose around 0.5L of water overnight. Drinking 400ml on waking kickstarts metabolism and clears mental fog."),
        DailyInsight(icon: "number.circle",       category: "Hydration", color: Color(hex: "4A9EFF"), headline: "8 glasses is the baseline", body: "The commonly cited 8 glasses (2L) is a reasonable minimum for most adults at rest. More if you exercise."),
        DailyInsight(icon: "thermometer.sun",     category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Hot days need more water", body: "In warm weather or during physical activity, fluid needs can double. Thirst is a lagging indicator — drink ahead."),
        DailyInsight(icon: "brain.head.profile",  category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Water improves cognition", body: "Studies show that drinking water immediately before a cognitive test improves reaction time and memory recall."),
        DailyInsight(icon: "cup.and.saucer",      category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Coffee counts, partly", body: "Caffeinated drinks do contribute to hydration, but their diuretic effect means you need additional plain water too."),
        DailyInsight(icon: "chart.bar.fill",      category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Hydration affects mood", body: "Research links chronic mild dehydration to higher rates of anxiety, irritability, and tension — independent of caffeine."),
        DailyInsight(icon: "bolt.heart",          category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Water before meals aids digestion", body: "Drinking 250ml 30 minutes before eating improves digestion, reduces overeating, and stabilises blood sugar."),
        DailyInsight(icon: "timer",               category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Set hourly water reminders", body: "Most people forget to drink until thirsty. Automated reminders are more effective than willpower alone."),
        DailyInsight(icon: "drop.degreesign",     category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Check your urine colour", body: "Pale yellow means well-hydrated. Dark yellow means you need water now. Clear means you may be over-hydrating."),
        DailyInsight(icon: "sportscourt",         category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Hydrate before exercise", body: "Being even 1% dehydrated before a workout reduces strength by up to 10% and endurance by significantly more."),
        DailyInsight(icon: "face.smiling",        category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Skin and energy both benefit", body: "Proper hydration improves skin elasticity, reduces fatigue, and supports kidney function all at once."),
        DailyInsight(icon: "takeoutbag.and.cup.and.straw", category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Keep a bottle on your desk", body: "Visible water leads to drinking more water. Out of sight, out of mind applies to good habits too."),
        DailyInsight(icon: "leaf",                category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Herbal teas count", body: "Caffeine-free herbal teas are fully hydrating and can add anti-inflammatory and calming benefits."),
        DailyInsight(icon: "waveform",            category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Dehydration mimics hunger", body: "When you feel a mid-afternoon snack craving, drink a glass of water first — it's often thirst, not hunger."),
        DailyInsight(icon: "bed.double",          category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Hydrate before sleep", body: "A small glass of water 30 minutes before bed reduces the risk of nocturnal leg cramps and midnight waking."),
        DailyInsight(icon: "snowflake",           category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Cold climates dry you out", body: "Heated indoor air in winter is extremely dry. Cold weather suppresses thirst — you still need the same water."),
        DailyInsight(icon: "bandage",             category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Headaches are often dehydration", body: "Before reaching for painkillers, drink 500ml of water and wait 20 minutes. It resolves most tension headaches."),
        DailyInsight(icon: "figure.run",          category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Electrolytes after sweating", body: "After heavy exercise, plain water alone isn't enough — add a pinch of salt or an electrolyte drink to rebalance."),
        DailyInsight(icon: "clock.fill",          category: "Hydration", color: Color(hex: "4A9EFF"), headline: "Spread intake through the day", body: "Drinking large amounts at once overwhelms kidneys. Small sips throughout the day absorb far more effectively."),
    ]

    static let nutrition: [DailyInsight] = [
        DailyInsight(icon: "fork.knife",          category: "Nutrition", color: Color(hex: "E8A838"), headline: "Eat a real breakfast", body: "A protein-rich breakfast stabilises blood sugar and dopamine — the foundation of focus and stable mood all morning."),
        DailyInsight(icon: "leaf.fill",           category: "Nutrition", color: Color(hex: "E8A838"), headline: "Vegetables at every meal", body: "Aiming for 5+ servings of vegetables daily reduces inflammation, improves gut bacteria, and lifts baseline mood."),
        DailyInsight(icon: "fish.fill",           category: "Nutrition", color: Color(hex: "E8A838"), headline: "Omega-3 for brain health", body: "Fatty fish (salmon, sardines, mackerel) provide EPA and DHA — essential for dopamine signalling and ADHD symptom management."),
        DailyInsight(icon: "cup.and.saucer.fill", category: "Nutrition", color: Color(hex: "E8A838"), headline: "Caffeine: cut off at 14:00", body: "Caffeine has a 5–7 hour half-life. An afternoon coffee at 14:00 still has 50% of its stimulant effect at 19:00 bedtime."),
        DailyInsight(icon: "chart.bar.xaxis",     category: "Nutrition", color: Color(hex: "E8A838"), headline: "Blood sugar drives mood", body: "Sharp sugar spikes followed by crashes cause irritability, anxiety, and difficulty concentrating — independent of any diagnosis."),
        DailyInsight(icon: "brain",               category: "Nutrition", color: Color(hex: "E8A838"), headline: "Protein builds neurotransmitters", body: "Dopamine and serotonin are made from amino acids found in protein. Low protein intake directly impairs focus and mood."),
        DailyInsight(icon: "clock.arrow.circlepath", category: "Nutrition", color: Color(hex: "E8A838"), headline: "Eat on a regular schedule", body: "Irregular meal timing disrupts circadian rhythms, increases cortisol, and makes blood sugar harder to regulate."),
        DailyInsight(icon: "flame.fill",          category: "Nutrition", color: Color(hex: "E8A838"), headline: "Don't skip lunch", body: "Skipping meals raises cortisol, depletes glycogen, and tanks afternoon focus. Hunger isn't productive."),
        DailyInsight(icon: "bag.fill",            category: "Nutrition", color: Color(hex: "E8A838"), headline: "Processed food clouds thinking", body: "Ultra-processed foods are linked to 44% higher risk of depression and measurable reductions in working memory."),
        DailyInsight(icon: "birthday.cake",       category: "Nutrition", color: Color(hex: "E8A838"), headline: "Sugar: the mood thief", body: "High sugar intake suppresses BDNF — the brain's growth hormone — impairing memory consolidation and emotional regulation."),
        DailyInsight(icon: "staroflife",          category: "Nutrition", color: Color(hex: "E8A838"), headline: "Magnesium reduces anxiety", body: "Many people are deficient in magnesium. Dark chocolate, nuts, seeds, and leafy greens are top dietary sources."),
        DailyInsight(icon: "moon.fill",           category: "Nutrition", color: Color(hex: "E8A838"), headline: "Avoid heavy meals at night", body: "Eating large meals within 3 hours of sleep disrupts REM cycles and raises body temperature, worsening sleep quality."),
        DailyInsight(icon: "bacteria",            category: "Nutrition", color: Color(hex: "E8A838"), headline: "Gut health = brain health", body: "90% of serotonin is produced in the gut. Fermented foods (yoghurt, kefir, kimchi) directly support mood and focus."),
        DailyInsight(icon: "circle.grid.2x2",     category: "Nutrition", color: Color(hex: "E8A838"), headline: "Colour your plate", body: "A visually diverse plate of whole foods signals nutritional variety. Eat the rainbow as a simple practical rule."),
        DailyInsight(icon: "clock",               category: "Nutrition", color: Color(hex: "E8A838"), headline: "Slow down when eating", body: "Eating quickly overrides satiety signals. Slowing down reduces caloric intake, improves digestion, and lowers stress."),
        DailyInsight(icon: "drop",                category: "Nutrition", color: Color(hex: "E8A838"), headline: "Iron deficiency fakes ADHD", body: "Low iron is linked to poor attention, brain fog, and fatigue — symptoms nearly identical to ADHD. Get levels checked."),
        DailyInsight(icon: "sun.min",             category: "Nutrition", color: Color(hex: "E8A838"), headline: "Zinc supports dopamine", body: "Zinc is a cofactor in dopamine synthesis. Pumpkin seeds, beef, and legumes are excellent sources."),
        DailyInsight(icon: "waveform.path",       category: "Nutrition", color: Color(hex: "E8A838"), headline: "Meal prep removes friction", body: "Healthy eating fails most often at the decision point. Preparing food in advance removes willpower from the equation."),
        DailyInsight(icon: "hand.thumbsup.fill",  category: "Nutrition", color: Color(hex: "E8A838"), headline: "80/20 not perfection", body: "Consistent good-enough nutrition beats sporadic perfection. Small, sustainable improvements compound over months."),
        DailyInsight(icon: "figure.stand.line.dotline.figure.stand", category: "Nutrition", color: Color(hex: "E8A838"), headline: "Eat with others when possible", body: "Shared meals are associated with better nutritional choices, greater satisfaction, and stronger social bonds."),
    ]

    static let mind: [DailyInsight] = [
        DailyInsight(icon: "sparkles",            category: "Mind", color: Color(hex: "A855F7"), headline: "Breathe: 4 in, 6 out", body: "Extended exhales activate the parasympathetic nervous system. Five cycles of 4-count inhale, 6-count exhale calms anxiety in under 2 minutes."),
        DailyInsight(icon: "sun.max.fill",        category: "Mind", color: Color(hex: "A855F7"), headline: "Morning light resets your clock", body: "10 minutes of natural light within 30 minutes of waking sets your circadian rhythm, lifts cortisol healthily, and improves nighttime sleep."),
        DailyInsight(icon: "brain.head.profile",  category: "Mind", color: Color(hex: "A855F7"), headline: "Name your emotions", body: "Research shows that labelling an emotion — 'I notice I feel anxious' — reduces its intensity immediately. It's called affect labelling."),
        DailyInsight(icon: "hand.raised",         category: "Mind", color: Color(hex: "A855F7"), headline: "Pause before reacting", body: "A 10-second pause between stimulus and response is enough to prevent most regrettable reactions. Breathe first."),
        DailyInsight(icon: "arrow.counterclockwise", category: "Mind", color: Color(hex: "A855F7"), headline: "Rumination is optional", body: "The same thought on repeat isn't solving anything. Interrupt loops with physical movement, writing, or deliberate distraction."),
        DailyInsight(icon: "checkmark.seal",      category: "Mind", color: Color(hex: "A855F7"), headline: "Progress > perfection", body: "The perfectionism trap prevents starting. A done imperfect version creates more than a perfect version never begun."),
        DailyInsight(icon: "person.fill.checkmark", category: "Mind", color: Color(hex: "A855F7"), headline: "Self-compassion is not weakness", body: "Treating yourself with the same kindness you'd offer a friend under pressure improves resilience and long-term performance."),
        DailyInsight(icon: "eye",                 category: "Mind", color: Color(hex: "A855F7"), headline: "Observe your thoughts", body: "You are not your thoughts — you are the one observing them. Creating that gap is the foundation of emotional regulation."),
        DailyInsight(icon: "bolt.shield",         category: "Mind", color: Color(hex: "A855F7"), headline: "Protect your attention", body: "Your attention is your most valuable resource. Anything that hijacks it — feeds, notifications, drama — has a cost."),
        DailyInsight(icon: "face.smiling",        category: "Mind", color: Color(hex: "A855F7"), headline: "Gratitude rewires the brain", body: "Writing 3 specific things you're grateful for daily measurably increases baseline happiness within 3 weeks."),
        DailyInsight(icon: "arrow.up.heart",      category: "Mind", color: Color(hex: "A855F7"), headline: "Dopamine from completion", body: "Your brain releases dopamine when you finish tasks, not when you start them. Build more endpoints into your day."),
        DailyInsight(icon: "cloud.rain",          category: "Mind", color: Color(hex: "A855F7"), headline: "Bad moods pass", body: "All emotional states are temporary. 'This feeling will pass' is scientifically accurate and measurably reduces suffering."),
        DailyInsight(icon: "theatermasks",        category: "Mind", color: Color(hex: "A855F7"), headline: "ADHD isn't a character flaw", body: "ADHD is a dopamine regulation difference — not laziness, not lack of care. Understanding this changes how you relate to yourself."),
        DailyInsight(icon: "chart.line.uptrend.xyaxis", category: "Mind", color: Color(hex: "A855F7"), headline: "Small wins compound", body: "Identity is built by action, not intention. Each small completed task reinforces the self-image: 'I'm someone who follows through.'"),
        DailyInsight(icon: "arrow.left.and.right.square", category: "Mind", color: Color(hex: "A855F7"), headline: "Stress is information", body: "Stress points to something that matters. Acknowledge it, identify what it's telling you, then act or accept — don't just endure it."),
        DailyInsight(icon: "minus.circle",        category: "Mind", color: Color(hex: "A855F7"), headline: "Reduce mental clutter", body: "Unfinished tasks occupy working memory. Capture them in a trusted system so your brain can let go and focus."),
        DailyInsight(icon: "questionmark.circle", category: "Mind", color: Color(hex: "A855F7"), headline: "Curiosity over judgment", body: "Approaching yourself and your patterns with curiosity rather than criticism creates the conditions for real change."),
        DailyInsight(icon: "waveform",            category: "Mind", color: Color(hex: "A855F7"), headline: "Your nervous system needs breaks", body: "Chronic activation of the stress response — even low-grade — exhausts the system. Rest is not a luxury, it's maintenance."),
        DailyInsight(icon: "person.circle",       category: "Mind", color: Color(hex: "A855F7"), headline: "You are the project", body: "Self-improvement isn't vanity — it's the highest leverage work you can do. A better you creates better outcomes everywhere."),
        DailyInsight(icon: "star.fill",           category: "Mind", color: Color(hex: "A855F7"), headline: "One good decision today", body: "You don't need a perfect day. One deliberate, aligned decision sets a positive trajectory for everything else."),
    ]

    static let rest: [DailyInsight] = [
        DailyInsight(icon: "moon.fill",           category: "Rest", color: Color(hex: "9B9EC7"), headline: "Protect your wind-down hour", body: "The hour before bed shapes your sleep quality more than any other factor. Lower light, lower stimulation."),
        DailyInsight(icon: "zzz",                 category: "Rest", color: Color(hex: "9B9EC7"), headline: "Same wake time every day", body: "A consistent wake time anchors your circadian rhythm more powerfully than any sleep supplement."),
        DailyInsight(icon: "moon.zzz.fill",       category: "Rest", color: Color(hex: "9B9EC7"), headline: "20-minute nap = big reset", body: "A 20-minute nap (set an alarm) restores alertness and performance without sleep inertia or disrupting nighttime sleep."),
        DailyInsight(icon: "iphone.slash",        category: "Rest", color: Color(hex: "9B9EC7"), headline: "Phone out of the bedroom", body: "The bedroom phone increases sleep latency and reduces total sleep duration — even when you don't consciously use it."),
        DailyInsight(icon: "thermometer.snowflake", category: "Rest", color: Color(hex: "9B9EC7"), headline: "Cool room = better sleep", body: "Core body temperature must drop 1–2°C to initiate and maintain deep sleep. Aim for 17–19°C in the bedroom."),
        DailyInsight(icon: "lightbulb.slash",     category: "Rest", color: Color(hex: "9B9EC7"), headline: "Dim lights after sunset", body: "Bright overhead lights in the evening suppress melatonin production by up to 50%, delaying sleep onset."),
        DailyInsight(icon: "bed.double.fill",     category: "Rest", color: Color(hex: "9B9EC7"), headline: "7–9 hours is not negotiable", body: "Chronic short sleep (under 6 hours) impairs judgment, memory, immune function, and emotional regulation — even if you feel adapted."),
        DailyInsight(icon: "cup.and.saucer",      category: "Rest", color: Color(hex: "9B9EC7"), headline: "No caffeine after 14:00", body: "Caffeine blocks adenosine — the chemical that makes you sleepy. Its effects persist for 5–7 hours after consumption."),
        DailyInsight(icon: "figure.mind.and.body", category: "Rest", color: Color(hex: "9B9EC7"), headline: "Relaxation is a skill", body: "The ability to fully relax must be practised deliberately. Progressive muscle relaxation and deep breathing rewire the nervous system."),
        DailyInsight(icon: "cloud.fill",          category: "Rest", color: Color(hex: "9B9EC7"), headline: "Sleep debt is real", body: "You cannot fully recover lost sleep with one long night. Consistent short sleep accumulates cognitive debt that takes weeks to repay."),
        DailyInsight(icon: "music.note",          category: "Rest", color: Color(hex: "9B9EC7"), headline: "White noise masks disruptions", body: "Continuous white or pink noise prevents partial awakenings caused by environmental sounds, improving sleep continuity."),
        DailyInsight(icon: "sun.dust",            category: "Rest", color: Color(hex: "9B9EC7"), headline: "Morning light anchors sleep", body: "Bright light exposure in the morning shifts your sleep window earlier — the single most effective treatment for delayed sleep phase."),
        DailyInsight(icon: "alcohol",             category: "Rest", color: Color(hex: "9B9EC7"), headline: "Alcohol ruins sleep architecture", body: "Alcohol may help you fall asleep but destroys REM sleep and causes early waking, leaving you less restored than no sleep aid."),
        DailyInsight(icon: "arrow.triangle.2.circlepath", category: "Rest", color: Color(hex: "9B9EC7"), headline: "Sleep cycles last 90 minutes", body: "Waking at the end of a 90-minute cycle leaves you feeling more refreshed. Use a sleep calculator to time your alarm."),
        DailyInsight(icon: "pencil",              category: "Rest", color: Color(hex: "9B9EC7"), headline: "Write worries down before bed", body: "Spending 5 minutes writing tomorrow's to-do list or current worries before bed reduces pre-sleep anxiety significantly."),
        DailyInsight(icon: "fork.knife",          category: "Rest", color: Color(hex: "9B9EC7"), headline: "No heavy meals within 3 hours", body: "Digestion raises core temperature and disrupts the body's natural cooling process needed to enter deep sleep."),
        DailyInsight(icon: "figure.cooldown",     category: "Rest", color: Color(hex: "9B9EC7"), headline: "Gentle stretching signals sleep", body: "A 10-minute gentle stretch routine before bed activates the parasympathetic system and signals the body to prepare for sleep."),
        DailyInsight(icon: "brain.head.profile",  category: "Rest", color: Color(hex: "9B9EC7"), headline: "Sleep consolidates learning", body: "During sleep, the brain replays and stores the day's learning. Studying before sleep — not cramming before exams — is the optimal approach."),
        DailyInsight(icon: "sparkles",            category: "Rest", color: Color(hex: "9B9EC7"), headline: "Rest ≠ sleep", body: "Deliberate rest — quiet sitting, daydreaming, slow breathing — also restores cognitive resources. You don't have to be productive every moment."),
        DailyInsight(icon: "checkmark.shield",    category: "Rest", color: Color(hex: "9B9EC7"), headline: "Sleep is the best performance drug", body: "No supplement, biohack, or routine improves performance as reliably and dramatically as consistent, sufficient sleep."),
    ]

    static let social: [DailyInsight] = [
        DailyInsight(icon: "person.2.fill",       category: "Social", color: Color(hex: "E05C5C"), headline: "Reach out to one person today", body: "A short, genuine message to someone you care about boosts oxytocin in both people. Connection is a mood regulator."),
        DailyInsight(icon: "phone.fill",          category: "Social", color: Color(hex: "E05C5C"), headline: "A call beats a text", body: "Voice calls create stronger bonds and reduce loneliness more effectively than messaging — even brief ones."),
        DailyInsight(icon: "heart.fill",          category: "Social", color: Color(hex: "E05C5C"), headline: "Loneliness is a health risk", body: "Chronic loneliness has the same health impact as smoking 15 cigarettes daily. Human connection is not optional."),
        DailyInsight(icon: "face.smiling.fill",   category: "Social", color: Color(hex: "E05C5C"), headline: "Kindness loops back", body: "Acts of kindness increase the helper's wellbeing as much as the recipient's. Generosity is self-care."),
        DailyInsight(icon: "ear.fill",            category: "Social", color: Color(hex: "E05C5C"), headline: "Listen more than you speak", body: "People feel deeply valued when truly listened to. Full presence — no phone — is the rarest and most powerful gift."),
        DailyInsight(icon: "person.crop.circle.badge.plus", category: "Social", color: Color(hex: "E05C5C"), headline: "Invest in 3–5 close relationships", body: "Research consistently shows that depth of relationships matters more than breadth. A few deep connections outperform many shallow ones."),
        DailyInsight(icon: "hand.wave",           category: "Social", color: Color(hex: "E05C5C"), headline: "Greet people by name", body: "Using someone's name activates reward areas in their brain. It's a small act with a disproportionate effect on connection."),
        DailyInsight(icon: "bubble.left.and.bubble.right", category: "Social", color: Color(hex: "E05C5C"), headline: "Conflict is not failure", body: "Navigating disagreement well deepens relationships. Avoiding all conflict is a form of emotional distance, not safety."),
        DailyInsight(icon: "figure.2.arms.open",  category: "Social", color: Color(hex: "E05C5C"), headline: "Ask for help", body: "Asking for help is a signal of trust, not weakness. Most people want to help — they're just waiting to be asked."),
        DailyInsight(icon: "star.bubble",         category: "Social", color: Color(hex: "E05C5C"), headline: "Express appreciation directly", body: "Telling someone specifically what you value about them takes 30 seconds and creates a lasting positive memory for both."),
        DailyInsight(icon: "exclamationmark.bubble", category: "Social", color: Color(hex: "E05C5C"), headline: "Set clear boundaries kindly", body: "Healthy relationships require honest limits. Boundaries communicated with warmth are respected more than those enforced with resentment."),
        DailyInsight(icon: "mappin.and.ellipse",  category: "Social", color: Color(hex: "E05C5C"), headline: "In-person beats digital", body: "Face-to-face interaction activates more neurological systems — mirror neurons, touch, micro-expressions — than any screen-based alternative."),
        DailyInsight(icon: "figure.socialdance",  category: "Social", color: Color(hex: "E05C5C"), headline: "Shared experiences bond", body: "Doing activities together — not just talking — builds stronger, more durable social bonds than conversation alone."),
        DailyInsight(icon: "person.3.fill",       category: "Social", color: Color(hex: "E05C5C"), headline: "Community anchors identity", body: "Belonging to a group with shared values and purpose is one of the strongest predictors of long-term life satisfaction."),
        DailyInsight(icon: "checkmark.message",   category: "Social", color: Color(hex: "E05C5C"), headline: "ADHD: explain, don't hide", body: "Explaining your ADHD traits to close people reduces friction, increases support, and removes the exhausting burden of masking."),
        DailyInsight(icon: "tortoise.fill",       category: "Social", color: Color(hex: "E05C5C"), headline: "Quality time requires presence", body: "Being physically present while mentally elsewhere isn't connection. Put the phone down and engage fully — even for 15 minutes."),
        DailyInsight(icon: "arrow.2.squarepath",  category: "Social", color: Color(hex: "E05C5C"), headline: "Reciprocity sustains relationships", body: "Healthy relationships have a natural give-and-take over time. Consistently one-sided relationships — in either direction — drain both parties."),
        DailyInsight(icon: "bolt.heart.fill",     category: "Social", color: Color(hex: "E05C5C"), headline: "Laughter is bonding", body: "Shared laughter synchronises brain waves between people and is one of the fastest ways to build trust and warmth."),
        DailyInsight(icon: "person.fill.questionmark", category: "Social", color: Color(hex: "E05C5C"), headline: "Check in, not just in crisis", body: "The most durable social bonds are maintained through regular small contacts — not only in difficult moments."),
        DailyInsight(icon: "network",             category: "Social", color: Color(hex: "E05C5C"), headline: "Weak ties matter too", body: "Acquaintances and peripheral contacts are strong sources of new opportunities, ideas, and mood lifts — don't only maintain close friends."),
    ]

    static let learning: [DailyInsight] = [
        DailyInsight(icon: "book.fill",           category: "Learning", color: Color(hex: "6B9BD2"), headline: "Read 15 minutes daily", body: "Consistent daily reading compounds faster than any course. 15 minutes per day equals 20+ books per year."),
        DailyInsight(icon: "arrow.triangle.2.circlepath", category: "Learning", color: Color(hex: "6B9BD2"), headline: "Teach to learn", body: "The best way to consolidate knowledge is to explain it to someone else. Teaching exposes every gap in understanding."),
        DailyInsight(icon: "pencil",              category: "Learning", color: Color(hex: "6B9BD2"), headline: "Take notes by hand", body: "Handwriting notes engages deeper cognitive processing than typing. You understand and remember more even though you write less."),
        DailyInsight(icon: "clock.arrow.circlepath", category: "Learning", color: Color(hex: "6B9BD2"), headline: "Spaced repetition works", body: "Reviewing material at increasing intervals (1 day, 3 days, 7 days) dramatically improves long-term retention with less total study time."),
        DailyInsight(icon: "questionmark.circle.fill", category: "Learning", color: Color(hex: "6B9BD2"), headline: "Test yourself, don't just re-read", body: "Re-reading creates familiarity, not memory. Self-testing (flashcards, writing from memory) creates durable neural connections."),
        DailyInsight(icon: "brain",               category: "Learning", color: Color(hex: "6B9BD2"), headline: "Sleep after learning", body: "The brain consolidates new memories during sleep. Learning something important right before bed improves retention significantly."),
        DailyInsight(icon: "figure.walk.motion",  category: "Learning", color: Color(hex: "6B9BD2"), headline: "Move before studying", body: "A 10-minute walk before a study session increases focus and information retention by priming BDNF — the brain's growth hormone."),
        DailyInsight(icon: "chart.line.uptrend.xyaxis", category: "Learning", color: Color(hex: "6B9BD2"), headline: "Compound knowledge daily", body: "Learning 1% more each day creates a 37× improvement over a year. Consistency matters more than intensity."),
        DailyInsight(icon: "lightbulb.fill",      category: "Learning", color: Color(hex: "6B9BD2"), headline: "Embrace being a beginner", body: "The discomfort of not knowing is the feeling of your brain growing. Staying in the discomfort longer produces faster mastery."),
        DailyInsight(icon: "puzzlepiece.fill",    category: "Learning", color: Color(hex: "6B9BD2"), headline: "Connect new to known", body: "New information anchors itself to existing knowledge. Deliberately linking new concepts to things you already understand accelerates learning."),
        DailyInsight(icon: "speaker.wave.2",      category: "Learning", color: Color(hex: "6B9BD2"), headline: "Podcasts and audiobooks count", body: "Learning during commutes, walks, and household tasks converts dead time into compound knowledge — without adding hours to your day."),
        DailyInsight(icon: "person.2.fill",       category: "Learning", color: Color(hex: "6B9BD2"), headline: "Learn in public", body: "Writing or talking about what you're learning accelerates the process and often creates unexpected connections and feedback."),
        DailyInsight(icon: "speedometer",         category: "Learning", color: Color(hex: "6B9BD2"), headline: "Focus on fundamentals first", body: "Strong fundamentals in any field provide leverage for everything else. Resisting shortcuts early pays compounding dividends later."),
        DailyInsight(icon: "checklist",           category: "Learning", color: Color(hex: "6B9BD2"), headline: "Break it into micro-lessons", body: "ADHD-friendly learning: 10–15 minute chunks with clear breaks work better than marathon study sessions."),
        DailyInsight(icon: "magnifyingglass",     category: "Learning", color: Color(hex: "6B9BD2"), headline: "Curiosity is the engine", body: "Following genuine curiosity produces deeper learning than following a prescribed curriculum. Curiosity triggers intrinsic motivation."),
        DailyInsight(icon: "arrow.up.circle",     category: "Learning", color: Color(hex: "6B9BD2"), headline: "Skill over information", body: "In the information age, knowing is less valuable than being able to do. Prioritise applied practice over passive consumption."),
        DailyInsight(icon: "doc.fill",            category: "Learning", color: Color(hex: "6B9BD2"), headline: "Document what you learn", body: "Keeping a personal knowledge base — notes, summaries, ideas — creates a searchable second brain that compounds over years."),
        DailyInsight(icon: "repeat",              category: "Learning", color: Color(hex: "6B9BD2"), headline: "Repetition builds fluency", body: "Repetition isn't boring — it's myelination. The more times you perform a skill, the faster and more automatic it becomes."),
        DailyInsight(icon: "wand.and.stars",      category: "Learning", color: Color(hex: "6B9BD2"), headline: "Growth mindset is trainable", body: "Believing abilities are developable — not fixed — measurably increases effort, persistence, and achievement over time."),
        DailyInsight(icon: "target",              category: "Learning", color: Color(hex: "6B9BD2"), headline: "Deliberate practice beats repetition", body: "Mindless repetition creates habits. Deliberate practice — focused on the edge of your ability with feedback — creates mastery."),
    ]

    static let reflect: [DailyInsight] = [
        DailyInsight(icon: "pencil",              category: "Reflect", color: Color(hex: "F06595"), headline: "Write 3 intentions for today", body: "People who write daily goals are 42% more likely to achieve them. Specificity matters: not 'work harder' but 'finish the intro by 11:00'."),
        DailyInsight(icon: "checkmark.circle.fill", category: "Reflect", color: Color(hex: "F06595"), headline: "Review your day each evening", body: "A 5-minute daily review builds self-awareness faster than years of unreflective experience. Ask: what went well, what would I change?"),
        DailyInsight(icon: "arrow.clockwise",     category: "Reflect", color: Color(hex: "F06595"), headline: "Mistakes are data, not verdicts", body: "Every mistake contains information about how to do better. Treating them as data rather than character judgments changes everything."),
        DailyInsight(icon: "calendar",            category: "Reflect", color: Color(hex: "F06595"), headline: "Weekly review = clarity", body: "A 15-minute weekly review of what happened, what you learned, and what you're carrying forward prevents drift and builds momentum."),
        DailyInsight(icon: "quote.bubble",        category: "Reflect", color: Color(hex: "F06595"), headline: "Your story shapes your reality", body: "The narrative you tell yourself about your life — capable or incapable, lucky or unlucky — determines your behaviour far more than facts do."),
        DailyInsight(icon: "chart.bar.fill",      category: "Reflect", color: Color(hex: "F06595"), headline: "Track to improve", body: "You can't improve what you don't measure. Tracking mood, energy, and habits creates the feedback loop that drives change."),
        DailyInsight(icon: "heart.text.square",   category: "Reflect", color: Color(hex: "F06595"), headline: "Gratitude journalling works", body: "Writing 3 specific things you're grateful for daily reshapes neural pathways associated with positive affect within 4 weeks."),
        DailyInsight(icon: "person.fill.viewfinder", category: "Reflect", color: Color(hex: "F06595"), headline: "Know your triggers", body: "Understanding what triggers your distraction, irritability, or avoidance gives you a choice. Ignorance locks you in automatic responses."),
        DailyInsight(icon: "arrow.up.and.down.and.sparkles", category: "Reflect", color: Color(hex: "F06595"), headline: "Who are you becoming?", body: "Every day you are either reinforcing or breaking patterns. Reflection asks: does today's version of me move toward the person I want to be?"),
        DailyInsight(icon: "lightbulb",           category: "Reflect", color: Color(hex: "F06595"), headline: "Capture realisations immediately", body: "Insights are fragile. Write them down within minutes or they are lost. Even a single sentence preserves a thought that may change your direction."),
        DailyInsight(icon: "minus.plus.batteryblock", category: "Reflect", color: Color(hex: "F06595"), headline: "What drained vs energised you?", body: "Noticing which activities and interactions increase or decrease your energy is essential data for designing a life that sustains you."),
        DailyInsight(icon: "scope",               category: "Reflect", color: Color(hex: "F06595"), headline: "Clarify your values", body: "Decisions become easier when you know your core values. Most anxiety and indecision comes from not knowing what you actually stand for."),
        DailyInsight(icon: "chart.line.uptrend.xyaxis", category: "Reflect", color: Color(hex: "F06595"), headline: "Celebrate small wins", body: "Progress recognition isn't vanity — it's motivation fuel. Acknowledging small wins reinforces the identity and behaviour that drives them."),
        DailyInsight(icon: "map",                 category: "Reflect", color: Color(hex: "F06595"), headline: "Long-term thinking changes decisions", body: "Asking 'how will I feel about this in 10 years?' filters out most impulsive decisions and regrets before they happen."),
        DailyInsight(icon: "exclamationmark.triangle", category: "Reflect", color: Color(hex: "F06595"), headline: "Identify your one big blocker", body: "Most stagnation has one root cause. Reflection reveals it. Solving the real problem beats optimising around it."),
        DailyInsight(icon: "person.and.arrow.left.and.arrow.right", category: "Reflect", color: Color(hex: "F06595"), headline: "Compare to yourself, not others", body: "Measuring progress against yesterday's version of yourself creates motivation. Measuring against others creates anxiety and distortion."),
        DailyInsight(icon: "sun.horizon",         category: "Reflect", color: Color(hex: "F06595"), headline: "Morning pages clear the mind", body: "Writing 1–2 pages of uncensored thoughts first thing in the morning clears mental clutter and reveals what's actually on your mind."),
        DailyInsight(icon: "bubble.left.fill",    category: "Reflect", color: Color(hex: "F06595"), headline: "Ask better questions", body: "'Why can't I do this?' closes the mind. 'What would help me do this?' opens it. The question you ask determines the answer you get."),
        DailyInsight(icon: "slider.horizontal.3", category: "Reflect", color: Color(hex: "F06595"), headline: "Adjust, don't abandon", body: "When a plan isn't working, the first response should be to adapt it — not scrap it. Most good plans just need calibration, not replacement."),
        DailyInsight(icon: "checkmark.shield.fill", category: "Reflect", color: Color(hex: "F06595"), headline: "You are not your symptoms", body: "ADHD, anxiety, or low mood are things you experience — not who you are. Separating identity from symptoms gives you agency."),
    ]

    static let nature: [DailyInsight] = [
        DailyInsight(icon: "leaf.fill",           category: "Nature", color: Color(hex: "2D9E60"), headline: "5 minutes outside lowers cortisol", body: "Even brief exposure to natural environments measurably reduces salivary cortisol and activates the parasympathetic system."),
        DailyInsight(icon: "sun.max.fill",        category: "Nature", color: Color(hex: "2D9E60"), headline: "Sunlight produces serotonin", body: "Bright daylight triggers serotonin synthesis in the brain. 20 minutes of outdoor light daily is the simplest mood intervention available."),
        DailyInsight(icon: "tree.fill",           category: "Nature", color: Color(hex: "2D9E60"), headline: "Forests reduce anxiety", body: "'Forest bathing' (slow walking in trees) reduces anxiety, blood pressure, and inflammatory markers — effects lasting up to 7 days."),
        DailyInsight(icon: "cloud.sun.fill",      category: "Nature", color: Color(hex: "2D9E60"), headline: "Fractals calm the brain", body: "The repeated patterns in nature (leaves, clouds, waves) reduce stress responses in the brain. Even looking at nature images helps."),
        DailyInsight(icon: "figure.walk",         category: "Nature", color: Color(hex: "2D9E60"), headline: "Walk on uneven ground", body: "Walking on natural surfaces — grass, gravel, trail — activates more proprioceptive pathways and produces greater wellbeing than pavement."),
        DailyInsight(icon: "wind",                category: "Nature", color: Color(hex: "2D9E60"), headline: "Fresh air improves cognition", body: "Indoor air is often 2–5× more polluted than outdoor air. Regular ventilation and outdoor time measurably improve focus and memory."),
        DailyInsight(icon: "bird.fill",           category: "Nature", color: Color(hex: "2D9E60"), headline: "Birdsong reduces mental fatigue", body: "Listening to natural soundscapes — birds, water, wind — reduces mental fatigue and restores directed attention more quickly than silence."),
        DailyInsight(icon: "drop.fill",           category: "Nature", color: Color(hex: "2D9E60"), headline: "Water environments amplify calm", body: "Being near bodies of water — coast, lake, river — produces measurably greater wellbeing than other natural environments."),
        DailyInsight(icon: "moon.stars",          category: "Nature", color: Color(hex: "2D9E60"), headline: "Darkness at night is natural", body: "Humans evolved with darkness. Sleeping in a dark room improves melatonin, sleep quality, and metabolic health."),
        DailyInsight(icon: "hands.sparkles",      category: "Nature", color: Color(hex: "2D9E60"), headline: "Grounding reduces inflammation", body: "Direct skin contact with the ground (barefoot walking on grass or soil) has been shown to reduce inflammatory markers and improve sleep."),
        DailyInsight(icon: "mountain.2.fill",     category: "Nature", color: Color(hex: "2D9E60"), headline: "Awe expands perspective", body: "Experiences of awe — vast landscapes, clear night sky — measurably reduce self-focused thinking and increase generosity and calm."),
        DailyInsight(icon: "humidity.fill",       category: "Nature", color: Color(hex: "2D9E60"), headline: "Seasons affect mood", body: "Shorter daylight in autumn and winter reduces serotonin and melatonin rhythms. Light therapy, outdoor exposure, and vitamin D all help."),
        DailyInsight(icon: "figure.outdoor.cycle", category: "Nature", color: Color(hex: "2D9E60"), headline: "Green exercise multiplies benefits", body: "Exercise done outdoors in green spaces produces significantly greater mood improvements than the same exercise performed indoors."),
        DailyInsight(icon: "camera.macro",        category: "Nature", color: Color(hex: "2D9E60"), headline: "Notice small things", body: "Mindful observation of nature — a flower, an insect, a cloud — trains attention and shifts the nervous system toward rest-and-digest."),
        DailyInsight(icon: "sparkles",            category: "Nature", color: Color(hex: "2D9E60"), headline: "Gardens reduce stress", body: "Gardening lowers cortisol and raises serotonin. Even tending to a small plant on a desk has measurable effects on mood."),
        DailyInsight(icon: "tropicalstorm",       category: "Nature", color: Color(hex: "2D9E60"), headline: "Rain sounds are restorative", body: "Rain and water sounds mask irregular noise patterns and create a natural white noise effect that supports concentration and sleep."),
        DailyInsight(icon: "figure.hiking",       category: "Nature", color: Color(hex: "2D9E60"), headline: "Hiking resets the stress system", body: "A 90-minute nature walk reduces activity in the prefrontal cortex area linked to repetitive negative thinking — the rumination circuit."),
        DailyInsight(icon: "pawprint.fill",       category: "Nature", color: Color(hex: "2D9E60"), headline: "Animals lower blood pressure", body: "Interacting with animals — petting a dog or cat — reduces cortisol and blood pressure within minutes, regardless of mood."),
        DailyInsight(icon: "calendar.badge.checkmark", category: "Nature", color: Color(hex: "2D9E60"), headline: "Nature deficit is cumulative", body: "People who spend less than 2 hours per week in nature show persistently higher stress, lower mood, and reduced immune function."),
        DailyInsight(icon: "arrow.triangle.branch", category: "Nature", color: Color(hex: "2D9E60"), headline: "Unplugged time is restorative", body: "Even 10 minutes outdoors without a screen switches the nervous system from reactive to restorative — a reset unavailable on any device."),
    ]

    // All topics combined
    static let all: [DailyInsight] =
        focus + movement + hydration + nutrition + mind + rest + social + learning + reflect + nature
}

// MARK: — DailyInsight selection

extension DailyInsight {
    /// Returns 2 insights per day, rotating through the full pool by day-of-year.
    /// Different topics guaranteed for the two cards.
    static func todaySelection() -> [DailyInsight] {
        let all = FactPool.all
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        let n   = all.count
        let i1  = (day - 1) % n
        // Offset by ~half the pool to guarantee a different topic
        let i2  = (i1 + n / 2) % n
        let a   = all[i1]
        let b   = all[i2]
        // Extra guard: if same category somehow, shift by 1
        if a.category == b.category {
            return [a, all[(i2 + 1) % n]]
        }
        return [a, b]
    }
}

// MARK: — InsightCardView

struct InsightCardView: View {
    let insight: DailyInsight

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: insight.icon)
                .font(.system(size: 18))
                .foregroundStyle(insight.color)
                .frame(width: 42, height: 42)
                .background(insight.color.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(insight.category.uppercased())
                    .font(.system(size: 8, weight: .bold))
                    .tracking(1.2)
                    .foregroundStyle(insight.color.opacity(0.8))

                Text(insight.headline)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.dsOnBackground)

                Text(insight.body)
                    .font(.system(size: 12))
                    .foregroundStyle(Color.dsOnSurfaceVariant.opacity(0.55))
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer()
        }
        .padding(14)
        .background(Color.dsSurfaceLow, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(Color.dsOutlineVariant.opacity(0.12), lineWidth: 1)
        )
    }
}

// MARK: — ShimmerLine (kept for potential future use)

struct ShimmerLine: View {
    let width: CGFloat
    let color:  Color

    var body: some View {
        RoundedRectangle(cornerRadius: 4)
            .fill(color)
            .frame(width: width, height: 10)
    }
}
