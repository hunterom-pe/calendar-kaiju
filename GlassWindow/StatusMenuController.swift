import AppKit

final class StatusMenuController: NSObject {
    private let statusItem: NSStatusItem
    private unowned let overlayWindowManager: OverlayWindowManager
    private unowned let audioEngine: RainAudioEngine
    
    private var toggleMenuItem: NSMenuItem!
    private var densityMenuItems: [RainDensity: NSMenuItem] = [:]
    private var windMenuItems: [WindSpeed: NSMenuItem] = [:]
    private var moodMenuItems: [MoodTint: NSMenuItem] = [:]
    private var volumeMenuItems: [Float: NSMenuItem] = [:]
    
    init(overlayWindowManager: OverlayWindowManager, audioEngine: RainAudioEngine) {
        self.overlayWindowManager = overlayWindowManager
        self.audioEngine = audioEngine
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        super.init()
        
        setupStatusItem()
        setupMenu()
    }
    
    private func setupStatusItem() {
        if let button = statusItem.button {
            if let image = NSImage(systemSymbolName: "cloud.rain.fill", accessibilityDescription: "Glass Window Rain") {
                image.isTemplate = true // Single monochromatic macOS menu bar icon
                button.image = image
                button.title = ""
            } else {
                button.title = "🌧️"
            }
            button.toolTip = "Glass Window - Interactive Rain Screensaver (Cmd+Opt+R)"
        }
    }
    
    private func setupMenu() {
        let menu = NSMenu()
        
        // App Header
        let headerItem = NSMenuItem(title: "Glass Window Rain", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Toggle Rain Mode
        toggleMenuItem = NSMenuItem(title: "Toggle Rainy Window", action: #selector(toggleOverlay), keyEquivalent: "r")
        toggleMenuItem.keyEquivalentModifierMask = [.command, .option]
        toggleMenuItem.target = self
        menu.addItem(toggleMenuItem)
        
        // Wiper Sweep Action
        let wiperItem = NSMenuItem(title: "Sweep Glass Wiper", action: #selector(triggerWiper), keyEquivalent: "w")
        wiperItem.keyEquivalentModifierMask = [.command, .option]
        wiperItem.target = self
        menu.addItem(wiperItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Rain Density Submenu
        let densityMenu = NSMenu()
        for density in RainDensity.allCases {
            let item = NSMenuItem(title: density.displayName, action: #selector(selectDensity(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = density
            if density == overlayWindowManager.rainDensity {
                item.state = .on
            }
            densityMenuItems[density] = item
            densityMenu.addItem(item)
        }
        let densitySubmenuItem = NSMenuItem(title: "Rain Density", action: nil, keyEquivalent: "")
        densitySubmenuItem.submenu = densityMenu
        menu.addItem(densitySubmenuItem)
        
        // Wind Speed Submenu
        let windMenu = NSMenu()
        for wind in WindSpeed.allCases {
            let item = NSMenuItem(title: wind.displayName, action: #selector(selectWind(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = wind
            if wind == overlayWindowManager.windSpeed {
                item.state = .on
            }
            windMenuItems[wind] = item
            windMenu.addItem(item)
        }
        let windSubmenuItem = NSMenuItem(title: "Wind Velocity", action: nil, keyEquivalent: "")
        windSubmenuItem.submenu = windMenu
        menu.addItem(windSubmenuItem)
        
        // Mood Tint Submenu
        let moodMenu = NSMenu()
        for mood in MoodTint.allCases {
            let item = NSMenuItem(title: mood.displayName, action: #selector(selectMood(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = mood
            if mood == overlayWindowManager.moodTint {
                item.state = .on
            }
            moodMenuItems[mood] = item
            moodMenu.addItem(item)
        }
        let moodSubmenuItem = NSMenuItem(title: "Atmospheric Mood Tint", action: nil, keyEquivalent: "")
        moodSubmenuItem.submenu = moodMenu
        menu.addItem(moodSubmenuItem)
        
        // Glass Stencils Submenu
        let stencilMenu = NSMenu()
        for stencil in StencilType.allCases {
            let item = NSMenuItem(title: stencil.displayName, action: #selector(selectStencil(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = stencil
            stencilMenu.addItem(item)
        }
        let stencilSubmenuItem = NSMenuItem(title: "Glass Drawing Stencils", action: nil, keyEquivalent: "")
        stencilSubmenuItem.submenu = stencilMenu
        menu.addItem(stencilSubmenuItem)
        
        // Audio Volume Submenu
        let volumeMenu = NSMenu()
        let volumes: [(String, Float)] = [("Mute", 0.0), ("25%", 0.25), ("50%", 0.50), ("75%", 0.75), ("100%", 1.0)]
        for (label, vol) in volumes {
            let item = NSMenuItem(title: label, action: #selector(selectVolume(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = vol
            if abs(audioEngine.volume - vol) < 0.05 {
                item.state = .on
            }
            volumeMenuItems[vol] = item
            volumeMenu.addItem(item)
        }
        // Thunderstorm Mode Toggle
        let thunderstormItem = NSMenuItem(title: "Thunderstorm Mode (Lightning & Thunder)", action: #selector(toggleThunderstorm(_:)), keyEquivalent: "t")
        thunderstormItem.target = self
        thunderstormItem.state = overlayWindowManager.isThunderstormEnabled ? .on : .off
        menu.addItem(thunderstormItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Quit Item
        let quitItem = NSMenuItem(title: "Quit Glass Window", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
        
        statusItem.menu = menu
    }
    
    @objc private func toggleOverlay() {
        overlayWindowManager.toggleOverlay()
    }
    
    @objc private func triggerWiper() {
        overlayWindowManager.triggerWiperSweep()
    }
    
    @objc private func selectDensity(_ sender: NSMenuItem) {
        guard let density = sender.representedObject as? RainDensity else { return }
        overlayWindowManager.setRainDensity(density)
        for (d, item) in densityMenuItems {
            item.state = (d == density) ? .on : .off
        }
    }
    
    @objc private func selectWind(_ sender: NSMenuItem) {
        guard let wind = sender.representedObject as? WindSpeed else { return }
        overlayWindowManager.setWindSpeed(wind)
        for (w, item) in windMenuItems {
            item.state = (w == wind) ? .on : .off
        }
    }
    
    @objc private func selectMood(_ sender: NSMenuItem) {
        guard let mood = sender.representedObject as? MoodTint else { return }
        overlayWindowManager.setMoodTint(mood)
        for (m, item) in moodMenuItems {
            item.state = (m == mood) ? .on : .off
        }
    }
    
    @objc private func selectStencil(_ sender: NSMenuItem) {
        guard let stencil = sender.representedObject as? StencilType else { return }
        overlayWindowManager.drawStencil(stencil)
    }
    
    @objc private func selectVolume(_ sender: NSMenuItem) {
        guard let vol = sender.representedObject as? Float else { return }
        audioEngine.setVolume(vol)
        for (v, item) in volumeMenuItems {
            item.state = (abs(v - vol) < 0.05) ? .on : .off
        }
    }
    
    @objc private func toggleThunderstorm(_ sender: NSMenuItem) {
        let newState = !overlayWindowManager.isThunderstormEnabled
        overlayWindowManager.isThunderstormEnabled = newState
        sender.state = newState ? .on : .off
    }
    
    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
