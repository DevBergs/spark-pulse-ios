import Foundation
import SwiftUI

/// Centrālais dependency injection konteiners
@MainActor
final class AppEnvironment: ObservableObject {
    let timerViewModel:      TimerViewModel
    let notificationService: NotificationService
    let storeKitService:     StoreKitService
    let gamificationService: GamificationService
    let profile:             UserProfileService = .shared

    // Cloud services (singletons — shared across the app)
    let authService = AuthService.shared
    let cloudSync   = CloudSyncManager.shared

    @Published var selectedTab:          Int        = 0
    @Published var infoConfig:           InfoConfig? = nil
    @Published var activeMood:           MoodState? = nil
    @Published var notificationsEnabled: Bool       = true
    @Published var scrollToWater:        Bool       = false
    @Published var scrollToActivations:  Bool       = false
    @Published var openCalendarTab:      Bool       = false
    @Published var showUpgradePrompt:    Bool       = false

    init() {
        let notif  = NotificationService()
        let store  = StoreKitService()
        let gam    = GamificationService()

        self.notificationService = notif
        self.storeKitService     = store
        self.gamificationService = gam
        self.timerViewModel      = TimerViewModel(
            notificationService: notif,
            storeKitService:     store,
            gamificationService: gam
        )
    }
}
