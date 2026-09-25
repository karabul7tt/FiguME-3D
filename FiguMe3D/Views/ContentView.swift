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
    @State private var showSettings = false
    @State private var showBlindBox = false
    @State private var showStickers = false
    @State private var showWidgetSimulator = false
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
                
                // Sevimli Talking Figurine Ses Tekrarlayıcı Kapsülü
                repeaterPill
                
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
        // Ayarlar & Gizlilik Politikası
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        // Mini Oyun Tam Ekran
        .fullScreenCover(isPresented: $showMiniGame) {
            MiniGameView(gameState: gameState)
        }
        // Pop Mart Kör Kutu (Blind Box)
        .sheet(isPresented: $showBlindBox) {
            BlindBoxView(gameState: gameState)
        }
        // WhatsApp / iMessage Çıkartma Paketi
        .sheet(isPresented: $showStickers) {
            StickerPackView(gameState: gameState)
        }
        // WidgetKit Kilit & Ana Ekran Önizleyici
        .sheet(isPresented: $showWidgetSimulator) {
            WidgetSimulatorView(gameState: gameState)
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
                
                // Ayarlar & Gizlilik Politikası Butonu
                Button {
                    showSettings = true
                } label: {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(Color(red: 0.35, green: 0.25, blue: 0.2))
                        .padding(6)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: Color.black.opacity(0.08), radius: 2)
                }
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
                
                // Pop Mart Kör Kutu Butonu
                Button {
                    showBlindBox = true
                } label: {
                    HStack(spacing: 3) {
                        Text("🎁")
                        Text("Kör Kutu")
                            .font(.system(size: 11, weight: .heavy, design: .rounded))
                    }
                    .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.05))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 1.0, green: 0.85, blue: 0.4), Color(red: 0.95, green: 0.70, blue: 0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .cornerRadius(14)
                    .shadow(color: Color.yellow.opacity(0.35), radius: 3)
                }
                
                // WhatsApp / iMessage Çıkartma Butonu
                Button {
                    showStickers = true
                } label: {
                    Text("💌")
                        .font(.system(size: 13))
                        .padding(5)
                        .background(Color.white.opacity(0.95))
                        .clipShape(Circle())
                        .shadow(radius: 2)
                }
                
                // Widget Simülatör Butonu
                Button {
                    showWidgetSimulator = true
                } label: {
                    Text("📱")
                        .font(.system(size: 13))
                        .padding(5)
                        .background(Color.white.opacity(0.95))
                        .clipShape(Circle())
                        .shadow(radius: 2)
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
    
    // Sevimli Talking Figurine Ses Tekrarlayıcı Kapsülü
    private var repeaterPill: some View {
        Button {
            audioEngine.triggerManualRepeat()
            HapticsManager.shared.select()
        } label: {
            HStack(spacing: 7) {
                if audioEngine.isPlayingBack {
                    Image(systemName: "speaker.wave.3.fill")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                    Text("Konuşuyor 🎵")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                } else if audioEngine.isUserSpeaking {
                    Circle()
                        .fill(Color.white)
                        .frame(width: 8, height: 8)
                        .scaleEffect(1.0 + CGFloat(audioEngine.audioLevel) * 0.8)
                    Text("Dinliyorum... 🎙️")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                } else {
                    Image(systemName: "mic.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(.white)
                    Text("Beni Tekrarla 🗣️")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                audioEngine.isPlayingBack
                ? LinearGradient(colors: [Color.orange, Color.red], startPoint: .leading, endPoint: .trailing)
                : (audioEngine.isUserSpeaking
                   ? LinearGradient(colors: [Color(red: 0.15, green: 0.75, blue: 0.35), Color.teal], startPoint: .leading, endPoint: .trailing)
                   : LinearGradient(colors: [Color(red: 0.2, green: 0.55, blue: 0.95), Color.indigo], startPoint: .leading, endPoint: .trailing))
            )
            .cornerRadius(18)
            .shadow(color: Color.black.opacity(0.16), radius: 5, y: 2)
            .scaleEffect(audioEngine.isPlayingBack ? 1.06 : (audioEngine.isUserSpeaking ? 1.04 : 1.0))
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: audioEngine.isPlayingBack)
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: audioEngine.isUserSpeaking)
        }
        .padding(.bottom, 4)
    }
    
    // Alt Kontrol Çubuğu
    private var bottomRoomBar: some View {
        HStack(spacing: 0) {
            roomNavButton(mode: .living, icon: "house.fill", label: "Salon")
            roomNavButton(mode: .kitchen, icon: "fork.knife", label: "Mutfak")
            roomNavButton(mode: .bath, icon: "drop.fill", label: "Banyo")
            roomNavButton(mode: .bedroom, icon: "bed.double.fill", label: "Yatak")
            roomNavButton(mode: .closet, icon: "tshirt.fill", label: "Gardırop")
            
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

// =========================================================================
// HAKKINDA & GİZLİLİK POLİTİKASI (APP STORE UYUMLULUK SAYFASI)
// =========================================================================
struct SettingsView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image("icon-1024")
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 56, height: 56)
                            .cornerRadius(12)
                            .shadow(radius: 2)
                        
                        VStack(alignment: .leading, spacing: 3) {
                            Text("FiguMe 3D")
                                .font(.system(size: 17, weight: .heavy, design: .rounded))
                                .foregroundColor(.primary)
                            Text("Sürüm 1.0")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(.secondary)
                            Text("Geliştirici: Mehmet Karabulut")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(.orange)
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                Section(header: Text("Gizlilik ve Güvenlik")) {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "lock.shield.fill")
                            .foregroundColor(.green)
                            .font(.system(size: 18))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("%100 Cihaz İçi İşleme (On-Device)")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                            Text("Kamera, fotoğraf ve ses verileriniz Apple Vision ve AVFoundation ile sadece cihazınızda işlenir. Asla harici bir sunucuya yüklenmez.")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                    }
                    .padding(.vertical, 3)
                    
                    NavigationLink {
                        PrivacyPolicyDetailView()
                    } label: {
                        HStack {
                            Image(systemName: "hand.raised.fill")
                                .foregroundColor(.blue)
                            Text("Gizlilik Politikası Metni")
                                .font(.system(size: 13, weight: .medium, design: .rounded))
                        }
                    }
                }
                
                Section(header: Text("Uygulama Hakkında")) {
                    HStack {
                        Image(systemName: "cube.transparent.fill")
                            .foregroundColor(.purple)
                        Text("3D Motoru")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                        Spacer()
                        Text("Apple SceneKit")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: "waveform")
                            .foregroundColor(.orange)
                        Text("Ses Motoru")
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                        Spacer()
                        Text("Apple AVFoundation")
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
            }
            .navigationTitle("Hakkında & Gizlilik")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundColor(.orange)
                }
            }
        }
    }
}

