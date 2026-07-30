import Foundation
import CoreGraphics

struct WaterDrop {
    var id: UUID = UUID()
    var position: CGPoint
    var radius: CGFloat
    var velocityY: CGFloat
    var isStatic: Bool
    var opacity: CGFloat = 1.0
}

struct StreakTrail {
    var startPoint: CGPoint
    var endPoint: CGPoint
    var width: CGFloat
    var opacity: CGFloat
}

final class RainPhysicsEngine {
    private(set) var drops: [WaterDrop] = []
    private(set) var streaks: [StreakTrail] = []
    
    var bounds: CGRect = .zero
    var density: RainDensity = .moderate
    var windSpeed: WindSpeed = .calm
    
    init(bounds: CGRect, density: RainDensity) {
        self.bounds = bounds
        self.density = density
        seedInitialDroplets()
    }
    
    func seedInitialDroplets() {
        drops.removeAll()
        streaks.removeAll()
        
        let targetCount = density.targetDropCount
        for _ in 0..<targetCount {
            let x = CGFloat.random(in: 0...max(1, bounds.width))
            let y = CGFloat.random(in: 0...max(1, bounds.height))
            let isStatic = Bool.random() // 50% static, 50% trickling
            
            if isStatic {
                let radius = CGFloat.random(in: 1.0...2.5)
                drops.append(WaterDrop(position: CGPoint(x: x, y: y), radius: radius, velocityY: 0, isStatic: true))
            } else {
                let radius = CGFloat.random(in: 3.0...6.0)
                let velY = -CGFloat.random(in: 20.0...60.0)
                drops.append(WaterDrop(position: CGPoint(x: x, y: y), radius: radius, velocityY: velY, isStatic: false))
            }
        }
    }
    
    func setRainDensity(_ newDensity: RainDensity) {
        self.density = newDensity
        seedInitialDroplets()
    }
    
    func update(dt: Double) {
        let dtClamped = min(0.1, dt)
        
        // 1. Continuous rain spawning
        let targetCount = density.targetDropCount
        if drops.count < targetCount {
            let missing = targetCount - drops.count
            for _ in 0..<min(20, missing) {
                let x = CGFloat.random(in: 0...max(1, bounds.width))
                let y = bounds.height + CGFloat.random(in: 5...40)
                let isStatic = Double.random(in: 0...1) < 0.3
                if isStatic {
                    let radius = CGFloat.random(in: 1.0...2.5)
                    drops.append(WaterDrop(position: CGPoint(x: x, y: y), radius: radius, velocityY: 0, isStatic: true))
                } else {
                    let radius = CGFloat.random(in: 2.5...6.5)
                    let velY = -CGFloat.random(in: 25.0...75.0)
                    drops.append(WaterDrop(position: CGPoint(x: x, y: y), radius: radius, velocityY: velY, isStatic: false))
                }
            }
        }
        
        // 2. Movement, Gravity & Offscreen Recycling for Continuous Rain
        var indexToKeep: [Bool] = [Bool](repeating: true, count: drops.count)
        
        for i in 0..<drops.count {
            if drops[i].isStatic { continue }
            
            let oldPos = drops[i].position
            let mass = drops[i].radius * drops[i].radius
            let gravity: CGFloat = -100.0 * (mass / 20.0)
            drops[i].velocityY = max(-480.0, drops[i].velocityY + gravity * CGFloat(dtClamped))
            
            let windDx = windSpeed.windX * CGFloat(dtClamped)
            let dx = CGFloat.random(in: -0.4...0.4) + windDx
            let dy = drops[i].velocityY * CGFloat(dtClamped)
            drops[i].position.x += dx
            drops[i].position.y += dy
            
            // Leave trail streaks
            if abs(dy) > 1.0 && drops[i].radius > 3.0 {
                if streaks.count > 500 { streaks.removeFirst() }
                streaks.append(StreakTrail(
                    startPoint: oldPos,
                    endPoint: drops[i].position,
                    width: drops[i].radius * 1.1,
                    opacity: 0.35
                ))
                
                // Spawn micro trail drop behind sliding drop
                if Double.random(in: 0...1.0) < 0.15 {
                    let trailDrop = WaterDrop(
                        position: CGPoint(x: oldPos.x + CGFloat.random(in: -1...1), y: oldPos.y),
                        radius: CGFloat.random(in: 1.0...1.8),
                        velocityY: 0,
                        isStatic: true
                    )
                    drops.append(trailDrop)
                    indexToKeep.append(true)
                }
            }
            
            // Offscreen continuous recycling: reset to top with fresh coordinates
            if drops[i].position.y < -30 {
                drops[i].position.x = CGFloat.random(in: 0...max(1, bounds.width))
                drops[i].position.y = bounds.height + CGFloat.random(in: 5...30)
                drops[i].radius = CGFloat.random(in: 2.5...6.0)
                drops[i].velocityY = -CGFloat.random(in: 20.0...60.0)
            }
        }
        
        // 3. Coalescence (droplet merging)
        var i = 0
        while i < drops.count {
            if !indexToKeep[i] {
                i += 1
                continue
            }
            var j = i + 1
            while j < drops.count {
                if !indexToKeep[j] {
                    j += 1
                    continue
                }
                
                let p1 = drops[i].position
                let p2 = drops[j].position
                let dx = p1.x - p2.x
                let dy = p1.y - p2.y
                let dist = sqrt(dx * dx + dy * dy)
                let sumRadius = drops[i].radius + drops[j].radius
                
                if dist < sumRadius * 0.95 {
                    let r1 = drops[i].radius
                    let r2 = drops[j].radius
                    let newRadius = min(16.0, sqrt(r1 * r1 + r2 * r2))
                    
                    let v1 = drops[i].velocityY
                    let v2 = drops[j].velocityY
                    let newVelY = min(v1, v2) - 20.0
                    
                    drops[i].radius = newRadius
                    drops[i].velocityY = newVelY
                    drops[i].isStatic = false
                    drops[i].position = (r1 >= r2) ? p1 : p2
                    
                    indexToKeep[j] = false
                }
                j += 1
            }
            i += 1
        }
        
        var filteredDrops: [WaterDrop] = []
        filteredDrops.reserveCapacity(drops.count)
        for idx in 0..<drops.count {
            if indexToKeep[idx] {
                filteredDrops.append(drops[idx])
            }
        }
        self.drops = filteredDrops
        
        // Fade streaks
        for sIdx in 0..<streaks.count {
            streaks[sIdx].opacity -= CGFloat(dtClamped * 0.04)
        }
        streaks.removeAll { $0.opacity <= 0.02 }
    }
    
    func wipeDroplets(at point: CGPoint, radius: CGFloat) {
        drops.removeAll { drop in
            let dx = drop.position.x - point.x
            let dy = drop.position.y - point.y
            return (dx * dx + dy * dy) <= (radius * radius)
        }
    }
}
