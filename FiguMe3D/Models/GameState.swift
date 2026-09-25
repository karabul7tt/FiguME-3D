import SwiftUI
import Combine

enum RoomMode: String, CaseIterable {
    case living = "living"
    case kitchen = "kitchen"
    case bath = "bath"
    case bedroom = "bedroom"
    case closet = "closet"
}

@MainActor
class GameState: ObservableObject {
    @Published var hunger: Double = 80.0
    @Published var happiness: Double = 90.0
    @Published var energy: Double = 85.0
    @Published var coins: Int = 150
    @Published var level: Int = 1
    @Published var xp: Int = 0
    @Published var xpNeeded: Int = 100
    
    @Published var currentRoomMode: RoomMode = .living
    @Published var speechBubbleText: String = "İiihaha! Selam kral, havuzdan yeni çıktım! 🐴📸"
    @Published var showSpeechBubble: Bool = true
    
    // Gardırop Donanımları (Karakterin Üstünde Birebir Görünür)
    @Published var currentHeadwear: String = "sunglasses" // Başlık / Şapka / Gözlük
    @Published var currentOutfit: String = "towel_white"  // Kıyafet / Havlu / Kostüm
    @Published var currentAccessory: String = "none_acc"  // Madalya / Gitar / Balon
    @Published var currentRoomTheme: String = "pool_room" // Duvar Kağıdı / Oda Teması
    
    // Geriye dönük uyumluluk
    var currentBow: String {
        get { currentHeadwear }
        set { currentHeadwear = newValue }
    }
    var currentRoom: String {
        get { currentRoomTheme }
        set { currentRoomTheme = newValue }
    }
    
    var isSleeping: Bool {
        currentRoomMode == .bedroom
    }
    
    private var decayTimer: AnyCancellable?
    private var speechTimer: AnyCancellable?
    private var cloudSyncCancellable: AnyCancellable?
    
    init() {
        loadData()
        startDecayTimer()
        cloudSyncCancellable = NotificationCenter.default.publisher(for: NSNotification.Name("FiguMeCloudDataDidUpdate"))
            .sink { [weak self] _ in
                self?.loadData()
            }
    }
    
    func showSpeech(_ text: String, duration: TimeInterval = 3.0) {
        speechBubbleText = text
        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
            showSpeechBubble = true
        }
        speechTimer?.cancel()
        speechTimer = Just(())
            .delay(for: .seconds(duration), scheduler: RunLoop.main)
            .sink { [weak self] in
                withAnimation(.easeOut(duration: 0.3)) {
                    self?.showSpeechBubble = false
                }
            }
    }
    
    func addCoins(_ amount: Int) {
        coins += amount
        saveData()
    }
    
    func addXP(_ amount: Int) {
        xp += amount
        if xp >= xpNeeded {
            xp -= xpNeeded
            level += 1
            xpNeeded = Int(Double(xpNeeded) * 1.35)
            coins += 50
            showSpeech("İiihaha! Seviye \(level) oldum kral! +50 🎀 Hediye! 👑🐴", duration: 4.0)
            HapticsManager.shared.success()
        }
        saveData()
    }
    
    func feed(hungerBoost: Double, happinessBoost: Double, coinsEarned: Int) {
        hunger = min(100.0, hunger + hungerBoost)
        happiness = min(100.0, happiness + happinessBoost)
        addCoins(coinsEarned)
        addXP(15)
        saveData()
    }
    
    func bathe() {
        happiness = min(100.0, happiness + 25.0)
        addCoins(10)
        addXP(20)
        saveData()
    }
    
    func switchRoom(_ mode: RoomMode) {
        currentRoomMode = mode
        HapticsManager.shared.select()
        SoundEffectsSynthesizer.shared.playPop()
        
        switch mode {
        case .living:
            showSpeech("Aynadan bir selfie daha patlatayım! 📸🐴", duration: 2.5)
        case .kitchen:
            showSpeech("Karnım fena acıktı, havuç saman ne varsa ver kral! 🥕🌾", duration: 2.5)
        case .bath:
            showSpeech("Havuz suyu klorluydu, güzelce sabunla beni! 🧼🚿", duration: 2.5)
        case .bedroom:
            showSpeech("İyi geceler kral... Çok yüzdüm uykum geldi... Zzz 🌙🐴", duration: 3.0)
        case .closet:
            showSpeech("Gardırop odama hoş geldin! Bugün hangi tarzı giyelim? 👔✨", duration: 3.0)
        }
    }
    
    private func startDecayTimer() {
        decayTimer = Timer.publish(every: 30.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self else { return }
                if self.isSleeping {
                    self.energy = min(100.0, self.energy + 8.0)
                } else {
                    self.hunger = max(0.0, self.hunger - 2.0)
                    self.happiness = max(0.0, self.happiness - 1.5)
                    self.energy = max(0.0, self.energy - 1.2)
                }
                self.saveData()
            }
    }
    
    private func loadData() {
        if let dict = FiguMePersistenceManager.shared.loadGameState() ?? (UserDefaults.standard.data(forKey: "FiguMe_State").flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: Any] }) {
            hunger = dict["hunger"] as? Double ?? 80.0
            happiness = dict["happiness"] as? Double ?? 90.0
            energy = dict["energy"] as? Double ?? 85.0
            coins = dict["coins"] as? Int ?? 150
            level = dict["level"] as? Int ?? 1
            xp = dict["xp"] as? Int ?? 0
            xpNeeded = dict["xpNeeded"] as? Int ?? 100
            currentHeadwear = dict["currentHeadwear"] as? String ?? "sunglasses"
            currentOutfit = dict["currentOutfit"] as? String ?? "towel_white"
            currentAccessory = dict["currentAccessory"] as? String ?? "none_acc"
            currentRoomTheme = dict["currentRoomTheme"] as? String ?? "pool_room"
        }
    }
    
    func saveData() {
        let dict: [String: Any] = [
            "hunger": hunger,
            "happiness": happiness,
            "energy": energy,
            "coins": coins,
            "level": level,
            "xp": xp,
            "xpNeeded": xpNeeded,
            "currentHeadwear": currentHeadwear,
            "currentOutfit": currentOutfit,
            "currentAccessory": currentAccessory,
            "currentRoomTheme": currentRoomTheme
        ]
        FiguMePersistenceManager.shared.saveGameState(dict: dict)
        if let data = try? JSONSerialization.data(withJSONObject: dict) {
            UserDefaults.standard.set(data, forKey: "FiguMe_State")
        }
    }
}
