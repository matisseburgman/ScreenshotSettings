//
//  BetterScreenshotApp.swift
//  BetterScreenshot
//
//  Created by Matisse Burgman on 23/11/2025.
//

import SwiftUI

@main
struct BetterScreenshotApp: App {
    @StateObject private var screenshotMonitor = ScreenshotMonitor()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(screenshotMonitor)
        }
    }
}
