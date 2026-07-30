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
            // Render monochrome 8-bit Kaiju menu icon (template mode adapt to dark/light theme)
            let iconImage = LizzieSpriteRenderer.render(frame: .menuIcon, targetSize: NSSize(width: 18, height: 18))
            iconImage.isTemplate = true
            button.image = iconImage
            button.toolTip = "Lizzie the 8-Bit Kaiju"
        }
        
        statusItem.menu = menu
        menu.delegate = self
    }
    
    private func setupMenu() {
        menu.removeAllItems()
        
        // 1. Summon Lizzie (Say Hi)
        let sayHiItem = NSMenuItem(
            title: "Summon Lizzie (Say Hi)",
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
        
        // 3. Lead Time Submenu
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
        
        menu.addItem(NSMenuItem.separator())
        
        // 4. Quit
        let quitItem = NSMenuItem(
            title: "Quit Lizzie",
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
    
    @objc private func leadTimeSelected(_ sender: NSMenuItem) {
        let selectedMinutes = sender.tag
        CalendarMonitor.shared.leadTimeMinutes = selectedMinutes
        setupMenu() // Refresh menu checkmarks
    }
    
    @objc private func quitClicked() {
        NSApplication.shared.terminate(nil)
    }
    
    func menuWillOpen(_ menu: NSMenu) {
        setupMenu() // Ensure lead time checkmarks are up to date
    }
}
