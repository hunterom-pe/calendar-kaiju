import AppKit

/// Main animation view handling Kaiju walking physics, atomic breath particle effects,
/// random spawn positions, and character rendering.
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
        needsDisplay = true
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
        }
        
        updateParticles()
        needsDisplay = true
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
        
        // 1. Draw Kaiju Sprite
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
        
        // 2. Draw Fire Particles
        for p in particles {
            context.setFillColor(p.color.withAlphaComponent(p.life).cgColor)
            context.fill(CGRect(x: p.x, y: p.y, width: 6.0 * p.life, height: 6.0 * p.life))
        }
        
        context.restoreGState()
    }
}
