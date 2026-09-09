import SwiftUI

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
