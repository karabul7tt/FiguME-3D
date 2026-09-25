import SwiftUI

struct MysteryItem: Identifiable {
    let id: String
    let name: String
    let icon: String
    let rarity: String
    let category: String
    let rarityColor: Color
}

struct BlindBoxView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    @State private var boxState: BoxState = .idle
    @State private var shakeDegrees: Double = 0.0
    @State private var wonItem: MysteryItem? = nil
    @State private var showItemCard: Bool = false
    @State private var confettiOffset: CGFloat = 0
    @State private var lightRotation: Double = 0.0
    
    enum BoxState {
        case idle
        case shaking
        case opening
        case revealed
    }
    
    let mysteryPool: [MysteryItem] = [
        MysteryItem(id: "golden_crown", name: "Efsanevi Altın Kral Tacı", icon: "👑", rarity: "Efsanevi ★★★", category: "headwear", rarityColor: Color(red: 1.0, green: 0.8, blue: 0.2)),
        MysteryItem(id: "rock_guitar", name: "Neon Elektro Gitar", icon: "🎸", rarity: "Nadir ★★", category: "accessory", rarityColor: Color(red: 0.9, green: 0.3, blue: 0.8)),
        MysteryItem(id: "superhero_cape", name: "Kozmik Süper Pelerin", icon: "🦸‍♂️", rarity: "Efsanevi ★★★", category: "outfit", rarityColor: Color(red: 0.2, green: 0.6, blue: 1.0)),
        MysteryItem(id: "magic_wand", name: "Yıldız Sihirli Asası", icon: "🪄", rarity: "Nadir ★★", category: "accessory", rarityColor: Color(red: 0.5, green: 0.4, blue: 1.0)),
        MysteryItem(id: "cowboy_hat", name: "Şerif Kovboy Şapkası", icon: "🤠", rarity: "Özel ★", category: "headwear", rarityColor: Color(red: 0.8, green: 0.5, blue: 0.3)),
        MysteryItem(id: "starry_galaxy", name: "Yıldızlı Galaksi Sahnesi", icon: "🌌", rarity: "Efsanevi ★★★", category: "room", rarityColor: Color(red: 0.3, green: 0.85, blue: 0.9)),
        MysteryItem(id: "diamond_watch", name: "Safir Elmas Saat", icon: "⌚", rarity: "Nadir ★★", category: "accessory", rarityColor: Color(red: 0.4, green: 0.9, blue: 0.7))
    ]
    
    var body: some View {
        ZStack {
            // Lüks Gece Mavisi Arka Plan
            Color(red: 0.05, green: 0.08, blue: 0.14)
                .ignoresSafeArea()
            
            // Işık Hüzmeleri (Kutu Açıldığında)
            if boxState == .revealed {
                RadialGradient(
                    colors: [Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.35), .clear],
                    center: .center,
                    startRadius: 20,
                    endRadius: 260
                )
                .ignoresSafeArea()
            }
            
            VStack(spacing: 20) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("POP MART × FiguMe")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.83, green: 0.68, blue: 0.22))
                            .tracking(2)
                        
                        Text("🎁 Sürpriz Kör Kutu (Blind Box)")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                
                Spacer()
                
                // Kutu / Ödül Alanı
                ZStack {
                    if boxState != .revealed {
                        // Kapalı 3D Kör Kutu
                        VStack(spacing: 16) {
                            ZStack {
                                // Altın Parıltı Gölgesi
                                RoundedRectangle(cornerRadius: 32)
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.4), .clear],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 220, height: 220)
                                    .blur(radius: 16)
                                
                                // Kutu Gövdesi
                                RoundedRectangle(cornerRadius: 28)
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 0.12, green: 0.18, blue: 0.30),
                                                Color(red: 0.07, green: 0.11, blue: 0.18)
                                            ],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 190, height: 190)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 28)
                                            .stroke(
                                                LinearGradient(
                                                    colors: [
                                                        Color(red: 0.83, green: 0.68, blue: 0.22),
                                                        Color(red: 0.5, green: 0.4, blue: 0.1)
                                                    ],
                                                    startPoint: .topLeading,
                                                    endPoint: .bottomTrailing
                                                ),
                                                lineWidth: 2.5
                                            )
                                    )
                                    .shadow(color: Color.black.opacity(0.6), radius: 20, y: 10)
                                
                                // Altın Kurdele
                                Rectangle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.95, green: 0.85, blue: 0.45), Color(red: 0.75, green: 0.55, blue: 0.15)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .frame(width: 24, height: 190)
                                
                                Rectangle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.95, green: 0.85, blue: 0.45), Color(red: 0.75, green: 0.55, blue: 0.15)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: 190, height: 24)
                                
                                // Gizemli Soru İşareti Rozeti
                                Circle()
                                    .fill(Color(red: 0.08, green: 0.12, blue: 0.20))
                                    .frame(width: 68, height: 68)
                                    .overlay(
                                        Circle()
                                            .stroke(Color(red: 0.83, green: 0.68, blue: 0.22), lineWidth: 2)
                                    )
                                
                                Text("?")
                                    .font(.system(size: 34, weight: .black, design: .rounded))
                                    .foregroundColor(Color(red: 0.95, green: 0.85, blue: 0.45))
                            }
                            .rotationEffect(.degrees(shakeDegrees))
                            .onTapGesture {
                                startUnboxing()
                            }
                            
                            Text(boxState == .shaking ? "Kutu Açılıyor..." : "Kutuya Dokun ve Aç! 🎁")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.95, green: 0.85, blue: 0.45))
                        }
                    } else if let item = wonItem {
                        // Açılan Ödül Kartı
                        VStack(spacing: 16) {
                            ZStack {
                                Circle()
                                    .fill(item.rarityColor.opacity(0.2))
                                    .frame(width: 170, height: 170)
                                    .blur(radius: 20)
                                
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(red: 0.14, green: 0.20, blue: 0.32), Color(red: 0.08, green: 0.12, blue: 0.20)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    .frame(width: 150, height: 150)
                                    .overlay(
                                        Circle()
                                            .stroke(item.rarityColor, lineWidth: 3)
                                    )
                                
                                Text(item.icon)
                                    .font(.system(size: 72))
                                    .scaleEffect(showItemCard ? 1.0 : 0.4)
                            }
                            
                            VStack(spacing: 6) {
                                Text(item.rarity)
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                                    .foregroundColor(item.rarityColor)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 3)
                                    .background(item.rarityColor.opacity(0.15))
                                    .cornerRadius(12)
                                
                                Text(item.name)
                                    .font(.system(size: 20, weight: .black, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Text("Koleksiyonuna Eklendi ve Açıldı!")
                                    .font(.system(size: 12, weight: .medium, design: .rounded))
                                    .foregroundColor(.gray)
                            }
                            
                            // Giydir Butonu
                            Button {
                                equipItem(item)
                                dismiss()
                            } label: {
                                HStack {
                                    Image(systemName: "sparkles")
                                    Text("Hemen Karakterine Giydir")
                                }
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.05, green: 0.08, blue: 0.14))
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color(red: 0.95, green: 0.85, blue: 0.45), Color(red: 0.83, green: 0.68, blue: 0.22)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .cornerRadius(25)
                                .shadow(color: Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.4), radius: 10, y: 4)
                            }
                        }
                        .transition(.scale.combined(with: .opacity))
                    }
                }
                
                Spacer()
                
                // Alt Kısım: Açma Butonu & Bilgi
                if boxState == .idle {
                    Button {
                        startUnboxing()
                    } label: {
                        HStack(spacing: 8) {
                            Text("AÇ")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                            Text("✨ Ücretsiz")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                        }
                        .foregroundColor(Color(red: 0.05, green: 0.08, blue: 0.14))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            LinearGradient(
                                colors: [Color(red: 0.95, green: 0.85, blue: 0.45), Color(red: 0.83, green: 0.68, blue: 0.22)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .cornerRadius(20)
                        .shadow(color: Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.3), radius: 12, y: 6)
                    }
                    .padding(.horizontal, 32)
                    .padding(.bottom, 24)
                } else if boxState == .revealed {
                    Button {
                        resetToOpenAgain()
                    } label: {
                        Text("Bir Tane Daha Aç (30 🎀)")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.8))
                            .padding(.vertical, 12)
                            .padding(.horizontal, 24)
                            .background(Color.white.opacity(0.08))
                            .cornerRadius(20)
                    }
                    .padding(.bottom, 24)
                }
            }
        }
    }
    
    private func startUnboxing() {
        guard boxState == .idle else { return }
        boxState = .shaking
        HapticsManager.shared.select()
        SoundEffectsSynthesizer.shared.playPop()
        
        // Sallama Animasyonu
        withAnimation(Animation.linear(duration: 0.08).repeatCount(12, autoreverses: true)) {
            shakeDegrees = 12
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            shakeDegrees = 0
            boxState = .opening
            HapticsManager.shared.success()
            
            // Rastgele Ödül Çek
            let selected = mysteryPool.randomElement() ?? mysteryPool[0]
            wonItem = selected
            
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) {
                boxState = .revealed
                showItemCard = true
            }
            
            gameState.addXP(30)
            gameState.showSpeech("Vay canına! Kör kutudan \(selected.name) çıktı! 🎁✨", duration: 3.5)
        }
    }
    
    private func equipItem(_ item: MysteryItem) {
        switch item.category {
        case "headwear":
            gameState.currentHeadwear = item.id
        case "outfit":
            gameState.currentOutfit = item.id
        case "accessory":
            gameState.currentAccessory = item.id
        case "room":
            gameState.currentRoomTheme = item.id
        default:
            break
        }
        gameState.saveData()
        HapticsManager.shared.success()
    }
    
    private func resetToOpenAgain() {
        if gameState.coins >= 30 {
            gameState.coins -= 30
            gameState.saveData()
            withAnimation {
                boxState = .idle
                wonItem = nil
                showItemCard = false
            }
        } else {
            gameState.showSpeech("Yeterli puanın yok kral! Mini oyun oynayıp kazanabilirsin! 🎮", duration: 2.5)
        }
    }
}
