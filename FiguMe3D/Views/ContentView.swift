import SwiftUI

struct ContentView: View {
    @StateObject private var gameState = GameState()
    @StateObject private var audioEngine = AudioEngineManager.shared
    @StateObject private var particleSystem = ParticleSystem()
    @StateObject private var characterManager = CharacterManager.shared
    
    // Modal Durumları
    @State private var showCloset = false
    @State private var showWheel = false
    @State private var showMiniGame = false
    @State private var showCharacterCreator = false
    @State private var showCharacterSwitcher = false
    @AppStorage("hasCreatedInitialCharacter") private var hasCreatedInitialCharacter: Bool = false
    
    var body: some View {
        ZStack {
            // 1. Odaya Özel Sahne (Salon, Mutfak Masası, Banyo Küveti, Yatak Odası)
            FiguMe3DStageView(
                gameState: gameState,
                audioEngine: audioEngine,
                particleSystem: particleSystem
            )
            
            // 2. Üst ve Alt HUD Katmanı
            VStack {
                // Üst Durum Çubuğu
                topHUD
                
                Spacer()
                
                // Alt Oda Geçiş Çubuğu (Talking Tom Tarzı)
                bottomRoomBar
            }
        }
        .onAppear {
            audioEngine.startContinuousListening()
            if !hasCreatedInitialCharacter {
                hasCreatedInitialCharacter = true
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                    showCharacterCreator = true
                }
            }
        }
        // Gardırop Alttan Açılan Çekmece (Canlı 3D Önizleme)
        .sheet(isPresented: $showCloset) {
            ClosetView(gameState: gameState)
                .presentationDetents([.height(260)])
        }
        // Şans Çarkı
        .sheet(isPresented: $showWheel) {
            LuckyWheelView(gameState: gameState)
                .presentationDetents([.height(450)])
        }
        // Karakter Yaratıcı (Pixar AI Studio)
        .sheet(isPresented: $showCharacterCreator) {
            CharacterCreatorView()
        }
        // Karakter Değiştirici & Arkadaşlarım Çekmecesi
        .sheet(isPresented: $showCharacterSwitcher) {
            CharacterSwitcherView(showCreatorSheet: $showCharacterCreator)
                .presentationDetents([.height(280)])
        }
        // Mini Oyun Tam Ekran
        .fullScreenCover(isPresented: $showMiniGame) {
            MiniGameView(gameState: gameState)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("FiguMeSpeechCommand"))) { notif in
            guard let cmd = notif.object as? String else { return }
            handleSpeechCommand(cmd)
        }
    }
    
    // Üst Durum Çubuğu
    private var topHUD: some View {
        VStack(spacing: 6) {
            HStack(spacing: 8) {
                // Seviye & XP
                VStack(spacing: 2) {
                    Text("Lvl \(gameState.level)")
                        .font(.system(size: 11, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(LinearGradient(colors: [.orange, Color(red: 1.0, green: 0.5, blue: 0.2)], startPoint: .leading, endPoint: .trailing))
                        .cornerRadius(10)
                    
                    ProgressView(value: Double(gameState.xp), total: Double(gameState.xpNeeded))
                        .progressViewStyle(LinearProgressViewStyle(tint: .yellow))
                        .frame(width: 44)
                }
                
                // İhtiyaç Barları
                HStack(spacing: 6) {
                    statPill(icon: "🥕", value: gameState.hunger, color: .orange)
                    statPill(icon: "💖", value: gameState.happiness, color: .pink)
                    statPill(icon: "⚡", value: gameState.energy, color: .green)
                }
                
                Spacer()
                
                // Puan Rozeti
                HStack(spacing: 3) {
                    Text("🎀")
                    Text("\(gameState.coins)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.red)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.white)
                .cornerRadius(16)
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.yellow.opacity(0.6), lineWidth: 1.5))
                .shadow(color: Color.yellow.opacity(0.3), radius: 4)
            }
            
            // Alt Hızlı İşlem Şeridi (Karakter Değiştir & AI Avatar Yarat)
            HStack(spacing: 8) {
                // Aktif Karakter & Değiştir Butonu
                Button {
                    showCharacterSwitcher = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 11))
                        Text(characterManager.activeCharacter.name)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                    }
                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(14)
                    .shadow(radius: 2)
                }
                
                // AI 3D Pixar Karakteri Yarat Butonu
                Button {
                    showCharacterCreator = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "sparkles")
                            .foregroundColor(.yellow)
                        Text("3D FiguMe Yarat 📸")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(LinearGradient(colors: [.orange, Color(red: 1.0, green: 0.35, blue: 0.2)], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(14)
                    .shadow(color: Color.orange.opacity(0.4), radius: 4)
                }
                
                Spacer()
                
                // Ses Dinleme İndikatörü
                if audioEngine.isUserSpeaking {
                    HStack(spacing: 4) {
                        Circle().fill(Color.green).frame(width: 7, height: 7)
                        Text("Dinliyor...").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundColor(.green)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(12)
                } else if audioEngine.isPlayingBack {
                    HStack(spacing: 4) {
                        Circle().fill(Color.orange).frame(width: 7, height: 7)
                        Text("Konuşuyor 🎵").font(.system(size: 10, weight: .bold, design: .rounded)).foregroundColor(.orange)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.95))
                    .cornerRadius(12)
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.88).blur(radius: 10))
        .cornerRadius(22)
        .padding(.horizontal, 12)
        .padding(.top, 4)
    }
    
    private func statPill(icon: String, value: Double, color: Color) -> some View {
        HStack(spacing: 3) {
            Text(icon).font(.system(size: 11))
            ProgressView(value: value, total: 100)
                .progressViewStyle(LinearProgressViewStyle(tint: color))
                .frame(width: 32)
        }
        .padding(.horizontal, 5)
        .padding(.vertical, 3)
        .background(Color.white)
        .cornerRadius(12)
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.orange.opacity(0.2), lineWidth: 1))
    }
    
    // Alt Kontrol Çubuğu
    private var bottomRoomBar: some View {
        HStack(spacing: 0) {
            roomNavButton(mode: .living, icon: "house.fill", label: "Salon")
            roomNavButton(mode: .kitchen, icon: "fork.knife", label: "Mutfak")
            roomNavButton(mode: .bath, icon: "drop.fill", label: "Banyo")
            roomNavButton(mode: .bedroom, icon: "bed.double.fill", label: "Yatak")
            
            actionNavButton(icon: "tshirt.fill", label: "Gardırop") {
                showCloset = true
            }
            actionNavButton(icon: "gamecontroller.fill", label: "Oyun") {
                showMiniGame = true
            }
            actionNavButton(icon: "gift.fill", label: "Çark") {
                showWheel = true
            }
        }
        .padding(.horizontal, 4)
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.94).blur(radius: 12))
        .cornerRadius(24)
        .shadow(color: Color.orange.opacity(0.2), radius: 10, y: -2)
        .padding(.horizontal, 8)
        .padding(.bottom, 6)
    }
    
    private func roomNavButton(mode: RoomMode, icon: String, label: String) -> some View {
        let isSelected = gameState.currentRoomMode == mode
        return Button {
            gameState.switchRoom(mode)
        } label: {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: isSelected ? 18 : 15, weight: .bold))
                Text(label)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
            }
            .foregroundColor(isSelected ? .white : Color(red: 0.35, green: 0.25, blue: 0.2))
            .frame(maxWidth: .infinity)
            .padding(.vertical, isSelected ? 6 : 4)
            .background(isSelected ? LinearGradient(colors: [.orange, Color(red: 1.0, green: 0.45, blue: 0.2)], startPoint: .topLeading, endPoint: .bottomTrailing) : nil)
            .cornerRadius(isSelected ? 16 : 0)
        }
    }
    
    private func actionNavButton(icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .bold))
                Text(label)
                    .font(.system(size: 9, weight: .bold, design: .rounded))
            }
            .foregroundColor(Color(red: 0.35, green: 0.25, blue: 0.2))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
    }
    
    // =========================================================================
    // TÜRKÇE SESLİ KOMUTLARA CANLI TEPKİLER
    // =========================================================================
    private func handleSpeechCommand(_ cmd: String) {
        switch cmd {
        case "food":
            gameState.switchRoom(.kitchen)
            gameState.showSpeech("Karnım acıkmıştı, harika bir yemek saati! 🥕😋", duration: 3.0)
            SoundEffectsSynthesizer.shared.playPop()
            HapticsManager.shared.select()
        case "sleep":
            gameState.switchRoom(.bedroom)
            gameState.showSpeech("Esnedimm... Tatlı rüyalar! 🌙⭐💤", duration: 3.0)
            HapticsManager.shared.light()
        case "bath":
            gameState.switchRoom(.bath)
            gameState.showSpeech("Mis gibi köpüklü banyo vakti! 🛁🫧✨", duration: 3.0)
            SoundEffectsSynthesizer.shared.playChime()
        case "dance":
            gameState.showSpeech("Hadi dans edip enerjimizi atalım! 💃🎉🎵", duration: 3.0)
            SoundEffectsSynthesizer.shared.playFanfare()
            HapticsManager.shared.success()
        case "love":
            gameState.showSpeech("Ben de seni çooook seviyorum! 💖🌟✨", duration: 3.5)
            SoundEffectsSynthesizer.shared.playPurr()
            HapticsManager.shared.purr()
        case "meow":
            if characterManager.activeCharacter.traits.isAnimal && characterManager.activeCharacter.traits.animalType == "cat" {
                gameState.showSpeech("Miyavvv! Mırrr... 🐱🐾", duration: 2.5)
                SoundEffectsSynthesizer.shared.playMeow()
            } else {
                gameState.showSpeech("Miyavv! Kedi gibi mırıldanıyorum! 🐱✨", duration: 2.5)
                SoundEffectsSynthesizer.shared.playPurr()
            }
        default:
            break
        }
    }
}
