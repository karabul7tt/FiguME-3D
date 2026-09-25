import SwiftUI
import Combine

struct FiguMe3DStageView: View {
    @ObservedObject var gameState: GameState
    @ObservedObject var audioEngine: AudioEngineManager
    @ObservedObject var particleSystem: ParticleSystem
    @ObservedObject var characterManager = CharacterManager.shared
    
    // Mutfak - Tabaktaki Yiyecek ve Elle Ağza Yedirme
    @State private var plateFood: FoodItem? = FoodItem.allFoods[0]
    @State private var foodDragOffset: CGSize = .zero
    @State private var isDraggingFood: Bool = false
    @State private var foodScale: CGFloat = 1.0
    
    // Banyo - Elle Sabunlama & Duş Tutma
    @State private var soapOffset: CGSize = .zero
    @State private var showerOffset: CGSize = .zero
    @State private var bathLatherAmount: Double = 0.0
    
    // Yatak Odası
    @State private var isLampOn: Bool = false
    
    // Gardırop & Giyinme Odası
    @State private var selectedWardrobeCategory: WardrobeCategory = .outfit
    
    let timer = Timer.publish(every: 0.03, on: .main, in: .common).autoconnect()
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 1. Odaya ve Temaya Özel 3D Arka Plan
                roomBackground(geo: geo)
                
