import Cocoa
@preconcurrency import WebKit

// Scorekeeper.app — native window around Scorekeeper.html.
// Data: WebKit localStorage + ~/Documents/Scorekeeper/autosave.json (written on every change).

let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("Scorekeeper", isDirectory: true)
let autosaveURL = docsDir.appendingPathComponent("autosave.json")
let selfTest = CommandLine.arguments.contains("--selftest")

func log(_ s: String) { if selfTest { FileHandle.standardError.write((s + "\n").data(using: .utf8)!) } }

final class AppDelegate: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKUIDelegate, WKNavigationDelegate, NSWindowDelegate {
    var window: NSWindow!
    var web: WKWebView!

    func applicationDidFinishLaunching(_ n: Notification) {
        try? FileManager.default.createDirectory(at: docsDir, withIntermediateDirectories: true)
        // keep the copy from the previous session as a spare
        if FileManager.default.fileExists(atPath: autosaveURL.path) {
            let prev = docsDir.appendingPathComponent("autosave-previous-session.json")
            try? FileManager.default.removeItem(at: prev)
            try? FileManager.default.copyItem(at: autosaveURL, to: prev)
        }

        let cfg = WKWebViewConfiguration()
        cfg.websiteDataStore = .default()
        let ucc = WKUserContentController()
        ucc.add(self, name: "native")
        if let data = try? Data(contentsOf: autosaveURL), let json = String(data: data, encoding: .utf8),
           (try? JSONSerialization.jsonObject(with: data)) != nil {
            ucc.addUserScript(WKUserScript(source: "window.__nativeDB = \(json);", injectionTime: .atDocumentStart, forMainFrameOnly: true))
        }
        cfg.userContentController = ucc
        cfg.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")

        web = WKWebView(frame: .zero, configuration: cfg)
        web.uiDelegate = self
        web.navigationDelegate = self
        if #available(macOS 13.3, *) { web.isInspectable = true }

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 860),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Scorekeeper · 점수판"
        window.minSize = NSSize(width: 760, height: 560)
        window.contentView = web
        window.delegate = self
        window.setFrameAutosaveName("ScorekeeperMain")
        if !window.setFrameUsingName("ScorekeeperMain") { window.center() }
        window.makeKeyAndOrderFront(nil)

