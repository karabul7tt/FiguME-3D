import SwiftUI
import Combine

struct FallingItem: Identifiable {
    let id = UUID()
    var x: CGFloat
    var y: CGFloat
    var emoji: String
    var points: Int
    var speed: CGFloat
    var isBad: Bool
}

struct MiniGameView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    @State private var score: Int = 0
    @State private var lives: Int = 3
    @State private var gameTime: Double = 30.0
    @State private var isGameOver: Bool = false
    @State private var basketX: CGFloat = 180
    @State private var fallingItems: [FallingItem] = []
    
    let timer = Timer.publish(every: 0.03, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Arka Plan
                LinearGradient(colors: [Color(red: 1.0, green: 0.93, blue: 0.96), Color(red: 1.0, green: 0.84, blue: 0.89)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                
                // Üst Çıkış (X) Butonu & HUD
                VStack {
                    HStack(spacing: 12) {
                        // Çıkış (X) Butonu
                        Button {
                            dismiss()
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 30))
                                .foregroundColor(.pink)
                                .background(Circle().fill(Color.white))
                                .shadow(radius: 3)
                        }
                        
                        Text("🏆 \(score)")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                        
                        Spacer()
                        
                        Text("⏳ \(Int(ceil(gameTime)))s")
                            .font(.system(size: 18, weight: .heavy, design: .rounded))
                            .foregroundColor(gameTime <= 5 ? .red : .pink)
                        
                        Spacer()
                        
                        Text(String(repeating: "❤️", count: max(0, lives)))
                            .font(.system(size: 15))
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Color.white.opacity(0.92))
                    .cornerRadius(20)
                    .shadow(color: Color.black.opacity(0.1), radius: 6)
                    .padding(.horizontal, 14)
                    .padding(.top, 10)
                    
                    Spacer()
                }
                
                // Düşen Çilekler, Havuçlar, Kalpler ve Yağmurlar
                ForEach(fallingItems) { item in
                    Text(item.emoji)
                        .font(.system(size: 32))
                        .position(x: item.x, y: item.y)
                }
                
                // Sepet (Oyuncu)
                Text("🧺")
                    .font(.system(size: 48))
                    .position(x: basketX, y: geo.size.height - 70)
                
                // Oyun Bitti Ekranı
                if isGameOver {
                    Color.black.opacity(0.55).ignoresSafeArea()
                    VStack(spacing: 16) {
                        Text("Oyun Bitti! 🎉")
                            .font(.system(size: 24, weight: .heavy, design: .rounded))
                            .foregroundColor(.pink)
                        
                        Text("Toplam Skor: \(score)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                        
                        Text("Kazanılan Ödül: +\(max(5, score / 2)) 🎀")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.red)
                        
                        Button("Odaya Dön 🏠") {
                            gameState.addCoins(max(5, score / 2))
                            gameState.addXP(25)
                            dismiss()
                        }
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(Color.pink)
                        .cornerRadius(18)
                    }
                    .padding(28)
                    .background(Color.white)
                    .cornerRadius(24)
                    .shadow(radius: 20)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        basketX = max(40, min(geo.size.width - 40, value.location.x))
                    }
            )
            .onReceive(timer) { _ in
                guard !isGameOver else { return }
                updateGame(geo: geo, dt: 0.03)
            }
        }
    }
    
    private func updateGame(geo: GeometryProxy, dt: Double) {
        gameTime = max(0.0, gameTime - dt)
        if gameTime <= 0.0 {
            endGame()
            return
        }
        
        if Int.random(in: 0...20) == 0 {
            let isRain = Bool.random() && Bool.random()
            let emoji = isRain ? "🌧️" : ["🥕", "🍓", "🍎", "💖", "👑"].randomElement() ?? "🥕"
            let item = FallingItem(
                x: CGFloat.random(in: 30...(geo.size.width - 30)),
                y: -20,
                emoji: emoji,
                points: emoji == "👑" ? 30 : (emoji == "💖" ? 20 : 10),
                speed: CGFloat.random(in: 4...7),
                isBad: isRain
            )
            fallingItems.append(item)
        }
        
        let basketY = geo.size.height - 70
        for i in (0..<fallingItems.count).reversed() {
            fallingItems[i].y += fallingItems[i].speed
            
            if abs(fallingItems[i].x - basketX) < 45 && abs(fallingItems[i].y - basketY) < 30 {
                let caught = fallingItems.remove(at: i)
                if caught.isBad {
                    lives -= 1
                    HapticsManager.shared.heavy()
                    SoundEffectsSynthesizer.shared.playPop()
                    if lives <= 0 { endGame() }
                } else {
                    score += caught.points
                    HapticsManager.shared.light()
                    SoundEffectsSynthesizer.shared.playCoin()
                }
                continue
            }
            
            if i < fallingItems.count && fallingItems[i].y > geo.size.height + 40 {
                fallingItems.remove(at: i)
            }
        }
    }
    
    private func endGame() {
        isGameOver = true
        SoundEffectsSynthesizer.shared.playChime()
    }
}
