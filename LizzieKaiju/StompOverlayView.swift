import AppKit

/// Main animation view handling Kaiju walking physics, building destruction,
/// atomic breath particle effects, random spawn positions, and character rendering.
final class StompOverlayView: NSView {
    
    enum StompMode {
        case sayHi
        case meetingAlert(time: String, title: String)
    }
    
    enum Direction {
        case leftToRight
        case rightToLeft
    }
    
    private enum AnimationState {
        case idle
        case walkingHello
        case greetingPause
        case resumingHello
        case walkingMeeting
    }
    
    // Building structure for destructible arcade skyscrapers
    private struct Building {
        var x: CGFloat
        var width: CGFloat
        var height: CGFloat
        var collapseLevel: Int // 0: Intact, 1..3: Crumbling, 4: Rubble
        var color: NSColor
    }
    
    // Fire / Atomic Breath Particle
    private struct FireParticle {
        var x: CGFloat
        var y: CGFloat
        var vx: CGFloat
        var vy: CGFloat
        var life: CGFloat
        var color: NSColor
    }
    
    private var currentState: AnimationState = .idle
    private var walkDirection: Direction = .leftToRight
    private var selectedCharacter: LizzieSpriteRenderer.CharacterType = .lizzie
    
    // Animation properties
    private var lizzieX: CGFloat = -120
    private var lizzieBaseY: CGFloat = 80.0
    private var lizzieYOffset: CGFloat = 0
    private var stepFrameToggle: Bool = false
    private var currentMode: StompMode = .sayHi
    
    private var buildings: [Building] = []
    private var particles: [FireParticle] = []
    
    private var displayTimer: Timer?
    private var pauseTimer: Timer?
    private var screenShakeOffset: CGFloat = 0
    
    // UI Elements
    private let speechBubble = SpeechBubbleView()
    private let spriteSize = NSSize(width: 120, height: 120)
    
    private let greetings = [
        "RAWR! Just saying hi!",
        "RAWR! Keep up the great work!",
        "RAWR! Take a water break!",
        "RAWR! You got this!",
        "RAWR! Don't forget to stretch!"
    ]
    
