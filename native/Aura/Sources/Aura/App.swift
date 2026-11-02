import SwiftUI
import AppKit
import CoreServices
import os.log

private let logger = Logger(subsystem: "studio.aura.mac", category: "Application")

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var didFinishInitialLaunch = false
    static var isExplicitQuitRequested: Bool = false

    @MainActor static func quit() {
        isExplicitQuitRequested = true
        WallpaperCoordinator.shared.restore()
        DesktopOverlayManager.shared.closeAll()
        NotchOverlayManager.shared.closeAll()
        NSApp.terminate(nil)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Полностью запрещаем автоматическое завершение процесса системой macOS (TAL - Automatic Termination)
        // и Sudden Termination, чтобы приложение продолжало непрерывно работать в строке меню и скробблить треки.
        ProcessInfo.processInfo.disableAutomaticTermination("Aura continuous background music visualizer and Last.fm scrobbler")
        ProcessInfo.processInfo.disableSuddenTermination()
        logger.info("Aura launched. Automatic Termination and Sudden Termination disabled.")

        if let iconUrl = Bundle.main.url(forResource: "AppIcon", withExtension: "png") ?? Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let img = NSImage(contentsOf: iconUrl) {
            NSApp.applicationIconImage = img
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            self.didFinishInitialLaunch = true
            LaunchAtLoginManager.shared.refresh()
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            if UpdateManager.shared.autoCheckOnLaunch {
                UpdateManager.shared.checkForUpdates(manual: false)
            }
        }
    }
    
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if AppDelegate.isExplicitQuitRequested {
            return .terminateNow
        }

        // Если выключение / перезагрузка / выход из системы macOS
        if let event = NSAppleEventManager.shared().currentAppleEvent {
            let reason = event.attributeDescriptor(forKeyword: AEKeyword(kAEQuitReason))?.typeCodeValue
            if reason == kAEShutDown || reason == kAERestart || reason == kAEReallyLogOut {
                AppDelegate.isExplicitQuitRequested = true
                return .terminateNow
            }
        }

        // Если главное окно открыто и видно пользователю, запрос на выход из Dock-меню легитимен
        if WindowCloseHandler.shared.isWindowVisible {
            AppDelegate.isExplicitQuitRequested = true
            return .terminateNow
        }

        // В фоновом режиме (окно закрыто / свернуто в строку меню / режим скробблинга)
        // блокируем попытки сторожевых таймеров macOS (LaunchServices quitsupport / TAL)
        // принудительно выгрузить приложение из памяти при паузе музыки.
        logger.warning("Ignoring background termination request from macOS watchdog/TAL; keeping Aura active in menu bar.")
        return .terminateCancel
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        let rawBehavior = UserDefaults.standard.string(forKey: "aura.windowCloseBehavior") ?? WindowCloseBehavior.hideToMenuBar.rawValue
        let behavior = WindowCloseBehavior(rawValue: rawBehavior) ?? .hideToMenuBar
        if behavior == .quitApp {
            return true
        }
        let backgroundMode = UserDefaults.standard.object(forKey: "aura.backgroundMode") as? Bool ?? true
        return !backgroundMode
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // В режиме скробблинга не открываем окно при повторном открытии
        let isScrobbleMode = UserDefaults.standard.bool(forKey: "aura.isScrobbleMode")
        if !isScrobbleMode {
            WindowCloseHandler.shared.showMainWindow()
        }
        return true
    }
    
    func applicationDidBecomeActive(_ notification: Notification) {
        guard didFinishInitialLaunch else { return }
        // Не открываем главное окно автоматически при активации приложения (например, при клике на челку или оверлеи).
        // Окно открывается пользователем через applicationShouldHandleReopen (клик по иконке в Dock), горячие клавиши или строку меню.
    }
    
    func applicationWillTerminate(_ notification: Notification) {
        // Мгновенный возврат исходных обоев и закрытие оверлеев
        DesktopOverlayManager.shared.closeAll()
        NotchOverlayManager.shared.closeAll()
        WallpaperCoordinator.shared.restore()
    }
}

