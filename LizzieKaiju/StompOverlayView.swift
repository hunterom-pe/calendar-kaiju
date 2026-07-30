import AppKit

/// Main animation view handling Lizzie's walking physics, screen-shake, speech bubble,
/// random spawn direction (Left vs Right), random vertical Y position, and retro 8-bit sound.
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
    
    private var currentState: AnimationState = .idle
    private var walkDirection: Direction = .leftToRight
    
    // Animation properties
    private var lizzieX: CGFloat = -120
    private var lizzieBaseY: CGFloat = 80.0
    private var lizzieYOffset: CGFloat = 0
    private var stepFrameToggle: Bool = false
    private var currentMode: StompMode = .sayHi
    
    private var displayTimer: Timer?
    private var pauseTimer: Timer?
    private var screenShakeOffset: CGFloat = 0
    
    // UI Elements
    private let speechBubble = SpeechBubbleView()
    private let spriteSize = NSSize(width: 140, height: 140)
    
    // Sprites for Right-facing walk
    private lazy var spriteWalk1Right = LizzieSpriteRenderer.render(frame: .walk1, targetSize: spriteSize, flipHorizontally: false)
    private lazy var spriteWalk2Right = LizzieSpriteRenderer.render(frame: .walk2, targetSize: spriteSize, flipHorizontally: false)
    private lazy var spriteRoarRight  = LizzieSpriteRenderer.render(frame: .roar, targetSize: spriteSize, flipHorizontally: false)
    
    // Sprites for Left-facing walk
    private lazy var spriteWalk1Left  = LizzieSpriteRenderer.render(frame: .walk1, targetSize: spriteSize, flipHorizontally: true)
    private lazy var spriteWalk2Left  = LizzieSpriteRenderer.render(frame: .walk2, targetSize: spriteSize, flipHorizontally: true)
    private lazy var spriteRoarLeft   = LizzieSpriteRenderer.render(frame: .roar, targetSize: spriteSize, flipHorizontally: true)
    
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
        
        currentMode = mode
        // Pick random spawn direction: coming from Left or coming from Right
        walkDirection = Bool.random() ? .leftToRight : .rightToLeft
        
        let screenWidth = bounds.width > 0 ? bounds.width : 1440
        let screenHeight = bounds.height > 0 ? bounds.height : 900
        
        if walkDirection == .leftToRight {
            lizzieX = -130
        } else {
            lizzieX = screenWidth + 20
        }
        
        // Randomize vertical Y spawn position (top, middle, bottom, etc.)
        let minY: CGFloat = 60.0
        let maxY: CGFloat = max(minY + 20, screenHeight - spriteSize.height - 80.0)
        lizzieBaseY = CGFloat.random(in: minY...maxY)
        
        lizzieYOffset = 0
        stepFrameToggle = false
        speechBubble.isHidden = true
        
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
        needsDisplay = true
    }
    
    // MARK: - Physics & Animation Step Loop
    
    private func updateAnimation() {
        let screenWidth = bounds.width
        let walkSpeed: CGFloat = 2.8 // pixels per frame at 60fps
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
            // Pausing at center screen showing roar & bubble
            updateSpeechBubblePosition()
            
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
        
        needsDisplay = true
    }
    
    private func animateFootsteps() {
        let stepInterval: CGFloat = 12.0
        let stepCount = Int(abs(lizzieX) / stepInterval)
        let isRightFoot = (stepCount % 2 == 0)
        
        if isRightFoot != stepFrameToggle {
            stepFrameToggle = isRightFoot
            
            // 2-pixel vertical screen-shake offset on footfall (silent footfalls - walking sound removed)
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
        
        // Play 8-bit synth roar sound!
        AudioSynthesizer.shared.playRoar()
        
        // Pause for 2.5 seconds at center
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
        
        // Position bubble above Lizzie's head relative to random lizzieBaseY
        var bubbleY = lizzieBaseY + spriteSize.height + 4.0
        let screenHeight = bounds.height > 0 ? bounds.height : 900
        
        // If near top of screen, display bubble directly under Lizzie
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
    
    // MARK: - Drawing & Screen Shake
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard currentState != .idle else { return }
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        context.saveGState()
        
        // Apply vertical screen shake offset
        context.translateBy(x: 0, y: screenShakeOffset)
        
        // Select sprite frame based on direction and animation state
        let currentSprite: NSImage
        if walkDirection == .leftToRight {
            if currentState == .greetingPause {
                currentSprite = spriteRoarRight
            } else {
                currentSprite = stepFrameToggle ? spriteWalk1Right : spriteWalk2Right
            }
        } else {
            if currentState == .greetingPause {
                currentSprite = spriteRoarLeft
            } else {
                currentSprite = stepFrameToggle ? spriteWalk1Left : spriteWalk2Left
            }
        }
        
        let drawY: CGFloat = lizzieBaseY + lizzieYOffset
        let drawRect = CGRect(x: lizzieX, y: drawY, width: spriteSize.width, height: spriteSize.height)
        
        currentSprite.draw(in: drawRect)
        
        context.restoreGState()
    }
}
