import SwiftUI
import Combine

// WidgetKit ile paylaşılan veri modeli
struct FiguMeWidgetData: Codable {
    var characterName: String
    var statusText: String
    var emoji: String
    var level: Int
    var energyPercent: Int
    var lastUpdated: Date
    
    static let preview = FiguMeWidgetData(
        characterName: "FiguMe 3D",
        statusText: "Seni Özledi! Kahve vakti geldi ☕️",
        emoji: "✨",
        level: 1,
        energyPercent: 85,
        lastUpdated: Date()
    )
}

final class FiguMeWidgetManager {
    static let shared = FiguMeWidgetManager()
    
    private let appGroupSuite = "group.com.mehmetkarabulut.FiguMe3D"
    private let widgetDataKey = "FiguMe_Widget_Payload"
    
    private init() {}
    
    func syncWidget(name: String, status: String, emoji: String, level: Int, energy: Double) {
        let payload = FiguMeWidgetData(
            characterName: name,
            statusText: status,
            emoji: emoji,
            level: level,
            energyPercent: Int(energy),
            lastUpdated: Date()
        )
        
        if let encoded = try? JSONEncoder().encode(payload) {
            // Standart UserDefaults ve App Group senkronizasyonu
            UserDefaults.standard.set(encoded, forKey: widgetDataKey)
            if let groupDefaults = UserDefaults(suiteName: appGroupSuite) {
                groupDefaults.set(encoded, forKey: widgetDataKey)
            }
        }
    }
    
    func getLatestWidgetData() -> FiguMeWidgetData {
        if let groupDefaults = UserDefaults(suiteName: appGroupSuite),
           let data = groupDefaults.data(forKey: widgetDataKey),
           let decoded = try? JSONDecoder().decode(FiguMeWidgetData.self, from: data) {
            return decoded
        }
        
        if let data = UserDefaults.standard.data(forKey: widgetDataKey),
           let decoded = try? JSONDecoder().decode(FiguMeWidgetData.self, from: data) {
            return decoded
        }
        
        return .preview
    }
}

// Uygulama İçinde Kilit Ekranı & Ana Ekran Widget Önizleme Kartı
struct WidgetSimulatorView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color(red: 0.05, green: 0.08, blue: 0.14)
                .ignoresSafeArea()
            
            VStack(spacing: 24) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WIDGETKIT")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.83, green: 0.68, blue: 0.22))
                            .tracking(2)
                        
                        Text("📱 Kilit & Ana Ekran Widget'ı")
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                    }
                    
                    Spacer()
                    
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 26))
                            .foregroundColor(.white.opacity(0.5))
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 20)
                
                Text("Figürünüz gün boyu iPhone kilit ve ana ekranınızda sizinle yaşasın!")
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.65, green: 0.72, blue: 0.82))
                    .padding(.horizontal, 24)
                
                // Canlı Widget Görsel Simülasyonu
                VStack(alignment: .leading, spacing: 12) {
                    Text("Canlı Widget Görünümü (iOS 16/17/18)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundColor(Color(red: 0.83, green: 0.68, blue: 0.22))
                    
                    // Orta Boyutlu Apple Bento Widget Kartı
                    HStack(spacing: 16) {
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: [Color(red: 0.83, green: 0.68, blue: 0.22), Color(red: 0.55, green: 0.40, blue: 0.10)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 60, height: 60)
                            
                            Text("✨")
                                .font(.system(size: 30))
                        }
                        
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text("FiguMe 3D")
                                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                                    .foregroundColor(.white)
                                
                                Spacer()
                                
                                Text("Lvl \(gameState.level)")
                                    .font(.system(size: 10, weight: .black, design: .rounded))
                                    .foregroundColor(.black)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color(red: 0.95, green: 0.85, blue: 0.45))
                                    .cornerRadius(8)
                            }
                            
                            Text(gameState.isSleeping ? "Şu an derin uykuda... Zzz 🌙" : "Seni çok özledi! Sohbet istiyor ❤️")
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundColor(Color(red: 0.75, green: 0.82, blue: 0.92))
                            
                            HStack(spacing: 8) {
                                HStack(spacing: 2) {
                                    Text("⚡")
                                    Text("%\(Int(gameState.energy))")
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.green)
                                
                                HStack(spacing: 2) {
                                    Text("💖")
                                    Text("%\(Int(gameState.happiness))")
                                }
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.pink)
                            }
                            .padding(.top, 2)
                        }
                    }
                    .padding(18)
                    .background(
                        RoundedRectangle(cornerRadius: 24)
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.11, green: 0.16, blue: 0.28), Color(red: 0.07, green: 0.10, blue: 0.18)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 24)
                                    .stroke(Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.3), lineWidth: 1.5)
                            )
                    )
                    .shadow(color: Color.black.opacity(0.4), radius: 15, y: 8)
                }
                .padding(.horizontal, 24)
                
                // Widget Ekleme Rehberi
                VStack(alignment: .leading, spacing: 10) {
                    Text("Nasıl Eklenir?")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        instructionRow(step: "1", text: "iPhone ana ekranında boş bir alana basılı tutun.")
                        instructionRow(step: "2", text: "Sol üstteki (+) Artı butonuna dokunun.")
                        instructionRow(step: "3", text: "\"FiguMe 3D\" araması yapıp Widget'ı ekranınıza ekleyin.")
                    }
                    .padding(16)
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(18)
                }
                .padding(.horizontal, 24)
                
                Spacer()
                
                // Senkronize Et Butonu
                Button {
                    FiguMeWidgetManager.shared.syncWidget(
                        name: "FiguMe 3D",
                        status: gameState.isSleeping ? "Uyuyor 🌙" : "Seni Özledi ❤️",
                        emoji: "✨",
                        level: gameState.level,
                        energy: gameState.energy
                    )
                    HapticsManager.shared.success()
                    gameState.showSpeech("Widget başarıyla eşitlendi kral! 📱✨", duration: 3.0)
                    dismiss()
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text("Widget Verisini Şimdi Güncelle")
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundColor(Color(red: 0.05, green: 0.08, blue: 0.14))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        LinearGradient(
                            colors: [Color(red: 0.95, green: 0.85, blue: 0.45), Color(red: 0.83, green: 0.68, blue: 0.22)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .cornerRadius(20)
                    .shadow(color: Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.3), radius: 10, y: 5)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 20)
            }
        }
    }
    
    private func instructionRow(step: String, text: String) -> some View {
        HStack(spacing: 10) {
            Text(step)
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundColor(Color(red: 0.83, green: 0.68, blue: 0.22))
                .frame(width: 20, height: 20)
                .background(Color(red: 0.83, green: 0.68, blue: 0.22).opacity(0.15))
                .clipShape(Circle())
            
            Text(text)
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundColor(.white.opacity(0.85))
        }
    }
}