@main struct AuraApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var music = MusicController()
    @ObservedObject private var l10n = LocalizationManager.shared
    @AppStorage("aura.appearance") private var appearance: Appearance = .system
    
    var body: some Scene {
        WindowGroup("aura") {
            ContentView()
                .environmentObject(music)
                .frame(
                    minWidth: music.isMiniPlayer ? 280 : 1020,
                    maxWidth: music.isMiniPlayer ? 320 : .infinity,
                    minHeight: music.isMiniPlayer ? 320 : 740,
                    maxHeight: music.isMiniPlayer ? 360 : .infinity
                )
                .tint(Theme.accent)
                .preferredColorScheme(appearance.colorScheme)
                .background(
                    WindowAccessor { window in
                        WindowCloseHandler.shared.setup(window: window)
                    }
                )
                .onAppear {
                    DesktopOverlayManager.shared.start(with: music)
                    NotchOverlayManager.shared.start(with: music)
                }
                .onOpenURL { url in
                    music.handleURL(url)
                }
        }
        .defaultSize(width: 1280, height: 860)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(replacing: .appTermination) {
                Button(L10n.quitAura) {
                    AppDelegate.quit()
                }
                .keyboardShortcut("q", modifiers: .command)
            }
            
            CommandGroup(replacing: .appInfo) {
                Button(L10n.aboutAura) {
                    NSApplication.shared.orderFrontStandardAboutPanel(
                        options: [
                            NSApplication.AboutPanelOptionKey(rawValue: "Copyright"): "by Kodzy"
                        ]
                    )
                }
                
                Button(L10n.checkUpdatesMenu) {
                    UpdateManager.shared.checkForUpdates(manual: true)
                }
            }
            
            CommandGroup(replacing: .newItem) {
                Button(L10n.openAudioFiles) {
                    music.openFiles()
                }
                .keyboardShortcut("o", modifiers: .command)
            }
            
            CommandMenu(L10n.menuPlayback) {
                Button(music.playing ? L10n.menuPause : L10n.menuPlay) {
                    music.toggle()
                }
                .keyboardShortcut(.space, modifiers: [])
                
                Button(L10n.menuNext) {
                    music.skip(1)
                }
                .keyboardShortcut(.rightArrow, modifiers: .command)
                
                Button(L10n.menuPrevious) {
                    music.skip(-1)
                }
                .keyboardShortcut(.leftArrow, modifiers: .command)
                
                Divider()
                
                ForEach(Source.allCases) { source in
                    Button(source.localizedName) {
                        music.select(source)
                    }
                }
            }
            
            CommandMenu(L10n.menuView) {
                Button(music.isMiniPlayer ? L10n.menuNormalMode : L10n.menuMiniPlayerAlwaysOnTop) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        music.toggleMiniPlayer()
                    }
                }
                .keyboardShortcut("m", modifiers: [.command, .shift])
                
                Button(music.isCoverMode ? L10n.menuNormalMode : L10n.menuFullscreenCover) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        music.toggleCoverMode()
                    }
                }
                .keyboardShortcut("f", modifiers: [.control, .command])
                
                Button(music.isScrobbleMode ? L10n.menuNormalMode : L10n.menuScrobbleMode) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                        music.toggleScrobbleMode()
                    }
                }
                .keyboardShortcut("s", modifiers: [.command, .shift])
                
                Divider()
                
                Picker(L10n.menuTheme, selection: $appearance) {
                    ForEach(Appearance.allCases) { app in
                        Text(app.localizedName).tag(app)
                    }
                }
                
                Picker(L10n.menuLanguage, selection: Binding(
                    get: { l10n.language },
                    set: { l10n.setLanguage($0) }
                )) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.title).tag(lang)
                    }
                }
            }
        }
        
        // Интеграция со строкой меню macOS
        MenuBarExtra("Aura", systemImage: "waveform") {
            MenuBarView()
                .environmentObject(music)
        }
        .menuBarExtraStyle(.window)
    }
}
