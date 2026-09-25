import SwiftUI

struct FoodItem: Identifiable, Hashable {
    let id: String
    let name: String
    let emoji: String
    let hunger: Double
    let happiness: Double
    let price: Int
    
    static let allFoods: [FoodItem] = [
        FoodItem(id: "carrot", name: "Taze Havuç", emoji: "🥕", hunger: 25, happiness: 15, price: 0),
        FoodItem(id: "apple", name: "Kırmızı Elma", emoji: "🍎", hunger: 20, happiness: 10, price: 0),
        FoodItem(id: "hay", name: "Altın Saman", emoji: "🌾", hunger: 35, happiness: 20, price: 5),
        FoodItem(id: "watermelon", name: "Karpuz", emoji: "🍉", hunger: 30, happiness: 25, price: 10),
        FoodItem(id: "cake", name: "Havuçlu Kek", emoji: "🍰", hunger: 40, happiness: 30, price: 15),
        FoodItem(id: "donut", name: "Tatlı Donut", emoji: "🍩", hunger: 25, happiness: 20, price: 12),
        FoodItem(id: "pizza", name: "Peynirli Pizza", emoji: "🍕", hunger: 45, happiness: 35, price: 20),
        FoodItem(id: "icecream", name: "Çilekli Dondurma", emoji: "🍦", hunger: 20, happiness: 40, price: 15)
    ]
}

enum WardrobeCategory: String, CaseIterable, Identifiable {
    case headwear = "🎩 Şapkalar"
    case outfit = "👕 Kıyafetler"
    case accessory = "💍 Aksesuar"
    case room = "🏠 Odalar"
    
    var id: String { rawValue }
}

struct WardrobeItem: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let icon: String
    let category: String // "headwear", "outfit", "accessory", "room"
    let price: Int
    var isUnlocked: Bool
    
    // Giyildiğinde karakter üstündeki görsel emoji/sembolü
    var overlayEmoji: String {
        icon
    }
    
    static let defaultItems: [WardrobeItem] = [
        // ==========================================
        // 1. ŞAPKALAR & BAŞLIKLAR (headwear)
        // ==========================================
        WardrobeItem(id: "none_head", name: "Başlıksız", icon: "❌", category: "headwear", price: 0, isUnlocked: true),
        WardrobeItem(id: "sunglasses", name: "Havuz Gözlüğü", icon: "🕶️", category: "headwear", price: 0, isUnlocked: true),
        WardrobeItem(id: "cowboy_hat", name: "Kovboy Şapkası", icon: "🤠", category: "headwear", price: 30, isUnlocked: false),
        WardrobeItem(id: "golden_crown", name: "Altın Kral Tacı", icon: "👑", category: "headwear", price: 60, isUnlocked: false),
        WardrobeItem(id: "top_hat", name: "Sihirbaz Şapkası", icon: "🎩", category: "headwear", price: 40, isUnlocked: false),
        WardrobeItem(id: "baseball_cap", name: "Spor Şapka", icon: "🧢", category: "headwear", price: 25, isUnlocked: false),
        WardrobeItem(id: "pink_bow", name: "Pembe Fiyonk", icon: "🎀", category: "headwear", price: 20, isUnlocked: false),
        WardrobeItem(id: "diver_mask", name: "Dalgıç Gözlüğü", icon: "🤿", category: "headwear", price: 45, isUnlocked: false),
        WardrobeItem(id: "party_hat", name: "Parti Külahı", icon: "🥳", category: "headwear", price: 15, isUnlocked: false),
        
        // ==========================================
        // 2. KIYAFETLER & KOSTÜMLER (outfit)
        // ==========================================
        WardrobeItem(id: "shirt_classic", name: "İtalyan Gömlek", icon: "👔", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "tuxedo", name: "Şık Smokin", icon: "🤵", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "hoodie_orange", name: "Koleksiyon Hoodie", icon: "🧥", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "tshirt_sport", name: "Spor Tişört", icon: "👕", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "towel_white", name: "Beyaz Havlu", icon: "🧖‍♂️", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "superhero_cape", name: "Süper Pelerin", icon: "🦸‍♂️", category: "outfit", price: 0, isUnlocked: true),
        WardrobeItem(id: "karate_gi", name: "Karate Kuşağı", icon: "🥋", category: "outfit", price: 20, isUnlocked: false),
        WardrobeItem(id: "bath_robe_pink", name: "Pembe Bornoz", icon: "👘", category: "outfit", price: 20, isUnlocked: false),
        WardrobeItem(id: "hawaii_shorts", name: "Hawaii Takımı", icon: "🩳", category: "outfit", price: 20, isUnlocked: false),
        
        // ==========================================
        // 3. AKSESUARLAR & TAKILAR (accessory)
        // ==========================================
        WardrobeItem(id: "none_acc", name: "Aksesuarsız", icon: "❌", category: "accessory", price: 0, isUnlocked: true),
        WardrobeItem(id: "gold_medal", name: "Şampiyon Madalyası", icon: "🥇", category: "accessory", price: 35, isUnlocked: false),
        WardrobeItem(id: "rock_guitar", name: "Elektro Gitar", icon: "🎸", category: "accessory", price: 65, isUnlocked: false),
        WardrobeItem(id: "diamond_watch", name: "Elmas Saat", icon: "⌚", category: "accessory", price: 55, isUnlocked: false),
        WardrobeItem(id: "pink_balloon", name: "Uçan Kalp Balon", icon: "🎈", category: "accessory", price: 20, isUnlocked: false),
        WardrobeItem(id: "magic_wand", name: "Sihirli Asa", icon: "🪄", category: "accessory", price: 50, isUnlocked: false),
        
        // ==========================================
        // 4. ODA TEMALARI & DUVAR KAĞITLARI (room)
        // ==========================================
        WardrobeItem(id: "pool_room", name: "Havuz Başı", icon: "🏊‍♂️", category: "room", price: 0, isUnlocked: true),
        WardrobeItem(id: "royal_castle", name: "Saray Ahırı", icon: "🏰", category: "room", price: 40, isUnlocked: false),
        WardrobeItem(id: "starry_galaxy", name: "Yıldızlı Galaksi", icon: "🌌", category: "room", price: 60, isUnlocked: false),
        WardrobeItem(id: "tropical_beach", name: "Tropikal Plaj", icon: "🏖️", category: "room", price: 45, isUnlocked: false),
        WardrobeItem(id: "candy_land", name: "Şeker Diyarı", icon: "🍭", category: "room", price: 50, isUnlocked: false)
    ]
}
