import SwiftUI
import Combine
import UIKit

enum CharacterStyle: String, CaseIterable, Codable {
    case pixarFigurine = "🎨 3D Pixar / Karikatür Figür"
    case cutePet = "🐱 3D Sevimli Hayvan"
    case superhero = "🦸 3D Süper Kahraman"
    case meme = "🐴 3D Meme Atı"
}

// 3D Karakterin Fotoğraftan Çıkarılan Fiziksel Özellikleri (Gelişmiş & Ayrıntılı)
struct Avatar3DTraits: Codable, Hashable {
    var gender: String = "male"               // "male" (Erkek), "female" (Kadın)
    var skinColorHex: String = "#F5D0A9"      // Ten rengi
    var hairColorHex: String = "#3D2314"      // Saç rengi
    var hairStyle: String = "wavy"            // "short", "wavy", "curly", "long", "bald", "ponytail"
    var hasBeard: Bool = false                // Çene / Yanak Sakalı
    var hasMustache: Bool = false             // Dudak Üstü Bıyık
    var beardColorHex: String = "#3D2314"     // Sakal / Bıyık rengi
    var hasGlasses: Bool = false              // Gözlük
    var hasEyelashes: Bool = false            // Uzun Kadın Kirpikleri
    var outfitType: String = "tshirt"         // "tshirt", "hoodie", "shirt", "suit", "jacket"
    var shirtColorHex: String = "#1E88E5"     // Kıyafetin ana rengi
    var secondaryColorHex: String = "#FFFFFF" // Yaka, iç tişört veya ip detay rengi
    var pantsColorHex: String = "#212121"     // Pantolon / Etek rengi
    var isAnimal: Bool = false                // Hayvan mı insan mı?
    var animalType: String = "horse"          // "horse", "cat", "dog"
    
    // Varsayılan Meme Atı Özellikleri
    static let defaultHorseTraits = Avatar3DTraits(
        gender: "male",
        skinColorHex: "#A05A2C",
        hairColorHex: "#2C1810",
        hairStyle: "short",
        hasBeard: false,
        hasMustache: false,
        beardColorHex: "#2C1810",
        hasGlasses: true,
        hasEyelashes: false,
        outfitType: "tshirt",
        shirtColorHex: "#FFFFFF",
        secondaryColorHex: "#E0E0E0",
        pantsColorHex: "#A05A2C",
        isAnimal: true,
        animalType: "horse"
    )
}

struct CustomCharacter: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var imageFileName: String?
    var isBuiltIn: Bool = false
    var builtInAsset: String? = nil
    var style: CharacterStyle = .pixarFigurine
    var traits: Avatar3DTraits = .defaultHorseTraits
    var createdDate: Date = Date()
    
    var uiImage: UIImage? {
        guard let fileName = imageFileName else { return nil }
        let path = CharacterManager.charactersDirectory.appendingPathComponent(fileName).path
        return UIImage(contentsOfFile: path)
    }
}

class CharacterManager: ObservableObject {
    @MainActor static let shared = CharacterManager()
    
    @Published var characters: [CustomCharacter] = []
    @Published var activeCharacter: CustomCharacter
    
    nonisolated static var charactersDirectory: URL {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        let dir = paths[0].appendingPathComponent("CustomCharacters")
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }
    
    @MainActor
    private init() {
        let defaultHorse = CustomCharacter(
            id: UUID(),
            name: "Havuzlu At (3D)",
            imageFileName: nil,
            isBuiltIn: true,
            builtInAsset: "HelloKitty",
            style: .pixarFigurine,
            traits: .defaultHorseTraits,
            createdDate: Date()
        )
        self.activeCharacter = defaultHorse
        self.characters = [defaultHorse]
        
        loadSavedCharacters()
    }
    
    @MainActor
    func addCharacter(name: String, image: UIImage?, traits: Avatar3DTraits, style: CharacterStyle) {
        var fileName: String? = nil
        if let img = image {
            let nameStr = "char_\(UUID().uuidString).png"
            let fileURL = Self.charactersDirectory.appendingPathComponent(nameStr)
            if let data = img.pngData() {
                try? data.write(to: fileURL)
                fileName = nameStr
            }
        }
        
        let defaultName = traits.gender == "female" ? "Arkadaşım (3D Kadın)" : "Arkadaşım (3D Erkek)"
        let newChar = CustomCharacter(
            id: UUID(),
            name: name.isEmpty ? defaultName : name,
            imageFileName: fileName,
            isBuiltIn: false,
            style: style,
            traits: traits,
            createdDate: Date()
        )
        
        characters.append(newChar)
        activeCharacter = newChar
        saveCharactersList()
        HapticsManager.shared.success()
    }
    
    @MainActor
    func selectCharacter(_ char: CustomCharacter) {
        activeCharacter = char
        HapticsManager.shared.select()
        SoundEffectsSynthesizer.shared.playChime()
    }
    
    @MainActor
    func deleteCharacter(_ char: CustomCharacter) {
        guard !char.isBuiltIn else { return }
        if let idx = characters.firstIndex(where: { $0.id == char.id }) {
            characters.remove(at: idx)
            if let fileName = char.imageFileName {
                let fileURL = Self.charactersDirectory.appendingPathComponent(fileName)
                try? FileManager.default.removeItem(at: fileURL)
            }
            if activeCharacter.id == char.id, let first = characters.first {
                activeCharacter = first
            }
            saveCharactersList()
        }
    }
    
    @MainActor
    private func saveCharactersList() {
        if let data = try? JSONEncoder().encode(characters) {
            UserDefaults.standard.set(data, forKey: "TalkingKitty_CustomCharacters")
        }
    }
    
    @MainActor
    private func loadSavedCharacters() {
        if let data = UserDefaults.standard.data(forKey: "TalkingKitty_CustomCharacters"),
           let list = try? JSONDecoder().decode([CustomCharacter].self, from: data) {
            self.characters = list
            if let first = list.first {
                self.activeCharacter = first
            }
        }
    }
}
