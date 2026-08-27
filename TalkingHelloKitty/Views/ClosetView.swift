import SwiftUI

struct ClosetView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    @State private var items = WardrobeItem.defaultItems
    @State private var selectedCategory: WardrobeCategory = .headwear
    
    var filteredItems: [WardrobeItem] {
        switch selectedCategory {
        case .headwear:
            return items.filter { $0.category == "headwear" }
        case .outfit:
            return items.filter { $0.category == "outfit" }
        case .accessory:
            return items.filter { $0.category == "accessory" }
        case .room:
            return items.filter { $0.category == "room" }
        }
    }
    
    var body: some View {
        VStack(spacing: 12) {
            // Sürükleme Tutacağı & Kapat Butonu
            HStack {
                Text("👗 Gardırop & Mağaza")
                    .font(.system(size: 16, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                    .padding(.leading, 18)
                    .padding(.top, 10)
                
                Spacer()
                
                // Mevcut Puan
                HStack(spacing: 4) {
                    Text("🎀")
                    Text("\(gameState.coins)")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundColor(.red)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(Color.white)
                .cornerRadius(12)
                .shadow(radius: 2)
                .padding(.top, 10)
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.6))
                        .padding(.trailing, 16)
                        .padding(.top, 10)
                }
            }
            
            // 4 Kategori Seçici
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WardrobeCategory.allCases) { cat in
                        Button {
                            selectedCategory = cat
                            HapticsManager.shared.select()
                        } label: {
                            Text(cat.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(selectedCategory == cat ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(selectedCategory == cat ? Color.orange : Color.white)
                                .cornerRadius(14)
                                .shadow(color: Color.black.opacity(0.05), radius: 2)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            
            // Yatay Kaydırılabilir Kartlar (Canlı Önizleme ve Giyme)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(filteredItems) { item in
                        let equipped = isEquipped(item)
                        VStack(spacing: 5) {
                            Text(item.icon)
                                .font(.system(size: 36))
                            
                            Text(item.name)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                .lineLimit(1)
                            
                            if item.isUnlocked {
                                Button {
                                    equipItem(item)
                                } label: {
                                    Text(equipped ? "Giyildi ✨" : "Giy")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 4)
                                        .background(equipped ? Color.orange : Color.green)
                                        .cornerRadius(10)
                                }
                            } else {
                                Button {
                                    buyItem(item)
                                } label: {
                                    Text("🎀 \(item.price)")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 4)
                                        .background(Color.orange)
                                        .cornerRadius(10)
                                }
                            }
                        }
                        .padding(10)
                        .frame(width: 115, height: 130)
                        .background(equipped ? Color(red: 1.0, green: 0.94, blue: 0.84) : Color.white)
                        .cornerRadius(18)
                        .overlay(
                            RoundedRectangle(cornerRadius: 18)
                                .stroke(equipped ? Color.orange : Color.gray.opacity(0.18), lineWidth: equipped ? 2.5 : 1)
                        )
                        .shadow(color: Color.black.opacity(0.06), radius: 4)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 4)
            }
            
            Spacer()
        }
        .background(Color(red: 1.0, green: 0.98, blue: 0.95))
        .cornerRadius(24)
        .onAppear {
            loadUnlockedState()
        }
    }
    
    private func isEquipped(_ item: WardrobeItem) -> Bool {
        switch item.category {
        case "headwear": return gameState.currentHeadwear == item.id
        case "outfit": return gameState.currentOutfit == item.id
        case "accessory": return gameState.currentAccessory == item.id
        case "room": return gameState.currentRoomTheme == item.id
        default: return false
        }
    }
    
    private func equipItem(_ item: WardrobeItem) {
        SoundEffectsSynthesizer.shared.playChime()
        HapticsManager.shared.select()
        
        switch item.category {
        case "headwear":
            gameState.currentHeadwear = item.id
            gameState.showSpeech("Yeni başlığım efsane oldu kral! \(item.icon)✨", duration: 2.5)
        case "outfit":
            gameState.currentOutfit = item.id
            gameState.showSpeech("Tarzım yakıyor, süper kostüm! \(item.icon)👔", duration: 2.5)
        case "accessory":
            gameState.currentAccessory = item.id
            gameState.showSpeech("Aksesuarım parlıyor! \(item.icon)💖", duration: 2.5)
        case "room":
            gameState.currentRoomTheme = item.id
            gameState.showSpeech("Odamızın yeni duvar kağıdı muazzam! \(item.icon)🏰", duration: 2.5)
        default: break
        }
        gameState.saveData()
    }
    
    private func buyItem(_ item: WardrobeItem) {
        if gameState.coins >= item.price {
            gameState.coins -= item.price
            if let idx = items.firstIndex(where: { $0.id == item.id }) {
                items[idx].isUnlocked = true
            }
            SoundEffectsSynthesizer.shared.playCoin()
            HapticsManager.shared.success()
            saveUnlockedState()
            equipItem(item)
        } else {
            SoundEffectsSynthesizer.shared.playPop()
            gameState.showSpeech("Yeterli puanın yok kral! Mini oyunda puan topla! 🎮🎀", duration: 3.0)
        }
    }
    
    private func saveUnlockedState() {
        let unlockedIds = items.filter { $0.isUnlocked }.map { $0.id }
        UserDefaults.standard.set(unlockedIds, forKey: "TalkingKitty_UnlockedWardrobe")
    }
    
    private func loadUnlockedState() {
        if let unlockedIds = UserDefaults.standard.stringArray(forKey: "TalkingKitty_UnlockedWardrobe") {
            for i in 0..<items.count {
                if unlockedIds.contains(items[i].id) {
                    items[i].isUnlocked = true
                }
            }
        }
    }
}