    override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        setupView()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }
    
    private func setupView() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        
        speechBubble.isHidden = true
        addSubview(speechBubble)
    }
    
    override var isFlipped: Bool {
        return false // Standard AppKit coordinate system
    }
    
    // MARK: - Stomp Triggers
    
    func startStomp(mode: StompMode) {
        stopStomp()
        
        // Read character preference from UserDefaults
        let rawChar = UserDefaults.standard.string(forKey: "LizzieSelectedCharacter") ?? ""
        selectedCharacter = LizzieSpriteRenderer.CharacterType(rawValue: rawChar) ?? .lizzie
        
        currentMode = mode
        walkDirection = Bool.random() ? .leftToRight : .rightToLeft
        
        let screenWidth = bounds.width > 0 ? bounds.width : 1440
        let screenHeight = bounds.height > 0 ? bounds.height : 900
        
        if walkDirection == .leftToRight {
            lizzieX = -130
        } else {
            lizzieX = screenWidth + 20
        }
        
        let minY: CGFloat = 60.0
        let maxY: CGFloat = max(minY + 20, screenHeight - spriteSize.height - 80.0)
        lizzieBaseY = CGFloat.random(in: minY...maxY)
        
        lizzieYOffset = 0
        stepFrameToggle = false
        speechBubble.isHidden = true
        particles.removeAll()
        
        // Generate Arcade Buildings along the path
        generateBuildings(screenWidth: screenWidth)
        
        switch mode {
        case .sayHi:
            currentState = .walkingHello
        case .meetingAlert(let time, let title):
            currentState = .walkingMeeting
            let text = "\(time): \(title)"
            speechBubble.text = text
            let bubbleSize = SpeechBubbleView.calculatedSize(for: text)
            speechBubble.frame = NSRect(origin: .zero, size: bubbleSize)
            speechBubble.isHidden = false
            updateSpeechBubblePosition()
        }
        
        // Start 60 FPS animation loop
        displayTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { [weak self] _ in
            self?.updateAnimation()
        }
    }
    
    func stopStomp() {
        displayTimer?.invalidate()
        displayTimer = nil
        pauseTimer?.invalidate()
        pauseTimer = nil
        currentState = .idle
        speechBubble.isHidden = true
        particles.removeAll()
        buildings.removeAll()
        needsDisplay = true
    }
    
    private func generateBuildings(screenWidth: CGFloat) {
        buildings.removeAll()
        let buildingColors: [NSColor] = [
            NSColor(red: 0.35, green: 0.38, blue: 0.45, alpha: 1.0),
            NSColor(red: 0.50, green: 0.42, blue: 0.38, alpha: 1.0),
            NSColor(red: 0.28, green: 0.32, blue: 0.40, alpha: 1.0),
            NSColor(red: 0.42, green: 0.45, blue: 0.50, alpha: 1.0)
        ]
        
        let buildingCount = 5
        let spacing = (screenWidth - 200) / CGFloat(buildingCount)
        
        for i in 0..<buildingCount {
            let bx = 120 + CGFloat(i) * spacing + CGFloat.random(in: -20...20)
            let bw = CGFloat.random(in: 45...65)
            let bh = CGFloat.random(in: 60...95)
            let color = buildingColors.randomElement()!
            buildings.append(Building(x: bx, width: bw, height: bh, collapseLevel: 0, color: color))
        }
    }
    
    // MARK: - Physics & Animation Step Loop
    
    private func updateAnimation() {
        let screenWidth = bounds.width
        let walkSpeed: CGFloat = 2.8
        let centerX = (screenWidth - spriteSize.width) / 2.0
        
        switch currentState {
        case .idle:
            return
            
        case .walkingHello:
            if walkDirection == .leftToRight {
                lizzieX += walkSpeed
                if lizzieX >= centerX {
                    lizzieX = centerX
                    currentState = .greetingPause
                    triggerGreetingPause()
                }
            } else {
                lizzieX -= walkSpeed
                if lizzieX <= centerX {
                    lizzieX = centerX
                    currentState = .greetingPause
                    triggerGreetingPause()
                }
            }
            animateFootsteps()
            checkBuildingDestruction()
            
        case .greetingPause:
            updateSpeechBubblePosition()
            emitAtomicBreathParticles()
            
        case .resumingHello:
            if walkDirection == .leftToRight {
                lizzieX += walkSpeed
                if lizzieX > screenWidth + 20 {
                    stopStomp()
                }
            } else {
                lizzieX -= walkSpeed
                if lizzieX < -150 {
                    stopStomp()
                }
            }
            animateFootsteps()
            updateSpeechBubblePosition()
            checkBuildingDestruction()
            
        case .walkingMeeting:
            if walkDirection == .leftToRight {
                lizzieX += walkSpeed
                if lizzieX > screenWidth + 20 {
                    stopStomp()
                }
            } else {
                lizzieX -= walkSpeed
                if lizzieX < -150 {
                    stopStomp()
                }
            }
            animateFootsteps()
            updateSpeechBubblePosition()
            checkBuildingDestruction()
        }
        
        updateParticles()
        needsDisplay = true
    }
    
    private func checkBuildingDestruction() {
        let lizzieFootCenterX = lizzieX + spriteSize.width / 2.0
        for i in 0..<buildings.count {
            let b = buildings[i]
            if b.collapseLevel < 4 {
                if lizzieFootCenterX >= b.x && lizzieFootCenterX <= (b.x + b.width) {
                    buildings[i].collapseLevel += 1
                    screenShakeOffset = 3.5
                    
                    // Spawn building rubble dust particles
                    for _ in 0..<4 {
                        let px = b.x + CGFloat.random(in: 0...b.width)
                        let py = lizzieBaseY + CGFloat.random(in: 0...20)
                        let particleColor = NSColor(white: 0.85, alpha: 0.9)
                        particles.append(FireParticle(
                            x: px, y: py,
                            vx: CGFloat.random(in: -2.0...2.0),
                            vy: CGFloat.random(in: 1.0...3.0),
                            life: 1.0,
                            color: particleColor
                        ))
                    }
                }
            }
        }
    }
    
    private func emitAtomicBreathParticles() {
        // Emit 8-bit atomic breath plasma fire particles from mouth
        let mouthX = (walkDirection == .leftToRight) ? (lizzieX + spriteSize.width - 25) : (lizzieX + 25)
        let mouthY = lizzieBaseY + spriteSize.height - 35
        
        let fireColors: [NSColor] = [
            NSColor(red: 1.00, green: 0.30, blue: 0.10, alpha: 1.0),
            NSColor(red: 1.00, green: 0.80, blue: 0.00, alpha: 1.0),
            NSColor(red: 0.00, green: 0.90, blue: 1.00, alpha: 1.0)
        ]
        
        let dirMultiplier: CGFloat = (walkDirection == .leftToRight) ? 1.0 : -1.0
        for _ in 0..<3 {
            particles.append(FireParticle(
                x: mouthX,
                y: mouthY,
                vx: (dirMultiplier * CGFloat.random(in: 3.5...7.0)),
                vy: CGFloat.random(in: -1.5...1.5),
                life: 1.0,
                color: fireColors.randomElement()!
            ))
        }
    }
    
    private func updateParticles() {
        for i in (0..<particles.count).reversed() {
            particles[i].x += particles[i].vx
            particles[i].y += particles[i].vy
            particles[i].life -= 0.04
            if particles[i].life <= 0 {
                particles.remove(at: i)
            }
        }
    }
    
    private func animateFootsteps() {
        let stepInterval: CGFloat = 12.0
        let stepCount = Int(abs(lizzieX) / stepInterval)
        let isRightFoot = (stepCount % 2 == 0)
        
        if isRightFoot != stepFrameToggle {
            stepFrameToggle = isRightFoot
            screenShakeOffset = 2.0
            lizzieYOffset = 3.0
        } else {
            screenShakeOffset *= 0.6
            lizzieYOffset *= 0.7
        }
    }
    
    private func triggerGreetingPause() {
        let greetingText = greetings.randomElement() ?? "RAWR! Just saying hi!"
        speechBubble.text = greetingText
        let bubbleSize = SpeechBubbleView.calculatedSize(for: greetingText)
        speechBubble.frame = NSRect(origin: .zero, size: bubbleSize)
        updateSpeechBubblePosition()
        speechBubble.isHidden = false
        
        AudioSynthesizer.shared.playRoar()
        
        pauseTimer = Timer.scheduledTimer(withTimeInterval: 2.5, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            self.speechBubble.isHidden = true
            self.currentState = .resumingHello
        }
    }
    
    private func updateSpeechBubblePosition() {
        guard !speechBubble.isHidden else { return }
        
        let bubbleSize = speechBubble.frame.size
        let bubbleX = lizzieX + (spriteSize.width - bubbleSize.width) / 2.0
        
        var bubbleY = lizzieBaseY + spriteSize.height + 4.0
        let screenHeight = bounds.height > 0 ? bounds.height : 900
        
        if bubbleY + bubbleSize.height > screenHeight - 10 {
            bubbleY = max(10, lizzieBaseY - bubbleSize.height - 4.0)
        }
        
        let screenWidth = bounds.width > 0 ? bounds.width : 1440
        let clampedX = max(10, min(screenWidth - bubbleSize.width - 10, bubbleX))
        
        speechBubble.frame = NSRect(
            origin: CGPoint(x: clampedX, y: bubbleY),
            size: bubbleSize
        )
    }
    
    // MARK: - Drawing
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard currentState != .idle else { return }
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        context.saveGState()
        context.translateBy(x: 0, y: screenShakeOffset)
        
        // 1. Draw Buildings
        for b in buildings {
            drawBuilding(context: context, b: b)
        }
        
        // 2. Draw Kaiju Sprite
        let isFlipped = (walkDirection == .rightToLeft)
        let currentFrame: LizzieSpriteRenderer.FrameType
        if currentState == .greetingPause {
            currentFrame = .roar
        } else {
            currentFrame = stepFrameToggle ? .walk1 : .walk2
        }
        
        let sprite = LizzieSpriteRenderer.render(
            character: selectedCharacter,
            frame: currentFrame,
            targetSize: spriteSize,
            flipHorizontally: isFlipped
        )
        
        let drawY: CGFloat = lizzieBaseY + lizzieYOffset
        let drawRect = CGRect(x: lizzieX, y: drawY, width: spriteSize.width, height: spriteSize.height)
        sprite.draw(in: drawRect)
        
        // 3. Draw Fire / Dust Particles
        for p in particles {
            context.setFillColor(p.color.withAlphaComponent(p.life).cgColor)
            context.fill(CGRect(x: p.x, y: p.y, width: 6.0 * p.life, height: 6.0 * p.life))
        }
        
        context.restoreGState()
    }
    
    private func drawBuilding(context: CGContext, b: Building) {
        let drawY = lizzieBaseY
        var currentHeight = b.height
        
        if b.collapseLevel == 1 {
            currentHeight *= 0.75
        } else if b.collapseLevel == 2 {
            currentHeight *= 0.50
        } else if b.collapseLevel == 3 {
            currentHeight *= 0.25
        } else if b.collapseLevel >= 4 {
            currentHeight = 12.0 // Flattened Rubble
        }
        
        let bRect = CGRect(x: b.x, y: drawY, width: b.width, height: currentHeight)
        
        // Building main fill & black pixel border
        NSColor.black.setFill()
        context.fill(bRect.insetBy(dx: -2, dy: -2))
        b.color.setFill()
        context.fill(bRect)
        
        // Draw Retro Windows if intact/partially standing
        if b.collapseLevel < 4 && currentHeight > 25 {
            NSColor(white: 0.95, alpha: 0.85).setFill()
            let rows = Int(currentHeight / 16)
            let cols = Int(b.width / 14)
            for r in 0..<rows {
                for c in 0..<cols {
                    let wx = b.x + 6 + CGFloat(c) * 12
                    let wy = drawY + 8 + CGFloat(r) * 14
                    if wy < (drawY + currentHeight - 6) {
                        context.fill(CGRect(x: wx, y: wy, width: 6, height: 8))
                    }
                }
            }
        }
    }
}
