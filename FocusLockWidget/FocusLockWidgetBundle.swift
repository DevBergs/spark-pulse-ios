//
//  FocusLockWidgetBundle.swift
//  FocusLockWidget
//
//  Created by Aivis Karlsbergs on 25/03/2026.
//

import WidgetKit
import SwiftUI

@main
struct FocusLockWidgetBundle: WidgetBundle {
    var body: some Widget {
        FocusLockWidget()
        FocusLockWidgetControl()
        IdeaCaptureWidget()
    }
}
