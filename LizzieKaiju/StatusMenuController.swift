import AppKit

/// Manages the NSStatusItem menu bar icon and menu options for Lizzie Kaiju.
final class StatusMenuController: NSObject, NSMenuDelegate {
    
    private var statusItem: NSStatusItem!
    private let menu = NSMenu()
    
    var onSummonSayHi: (() -> Void)?
    var onTestMeetingAlert: (() -> Void)?
    
    override init() {
        super.init()
        setupStatusItem()
        setupMenu()
    }
    
    private func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        
        if let button = statusItem.button {
            let iconImage = LizzieSpriteRenderer.render(frame: .menuIcon, targetSize: NSSize(width: 18, height: 18))
            iconImage.isTemplate = true
            button.image = iconImage
            button.toolTip = "Calendar Kaiju"
        }
        
        statusItem.menu = menu
        menu.delegate = self
    }
    
    private func setupMenu() {
        menu.removeAllItems()
        
        // 1. Summon Lizzie (Say Hi)
        let sayHiItem = NSMenuItem(
            title: "Summon Kaiju (Say Hi)",
            action: #selector(sayHiClicked),
            keyEquivalent: "l"
        )
        sayHiItem.keyEquivalentModifierMask = [.command, .option]
        sayHiItem.target = self
        menu.addItem(sayHiItem)
        
        // 2. Test Meeting Alert Stomp
        let testMeetingItem = NSMenuItem(
            title: "Test Meeting Alert Stomp",
            action: #selector(testMeetingClicked),
            keyEquivalent: "t"
        )
        testMeetingItem.target = self
        menu.addItem(testMeetingItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // 3. Select Kaiju Character Submenu
        let characterSubmenu = NSMenu(title: "Select Kaiju Character")
        let currentRawChar = UserDefaults.standard.string(forKey: "LizzieSelectedCharacter") ?? LizzieSpriteRenderer.CharacterType.lizzie.rawValue
        
        for charType in LizzieSpriteRenderer.CharacterType.allCases {
            let item = NSMenuItem(
                title: charType.rawValue,
                action: #selector(characterSelected(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = charType.rawValue
            item.state = (charType.rawValue == currentRawChar) ? .on : .off
            characterSubmenu.addItem(item)
        }
        
        let characterParentItem = NSMenuItem(title: "Kaiju Character", action: nil, keyEquivalent: "")
        characterParentItem.submenu = characterSubmenu
        menu.addItem(characterParentItem)
        
        // 4. Lead Time Submenu
        let leadTimeSubmenu = NSMenu(title: "Configure Lead Time")
        let currentLeadTime = CalendarMonitor.shared.leadTimeMinutes
        
        let leadTimes = [2, 5, 10]
        for minutes in leadTimes {
            let item = NSMenuItem(
                title: "\(minutes) Minutes",
                action: #selector(leadTimeSelected(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.tag = minutes
            item.state = (minutes == currentLeadTime) ? .on : .off
            leadTimeSubmenu.addItem(item)
        }
        
        let leadTimeParentItem = NSMenuItem(title: "Calendar Lead Time", action: nil, keyEquivalent: "")
        leadTimeParentItem.submenu = leadTimeSubmenu
        menu.addItem(leadTimeParentItem)
        
        // 5. Sound Volume Submenu
        let volumeSubmenu = NSMenu(title: "Sound Effects Volume")
        let currentVol = AudioSynthesizer.shared.volumeLevel
        
        let volumeOptions: [(title: String, vol: Float)] = [
            ("Mute (0%)", 0.0),
            ("Quiet (30%)", 0.3),
            ("Medium (70%)", 0.7),
            ("Loud (100%)", 1.0)
        ]
        
        for option in volumeOptions {
            let item = NSMenuItem(
                title: option.title,
                action: #selector(volumeSelected(_:)),
                keyEquivalent: ""
            )
            item.target = self
            item.representedObject = option.vol
            item.state = (abs(option.vol - currentVol) < 0.05) ? .on : .off
            volumeSubmenu.addItem(item)
        }
        
        let volumeParentItem = NSMenuItem(title: "Sound Volume", action: nil, keyEquivalent: "")
        volumeParentItem.submenu = volumeSubmenu
        menu.addItem(volumeParentItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // 6. Launch at Login Checkbox
        let launchItem = NSMenuItem(
            title: "Launch at Login",
            action: #selector(launchAtLoginToggled),
            keyEquivalent: ""
        )
        launchItem.target = self
        launchItem.state = LaunchAtLoginManager.shared.isEnabled ? .on : .off
        menu.addItem(launchItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // 7. Quit
        let quitItem = NSMenuItem(
            title: "Quit Calendar Kaiju",
            action: #selector(quitClicked),
            keyEquivalent: "q"
        )
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    // MARK: - Menu Actions
    
    @objc private func sayHiClicked() {
        onSummonSayHi?()
    }
    
    @objc private func testMeetingClicked() {
        onTestMeetingAlert?()
    }
    
    @objc private func characterSelected(_ sender: NSMenuItem) {
        if let charRaw = sender.representedObject as? String {
            UserDefaults.standard.set(charRaw, forKey: "LizzieSelectedCharacter")
            setupMenu()
        }
    }
    
    @objc private func leadTimeSelected(_ sender: NSMenuItem) {
        let selectedMinutes = sender.tag
        CalendarMonitor.shared.leadTimeMinutes = selectedMinutes
        setupMenu()
    }
    
    @objc private func volumeSelected(_ sender: NSMenuItem) {
        if let vol = sender.representedObject as? Float {
            AudioSynthesizer.shared.volumeLevel = vol
            setupMenu()
        }
    }
    
    @objc private func launchAtLoginToggled() {
        let currentState = LaunchAtLoginManager.shared.isEnabled
        LaunchAtLoginManager.shared.isEnabled = !currentState
        setupMenu()
    }
    
    @objc private func quitClicked() {
        NSApplication.shared.terminate(nil)
    }
    
    func menuWillOpen(_ menu: NSMenu) {
        setupMenu()
    }
}
