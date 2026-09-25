import SwiftUI

struct StickerItem: Identifiable {
    let id = UUID()
    let emotionTitle: String
    let subtitle: String
    let badgeEmoji: String
    let overlayIcon: String
    let bgGradient: [Color]
}

struct StickerPackView: View {
    @ObservedObject var gameState: GameState
    @Environment(\.dismiss) var dismiss
    
    @State private var selectedStickerForShare: UIImage? = nil
    @State private var showShareSheet: Bool = false
    
    let stickers: [StickerItem] = [
        StickerItem(
            emotionTitle: "HARİKA!",
            subtitle: "Harikasın kral",
            badgeEmoji: "🌟",
            overlayIcon: "sparkles",
            bgGradient: [Color(red: 0.98, green: 0.78, blue: 0.25), Color(red: 0.92, green: 0.55, blue: 0.15)]
        ),
        StickerItem(
            emotionTitle: "SENİ SEVİYORUM",
            subtitle: "Kalpler kalpler",
            badgeEmoji: "💖",
            overlayIcon: "heart.fill",
            bgGradient: [Color(red: 1.0, green: 0.45, blue: 0.65), Color(red: 0.9, green: 0.25, blue: 0.5)]
        ),
        StickerItem(
            emotionTitle: "UYKUM GELDİ",
            subtitle: "İyi geceler Zzz",
            badgeEmoji: "🌙",
            overlayIcon: "moon.stars.fill",
            bgGradient: [Color(red: 0.25, green: 0.35, blue: 0.65), Color(red: 0.12, green: 0.18, blue: 0.38)]
        ),
        StickerItem(
            emotionTitle: "DANS ZAMANI!",
            subtitle: "Müzik sesini aç",
            badgeEmoji: "🎵",
            overlayIcon: "music.note",
            bgGradient: [Color(red: 0.4, green: 0.85, blue: 0.6), Color(red: 0.2, green: 0.65, blue: 0.45)]
        ),
        StickerItem(
            emotionTitle: "ÇOK HAVALI",
            subtitle: "Tarzım konuşur",
            badgeEmoji: "🕶️",
            overlayIcon: "flame.fill",
            bgGradient: [Color(red: 0.85, green: 0.68, blue: 0.22), Color(red: 0.55, green: 0.4, blue: 0.1)]
        ),
        StickerItem(
            emotionTitle: "ŞOKTAYIM!",
            subtitle: "Nasıl yani?!",
            badgeEmoji: "😱",
            overlayIcon: "bolt.fill",
            bgGradient: [Color(red: 0.95, green: 0.4, blue: 0.35), Color(red: 0.8, green: 0.2, blue: 0.25)]
        )
    ]
    
    var body: some View {
        ZStack {
            // Gece Mavisi Lüks Arka Plan
            Color(red: 0.05, green: 0.08, blue: 0.14)
                .ignoresSafeArea()
            
            VStack(spacing: 16) {
                // Üst Bar
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("WHATSAPP & iMESSAGE")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundColor(Color(red: 0.83, green: 0.68, blue: 0.22))
                            .tracking(2)
                        
                        Text("💌 FiguMe Çıkartma Paketi")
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
                
                Text("Herhangi bir çıkartmaya dokunarak doğrudan WhatsApp veya iMessage'da paylaş!")
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundColor(Color(red: 0.65, green: 0.72, blue: 0.82))
                    .padding(.horizontal, 24)
                
                // Çıkartma Grid'i
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 14), GridItem(.flexible(), spacing: 14)], spacing: 14) {
                        ForEach(stickers) { sticker in
                            stickerCard(sticker)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                }
                
                // Alt Paylaşım Butonu
                Button {
                    renderAndShare(stickers[0])
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.arrow.up.fill")
                        Text("WhatsApp'a Gönder / Paylaş")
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
        .sheet(isPresented: $showShareSheet) {
            if let img = selectedStickerForShare {
                ActivityShareSheet(activityItems: [img])
            }
        }
    }
    
    private func stickerCard(_ sticker: StickerItem) -> some View {
        Button {
            renderAndShare(sticker)
        } label: {
            VStack(spacing: 10) {
                ZStack {
                    // Dairesel Gradyan Zemin
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: sticker.bgGradient,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 100, height: 100)
                        .shadow(color: sticker.bgGradient[0].opacity(0.35), radius: 10, y: 4)
                    
                    // Figür Emojisi & Kostümü
                    VStack(spacing: 0) {
                        Text(sticker.badgeEmoji)
                            .font(.system(size: 42))
                    }
                    
                    // Köşe Rozeti
                    Circle()
                        .fill(Color.white)
                        .frame(width: 26, height: 26)
                        .overlay(
                            Image(systemName: sticker.overlayIcon)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(sticker.bgGradient[1])
                        )
                        .offset(x: 34, y: -34)
                }
                .padding(.top, 12)
                
                VStack(spacing: 2) {
                    Text(sticker.emotionTitle)
                        .font(.system(size: 13, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    
                    Text(sticker.subtitle)
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.6))
                }
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color(red: 0.10, green: 0.15, blue: 0.25))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(Color.white.opacity(0.08), lineWidth: 1)
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func renderAndShare(_ sticker: StickerItem) {
        HapticsManager.shared.select()
        SoundEffectsSynthesizer.shared.playPop()
        
        // Basit ve şık bir UIKit sticker görüntüsü oluştur
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 400, height: 400))
        let img = renderer.image { ctx in
            // Yuvarlak Zemin
            let rect = CGRect(x: 20, y: 20, width: 360, height: 360)
            let path = UIBezierPath(ovalIn: rect)
            UIColor(Color(red: 0.08, green: 0.12, blue: 0.20)).setFill()
            path.fill()
            
            // Altın Çerçeve
            UIColor(Color(red: 0.83, green: 0.68, blue: 0.22)).setStroke()
            path.lineWidth = 8
            path.stroke()
            
            // Emoji ve Yazı Çizimi
            let emojiString = "\(sticker.badgeEmoji)"
            let attrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: 130)
            ]
            let size = emojiString.size(withAttributes: attrs)
            let point = CGPoint(x: (400 - size.width) / 2, y: 90)
            emojiString.draw(at: point, withAttributes: attrs)
            
            // Alt Başlık Yazısı
            let titleString = sticker.emotionTitle
            let titleAttrs: [NSAttributedString.Key: Any] = [
                .font: UIFont.boldSystemFont(ofSize: 28),
                .foregroundColor: UIColor.white
            ]
            let tSize = titleString.size(withAttributes: titleAttrs)
            titleString.draw(at: CGPoint(x: (400 - tSize.width) / 2, y: 290), withAttributes: titleAttrs)
        }
        
        selectedStickerForShare = img
        showShareSheet = true
    }
}

// iOS Native Paylaşım Sayfası (UIActivityViewController)
struct ActivityShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