struct PrivacyPolicyDetailView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("FiguMe 3D Gizlilik Politikası")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .padding(.top, 8)
                
                Text("Son Güncelleme: 24 Eylül 2026")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundColor(.secondary)
                
                Group {
                    Text("1. Kamera ve Fotoğraf Verileri")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("FiguMe 3D, fotoğraflarınızı sevimli bir 3D karikatür figürüne veya evcil hayvana dönüştürmek amacıyla kamera ve galeri erişimi kullanır. Tüm yapay zeka analizleri (ten rengi, saç stili, kıyafet veya kedi/köpek tespiti) tamamen kullanıcının cihazında yerel olarak gerçekleştirilir. Fotoğraflarınız hiçbir harici sunucuya veya üçüncü tarafa gönderilmez.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(Color(white: 0.25))
                    
                    Text("2. Mikrofon ve Ses Verileri")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("Uygulama, söylediğiniz sözleri sevimli figür sesiyle tekrarlamak ve oyun içi sesli komutlara tepki vermek için mikrofon kullanır. Ses kayıtları yalnızca geçici RAM hafızasında işlenir ve tekrarlama bittiğinde silinir. Sesiniz kaydedilmez veya depolanmaz.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(Color(white: 0.25))
                    
                    Text("3. Çocuk ve Aile Güvenliği")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Text("FiguMe 3D her yaştan kullanıcıya yöneliktir ve hiçbir kişisel veri toplamaz, satmaz veya takip (tracking) amacıyla kullanmaz.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundColor(Color(white: 0.25))
                }
            }
            .padding(18)
        }
        .navigationTitle("Gizlilik Politikası")
        .navigationBarTitleDisplayMode(.inline)
    }
}

