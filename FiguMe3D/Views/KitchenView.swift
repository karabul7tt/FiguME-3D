import SwiftUI

struct KitchenView: View {
    @ObservedObject var gameState: GameState
    @ObservedObject var particleSystem: ParticleSystem
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.pink.opacity(0.3))
                .frame(width: 40, height: 5)
                .padding(.top, 10)
            
            Text("🍓 FiguMe 3D'yi Besle")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(.pink)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                ForEach(FoodItem.allFoods) { food in
                    Button {
                        feedFiguMe(food: food)
                    } label: {
                        VStack(spacing: 4) {
                            Text(food.emoji)
                                .font(.system(size: 38))
                            Text(food.name)
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.2))
                            Text("+\(Int(food.hunger))% 🍽️")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundColor(.pink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                        .background(Color(red: 1.0, green: 0.95, blue: 0.97))
                        .cornerRadius(16)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.pink.opacity(0.3), lineWidth: 1.5)
                        )
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 20)
        }
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private func feedFiguMe(food: FoodItem) {
        if gameState.hunger >= 100 {
            gameState.showSpeech("Karnım çok tok! Teşekkür ederim! 😋✨", duration: 2.5)
            SoundEffectsSynthesizer.shared.playPop()
            return
        }
        
        SoundEffectsSynthesizer.shared.playMunch()
        HapticsManager.shared.medium()
        gameState.feed(hungerBoost: food.hunger, happinessBoost: food.happiness, coinsEarned: 5)
        
        let praises = [
            "Mmm nefis! Çok lezzetli! 🍓💖",
            "Ellerine sağlık en sevdiğim yemek! 🍰✨",
            "Teşekkür ederim tatlı arkadaşım! 😋🎀"
        ]
        gameState.showSpeech(praises.randomElement() ?? "Çok lezzetli!", duration: 3.0)
        dismiss()
    }
}
