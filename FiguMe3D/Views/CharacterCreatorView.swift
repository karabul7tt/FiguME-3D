import SwiftUI
import PhotosUI

struct CharacterCreatorView: View {
    @ObservedObject var characterManager = CharacterManager.shared
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedPhotoItem: PhotosPickerItem?
    @State private var selectedImage: UIImage?
    @State private var showCamera: Bool = false
    @State private var characterName: String = ""
    @State private var selectedStyle: CharacterStyle = .pixarFigurine
    @State private var isCatMode: Bool = false
    
    @State private var extractedTraits = Avatar3DTraits(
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
        eyeColorHex: "#2ECC71"
    )
    
    @State private var isProcessing: Bool = false
    @State private var processingStatus: String = "Yapay Zeka Taranıyor..."
    @State private var analysisSuccessBadge: String? = nil
    
    let outfitOptions = [
        ("hoodie", "🧥 Hoodie (Sweatshirt Şapkalı)"),
        ("shirt", "👔 Gömlek (3D İncili Düğmeli)"),
        ("tshirt", "👕 Tişört (Kısa Kol & Yaka)"),
        ("suit", "🤵 Takım (Düğmeli & Mendilli)")
    ]
    
    let hairOptions = [
        ("wavy", "🌊 Dalgalı"),
        ("short", "✂️ Kısa"),
        ("curly", "🌀 Kıvırcık"),
        ("long", "👩‍🦰 Uzun"),
        ("ponytail", "🎀 Topuz"),
        ("bald", "👨‍🦲 Kel/Tıraşlı")
    ]
    
    // Kedi Kürk Paleti
    let catFurColors = [
        ("#E67E22", "Sarman Turuncu"),
        ("#222226", "Gece Siyahı"),
        ("#FFFFFF", "Kar Beyazı"),
        ("#7F8C8D", "Duman Grisi"),
        ("#D2B48C", "Sütlü Kahve / Siyam"),
        ("#F39C12", "Altın Sarısı")
    ]
    
    // Kedi Göz Renkleri
    let catEyeColors = [
        ("#2ECC71", "🟢 Zümrüt Yeşili"),
        ("#F1C40F", "🟡 Altın Kehribar"),
        ("#3498DB", "🔵 Safir Mavisi"),
        ("#E67E22", "🟠 Bakır / Kahve")
    ]
    
    // Kedi Tasma Renkleri
    let catCollarColors = [
        "#E74C3C", "#E67E22", "#3498DB", "#E91E63", "#9B59B6", "#212121"
    ]
    
    // İnsan Göz Renkleri (İris)
    let humanEyeColors = [
        ("#2ECC71", "🟢 Zümrüt Yeşili"),
        ("#3498DB", "🔵 Safir Mavisi"),
        ("#B7950B", "🟡 Ela / Bal"),
        ("#4A235A", "🟤 Sıcak Kahve"),
        ("#1A1A1A", "⚫ Derin Koyu")
    ]
    
    // Şapka Renkleri
    let hatColors = [
        "#2C3E50", "#E74C3C", "#2980B9", "#27AE60", "#F39C12", "#111111", "#FFFFFF"
    ]
    