                // 2. Sahne İçeriği (Odaya Özel) - KUSURSUZ MERKEZLENMİŞ
                VStack(spacing: 0) {
                    Spacer()
                        .frame(height: 75)
                    
                    switch gameState.currentRoomMode {
                    case .living:
                        livingRoomScene(geo: geo)
                    case .kitchen:
                        kitchenScene(geo: geo)
                    case .bath:
                        bathScene(geo: geo)
                    case .bedroom:
                        bedroomScene(geo: geo)
                    case .closet:
                        closetScene(geo: geo)
                    }
                    
                    Spacer()
                        .frame(height: 75)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // 3. Parçacık Katmanı
                ParticleCanvasView(system: particleSystem)
                
                // 4. Gece Karartması (Yatak Odası)
                if gameState.currentRoomMode == .bedroom && !isLampOn {
                    Color(red: 0.08, green: 0.08, blue: 0.25)
                        .opacity(0.70)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }
            }
            .onReceive(timer) { _ in
                particleSystem.update(dt: 0.03)
            }
        }
    }
    
    // ==========================================
    // 1. ODA & TEMA ARKA PLANLARI
    // ==========================================
    @ViewBuilder
    private func roomBackground(geo: GeometryProxy) -> some View {
        switch gameState.currentRoomMode {
        case .living:
            livingRoomThemeBackground(geo: geo)
        case .kitchen:
            ZStack {
                LinearGradient(colors: [Color(red: 1.0, green: 0.97, blue: 0.88), Color(red: 1.0, green: 0.92, blue: 0.8)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack(spacing: 30) {
                        Text("🥕").font(.system(size: 26))
                        Text("🍎").font(.system(size: 26))
                        Text("🌾").font(.system(size: 26))
                    }
                    .padding(.top, 50)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.95, green: 0.85, blue: 0.75))
                        .frame(height: geo.size.height * 0.40)
                        .overlay(Rectangle().fill(Color.orange.opacity(0.3)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        case .bath:
            ZStack {
                LinearGradient(colors: [Color(red: 0.88, green: 0.95, blue: 1.0), Color(red: 0.78, green: 0.9, blue: 0.98)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.7, green: 0.84, blue: 0.95))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.blue.opacity(0.3)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        case .bedroom:
            ZStack {
                LinearGradient(colors: [Color(red: 0.18, green: 0.16, blue: 0.32), Color(red: 0.28, green: 0.22, blue: 0.42)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack {
                        Text("✨").font(.system(size: 22)).opacity(0.8)
                        Spacer()
                        Text("⭐").font(.system(size: 26)).opacity(0.9)
                        Spacer()
                        Text("✨").font(.system(size: 18)).opacity(0.7)
                    }
                    .padding(.horizontal, 40)
                    .padding(.top, 60)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.22, green: 0.18, blue: 0.34))
                        .frame(height: geo.size.height * 0.40)
                        .overlay(Rectangle().fill(Color.purple.opacity(0.3)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        case .closet:
            closetThemeBackground(geo: geo)
        }
    }
    
    @ViewBuilder
    private func livingRoomThemeBackground(geo: GeometryProxy) -> some View {
        switch gameState.currentRoomTheme {
        case "royal_castle":
            ZStack {
                LinearGradient(colors: [Color(red: 0.95, green: 0.88, blue: 0.75), Color(red: 0.85, green: 0.72, blue: 0.55)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack(spacing: 30) {
                        Text("🏰").font(.system(size: 28))
                        Text("👑").font(.system(size: 28))
                        Text("🛡️").font(.system(size: 28))
                    }.padding(.top, 50)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.65, green: 0.2, blue: 0.25))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.yellow.opacity(0.5)).frame(height: 4), alignment: .top)
                }.ignoresSafeArea()
            }
        case "starry_galaxy":
            ZStack {
                LinearGradient(colors: [Color(red: 0.08, green: 0.05, blue: 0.2), Color(red: 0.18, green: 0.08, blue: 0.35)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack {
                        Text("🌌").font(.system(size: 26))
                        Spacer()
                        Text("🪐").font(.system(size: 26))
                    }.padding(.horizontal, 40).padding(.top, 50)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.12, green: 0.08, blue: 0.25))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.cyan.opacity(0.4)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        case "tropical_beach":
            ZStack {
                LinearGradient(colors: [Color(red: 0.6, green: 0.88, blue: 1.0), Color(red: 0.4, green: 0.75, blue: 0.95)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack(spacing: 30) {
                        Text("🌴").font(.system(size: 28))
                        Text("☀️").font(.system(size: 28))
                        Text("🍹").font(.system(size: 28))
                    }.padding(.top, 50)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 0.95, green: 0.85, blue: 0.6))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.blue.opacity(0.4)).frame(height: 4), alignment: .top)
                }.ignoresSafeArea()
            }
        case "candy_land":
            ZStack {
                LinearGradient(colors: [Color(red: 1.0, green: 0.85, blue: 0.95), Color(red: 1.0, green: 0.7, blue: 0.85)], startPoint: .top, endPoint: .bottom)
                    .ignoresSafeArea()
                VStack {
                    HStack(spacing: 30) {
                        Text("🍭").font(.system(size: 28))
                        Text("🧁").font(.system(size: 28))
                        Text("🍩").font(.system(size: 28))
                    }.padding(.top, 50)
                    Spacer()
                    Rectangle()
                        .fill(Color(red: 1.0, green: 0.6, blue: 0.75))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.pink.opacity(0.5)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        default:
            ZStack {
                LinearGradient(colors: [Color(red: 1.0, green: 0.93, blue: 0.88), Color(red: 1.0, green: 0.86, blue: 0.78)], startPoint: .topLeading, endPoint: .bottomTrailing)
                    .ignoresSafeArea()
                VStack {
                    Spacer()
                    Rectangle()
                        .fill(LinearGradient(colors: [Color(red: 0.88, green: 0.76, blue: 0.62), Color(red: 0.78, green: 0.66, blue: 0.52)], startPoint: .top, endPoint: .bottom))
                        .frame(height: geo.size.height * 0.38)
                        .overlay(Rectangle().fill(Color.orange.opacity(0.3)).frame(height: 3), alignment: .top)
                }.ignoresSafeArea()
            }
        }
    }
    
    // ==========================================
    // 2. SALON SAHNESİ (3D VOLUMETRİK MODEL)
    // ==========================================
    private func livingRoomScene(geo: GeometryProxy) -> some View {
        VStack(spacing: 8) {
            if gameState.showSpeechBubble {
                SpeechBubbleView(text: gameState.speechBubbleText)
                    .transition(AnyTransition.scale.combined(with: AnyTransition.opacity))
                    .padding(.bottom, 4)
            }
            
            if characterManager.activeCharacter.isBuiltIn && characterManager.activeCharacter.traits.animalType == "horse" {
                // 3D SceneKit Meme Atı Modeli
                Horse3DSceneView(
                    gameState: gameState,
                    audioEngine: audioEngine,
                    isFeeding: false,
                    onPet: {
                        triggerPetEffects(geo: geo)
                    }
                )
                .frame(width: min(geo.size.width, 360), height: geo.size.height * 0.52)
            } else {
                // 3D ROBLOX / PİXAR ÇİZGİ FİLM MODELİ (Sakal, Saç, Kıyafetleri Birebir 3D Veya 3D Kedi)
                Roblox3DSceneView(
                    gameState: gameState,
                    audioEngine: audioEngine,
                    traits: characterManager.activeCharacter.traits,
                    isFeeding: false,
                    onPet: {
                        triggerPetEffects(geo: geo)
                    }
                )
                .frame(width: min(geo.size.width, 360), height: geo.size.height * 0.52)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func triggerPetEffects(geo: GeometryProxy) {
        particleSystem.emitHearts(count: 4, at: CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 - 20))
        HapticsManager.shared.purr()
        if characterManager.activeCharacter.traits.isAnimal && characterManager.activeCharacter.traits.animalType == "cat" {
            SoundEffectsSynthesizer.shared.playMeow()
        } else {
            SoundEffectsSynthesizer.shared.playPurr()
        }
        gameState.happiness = min(100.0, gameState.happiness + 2.0)
    }
    
    // ==========================================
    // 3. MUTFAK SAHNESİ (3D Karakter & Yemek)
    // ==========================================
    private func kitchenScene(geo: GeometryProxy) -> some View {
        VStack(spacing: 8) {
            Spacer()
            
            VStack(spacing: 0) {
                if gameState.showSpeechBubble {
                    SpeechBubbleView(text: gameState.speechBubbleText)
                        .padding(.bottom, 6)
                }
                
                if characterManager.activeCharacter.isBuiltIn && characterManager.activeCharacter.traits.animalType == "horse" {
                    Horse3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        isFeeding: isDraggingFood,
                        onPet: {}
                    )
                    .frame(width: min(geo.size.width, 360), height: 240)
                } else {
                    Roblox3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        traits: characterManager.activeCharacter.traits,
                        isFeeding: isDraggingFood,
                        onPet: {}
                    )
                    .frame(width: min(geo.size.width, 360), height: 240)
                }
                
                // Yemek Masası & Porselen Tabak
                ZStack {
                    RoundedRectangle(cornerRadius: 18)
                        .fill(LinearGradient(colors: [Color(red: 0.95, green: 0.8, blue: 0.65), Color(red: 0.9, green: 0.72, blue: 0.55)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 320, height: 42)
                        .shadow(color: Color.black.opacity(0.15), radius: 8, y: 4)
                    
                    ZStack {
                        Ellipse()
                            .fill(Color(red: 0.93, green: 0.93, blue: 0.96))
                            .frame(width: 150, height: 36)
                        Ellipse()
                            .fill(Color.white)
                            .frame(width: 136, height: 28)
                            .shadow(color: Color.black.opacity(0.08), radius: 2)
                    }
                    .offset(y: -6)
                    
                    if let food = plateFood {
                        Text(food.emoji)
                            .font(.system(size: 48))
                            .scaleEffect(foodScale)
                            .offset(y: -18)
                            .offset(foodDragOffset)
                            .shadow(color: Color.black.opacity(isDraggingFood ? 0.35 : 0.12), radius: isDraggingFood ? 10 : 3)
                            .gesture(
                                DragGesture()
                                    .onChanged { val in
                                        isDraggingFood = true
                                        foodDragOffset = val.translation
                                    }
                                    .onEnded { val in
                                        isDraggingFood = false
                                        if val.translation.height < -70 && abs(val.translation.width) < 100 {
                                            feedFoodToFiguMe(food: food, geo: geo)
                                        } else {
                                            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                                                foodDragOffset = .zero
                                            }
                                        }
                                    }
                            )
                    }
                }
                .offset(y: -10)
            }
            
            VStack(spacing: 6) {
                Text("👆 Yiyeceği seç ve parmağınla ağzına yedir! 🥕✨")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.4, green: 0.25, blue: 0.2))
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(FoodItem.allFoods) { food in
                            Button {
                                plateFood = food
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                                    foodDragOffset = .zero
                                    foodScale = 1.2
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
                                    withAnimation { foodScale = 1.0 }
                                }
                                SoundEffectsSynthesizer.shared.playPop()
                                HapticsManager.shared.select()
                            } label: {
                                VStack(spacing: 2) {
                                    Text(food.emoji).font(.system(size: 28))
                                    Text(food.name).font(.system(size: 10, weight: .bold, design: .rounded)).foregroundColor(.black)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 6)
                                .background(plateFood?.id == food.id ? Color(red: 1.0, green: 0.85, blue: 0.7) : Color.white)
                                .cornerRadius(14)
                                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.orange.opacity(0.4), lineWidth: plateFood?.id == food.id ? 2 : 1))
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func feedFoodToFiguMe(food: FoodItem, geo: GeometryProxy) {
        withAnimation(.easeIn(duration: 0.15)) {
            foodScale = 0.0
        }
        
        SoundEffectsSynthesizer.shared.playMunch()
        HapticsManager.shared.heavy()
        
        particleSystem.emitSparkles(count: 14, at: CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 - 50))
        particleSystem.emitHearts(count: 8, at: CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 - 20))
        
        gameState.feed(hungerBoost: food.hunger, happinessBoost: food.happiness, coinsEarned: 5)
        
        let phrases = ["Kıtır kıtır nefismiş! 🥕✨", "Mmm enerjim tavan yaptı! 🌟💖", "Eline sağlık harika oldu! 🍰😋"]
        gameState.showSpeech(phrases.randomElement() ?? "Çok lezzetli!", duration: 2.5)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            foodDragOffset = .zero
            withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                foodScale = 1.0
            }
        }
    }
    
    // ==========================================
    // 4. BANYO SAHNESİ
    // ==========================================
    private func bathScene(geo: GeometryProxy) -> some View {
        VStack(spacing: 8) {
            Spacer()
            
            ZStack(alignment: .bottom) {
                if characterManager.activeCharacter.isBuiltIn && characterManager.activeCharacter.traits.animalType == "horse" {
                    Horse3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        isFeeding: false,
                        onPet: {}
                    )
                    .frame(width: min(geo.size.width, 360), height: 240)
                } else {
                    Roblox3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        traits: characterManager.activeCharacter.traits,
                        isFeeding: false,
                        onPet: {}
                    )
                    .frame(width: min(geo.size.width, 360), height: 240)
                }
                
                ZStack {
                    RoundedRectangle(cornerRadius: 32)
                        .fill(LinearGradient(colors: [Color(red: 0.4, green: 0.75, blue: 1.0), Color(red: 0.2, green: 0.55, blue: 0.9)], startPoint: .top, endPoint: .bottom))
                        .frame(width: 290, height: 100)
                        .shadow(color: Color.blue.opacity(0.3), radius: 10, y: 5)
                    
                    HStack(spacing: 8) {
                        ForEach(0..<6) { _ in
                            Text("🫧").font(.system(size: 26))
                        }
                    }
                    .offset(y: -40)
                }
            }
            
            VStack(spacing: 8) {
                Text("🧼 Sabunu veya 🚿 Duşu parmağınla karakterin üstünde gezdir!")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.1, green: 0.35, blue: 0.7))
                
                HStack(spacing: 30) {
                    VStack {
                        Text("🧼")
                            .font(.system(size: 42))
                            .offset(soapOffset)
                            .shadow(radius: 6)
                            .gesture(
                                DragGesture()
                                    .onChanged { val in
                                        soapOffset = val.translation
                                        if val.translation.height < -40 {
                                            particleSystem.addBubble(at: CGPoint(x: geo.size.width / 2 + val.translation.width * 0.5, y: geo.size.height / 2 + val.translation.height * 0.5))
                                            HapticsManager.shared.light()
                                            bathLatherAmount += 0.5
                                            if Int.random(in: 0...10) == 0 {
                                                SoundEffectsSynthesizer.shared.playPop()
                                            }
                                        }
                                    }
                                    .onEnded { _ in
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                                            soapOffset = .zero
                                        }
                                        if bathLatherAmount > 5 {
                                            gameState.showSpeech("Her yerim köpük oldu! Şimdi duşla durula! 🛁🫧", duration: 2.5)
                                        }
                                    }
                            )
                        Text("Sabunla").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(Color(red: 0.1, green: 0.45, blue: 0.8))
                    }
                    
                    VStack {
                        Text("🚿")
                            .font(.system(size: 42))
                            .offset(showerOffset)
                            .shadow(radius: 6)
                            .gesture(
                                DragGesture()
                                    .onChanged { val in
                                        showerOffset = val.translation
                                        if val.translation.height < -40 {
                                            particleSystem.emitSparkles(count: 2, at: CGPoint(x: geo.size.width / 2 + val.translation.width * 0.5, y: geo.size.height / 2 + val.translation.height * 0.5))
                                            HapticsManager.shared.light()
                                            if bathLatherAmount > 0 {
                                                bathLatherAmount = max(0, bathLatherAmount - 0.8)
                                            }
                                        }
                                    }
                                    .onEnded { _ in
                                        withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                                            showerOffset = .zero
                                        }
                                        SoundEffectsSynthesizer.shared.playChime()
                                        HapticsManager.shared.success()
                                        gameState.bathe()
                                        gameState.showSpeech("Mis gibi tertemiz oldum! Işıl ışıl parlıyorum! 🚿✨💖", duration: 3.0)
                                    }
                            )
                        Text("Duşla Durula").font(.system(size: 11, weight: .bold, design: .rounded)).foregroundColor(Color(red: 0.1, green: 0.45, blue: 0.8))
                    }
                }
            }
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // ==========================================
    // 5. YATAK ODASI SAHNESİ
    // ==========================================
    private func bedroomScene(geo: GeometryProxy) -> some View {
        VStack(spacing: 8) {
            Spacer()
            
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 26)
                    .fill(Color(red: 0.6, green: 0.75, blue: 0.9))
                    .frame(width: 270, height: 195)
                    .overlay(
                        Text("🌙")
                            .font(.system(size: 32))
                            .offset(y: -70)
                    )
                    .shadow(color: Color.black.opacity(0.25), radius: 12, y: 6)
                
                RoundedRectangle(cornerRadius: 20)
                    .fill(Color.white)
                    .frame(width: 215, height: 80)
                    .offset(y: -70)
                    .shadow(color: Color.blue.opacity(0.15), radius: 6)
                
                if characterManager.activeCharacter.isBuiltIn && characterManager.activeCharacter.traits.animalType == "horse" {
                    Horse3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        isFeeding: false,
                        onPet: {}
                    )
                    .frame(width: 200, height: 180)
                    .offset(y: -20)
                } else {
                    Roblox3DSceneView(
                        gameState: gameState,
                        audioEngine: audioEngine,
                        traits: characterManager.activeCharacter.traits,
                        isFeeding: false,
                        onPet: {}
                    )
                    .frame(width: 200, height: 180)
                    .offset(y: -20)
                }
                
                RoundedRectangle(cornerRadius: 24)
                    .fill(LinearGradient(colors: [Color(red: 0.35, green: 0.55, blue: 0.85), Color(red: 0.25, green: 0.45, blue: 0.75)], startPoint: .top, endPoint: .bottom))
                    .frame(width: 270, height: 95)
                    .overlay(
                        HStack(spacing: 24) {
                            Text("⭐").font(.system(size: 18))
                            Text("💖").font(.system(size: 18))
                            Text("🌙").font(.system(size: 18))
                            Text("⭐").font(.system(size: 18))
                        }.opacity(0.85)
                    )
                    .shadow(color: Color.black.opacity(0.25), radius: 8, y: -4)
            }
            .frame(width: 270, height: 230)
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    // ==========================================
    // 5. GARDIROP & GİYİNME ODASI SAHNESİ
    // ==========================================
    @ViewBuilder
    private func closetThemeBackground(geo: GeometryProxy) -> some View {
        ZStack {
            // Butik Duvar Kaplaması (Sıcak Ahşap & Bej Lüks Doku)
            LinearGradient(
                colors: [Color(red: 0.95, green: 0.90, blue: 0.84), Color(red: 0.88, green: 0.80, blue: 0.72)],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            // Sol ve Sağ Gömme Ahşap Dolaplar (Walk-in Closet)
            HStack(spacing: 0) {
                // Sol Dolap (Askılı Takım Elbiseler, Ceketler, Gömlekler)
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("🎩").font(.system(size: 20))
                        Text("👑").font(.system(size: 20))
                        Text("🧢").font(.system(size: 18))
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 45)
                    
                    Divider().background(Color(red: 0.6, green: 0.45, blue: 0.3))
                    
                    VStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Text("👔").font(.system(size: 22))
                            Text("🧥").font(.system(size: 22))
                        }
                        HStack(spacing: 6) {
                            Text("🥋").font(.system(size: 22))
                            Text("👘").font(.system(size: 22))
                        }
                    }
                    .padding(.leading, 6)
                    
                    Spacer()
                }
                .frame(width: 78)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.45, green: 0.30, blue: 0.20), Color(red: 0.35, green: 0.22, blue: 0.14)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(Rectangle().stroke(Color(red: 0.65, green: 0.48, blue: 0.32), lineWidth: 2))
                .shadow(color: Color.black.opacity(0.25), radius: 8, x: 4, y: 0)
                
                Spacer()
                
                // Sağ Dolap (Ayakkabılar, Aksesuarlar, Kutular)
                VStack(alignment: .trailing, spacing: 10) {
                    HStack(spacing: 8) {
                        Text("🎁").font(.system(size: 18))
                        Text("🎀").font(.system(size: 18))
                        Text("🕶️").font(.system(size: 18))
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, 45)
                    
                    Divider().background(Color(red: 0.6, green: 0.45, blue: 0.3))
                    
                    VStack(spacing: 12) {
                        HStack(spacing: 6) {
                            Text("🎸").font(.system(size: 20))
                            Text("⌚").font(.system(size: 20))
                        }
                        HStack(spacing: 6) {
                            Text("👞").font(.system(size: 20))
                            Text("👟").font(.system(size: 20))
                        }
                    }
                    .padding(.trailing, 6)
                    
                    Spacer()
                }
                .frame(width: 78)
                .background(
                    LinearGradient(
                        colors: [Color(red: 0.35, green: 0.22, blue: 0.14), Color(red: 0.45, green: 0.30, blue: 0.20)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .overlay(Rectangle().stroke(Color(red: 0.65, green: 0.48, blue: 0.32), lineWidth: 2))
                .shadow(color: Color.black.opacity(0.25), radius: 8, x: -4, y: 0)
            }
            .ignoresSafeArea()
            
            // Merkez Butik Boy Aynası (Arkada Işıklı LED Ayna Efekti)
            VStack {
                Spacer()
                    .frame(height: 50)
                
                RoundedRectangle(cornerRadius: 32)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.98, green: 0.96, blue: 0.92).opacity(0.85),
                                Color(red: 0.90, green: 0.88, blue: 0.84).opacity(0.90)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: min(geo.size.width * 0.66, 270), height: geo.size.height * 0.52)
                    .overlay(
                        RoundedRectangle(cornerRadius: 32)
                            .stroke(
                                LinearGradient(
                                    colors: [Color(red: 1.0, green: 0.84, blue: 0.4), Color(red: 0.85, green: 0.65, blue: 0.2)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 3
                            )
                    )
                    .shadow(color: Color.yellow.opacity(0.35), radius: 12)
                
                Spacer()
            }
            
            // Parke Zemin & Podyum Halısı
            VStack {
                Spacer()
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [Color(red: 0.52, green: 0.35, blue: 0.22), Color(red: 0.40, green: 0.26, blue: 0.16)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(height: geo.size.height * 0.36)
                    .overlay(
                        RoundedRectangle(cornerRadius: 36)
                            .fill(LinearGradient(colors: [Color(red: 0.78, green: 0.16, blue: 0.22), Color(red: 0.60, green: 0.10, blue: 0.15)], startPoint: .top, endPoint: .bottom))
                            .frame(width: min(geo.size.width * 0.78, 290), height: geo.size.height * 0.24)
                            .overlay(RoundedRectangle(cornerRadius: 36).stroke(Color.yellow.opacity(0.6), lineWidth: 2))
                            .offset(y: 16),
                        alignment: .center
                    )
            }
            .ignoresSafeArea()
        }
    }
    
    private func closetScene(geo: GeometryProxy) -> some View {
        VStack(spacing: 4) {
            // Konuşma Baloncuğu & Odayı Tamamla / Salon'a Dön Butonu
            HStack {
                if gameState.showSpeechBubble {
                    SpeechBubbleView(text: gameState.speechBubbleText)
                        .transition(AnyTransition.scale.combined(with: AnyTransition.opacity))
                }
                
                Spacer()
                
                Button {
                    gameState.switchRoom(.living)
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                        Text("Tamam ✨")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(LinearGradient(colors: [.green, Color(red: 0.1, green: 0.7, blue: 0.4)], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(14)
                    .shadow(radius: 2)
                }
                .padding(.trailing, 16)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 2)
            
            // 3D Karakter (Aynanın ve Dolapların Önünde Podyumda)
            if characterManager.activeCharacter.isBuiltIn && characterManager.activeCharacter.traits.animalType == "horse" {
                Horse3DSceneView(
                    gameState: gameState,
                    audioEngine: audioEngine,
                    isFeeding: false,
                    onPet: {
                        triggerPetEffects(geo: geo)
                    }
                )
                .frame(width: min(geo.size.width, 340), height: geo.size.height * 0.42)
            } else {
                Roblox3DSceneView(
                    gameState: gameState,
                    audioEngine: audioEngine,
                    traits: characterManager.activeCharacter.traits,
                    isFeeding: false,
                    onPet: {
                        triggerPetEffects(geo: geo)
                    }
                )
                .frame(width: min(geo.size.width, 340), height: geo.size.height * 0.42)
            }
            
            // Canlı Giyinme ve Gardırop Rafı
            closetWardrobeConsole(geo: geo)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func closetWardrobeConsole(geo: GeometryProxy) -> some View {
        VStack(spacing: 6) {
            // Kategori Seçici
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(WardrobeCategory.allCases) { cat in
                        Button {
                            selectedWardrobeCategory = cat
                            HapticsManager.shared.select()
                        } label: {
                            Text(cat.rawValue)
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(selectedWardrobeCategory == cat ? .white : Color(red: 0.3, green: 0.2, blue: 0.1))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(selectedWardrobeCategory == cat ? Color.orange : Color.white)
                                .cornerRadius(12)
                                .shadow(color: Color.black.opacity(0.08), radius: 2)
                        }
                    }
                }
                .padding(.horizontal, 16)
            }
            
            // Kıyafet & Aksesuar Kartları (Yatay Kaydırılabilir)
            let items = WardrobeItem.defaultItems.filter {
                switch selectedWardrobeCategory {
                case .headwear: return $0.category == "headwear"
                case .outfit: return $0.category == "outfit"
                case .accessory: return $0.category == "accessory"
                case .room: return $0.category == "room"
                }
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(items) { item in
                        let equipped = isItemEquipped(item)
                        VStack(spacing: 4) {
                            Text(item.icon)
                                .font(.system(size: 28))
                            
                            Text(item.name)
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                .lineLimit(1)
                            
                            Button {
                                equipWardrobeItemInRoom(item, geo: geo)
                            } label: {
                                Text(equipped ? "Giyildi ✨" : "Giy")
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 3)
                                    .background(equipped ? Color.orange : Color.green)
                                    .cornerRadius(8)
                            }
                        }
                        .padding(8)
                        .frame(width: 95, height: 105)
                        .background(equipped ? Color(red: 1.0, green: 0.94, blue: 0.84) : Color.white)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(equipped ? Color.orange : Color.gray.opacity(0.18), lineWidth: equipped ? 2.5 : 1)
                        )
                        .shadow(color: Color.black.opacity(0.06), radius: 3)
                    }
                }
                .padding(.horizontal, 16)
            }
        }
        .padding(.vertical, 8)
        .background(Color.white.opacity(0.85).blur(radius: 8))
        .cornerRadius(20)
        .padding(.horizontal, 10)
        .padding(.bottom, 6)
    }
    
    private func isItemEquipped(_ item: WardrobeItem) -> Bool {
        switch item.category {
        case "headwear": return gameState.currentHeadwear == item.id
        case "outfit": return gameState.currentOutfit == item.id
        case "accessory": return gameState.currentAccessory == item.id
        case "room": return gameState.currentRoomTheme == item.id
        default: return false
        }
    }
    
    private func equipWardrobeItemInRoom(_ item: WardrobeItem, geo: GeometryProxy) {
        SoundEffectsSynthesizer.shared.playChime()
        HapticsManager.shared.success()
        particleSystem.emitSparkles(count: 6, at: CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 - 30))
        
        switch item.category {
        case "headwear":
            gameState.currentHeadwear = item.id
            gameState.showSpeech("Yeni başlığım efsane oldu! \(item.icon)✨", duration: 2.5)
        case "outfit":
            gameState.currentOutfit = item.id
            applyOutfitToCharacterInRoom(item.id)
            if item.id == "tuxedo" {
                gameState.showSpeech("Smokin çok yakıştı, tam bir beyefendi oldum! 🤵✨", duration: 2.5)
            } else if item.id == "shirt_classic" {
                gameState.showSpeech("İtalyan gömlek şıklığı, bayıldım! 👔✨", duration: 2.5)
            } else if item.id == "hoodie_orange" {
                gameState.showSpeech("Kapüşonlu tam sokak tarzı, süper rahat! 🧥🔥", duration: 2.5)
            } else if item.id == "towel_white" {
                gameState.showSpeech("Ohh sıcacık havlu keyfi! 🧖‍♂️🫧", duration: 2.5)
            } else if item.id == "superhero_cape" {
                gameState.showSpeech("Süper kahraman pelerinimle uçmaya hazırım! 🦸‍♂️💥", duration: 2.5)
            } else {
                gameState.showSpeech("Yeni tarzım yakıyor! \(item.icon)✨", duration: 2.5)
            }
        case "accessory":
            gameState.currentAccessory = item.id
            gameState.showSpeech("Aksesuarım parlıyor! \(item.icon)💖", duration: 2.5)
        case "room":
            gameState.currentRoomTheme = item.id
            gameState.showSpeech("Oda teması değişti! \(item.icon)🏰", duration: 2.5)
        default: break
        }
        gameState.saveData()
    }
    
    private func applyOutfitToCharacterInRoom(_ outfitId: String) {
        var traits = characterManager.activeCharacter.traits
        switch outfitId {
        case "tuxedo":
            traits.outfitType = "suit"
            traits.shirtColorHex = "#1C1C1C"
            traits.secondaryColorHex = "#FFFFFF"
            traits.pantsColorHex = "#151515"
        case "shirt_classic", "shirt":
            traits.outfitType = "shirt"
            traits.shirtColorHex = "#F4F7F6"
            traits.secondaryColorHex = "#2C3E50"
            traits.pantsColorHex = "#1B263B"
        case "hoodie_orange", "hoodie":
            traits.outfitType = "hoodie"
            traits.shirtColorHex = "#FF6D00"
            traits.secondaryColorHex = "#FFFFFF"
            traits.pantsColorHex = "#212121"
        case "tshirt_sport", "tshirt":
            traits.outfitType = "tshirt"
            traits.shirtColorHex = "#2980B9"
            traits.secondaryColorHex = "#FFFFFF"
            traits.pantsColorHex = "#2C3E50"
        case "towel_white":
            traits.outfitType = "towel"
            traits.shirtColorHex = "#FFFFFF"
            traits.secondaryColorHex = "#E6E6E6"
            traits.pantsColorHex = "#FFFFFF"
        case "superhero_cape":
            traits.outfitType = "hoodie"
            traits.shirtColorHex = "#C0392B"
            traits.secondaryColorHex = "#F1C40F"
            traits.pantsColorHex = "#2980B9"
        case "karate_gi":
            traits.outfitType = "karate"
            traits.shirtColorHex = "#F8F9FA"
            traits.secondaryColorHex = "#111111"
            traits.pantsColorHex = "#F8F9FA"
        case "bath_robe_pink":
            traits.outfitType = "bathrobe"
            traits.shirtColorHex = "#FF69B4"
            traits.secondaryColorHex = "#FFFFFF"
            traits.pantsColorHex = "#FF69B4"
        case "hawaii_shorts":
            traits.outfitType = "tshirt"
            traits.shirtColorHex = "#FF7675"
            traits.secondaryColorHex = "#FFEAA7"
            traits.pantsColorHex = "#FDCB6E"
        default:
            break
        }
        characterManager.updateActiveCharacterTraits(traits)
    }
}

// Konuşma Baloncuğu
struct SpeechBubbleView: View {
    let text: String
    
    var body: some View {
        VStack(spacing: 0) {
            Text(text)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.2, green: 0.15, blue: 0.1))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 18)
                        .fill(Color.white.opacity(0.96))
                        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.orange.opacity(0.6), lineWidth: 2.5))
                        .shadow(color: Color.black.opacity(0.18), radius: 10, y: 5)
                )
            
            Triangle()
                .fill(Color.orange.opacity(0.6))
                .frame(width: 14, height: 8)
                .offset(y: -1)
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
