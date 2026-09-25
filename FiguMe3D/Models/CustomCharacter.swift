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
    var outfitType: String = "hoodie"         // "tshirt", "hoodie", "shirt", "suit", "jacket", "collar"
    var shirtColorHex: String = "#FF6D00"     // Kıyafetin ana rengi
    var secondaryColorHex: String = "#FFFFFF" // Yaka, iç tişört veya ip detay rengi
    var pantsColorHex: String = "#212121"     // Pantolon / Etek rengi
    var isAnimal: Bool = false                // Hayvan mı insan mı?
    var animalType: String = "cat"            // "cat", "horse", "dog"
    var eyeColorHex: String = "#2ECC71"       // Göz rengi (kediler veya insan figürleri için)
    var hasHat: Bool = false                  // Şapka / Kep / Bere
    var hatColorHex: String = "#2C3E50"       // Şapka rengi
    
    init(
        gender: String = "male",
        skinColorHex: String = "#F5D0A9",
        hairColorHex: String = "#3D2314",
        hairStyle: String = "wavy",
        hasBeard: Bool = false,
        hasMustache: Bool = false,
        beardColorHex: String = "#3D2314",
        hasGlasses: Bool = false,
        hasEyelashes: Bool = false,
        outfitType: String = "hoodie",
        shirtColorHex: String = "#FF6D00",
        secondaryColorHex: String = "#FFFFFF",
        pantsColorHex: String = "#212121",
        isAnimal: Bool = false,
        animalType: String = "cat",
        eyeColorHex: String = "#2ECC71",
        hasHat: Bool = false,
        hatColorHex: String = "#2C3E50"
    ) {
        self.gender = gender
        self.skinColorHex = skinColorHex
        self.hairColorHex = hairColorHex
        self.hairStyle = hairStyle
        self.hasBeard = hasBeard
        self.hasMustache = hasMustache
        self.beardColorHex = beardColorHex
        self.hasGlasses = hasGlasses
        self.hasEyelashes = hasEyelashes
        self.outfitType = outfitType
        self.shirtColorHex = shirtColorHex
        self.secondaryColorHex = secondaryColorHex
        self.pantsColorHex = pantsColorHex
        self.isAnimal = isAnimal
        self.animalType = animalType
        self.eyeColorHex = eyeColorHex
        self.hasHat = hasHat
        self.hatColorHex = hatColorHex
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.gender = try container.decodeIfPresent(String.self, forKey: .gender) ?? "male"
        self.skinColorHex = try container.decodeIfPresent(String.self, forKey: .skinColorHex) ?? "#F5D0A9"
        self.hairColorHex = try container.decodeIfPresent(String.self, forKey: .hairColorHex) ?? "#3D2314"
        self.hairStyle = try container.decodeIfPresent(String.self, forKey: .hairStyle) ?? "wavy"
        self.hasBeard = try container.decodeIfPresent(Bool.self, forKey: .hasBeard) ?? false
        self.hasMustache = try container.decodeIfPresent(Bool.self, forKey: .hasMustache) ?? false
        self.beardColorHex = try container.decodeIfPresent(String.self, forKey: .beardColorHex) ?? "#3D2314"
        self.hasGlasses = try container.decodeIfPresent(Bool.self, forKey: .hasGlasses) ?? false
        self.hasEyelashes = try container.decodeIfPresent(Bool.self, forKey: .hasEyelashes) ?? false
        self.outfitType = try container.decodeIfPresent(String.self, forKey: .outfitType) ?? "hoodie"
        self.shirtColorHex = try container.decodeIfPresent(String.self, forKey: .shirtColorHex) ?? "#FF6D00"
        self.secondaryColorHex = try container.decodeIfPresent(String.self, forKey: .secondaryColorHex) ?? "#FFFFFF"
        self.pantsColorHex = try container.decodeIfPresent(String.self, forKey: .pantsColorHex) ?? "#212121"
        self.isAnimal = try container.decodeIfPresent(Bool.self, forKey: .isAnimal) ?? false
        self.animalType = try container.decodeIfPresent(String.self, forKey: .animalType) ?? "cat"
        self.eyeColorHex = try container.decodeIfPresent(String.self, forKey: .eyeColorHex) ?? "#2ECC71"
        self.hasHat = try container.decodeIfPresent(Bool.self, forKey: .hasHat) ?? false
        self.hatColorHex = try container.decodeIfPresent(String.self, forKey: .hatColorHex) ?? "#2C3E50"
    }
    
    // Varsayılan 3D İnsan Figürü (Şık Kapüşonlu Sweatshirt)
    static let defaultFigurineTraits = Avatar3DTraits(
        gender: "male",
        skinColorHex: "#F5D0A9",
        hairColorHex: "#3D2314",
        hairStyle: "wavy",
        hasBeard: false,
        hasMustache: false,
        beardColorHex: "#3D2314",
        hasGlasses: false,
        hasEyelashes: false,
        outfitType: "hoodie",
        shirtColorHex: "#FF6D00",
        secondaryColorHex: "#FFFFFF",
        pantsColorHex: "#212121",
        isAnimal: false,
        animalType: "human",
        eyeColorHex: "#2C3E50",
        hasHat: false,
        hatColorHex: "#2C3E50"
    )
    
    // Varsayılan Sevimli 3D Kedi Figürü (Sarman / Zümrüt Gözlü)
    static let defaultCatTraits = Avatar3DTraits(
        gender: "female",
        skinColorHex: "#E67E22",
        hairColorHex: "#D35400",
        hairStyle: "short",
        hasBeard: false,
        hasMustache: false,
        beardColorHex: "#D35400",
        hasGlasses: false,
        hasEyelashes: false,
        outfitType: "collar",
        shirtColorHex: "#E74C3C",
        secondaryColorHex: "#FFF5E6",
        pantsColorHex: "#E67E22",
        isAnimal: true,
        animalType: "cat",
        eyeColorHex: "#2ECC71",
        hasHat: false,
        hatColorHex: "#E74C3C"
    )
    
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
        animalType: "horse",
        eyeColorHex: "#000000",
        hasHat: false,
        hatColorHex: "#2C3E50"
    )
}

