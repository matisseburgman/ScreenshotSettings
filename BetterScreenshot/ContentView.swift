import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            ScreenshotTab()
                .tabItem {
                    Label("Screenshot", systemImage: "camera")
                }
            FinderTab()
                .tabItem {
                    Label("Finder", systemImage: "folder")
                }
        }
        .frame(width: 500, height: 520)
    }
}

// MARK: - Screenshot Tab

struct ScreenshotTab: View {
    @State private var thumbnailTimeout: Double = 5
    @State private var locationPath = "~/Desktop"
    @State private var statusMessage = ""

    var body: some View {
        VStack(spacing: 24) {
            HStack {
                if !statusMessage.isEmpty {
                    Text(statusMessage)
                        .font(.caption)
                        .foregroundColor(.green)
                        .padding(.top, 8)
                } else {
                    Text("Click Apply to save changes ✨")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.top, 8)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Preview duration:")
                        .frame(width: 140, alignment: .leading)
                    Slider(value: $thumbnailTimeout, in: 2...30, step: 1)
                    Text("\(Int(thumbnailTimeout))s")
                        .frame(width: 40)
                    Button("Apply") {
                        setThumbnailTimeout(Int(thumbnailTimeout))
                    }
                    .buttonStyle(.borderedProminent)
                }
            }

            Divider()

            VStack(alignment: .leading, spacing: 12) {
                Text("Save location:")
                    .frame(maxWidth: .infinity, alignment: .leading)
                HStack {
                    Text(locationPath)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Spacer()
                    Button("Choose...") {
                        chooseFolder()
                    }
                }
            }

            Divider()
                .padding(.vertical, 8)

            VStack(alignment: .leading, spacing: 16) {
                Text("Keyboard Shortcuts")
                    .font(.title2)
                    .bold()

                VStack(spacing: 12) {
                    ShortcutRow(keys: "⌘ ⇧ 3", description: "Capture entire screen")
                    ShortcutRow(keys: "⌘ ⇧ 4", description: "Capture selected area")
                    ShortcutRow(keys: "⌘ ⇧ 5", description: "Screenshot options")
                    ShortcutRow(keys: "⌘ ⇧ 4 + Space", description: "Capture window")
                }
            }

            Spacer()
        }
        .padding(32)
        .onAppear {
            loadCurrentSettings()
        }
    }

    func loadCurrentSettings() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        task.arguments = ["read", "com.apple.screencaptureui", "thumbnailExpiration"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
           let value = Double(output) {
            thumbnailTimeout = value
        }

        let locationTask = Process()
        locationTask.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        locationTask.arguments = ["read", "com.apple.screencapture", "location"]
        let locationPipe = Pipe()
        locationTask.standardOutput = locationPipe
        try? locationTask.run()
        locationTask.waitUntilExit()
        let locData = locationPipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: locData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !output.isEmpty {
            locationPath = output
        }
    }

    func runCommand(_ command: String, args: [String]) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: command)
        task.arguments = args
        try? task.run()
        task.waitUntilExit()
    }

    func setThumbnailTimeout(_ seconds: Int) {
        runCommand("/usr/bin/defaults", args: [
            "write", "com.apple.screencaptureui", "thumbnailExpiration", "-float", "\(seconds)"
        ])
        runCommand("/usr/bin/killall", args: ["-9", "screencaptureui"])
        statusMessage = "Preview duration updated to \(seconds)s ✓"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { statusMessage = "" }
    }

    func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url {
            locationPath = url.path
            runCommand("/usr/bin/defaults", args: ["write", "com.apple.screencapture", "location", url.path])
            runCommand("/usr/bin/killall", args: ["SystemUIServer"])
            statusMessage = "Save location updated ✓"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) { statusMessage = "" }
        }
    }
}

// MARK: - Finder Tab

struct FinderViewStyle: Identifiable {
    let id: String        // defaults value
    let label: String
    let icon: String      // SF Symbol
}

struct FinderTab: View {
    @State private var currentStyle: String = ""
    @State private var statusMessage = ""

    private let styles: [FinderViewStyle] = [
        FinderViewStyle(id: "icnv", label: "Icon",    icon: "square.grid.2x2"),
        FinderViewStyle(id: "Nlsv", label: "List",    icon: "list.bullet"),
        FinderViewStyle(id: "clmv", label: "Column",  icon: "rectangle.split.3x1"),
        FinderViewStyle(id: "glyv", label: "Gallery", icon: "rectangle.grid.1x2"),
    ]

    var body: some View {
        VStack(spacing: 32) {
            VStack(spacing: 8) {
                Text("Finder View")
                    .font(.title2)
                    .bold()
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Set the default view style for all Finder windows.")
                    .font(.callout)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            HStack(spacing: 16) {
                ForEach(styles) { style in
                    Button(action: { applyStyle(style) }) {
                        VStack(spacing: 10) {
                            Image(systemName: style.icon)
                                .font(.system(size: 28))
                                .foregroundColor(currentStyle == style.id ? .white : .accentColor)
                            Text(style.label)
                                .font(.callout)
                                .foregroundColor(currentStyle == style.id ? .white : .primary)
                        }
                        .frame(width: 88, height: 80)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(currentStyle == style.id ? Color.accentColor : Color.gray.opacity(0.12))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(currentStyle == style.id ? Color.accentColor : Color.clear, lineWidth: 2)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            if !statusMessage.isEmpty {
                Text(statusMessage)
                    .font(.caption)
                    .foregroundColor(.green)
            }

            Spacer()
        }
        .padding(32)
        .onAppear { loadCurrentStyle() }
    }

    func loadCurrentStyle() {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        task.arguments = ["read", "com.apple.finder", "FXPreferredViewStyle"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        task.waitUntilExit()
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: data, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines), !output.isEmpty {
            currentStyle = output
        }
    }

    func applyStyle(_ style: FinderViewStyle) {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
        task.arguments = ["write", "com.apple.finder", "FXPreferredViewStyle", "-string", style.id]
        try? task.run()
        task.waitUntilExit()

        // Herstart Finder om wijzigingen toe te passen
        let kill = Process()
        kill.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        kill.arguments = ["Finder"]
        try? kill.run()
        kill.waitUntilExit()

        currentStyle = style.id
        statusMessage = "\(style.label) view ingesteld voor alle Finder vensters ✓"
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { statusMessage = "" }
    }
}

// MARK: - Shortcut Row Component

struct ShortcutRow: View {
    let keys: String
    let description: String

    var body: some View {
        HStack {
            HStack(spacing: 4) {
                ForEach(keys.split(separator: " "), id: \.self) { key in
                    Text(String(key))
                        .font(.system(.callout, design: .monospaced))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6)
                                .fill(Color.gray.opacity(0.15))
                        )
                }
            }
            Text(description)
                .font(.body)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.vertical, 4)
    }
}
