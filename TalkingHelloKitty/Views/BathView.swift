import SwiftUI

struct BathView: View {
    @ObservedObject var gameState: GameState
    @ObservedObject var particleSystem: ParticleSystem
    @Environment(\.dismiss) var dismiss
    
    @State private var activeTool: String = "soap" // "soap" or "shower"
    @State private var bubbleCount: Int = 0
    
    var body: some View {
        VStack(spacing: 16) {
            Capsule()
                .fill(Color.blue.opacity(0.3))
                .frame(width: 40, height: 5)
                .padding(.top, 10)
            
            Text("🛁 Hello Kitty'yi Yıka")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(Color(red: 0.1, green: 0.5, blue: 0.85))
            
            HStack(spacing: 16) {
                Button {
                    activeTool = "soap"
                    HapticsManager.shared.select()
                    gameState.showSpeech("Sabunla köpürtelim! 🧼✨", duration: 2.0)
                } label: {
                    HStack {
                        Text("🧼").font(.system(size: 26))
                        Text("Sabun")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(activeTool == "soap" ? Color(red: 0.7, green: 0.88, blue: 1.0) : Color.white)
                    .foregroundColor(Color(red: 0.05, green: 0.35, blue: 0.7))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.blue.opacity(0.3), lineWidth: 2)
                    )
                }
                
                Button {
                    activeTool = "shower"
                    HapticsManager.shared.select()
                    gameState.showSpeech("Duşla köpükleri durula! 🚿💦", duration: 2.0)
                } label: {
                    HStack {
                        Text("🚿").font(.system(size: 26))
                        Text("Duş")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(activeTool == "shower" ? Color(red: 0.7, green: 0.88, blue: 1.0) : Color.white)
                    .foregroundColor(Color(red: 0.05, green: 0.35, blue: 0.7))
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.blue.opacity(0.3), lineWidth: 2)
                    )
                }
            }
            .padding(.horizontal, 20)
            
            Button {
                finishBath()
            } label: {
                Text("Banyoyu Tamamla ✨")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(LinearGradient(colors: [Color.pink, Color(red: 1.0, green: 0.45, blue: 0.65)], startPoint: .leading, endPoint: .trailing))
                    .cornerRadius(18)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color.white)
        .cornerRadius(24)
    }
    
    private func finishBath() {
        SoundEffectsSynthesizer.shared.playChime()
        HapticsManager.shared.success()
        gameState.bathe()
        gameState.showSpeech("Mis gibi oldum! Işıl ışıl parlıyorum! 🧼💖✨", duration: 3.5)
        dismiss()
    }
}