struct CustomCharacter: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var name: String
    var imageFileName: String?
    var isBuiltIn: Bool = false
    var builtInAsset: String? = nil
    var style: CharacterStyle = .pixarFigurine
    var traits: Avatar3DTraits = .defaultFigurineTraits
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
    private var cloudSyncCancellable: AnyCancellable?
    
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
        let defaultFiguMe = CustomCharacter(
            id: UUID(),
            name: "FiguMe (3D)",
            imageFileName: nil,
            isBuiltIn: false,
            builtInAsset: nil,
            style: .pixarFigurine,
            traits: .defaultFigurineTraits,
            createdDate: Date()
        )
        let defaultCat = CustomCharacter(
            id: UUID(),
            name: "Pamuk (Kedi 🐱)",
            imageFileName: nil,
            isBuiltIn: false,
            builtInAsset: nil,
            style: .cutePet,
            traits: .defaultCatTraits,
            createdDate: Date()
        )
        let defaultHorse = CustomCharacter(
            id: UUID(),
            name: "Havuzlu At (3D)",
            imageFileName: nil,
            isBuiltIn: true,
            builtInAsset: "FiguMe",
            style: .meme,
            traits: .defaultHorseTraits,
            createdDate: Date()
        )
        
        // Başlangıçta at yerine 3D FiguMe aktif gelir
        self.activeCharacter = defaultFiguMe
        self.characters = [defaultFiguMe, defaultCat, defaultHorse]
        
        loadSavedCharacters()
        
        cloudSyncCancellable = NotificationCenter.default.publisher(for: NSNotification.Name("FiguMeCloudDataDidUpdate"))
            .sink { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.loadSavedCharacters()
                }
            }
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
        
        let defaultName: String
        if traits.isAnimal {
            if traits.animalType == "dog" {
                defaultName = "Köpeğim (3D 🐶)"
            } else if traits.animalType == "cat" {
                defaultName = "Kedim (3D 🐱)"
            } else {
                defaultName = "Evcil Hayvanım (3D 🐾)"
            }
        } else {
            defaultName = traits.gender == "female" ? "Arkadaşım (3D Kadın)" : "Arkadaşım (3D Erkek)"
        }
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
    func updateActiveCharacterTraits(_ traits: Avatar3DTraits) {
        activeCharacter.traits = traits
        if let idx = characters.firstIndex(where: { $0.id == activeCharacter.id }) {
            characters[idx].traits = traits
        }
        saveCharactersList()
    }
    
    @MainActor
    func saveCharactersList() {
        if let data = try? JSONEncoder().encode(characters) {
            FiguMePersistenceManager.shared.saveCharactersData(data)
            UserDefaults.standard.set(data, forKey: "FiguMe_CustomCharacters")
        }
    }
    
    @MainActor
    private func loadSavedCharacters() {
        let data = FiguMePersistenceManager.shared.loadCharactersData() ?? UserDefaults.standard.data(forKey: "FiguMe_CustomCharacters")
        if let data = data,
           let list = try? JSONDecoder().decode([CustomCharacter].self, from: data) {
            self.characters = list
            if let first = list.first {
                self.activeCharacter = first
            }
        }
    }
}