    // Pantolon Renkleri
    let pantsColors = [
        ("#2B4C7E", "Kot Mavisi"),
        ("#212121", "Gece Siyahı"),
        ("#D2B48C", "Bej Chino"),
        ("#7F8C8D", "Kül Grisi"),
        ("#1B2631", "Lacivert")
    ]
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(colors: [Color(red: 1.0, green: 0.96, blue: 0.94), Color(red: 1.0, green: 0.9, blue: 0.85)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 16) {
                        // Başlık
                        VStack(spacing: 4) {
                            Text("🎨 3D FiguMe & Pet Stüdyosu")
                                .font(.system(size: 20, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                            
                            Text("İster kendini ister sevimli kedini çek! Saç, kıyafet düğmeleri, kapüşon şapkası veya kedi kürk/göz rengin 1'e 1 3D modele aktarılsın!")
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundColor(Color(red: 0.5, green: 0.35, blue: 0.25))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 16)
                        }
                        .padding(.top, 6)
                        
                        // Model Türü Seçici (İnsan vs. Kedi)
                        HStack(spacing: 10) {
                            Button {
                                isCatMode = false
                                extractedTraits.isAnimal = false
                                extractedTraits.animalType = "human"
                                selectedStyle = .pixarFigurine
                                if characterName.contains("Kedi") || characterName.contains("Pamuk") {
                                    characterName = ""
                                }
                                HapticsManager.shared.select()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "person.crop.circle.fill")
                                    Text("👤 3D İnsan Figürü")
                                }
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(!isCatMode ? .white : Color(red: 0.35, green: 0.2, blue: 0.1))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(!isCatMode ? LinearGradient(colors: [.orange, Color(red: 1.0, green: 0.45, blue: 0.2)], startPoint: .leading, endPoint: .trailing) : LinearGradient(colors: [.white, .white], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(14)
                                .shadow(color: Color.black.opacity(0.06), radius: 3)
                            }
                            
                            Button {
                                isCatMode = true
                                extractedTraits.isAnimal = true
                                extractedTraits.animalType = "cat"
                                selectedStyle = .cutePet
                                if characterName.isEmpty || characterName.contains("Arkadaşım") {
                                    characterName = "Pamuk (Kedi 🐱)"
                                }
                                HapticsManager.shared.select()
                            } label: {
                                HStack(spacing: 6) {
                                    Text("🐱")
                                    Text("3D Kedi & Pet")
                                }
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(isCatMode ? .white : Color(red: 0.35, green: 0.2, blue: 0.1))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 9)
                                .background(isCatMode ? LinearGradient(colors: [Color.purple, Color(red: 0.7, green: 0.3, blue: 0.9)], startPoint: .leading, endPoint: .trailing) : LinearGradient(colors: [.white, .white], startPoint: .leading, endPoint: .trailing))
                                .cornerRadius(14)
                                .shadow(color: Color.black.opacity(0.06), radius: 3)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // Kamera Çek & Galeri Seç Butonları
                        HStack(spacing: 12) {
                            Button {
                                showCamera = true
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "camera.fill")
                                    Text(isCatMode ? "Kedini Çek 📸" : "Fotoğraf Çek 📸")
                                }
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.vertical, 11)
                                .padding(.horizontal, 16)
                                .background(isCatMode ? Color.purple : Color.orange)
                                .cornerRadius(16)
                                .shadow(color: (isCatMode ? Color.purple : Color.orange).opacity(0.35), radius: 6, y: 3)
                            }
                            
                            PhotosPicker(selection: $selectedPhotoItem, matching: .images) {
                                HStack(spacing: 6) {
                                    Image(systemName: "photo.on.rectangle.angled")
                                    Text("Galeriden Seç 🖼️")
                                }
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.3, green: 0.2, blue: 0.1))
                                .padding(.vertical, 11)
                                .padding(.horizontal, 16)
                                .background(Color.white)
                                .cornerRadius(16)
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.orange.opacity(0.4), lineWidth: 1.5))
                            }
                        }
                        
                        // Canlı 3D Önizleme & Fotoğraf Karşılaştırma
                        HStack(spacing: 14) {
                            ZStack {
                                if let img = selectedImage {
                                    Image(uiImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 130, height: 160)
                                        .cornerRadius(18)
                                        .clipped()
                                        .shadow(radius: 4)
                                } else {
                                    VStack(spacing: 6) {
                                        Image(systemName: isCatMode ? "pawprint.fill" : "person.crop.circle.badge.camera.fill")
                                            .font(.system(size: 36))
                                            .foregroundColor((isCatMode ? Color.purple : Color.orange).opacity(0.7))
                                        Text(isCatMode ? "Kedi Fotoğrafı" : "Fotoğraf Çek")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(.gray)
                                    }
                                    .frame(width: 130, height: 160)
                                    .background(Color.white)
                                    .cornerRadius(18)
                                }
                            }
                            
                            // Canlı 3D Model (İnsan veya Kedi)
                            VStack(spacing: 4) {
                                Roblox3DSceneView(
                                    gameState: GameState(),
                                    audioEngine: AudioEngineManager.shared,
                                    traits: extractedTraits,
                                    isFeeding: false,
                                    onPet: {}
                                )
                                .frame(width: 160, height: 160)
                                .background(Color.white.opacity(0.85))
                                .cornerRadius(18)
                                .shadow(color: Color.orange.opacity(0.15), radius: 6)
                                
                                Text(isCatMode ? (extractedTraits.animalType == "dog" ? "3D Sevimli Köpek Figürü 🐶✨" : "3D Sevimli Kedi Figürü 🐱✨") : (extractedTraits.gender == "female" ? "3D Kadın Figürü 👩✨" : "3D Erkek Figürü 👨✨"))
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(isCatMode ? .purple : .orange)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // Yapay Zeka Tespit Rozetleri & Analiz Kartı
                        if let badge = analysisSuccessBadge {
                            VStack(spacing: 6) {
                                HStack(spacing: 4) {
                                    Image(systemName: "checkmark.seal.fill")
                                        .foregroundColor(.green)
                                    Text(badge)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 0.2, green: 0.4, blue: 0.2))
                                }
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.green.opacity(0.12))
                                .cornerRadius(12)
                                
                                if !isCatMode {
                                    HStack(spacing: 8) {
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(Color(uiColor: UIColor.fromHex(extractedTraits.eyeColorHex)))
                                                .frame(width: 9, height: 9)
                                            Text("Göz Rengi")
                                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                                .foregroundColor(Color(red: 0.3, green: 0.25, blue: 0.2))
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color.white)
                                        .cornerRadius(8)
                                        
                                        HStack(spacing: 4) {
                                            Circle()
                                                .fill(Color(uiColor: UIColor.fromHex(extractedTraits.pantsColorHex)))
                                                .frame(width: 9, height: 9)
                                            Text("Pantolon")
                                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                                .foregroundColor(Color(red: 0.3, green: 0.25, blue: 0.2))
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color.white)
                                        .cornerRadius(8)
                                        
                                        HStack(spacing: 4) {
                                            Text(extractedTraits.hasHat ? "🧢 Şapkalı" : "🧢 Şapkasız")
                                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                                .foregroundColor(Color(red: 0.3, green: 0.25, blue: 0.2))
                                        }
                                        .padding(.horizontal, 7)
                                        .padding(.vertical, 3)
                                        .background(Color.white)
                                        .cornerRadius(8)
                                    }
                                }
                            }
                        }
                        
                        if isCatMode {
                            // ==========================================
                            // 🐾 KEDİ ÖZELLEŞTİRME KONTROLLERİ
                            // ==========================================
                            VStack(alignment: .leading, spacing: 10) {
                                Text("Kedi Özellikleri & Kürk Rengi:")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                                
                                // Kürk Rengi Seçici
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Kürk Rengi:")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 0.3, green: 0.2, blue: 0.1))
                                    
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack(spacing: 8) {
                                            ForEach(catFurColors, id: \.0) { colorHex, name in
                                                Button {
                                                    extractedTraits.hairColorHex = colorHex
                                                    extractedTraits.skinColorHex = colorHex
                                                    extractedTraits.pantsColorHex = colorHex
                                                    HapticsManager.shared.select()
                                                } label: {
                                                    HStack(spacing: 4) {
                                                        Circle()
                                                            .fill(Color(uiColor: UIColor.fromHex(colorHex)))
                                                            .frame(width: 16, height: 16)
                                                            .overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                                                        Text(name)
                                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                                    }
                                                    .foregroundColor(extractedTraits.hairColorHex.uppercased() == colorHex.uppercased() ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(extractedTraits.hairColorHex.uppercased() == colorHex.uppercased() ? Color.purple : Color.white)
                                                    .cornerRadius(10)
                                                    .shadow(color: Color.black.opacity(0.04), radius: 2)
                                                }
                                            }
                                        }
                                    }
                                }
                                
                                // Göz Rengi Seçici
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("Göz Rengi:")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 0.3, green: 0.2, blue: 0.1))
                                    
                                    HStack(spacing: 8) {
                                        ForEach(catEyeColors, id: \.0) { hex, label in
                                            Button {
                                                extractedTraits.eyeColorHex = hex
                                                HapticsManager.shared.select()
                                            } label: {
                                                Text(label)
                                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                                    .foregroundColor(extractedTraits.eyeColorHex.uppercased() == hex.uppercased() ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                    .padding(.horizontal, 8)
                                                    .padding(.vertical, 6)
                                                    .background(extractedTraits.eyeColorHex.uppercased() == hex.uppercased() ? Color.purple : Color.white)
                                                    .cornerRadius(10)
                                            }
                                        }
                                    }
                                }
                                
                                // Tasma Rengi & Altın Zil
                                HStack {
                                    Text("Tasma Rengi:")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundColor(Color(red: 0.3, green: 0.2, blue: 0.1))
                                    Spacer()
                                    HStack(spacing: 6) {
                                        ForEach(catCollarColors, id: \.self) { cHex in
                                            Circle()
                                                .fill(Color(uiColor: UIColor.fromHex(cHex)))
                                                .frame(width: 22, height: 22)
                                                .overlay(
                                                    Circle().stroke(Color.black, lineWidth: extractedTraits.shirtColorHex.uppercased() == cHex.uppercased() ? 2.5 : 0)
                                                )
                                                .onTapGesture {
                                                    extractedTraits.shirtColorHex = cHex
                                                }
                                        }
                                    }
                                }
                                .padding(8)
                                .background(Color.white)
                                .cornerRadius(12)
                            }
                            .padding(.horizontal, 24)
                        } else {
                            // ==========================================
                            // 👤 İNSAN ÖZELLEŞTİRME KONTROLLERİ
                            // ==========================================
                            // Cinsiyet Seçimi
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Cinsiyet Modeli:")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                                
                                HStack(spacing: 12) {
                                    Button {
                                        extractedTraits.gender = "male"
                                        extractedTraits.hasEyelashes = false
                                        if extractedTraits.hairStyle == "long" { extractedTraits.hairStyle = "wavy" }
                                        HapticsManager.shared.select()
                                    } label: {
                                        HStack {
                                            Text("👨 Erkek Modeli")
                                        }
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(extractedTraits.gender == "male" ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(extractedTraits.gender == "male" ? Color.blue : Color.white)
                                        .cornerRadius(12)
                                    }
                                    
                                    Button {
                                        extractedTraits.gender = "female"
                                        extractedTraits.hasBeard = false
                                        extractedTraits.hasMustache = false
                                        extractedTraits.hasEyelashes = true
                                        extractedTraits.hairStyle = "long"
                                        HapticsManager.shared.select()
                                    } label: {
                                        HStack {
                                            Text("👩 Kadın Modeli")
                                        }
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundColor(extractedTraits.gender == "female" ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(extractedTraits.gender == "female" ? Color.pink : Color.white)
                                        .cornerRadius(12)
                                    }
                                }
                            }
                            .padding(.horizontal, 24)
                            
                            // Saç Modeli Seçimi
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Saç Kesimi & Modeli:")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 6) {
                                        ForEach(hairOptions, id: \.0) { opt in
                                            Button {
                                                extractedTraits.hairStyle = opt.0
                                                HapticsManager.shared.select()
                                            } label: {
                                                Text(opt.1)
                                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                                    .foregroundColor(extractedTraits.hairStyle == opt.0 ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                    .padding(.horizontal, 10)
                                                    .padding(.vertical, 6)
                                                    .background(extractedTraits.hairStyle == opt.0 ? Color.orange : Color.white)
                                                    .cornerRadius(10)
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 24)
                            
                            // Kıyafet ve Fiziksel Ayarlar
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Kıyafet ve Belirgin Detaylar:")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                                
                                VStack(spacing: 8) {
                                    // Kıyafet Türü (Hoodie Şapkası, Gömlek Düğmeleri vb.)
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Kıyafet Modeli:")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.3, green: 0.2, blue: 0.1))
                                        
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 6) {
                                                ForEach(outfitOptions, id: \.0) { opt in
                                                    Button {
                                                        extractedTraits.outfitType = opt.0
                                                        HapticsManager.shared.select()
                                                    } label: {
                                                        Text(opt.1)
                                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                                            .foregroundColor(extractedTraits.outfitType == opt.0 ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                            .padding(.horizontal, 10)
                                                            .padding(.vertical, 6)
                                                            .background(extractedTraits.outfitType == opt.0 ? Color.orange : Color(red: 0.95, green: 0.95, blue: 0.95))
                                                            .cornerRadius(10)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    
                                    // Sakal & Bıyık Kontrolleri
                                    if extractedTraits.gender == "male" {
                                        HStack(spacing: 8) {
                                            Toggle(isOn: $extractedTraits.hasMustache) {
                                                Text("👨 Bıyık")
                                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                                    .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                            }
                                            .padding(8)
                                            .background(Color.white)
                                            .cornerRadius(12)
                                            
                                            Toggle(isOn: $extractedTraits.hasBeard) {
                                                Text("🧔 Sakal")
                                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                                    .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                            }
                                            .padding(8)
                                            .background(Color.white)
                                            .cornerRadius(12)
                                        }
                                    }
                                    
                                    Toggle(isOn: $extractedTraits.hasGlasses) {
                                        Text("👓 3D Gözlük")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    
                                    // Kıyafet Rengi Paleti
                                    HStack {
                                        Text("Kıyafet Rengi:")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                        Spacer()
                                        HStack(spacing: 6) {
                                            ForEach(["#FF6D00", "#1E88E5", "#43A047", "#D81B60", "#212121", "#F5F5F5", "#8E24AA", "#FFD600"], id: \.self) { colorHex in
                                                Circle()
                                                    .fill(Color(uiColor: UIColor.fromHex(colorHex)))
                                                    .frame(width: 22, height: 22)
                                                    .overlay(
                                                        Circle().stroke(Color.black, lineWidth: extractedTraits.shirtColorHex.uppercased() == colorHex.uppercased() ? 2.5 : 0)
                                                    )
                                                    .onTapGesture {
                                                        extractedTraits.shirtColorHex = colorHex
                                                    }
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    
                                    // Göz Rengi (İris) Seçici
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Göz Rengi (İris):")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                        
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 8) {
                                                ForEach(humanEyeColors, id: \.0) { hex, label in
                                                    Button {
                                                        extractedTraits.eyeColorHex = hex
                                                        HapticsManager.shared.select()
                                                    } label: {
                                                        Text(label)
                                                            .font(.system(size: 10, weight: .bold, design: .rounded))
                                                            .foregroundColor(extractedTraits.eyeColorHex.uppercased() == hex.uppercased() ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                            .padding(.horizontal, 8)
                                                            .padding(.vertical, 6)
                                                            .background(extractedTraits.eyeColorHex.uppercased() == hex.uppercased() ? Color.orange : Color(red: 0.95, green: 0.95, blue: 0.95))
                                                            .cornerRadius(10)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    
                                    // Pantolon Rengi Seçici
                                    VStack(alignment: .leading, spacing: 6) {
                                        Text("Pantolon Rengi:")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                        
                                        ScrollView(.horizontal, showsIndicators: false) {
                                            HStack(spacing: 8) {
                                                ForEach(pantsColors, id: \.0) { hex, label in
                                                    Button {
                                                        extractedTraits.pantsColorHex = hex
                                                        HapticsManager.shared.select()
                                                    } label: {
                                                        HStack(spacing: 4) {
                                                            Circle()
                                                                .fill(Color(uiColor: UIColor.fromHex(hex)))
                                                                .frame(width: 14, height: 14)
                                                                .overlay(Circle().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                                                            Text(label)
                                                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                                        }
                                                        .foregroundColor(extractedTraits.pantsColorHex.uppercased() == hex.uppercased() ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                                        .padding(.horizontal, 8)
                                                        .padding(.vertical, 6)
                                                        .background(extractedTraits.pantsColorHex.uppercased() == hex.uppercased() ? Color.orange : Color(red: 0.95, green: 0.95, blue: 0.95))
                                                        .cornerRadius(10)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                    
                                    // 3D Şapka / Kep Toggle & Rengi
                                    VStack(spacing: 6) {
                                        Toggle(isOn: $extractedTraits.hasHat) {
                                            Text("🧢 3D Beyzbol Şapkası")
                                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                                .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                        }
                                        
                                        if extractedTraits.hasHat {
                                            HStack {
                                                Text("Şapka Rengi:")
                                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                                    .foregroundColor(.gray)
                                                Spacer()
                                                HStack(spacing: 6) {
                                                    ForEach(hatColors, id: \.self) { cHex in
                                                        Circle()
                                                            .fill(Color(uiColor: UIColor.fromHex(cHex)))
                                                            .frame(width: 18, height: 18)
                                                            .overlay(
                                                                Circle().stroke(Color.black, lineWidth: extractedTraits.hatColorHex.uppercased() == cHex.uppercased() ? 2 : 0)
                                                            )
                                                            .onTapGesture {
                                                                extractedTraits.hatColorHex = cHex
                                                            }
                                                    }
                                                }
                                            }
                                            .padding(.top, 2)
                                        }
                                    }
                                    .padding(8)
                                    .background(Color.white)
                                    .cornerRadius(12)
                                }
                            }
                            .padding(.horizontal, 24)
                        }
                        
                        // İsim Girişi
                        VStack(alignment: .leading, spacing: 4) {
                            Text(isCatMode ? "Kedi İsmi:" : "Karakter İsmi:")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                            
                            TextField(isCatMode ? "Örn: Pamuk, Duman, Minnoş, Zeytin..." : "Örn: Mehmet, Ayşe, Can...", text: $characterName)
                                .padding(10)
                                .background(Color.white)
                                .cornerRadius(14)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.3), lineWidth: 1.5))
                        }
                        .padding(.horizontal, 24)
                        
                        // Oluştur Butonu
                        Button {
                            createCharacter()
                        } label: {
                            HStack {
                                if isProcessing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .padding(.trailing, 6)
                                    Text(processingStatus)
                                } else {
                                    Text(isCatMode ? "🚀 3D Kediyi Oyuna Aktar! 🐾" : "🚀 3D Figürü Oyuna Aktar! ✨")
                                }
                            }
                            .font(.system(size: 14, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(isCatMode ? LinearGradient(colors: [Color.purple, Color(red: 0.8, green: 0.3, blue: 0.9)], startPoint: .leading, endPoint: .trailing) : LinearGradient(colors: [.orange, Color(red: 1.0, green: 0.45, blue: 0.2)], startPoint: .leading, endPoint: .trailing))
                            .cornerRadius(20)
                            .shadow(color: (isCatMode ? Color.purple : Color.orange).opacity(0.35), radius: 8, y: 4)
                        }
                        .disabled(isProcessing)
                        .padding(.horizontal, 24)
                        .padding(.top, 6)
                        .padding(.bottom, 24)
                    }
                }
            }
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
            .sheet(isPresented: $showCamera) {
                CameraPickerView(selectedImage: $selectedImage)
            }
            .onChange(of: selectedImage) { newImage in
                if let img = newImage {
                    processImage(img)
                }
            }
            .onChange(of: selectedPhotoItem) { newItem in
                Task {
                    if let data = try? await newItem?.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        DispatchQueue.main.async {
                            self.selectedImage = image
                        }
                    }
                }
            }
        }
    }
    
    private func processImage(_ image: UIImage) {
        isProcessing = true
        processingStatus = "Yapay Zeka Fotoğrafı İnceliyor..."
        analysisSuccessBadge = nil
        
        AvatarFeatureExtractor.shared.extractTraits(from: image) { traits in
            self.extractedTraits = traits
            self.isProcessing = false
            
            if traits.isAnimal {
                self.isCatMode = true
                self.selectedStyle = .cutePet
                if traits.animalType == "dog" {
                    if self.characterName.isEmpty {
                        self.characterName = "Köpeğim (3D 🐶)"
                    }
                    self.analysisSuccessBadge = "🐶 Sevimli Köpek Algılandı! Kürk rengi, kulaklar ve tasma 3D modele aktarıldı."
                    SoundEffectsSynthesizer.shared.playChime()
                } else {
                    if self.characterName.isEmpty {
                        self.characterName = "Kedim (3D 🐱)"
                    }
                    self.analysisSuccessBadge = "🐾 Sevimli Kedi Algılandı! Kürk rengi ve gözler 3D modele aktarıldı."
                    SoundEffectsSynthesizer.shared.playMeow()
                }
            } else {
                self.isCatMode = false
                self.selectedStyle = .pixarFigurine
                var features: [String] = []
                if traits.hasMustache { features.append("Bıyık") }
                if traits.hasBeard { features.append("Sakal") }
                if traits.hasGlasses { features.append("Gözlük") }
                if traits.hasHat { features.append("Şapka 🧢") }
                if traits.hairStyle == "wavy" { features.append("Dalgalı Saç") }
                else if traits.hairStyle == "long" { features.append("Uzun Saç") }
                else if traits.hairStyle == "short" { features.append("Kısa Saç") }
                else if traits.hairStyle == "curly" { features.append("Kıvırcık Saç") }
                else if traits.hairStyle == "bald" { features.append("Tıraşlı") }
                features.append(traits.outfitType.capitalized)
                features.append("Göz & Pantolon 👁️👖")
                
                self.analysisSuccessBadge = "👤 3D Figür & Duruş Algılandı: " + features.joined(separator: ", ")
                SoundEffectsSynthesizer.shared.playChime()
            }
            HapticsManager.shared.success()
        }
    }
    
    private func createCharacter() {
        let defaultName: String
        if isCatMode || extractedTraits.isAnimal {
            if extractedTraits.animalType == "dog" {
                defaultName = "Köpeğim (3D 🐶)"
            } else {
                defaultName = "Kedim (3D 🐱)"
            }
        } else {
            defaultName = extractedTraits.gender == "female" ? "Arkadaşım (3D Kadın)" : "Arkadaşım (3D Erkek)"
        }
        
        characterManager.addCharacter(
            name: characterName.isEmpty ? defaultName : characterName,
            image: selectedImage,
            traits: extractedTraits,
            style: isCatMode ? .cutePet : .pixarFigurine
        )
        dismiss()
    }
}