        let res = Bundle.main.resourceURL!
        web.loadFileURL(res.appendingPathComponent("index.html"), allowingReadAccessTo: res)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    // JS -> native
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let body = m.body as? [String: Any], let type = body["type"] as? String else { return }
        switch type {
        case "autosave":
            if let s = body["data"] as? String, let d = s.data(using: .utf8) {
                do { try d.write(to: autosaveURL, options: .atomic); log("autosave \(d.count) bytes") }
                catch { log("autosave failed: \(error)") }
            }
        case "file":
            guard let name = body["name"] as? String, let b64 = body["b64"] as? String, let d = Data(base64Encoded: b64) else { return }
            let sub = name.lowercased().hasSuffix(".xlsx") ? "Excel" : "Backups"
            let dir = docsDir.appendingPathComponent(sub, isDirectory: true)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            var url = dir.appendingPathComponent(name)
            if FileManager.default.fileExists(atPath: url.path) {
                let base = url.deletingPathExtension().lastPathComponent, ext = url.pathExtension
                var i = 2
                repeat { url = dir.appendingPathComponent("\(base) (\(i)).\(ext)"); i += 1 } while FileManager.default.fileExists(atPath: url.path)
            }
            do {
                try d.write(to: url, options: .atomic); log("file \(url.path)")
                let shown = "Documents/Scorekeeper/\(sub)/\(url.lastPathComponent)"
                let arg = String(data: try JSONSerialization.data(withJSONObject: [shown]), encoding: .utf8)!
                web.evaluateJavaScript("window.__nativeSaved(\(arg)[0])")
                if sub == "Excel" && !selfTest { NSWorkspace.shared.activateFileViewerSelecting([url]) }
            } catch { log("file failed: \(error)") }
        case "log":
            let msg = "\(body["msg"] ?? "")"
            log("js: \(msg)")
            if selfTest && msg == "SELFTEST_DONE" {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    self.web.takeSnapshot(with: nil) { img, _ in
                        if let img = img, let t = img.tiffRepresentation, let r = NSBitmapImageRep(data: t), let png = r.representation(using: .png, properties: [:]) {
                            try? png.write(to: URL(fileURLWithPath: "/tmp/sk-selftest.png")); log("snapshot saved")
                        }
                        exit(0)
                    }
                }
            }
        default: break
        }
    }

    // <input type=file> for "Import backup file"
    func webView(_ w: WKWebView, runOpenPanelWith p: WKOpenPanelParameters, initiatedByFrame f: WKFrameInfo, completionHandler: @escaping ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.directoryURL = docsDir
        panel.beginSheetModal(for: window) { r in completionHandler(r == .OK ? panel.urls : nil) }
    }

    func webView(_ w: WKWebView, didFinish n: WKNavigation!) {
        guard selfTest else { return }
        log("page loaded")
        // Drive the real UI code: create event, score a game, finish it (backup file), export Excel, then report.
        let js = """
        (async () => {
          const T = window.__test, H = T.H, say = m => window.webkit.messageHandlers.native.postMessage({type:'log', msg:m});
          try {
            say('native bridge: ' + (typeof NATIVE !== 'undefined' ? NATIVE : '?') + ', events before: ' + T.db.events.length);
            H.newEvent({k:'xmas'}); const e = T.ev(); const g = e.games[0];
            H.play({id:g.id}); for (let r = 0; r < 4; r++) { T.ui.round = r; H.pts({t:e.teams[r % 7].id, d:2}); H.pts({t:e.teams[6].id, d:1}); }
            T.doFinish(g);
            H.exportX(); H.results();
            await new Promise(r => setTimeout(r, 1500));
            say('events now: ' + T.db.events.length + ', actions: ' + T.ev().actions.length + ', leader: ' + document.querySelector('header .evname').textContent);
            say('SELFTEST_DONE');
          } catch (err) { say('SELFTEST_ERROR ' + err + ' ' + err.stack); }
        })();
        """
        w.evaluateJavaScript(js)
    }
}

// Menu: App + Edit (copy/paste in text fields) + View + Window. Undo is left to the page (Cmd+Z).
func buildMenu() {
    let main = NSMenu()
    let appItem = NSMenuItem(); main.addItem(appItem)
    let app = NSMenu()
    app.addItem(withTitle: "About Scorekeeper", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
    app.addItem(.separator())
    app.addItem(withTitle: "Hide Scorekeeper", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
    app.addItem(.separator())
    app.addItem(withTitle: "Quit Scorekeeper", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    appItem.submenu = app

    let editItem = NSMenuItem(); main.addItem(editItem)
    let edit = NSMenu(title: "Edit")
    edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
    edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
    edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
    edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
    editItem.submenu = edit

    let viewItem = NSMenuItem(); main.addItem(viewItem)
    let view = NSMenu(title: "View")
    let fs = NSMenuItem(title: "Enter Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
    fs.keyEquivalentModifierMask = [.command, .control]
    view.addItem(fs)
    view.addItem(withTitle: "Reload", action: #selector(WKWebView.reload(_:)), keyEquivalent: "r")
    viewItem.submenu = view

    let winItem = NSMenuItem(); main.addItem(winItem)
    let win = NSMenu(title: "Window")
    win.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
    winItem.submenu = win
    NSApp.windowsMenu = win
    NSApp.mainMenu = main
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
buildMenu()
if selfTest { DispatchQueue.main.asyncAfter(deadline: .now() + 12) { log("selftest timeout exit"); exit(0) } }
app.run()
