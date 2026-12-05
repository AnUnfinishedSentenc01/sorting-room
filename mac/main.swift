import AppKit
import WebKit

final class SortingRoom: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    private var window: NSWindow?
    private var gameView: WKWebView?
    private var activeArchive = false
    private var storageAlertShown = false
    private let files = FileManager.default
    private let repository = URL(string: "https://github.com/AnUnfinishedSentenc01/sorting-room/releases")!
    private var gameURL: URL { Bundle.main.url(forResource: "index", withExtension: "html")! }
    private var archiveURL: URL { Bundle.main.url(forResource: "archive", withExtension: "html")! }
    private var saveURL: URL {
        files.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("The Sorting Room", isDirectory: true)
            .appendingPathComponent(activeArchive ? "progress.json" : "warehouse-progress.json")
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        configureMenu()
        let config = WKWebViewConfiguration()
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
        gameView = view
        loadGame(archive: false)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func loadGame(archive: Bool) {
        guard let view = gameView else { return }
        activeArchive = archive
        let controller = view.configuration.userContentController
        controller.removeAllUserScripts()
        let saved = try? String(contentsOf: saveURL, encoding: .utf8)
        let encoded = try? JSONEncoder().encode(saved ?? "")
        let literal = encoded.flatMap { String(data: $0, encoding: .utf8) } ?? "\"\""
        controller.addUserScript(WKUserScript(
            source: "window.sortingRoom = { saved: " + literal + " };",
            injectionTime: .atDocumentStart, forMainFrameOnly: true
        ))
        let url = archive ? archiveURL : gameURL
        view.loadFileURL(url, allowingReadAccessTo: url)
    }

    @objc private func showArchive() { if !activeArchive { loadGame(archive: true) } }
    @objc private func showWarehouse() { if activeArchive { loadGame(archive: false) } }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    func webView(_ view: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        decisionHandler(action.request.url == (activeArchive ? archiveURL : gameURL) ? .allow : .cancel)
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
        guard message.frameInfo.isMainFrame, message.frameInfo.request.url == (activeArchive ? archiveURL : gameURL),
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
            panel.nameFieldStringValue = activeArchive ? "Sorting-Room-Save.json" : "Sorting-Room-Warehouse-Save.json"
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
        appMenu.addItem(withTitle: "Open Brick Warehouse", action: #selector(showWarehouse), keyEquivalent: "").target = self
        appMenu.addItem(withTitle: "Open Municipal Archive", action: #selector(showArchive), keyEquivalent: "").target = self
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
