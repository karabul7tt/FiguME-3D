import SwiftUI
import Combine

struct WheelSlice: Identifiable {
    let id = UUID()
    let title: String
    let icon: String
    let rewardCoins: Int
    let color: Color
}

struct LuckyWheelView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    @State private var rotation: Double = 0.0
    @State private var isSpinning: Bool = false
    @State private var timeRemainingText: String = ""
    @State private var canSpinToday: Bool = true
    @State private var timeRemainingSeconds: Int = 0
    
    let timer = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    let segments: [WheelSlice] = [
        WheelSlice(title: "+50", icon: "🎀", rewardCoins: 50, color: Color(red: 1.0, green: 0.45, blue: 0.55)),
        WheelSlice(title: "+100", icon: "👑", rewardCoins: 100, color: Color(red: 1.0, green: 0.75, blue: 0.2)),
        WheelSlice(title: "+25", icon: "🎀", rewardCoins: 25, color: Color(red: 0.4, green: 0.75, blue: 1.0)),
        WheelSlice(title: "+200", icon: "💎", rewardCoins: 200, color: Color(red: 0.9, green: 0.35, blue: 0.8)),
        WheelSlice(title: "+35", icon: "🎀", rewardCoins: 35, color: Color(red: 0.35, green: 0.85, blue: 0.6)),
        WheelSlice(title: "+75", icon: "💖", rewardCoins: 75, color: Color(red: 1.0, green: 0.55, blue: 0.25))
    ]
    
    var body: some View {
        VStack(spacing: 16) {
            // Başlık & Kapat Butonu
            HStack {
                Text("🎡 Günlük Şans Çarkı")
                    .font(.system(size: 20, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                
                Spacer()
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.6))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
            
            Text(canSpinToday ? "🎉 Her 24 saatte bir 1 kez ücretsiz çevirebilirsin!" : "⏳ Günde sadece 1 kez çevrilebilir!")
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundColor(canSpinToday ? .green : .orange)
            
            // Çark ve İbre
            ZStack {
                // Üst Kırmızı İbre
                Image(systemName: "arrowtriangle.down.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.red)
                    .shadow(color: Color.black.opacity(0.3), radius: 4, y: 3)
                    .offset(y: -136)
                    .zIndex(20)
                
                // Dönen Çark
                ZStack {
                    // Dilim Çizimleri
                    Canvas { context, size in
                        let center = CGPoint(x: size.width / 2, y: size.height / 2)
                        let radius = size.width / 2 - 6
                        let count = segments.count
                        let arcAngle = 2 * Double.pi / Double(count)
                        
                        for i in 0..<count {
                            let startAngle = Double(i) * arcAngle - (Double.pi / 2) - (arcAngle / 2)
                            let endAngle = startAngle + arcAngle
                            
                            var path = Path()
                            path.move(to: center)
                            path.addArc(center: center, radius: radius, startAngle: .radians(startAngle), endAngle: .radians(endAngle), clockwise: false)
                            path.closeSubpath()
                            
                            context.fill(path, with: .color(segments[i].color))
                            context.stroke(path, with: .color(.white), lineWidth: 3.5)
                        }
                    }
                    
                    // Dilimlerin Üstündeki NET YAZILAR ve EMOJİLER
                    ForEach(0..<segments.count, id: \.self) { i in
                        let seg = segments[i]
                        let angle = Double(i) * (360.0 / Double(segments.count))
                        
                        VStack(spacing: 2) {
                            Text(seg.icon)
                                .font(.system(size: 22))
                            Text(seg.title)
                                .font(.system(size: 13, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .shadow(color: Color.black.opacity(0.6), radius: 2)
                        }
                        .offset(y: -78)
                        .rotationEffect(.degrees(angle))
                    }
                    
                    // Merkez Rozet
                    Circle()
                        .fill(Color.white)
                        .frame(width: 52, height: 52)
                        .shadow(color: Color.black.opacity(0.2), radius: 4)
                        .overlay(
                            Text("⭐")
                                .font(.system(size: 24))
                        )
                }
                .frame(width: 270, height: 270)
                .rotationEffect(.degrees(rotation))
                .shadow(color: Color.orange.opacity(0.25), radius: 12, y: 6)
            }
            .frame(height: 290)
            
            // 24 Saatlik Geri Sayım veya Çevir Butonu
            if canSpinToday {
                Button {
                    spinWheel()
                } label: {
                    HStack {
                        if isSpinning {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .padding(.trailing, 6)
                            Text("Çark Dönüyor...")
                        } else {
                            Text("🎁 Çarkı Çevir! (Ücretsiz)")
                        }
                    }
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .background(isSpinning ? Color.gray : Color.orange)
                    .cornerRadius(22)
                    .shadow(color: Color.orange.opacity(0.35), radius: 8, y: 4)
                }
                .disabled(isSpinning)
                .padding(.horizontal, 24)
            } else {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                        Text("Yeniden Çevirmek İçin Kalan Süre:")
                    }
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundColor(.gray)
                    
                    Text(timeRemainingText)
                        .font(.system(size: 20, weight: .heavy, design: .monospaced))
                        .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(Color.white)
                        .cornerRadius(16)
                        .shadow(color: Color.black.opacity(0.06), radius: 4)
                }
                .padding(.horizontal, 24)
            }
            
            Spacer()
                .frame(height: 10)
        }
        .background(Color(red: 1.0, green: 0.98, blue: 0.95))
        .cornerRadius(28)
        .onAppear {
            check24HourCooldown()
        }
        .onReceive(timer) { _ in
            updateCountdown()
        }
    }
    
    // =========================================================================
    // 24 SAAT KONTROLÜ
    // =========================================================================
    private func check24HourCooldown() {
        let lastSpinTime = UserDefaults.standard.double(forKey: "FiguMe_LastWheelSpin")
        let now = Date().timeIntervalSince1970
        let secondsPassed = now - lastSpinTime
        let cooldownSeconds: Double = 24 * 3600 // 24 saat
        
        if lastSpinTime == 0 || secondsPassed >= cooldownSeconds {
            canSpinToday = true
            timeRemainingSeconds = 0
        } else {
            canSpinToday = false
            timeRemainingSeconds = Int(cooldownSeconds - secondsPassed)
            updateTimeString()
        }
    }
    
    private func updateCountdown() {
        if !canSpinToday {
            if timeRemainingSeconds > 0 {
                timeRemainingSeconds -= 1
                updateTimeString()
            } else {
                canSpinToday = true
            }
        }
    }
    
    private func updateTimeString() {
        let hours = timeRemainingSeconds / 3600
        let minutes = (timeRemainingSeconds % 3600) / 60
        let seconds = timeRemainingSeconds % 60
        timeRemainingText = String(format: "%02ds %02ddk %02dsn", hours, minutes, seconds)
    }
    
    // =========================================================================
    // ÇARK ÇEVİRME
    // =========================================================================
    private func spinWheel() {
        guard canSpinToday && !isSpinning else { return }
        isSpinning = true
        SoundEffectsSynthesizer.shared.playPop()
        HapticsManager.shared.heavy()
        
        let winningIndex = Int.random(in: 0..<segments.count)
        let segAngle = 360.0 / Double(segments.count)
        
        // Kazanan dilimin tam ibrenin altına (üst merkeze) gelmesi için gereken açı
        let targetAngle = Double(segments.count - winningIndex) * segAngle
        let extraFullSpins = Double(Int.random(in: 5...7) * 360)
        let finalRotation = rotation + extraFullSpins + targetAngle
        
        withAnimation(.timingCurve(0.12, 0.92, 0.18, 1.0, duration: 4.2)) {
            rotation = finalRotation
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 4.3) {
            isSpinning = false
            let prize = segments[winningIndex]
            
            // 24 saatlik zaman damgasını kaydet
            let now = Date().timeIntervalSince1970
            UserDefaults.standard.set(now, forKey: "FiguMe_LastWheelSpin")
            
            SoundEffectsSynthesizer.shared.playChime()
            HapticsManager.shared.success()
            
            gameState.addCoins(prize.rewardCoins)
            gameState.addXP(25)
            gameState.showSpeech("Tebrikler kral! Çarktan \(prize.icon) \(prize.title) Puan kazandın! 🎉✨", duration: 3.5)
            
            check24HourCooldown()
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                dismiss()
            }
        }
    }
}
