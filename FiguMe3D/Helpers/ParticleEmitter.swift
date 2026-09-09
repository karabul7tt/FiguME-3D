import SwiftUI

struct ParticleItem: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var alpha: Double = 1.0
    var color: Color
    var type: ParticleType
    
    enum ParticleType {
        case heart, sparkle, bubble, zzz, star, confetti, rainbow, music, flower
    }
}

class ParticleSystem: ObservableObject {
    @Published var particles: [ParticleItem] = []
    
    func emitHearts(count: Int = 8, at center: CGPoint) {
        for _ in 0..<count {
            let p = ParticleItem(
                x: center.x + CGFloat.random(in: -40...40),
                y: center.y + CGFloat.random(in: -30...30),
                vx: CGFloat.random(in: -2...2),
                vy: CGFloat.random(in: -4 ... -1.5),
                size: CGFloat.random(in: 18...28),
                color: Bool.random() ? Color.pink : Color(red: 1.0, green: 0.3, blue: 0.5),
                type: .heart
            )
            particles.append(p)
        }
    }
    
    func emitSparkles(count: Int = 12, at center: CGPoint) {
        for _ in 0..<count {
            let p = ParticleItem(
                x: center.x + CGFloat.random(in: -60...60),
                y: center.y + CGFloat.random(in: -40...40),
                vx: CGFloat.random(in: -3...3),
                vy: CGFloat.random(in: -4 ... -1),
                size: CGFloat.random(in: 14...24),
                color: Color.yellow,
                type: .sparkle
            )
            particles.append(p)
        }
    }
    
    func emitConfetti(count: Int = 20, at center: CGPoint) {
        let colors: [Color] = [.red, .orange, .yellow, .green, .cyan, .purple, .pink]
        for _ in 0..<count {
            let p = ParticleItem(
                x: center.x + CGFloat.random(in: -20...20),
                y: center.y + CGFloat.random(in: -20...20),
                vx: CGFloat.random(in: -4.5...4.5),
                vy: CGFloat.random(in: -7 ... -3),
                size: CGFloat.random(in: 16...26),
                color: colors.randomElement() ?? .yellow,
                type: .confetti
            )
            particles.append(p)
        }
    }
    
    func emitStars(count: Int = 10, at center: CGPoint) {
        for _ in 0..<count {
            let p = ParticleItem(
                x: center.x + CGFloat.random(in: -50...50),
                y: center.y + CGFloat.random(in: -40...40),
                vx: CGFloat.random(in: -2.5...2.5),
                vy: CGFloat.random(in: -4 ... -1.5),
                size: CGFloat.random(in: 18...28),
                color: Color.yellow,
                type: .star
            )
            particles.append(p)
        }
    }
    
    func emitMusicNotes(count: Int = 6, at center: CGPoint) {
        for _ in 0..<count {
            let p = ParticleItem(
                x: center.x + CGFloat.random(in: -30...30),
                y: center.y + CGFloat.random(in: -20...20),
                vx: CGFloat.random(in: -1.8...1.8),
                vy: CGFloat.random(in: -3.5 ... -1.2),
                size: CGFloat.random(in: 18...26),
                color: Color.purple,
                type: .music
            )
            particles.append(p)
        }
    }
    
    func emitPopSplash(at point: CGPoint) {
        for _ in 0..<6 {
            let p = ParticleItem(
                x: point.x,
                y: point.y,
                vx: CGFloat.random(in: -3.5...3.5),
                vy: CGFloat.random(in: -3.5...3.5),
                size: CGFloat.random(in: 10...16),
                color: Color(red: 0.6, green: 0.85, blue: 1.0),
                type: .sparkle
            )
            particles.append(p)
        }
    }
    
    func addBubble(at point: CGPoint) {
        let p = ParticleItem(
            x: point.x + CGFloat.random(in: -10...10),
            y: point.y + CGFloat.random(in: -10...10),
            vx: CGFloat.random(in: -0.5...0.5),
            vy: CGFloat.random(in: -1.5 ... -0.3),
            size: CGFloat.random(in: 20...36),
            color: Color(red: 0.7, green: 0.88, blue: 1.0),
            type: .bubble
        )
        particles.append(p)
    }
    
    func addZzz(at point: CGPoint) {
        let p = ParticleItem(
            x: point.x,
            y: point.y,
            vx: CGFloat.random(in: 0.3...0.8),
            vy: CGFloat.random(in: -1.2 ... -0.6),
            size: CGFloat.random(in: 16...24),
            color: Color(red: 0.45, green: 0.45, blue: 0.95),
            type: .zzz
        )
        particles.append(p)
    }
    
    func update(dt: CGFloat) {
        for i in (0..<particles.count).reversed() {
            particles[i].x += particles[i].vx
            particles[i].y += particles[i].vy
            if particles[i].type == .confetti {
                // Konfeti yerçekimi ile dökülür
                particles[i].vy += 0.15
            }
            particles[i].alpha -= Double(dt) * 0.65
            if particles[i].alpha <= 0 {
                particles.remove(at: i)
            }
        }
    }
}

struct ParticleCanvasView: View {
    @ObservedObject var system: ParticleSystem
    
    var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                for p in system.particles {
                    var ctx = context
                    ctx.opacity = p.alpha
                    
                    let rect = CGRect(x: p.x - p.size/2, y: p.y - p.size/2, width: p.size, height: p.size)
                    
                    switch p.type {
                    case .heart:
                        ctx.draw(Text("💖").font(.system(size: p.size)), in: rect)
                    case .sparkle:
                        ctx.draw(Text("✨").font(.system(size: p.size)), in: rect)
                    case .bubble:
                        ctx.draw(Text("🫧").font(.system(size: p.size)), in: rect)
                    case .zzz:
                        ctx.draw(Text("Z").font(.system(size: p.size, weight: .bold, design: .rounded)).foregroundColor(p.color), in: rect)
                    case .star:
                        ctx.draw(Text("⭐").font(.system(size: p.size)), in: rect)
                    case .confetti:
                        let emojis = ["🎉", "🎊", "🍬", "🍭", "🎈"]
                        ctx.draw(Text(emojis.randomElement() ?? "🎉").font(.system(size: p.size)), in: rect)
                    case .rainbow:
                        ctx.draw(Text("🌈").font(.system(size: p.size)), in: rect)
                    case .music:
                        let notes = ["🎵", "🎶", "🎼"]
                        ctx.draw(Text(notes.randomElement() ?? "🎵").font(.system(size: p.size)), in: rect)
                    case .flower:
                        ctx.draw(Text("🌸").font(.system(size: p.size)), in: rect)
                    }
                }
            }
        }
        .allowsHitTesting(false)
    }
}
