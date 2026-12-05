import AppKit
import WebKit

final class SortingRoom: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    private var window: NSWindow?
    private var storageAlertShown = false
    private let files = FileManager.default
    private let repository = URL(string: "https://github.com/AnUnfinishedSentenc01/sorting-room/releases")!
    private var gameURL: URL { Bundle.main.url(forResource: "index", withExtension: "html")! }
    private var saveURL: URL {
        files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("The Sorting Room", isDirectory: true)
            .appendingPathComponent("progress.json")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureMenu()
        let config = WKWebViewConfiguration()
        let saved = try? String(contentsOf: saveURL, encoding: .utf8)
        let encoded = try? JSONEncoder().encode(saved ?? "")
        let literal = encoded.flatMap { String(data: $0, encoding: .utf8) } ?? "\"\""
        config.userContentController.addUserScript(WKUserScript(
            source: "window.sortingRoom = { saved: " + literal + " };",
            injectionTime: .atDocumentStart, forMainFrameOnly: true
        ))
        config.userContentController.add(self, name: "progress")
        config.userContentController.add(self, name: "exportSave")
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.uiDelegate = self
        let appWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1070, height: 740),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false
        )
        appWindow.title = "The Sorting Room"
        appWindow.minSize = NSSize(width: 500, height: 480)
        appWindow.contentView = view
        appWindow.center()
        appWindow.makeKeyAndOrderFront(nil)
        window = appWindow
        view.loadFileURL(gameURL, allowingReadAccessTo: gameURL)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func webView(_ view: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url == gameURL ? .allow : .cancel)
    }

    func webView(_ view: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.beginSheetModal(for: window!) { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
    }

    func webView(_ view: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                 initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
        let alert = NSAlert()
        alert.messageText = message
        alert.addButton(withTitle: "Replace")
        alert.addButton(withTitle: "Cancel")
        alert.beginSheetModal(for: window!) { response in
            completionHandler(response == .alertFirstButtonReturn)
        }
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url == gameURL,
              let data = message.body as? String, data.utf8.count < 100_000 else { return }
        if message.name == "progress" {
            do {
                try files.createDirectory(at: saveURL.deletingLastPathComponent(), withIntermediateDirectories: true)
                try data.write(to: saveURL, atomically: true, encoding: .utf8)
                storageAlertShown = false
            } catch {
                if !storageAlertShown {
                    storageAlertShown = true
                    showError("Couldn’t save your progress", detail: "Use Export save before closing the game.")
                }
            }
        } else if message.name == "exportSave" {
            let panel = NSSavePanel()
            panel.nameFieldStringValue = "Sorting-Room-Save.json"
            panel.beginSheetModal(for: window!) { response in
                guard response == .OK, let url = panel.url else { return }
                do { try data.write(to: url, atomically: true, encoding: .utf8) }
                catch { self.showError("Couldn’t export the save", detail: error.localizedDescription) }
            }
        }
    }

    private func showError(_ title: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        if let window { alert.beginSheetModal(for: window, completionHandler: nil) }
    }

    @objc private func checkForUpdates() {
        NSWorkspace.shared.open(repository)
    }

    private func configureMenu() {
        let bar = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About The Sorting Room", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        let updates = appMenu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updates.target = self
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit The Sorting Room", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        bar.addItem(appItem)
        NSApp.mainMenu = bar
    }
}

let app = NSApplication.shared
let delegate = SortingRoom()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
