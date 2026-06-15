//
//  ScreenshotMonitor.swift
//  BetterScreenshot
//
//  Created by Matisse Burgman on 23/11/2025.
//

import Foundation
import AppKit
import Combine

@MainActor
class ScreenshotMonitor: ObservableObject {
    private var folderMonitor: DispatchSourceFileSystemObject?
    private var lastKnownFiles: Set<String> = []
    
    var onScreenshotTaken: (() -> Void)?
    
    private var monitoredPath: String {
        let defaults = UserDefaults(suiteName: "com.apple.screencapture")
        let location = defaults?.string(forKey: "location") ?? "~/Desktop"
        return NSString(string: location).expandingTildeInPath
    }
    
    func startMonitoring() {
        // Haal huidige bestanden op
        updateKnownFiles()
        
        let path = monitoredPath
        let fileDescriptor = open(path, O_EVTONLY)
        
        guard fileDescriptor != -1 else {
            print("Kon folder niet openen: \(path)")
            return
        }
        
        folderMonitor = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fileDescriptor,
            eventMask: .write,
            queue: .main
        )
        
        folderMonitor?.setEventHandler { [weak self] in
            Task { @MainActor in
                self?.checkForNewScreenshots()
            }
        }
        
        folderMonitor?.setCancelHandler {
            close(fileDescriptor)
        }
        
        folderMonitor?.resume()
    }
    
    func stopMonitoring() {
        folderMonitor?.cancel()
        folderMonitor = nil
    }
    
    private func updateKnownFiles() {
        let path = monitoredPath
        let fileManager = FileManager.default
        
        if let files = try? fileManager.contentsOfDirectory(atPath: path) {
            lastKnownFiles = Set(files)
        }
    }
    
    private func checkForNewScreenshots() {
        let path = monitoredPath
        let fileManager = FileManager.default
        
        guard let currentFiles = try? fileManager.contentsOfDirectory(atPath: path) else { return }
        
        let currentSet = Set(currentFiles)
        let newFiles = currentSet.subtracting(lastKnownFiles)
        
        // Check of er een nieuwe screenshot is (begint met "Screenshot" of "Schermafbeelding")
        for file in newFiles {
            if file.hasPrefix("Screenshot") || file.hasPrefix("Schermafbeelding") ||
               file.lowercased().contains("screen") {
                onScreenshotTaken?()
                break
            }
        }
        
        lastKnownFiles = currentSet
    }
}
