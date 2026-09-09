import SwiftUI

struct CharacterSwitcherView: View {
    @ObservedObject var characterManager = CharacterManager.shared
    @Environment(\.dismiss) var dismiss
    
    @Binding var showCreatorSheet: Bool
    
    var body: some View {
        VStack(spacing: 16) {
            // Sürükleme Tutacağı & Başlık
            HStack {
                Text("👥 Karakterlerim & Arkadaşlarım")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                    .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                
                Spacer()
                
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.6))
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 14)
            
            // Karakter Listesi (Yatay Kaydırılabilir)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 14) {
                    // YENİ KARAKTER EKLE KARTI
                    Button {
                        dismiss()
                        showCreatorSheet = true
                    } label: {
                        VStack(spacing: 8) {
                            ZStack {
                                Circle()
                                    .fill(Color.orange.opacity(0.15))
                                    .frame(width: 70, height: 70)
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 36))
                                    .foregroundColor(.orange)
                            }
                            Text("Yeni Ekle")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.35, green: 0.2, blue: 0.1))
                            Text("Fotoğraftan AI 📸")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        .frame(width: 120, height: 160)
                        .background(Color.white)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(style: StrokeStyle(lineWidth: 2, dash: [5]))
                                .foregroundColor(.orange.opacity(0.6))
                        )
                    }
                    
                    // KAYITLI KARAKTERLER
                    ForEach(characterManager.characters) { char in
                        let isSelected = characterManager.activeCharacter.id == char.id
                        VStack(spacing: 6) {
                            // Avatar Görseli
                            ZStack {
                                Circle()
                                    .fill(isSelected ? Color.orange.opacity(0.2) : Color.gray.opacity(0.1))
                                    .frame(width: 75, height: 75)
                                
                                if let img = char.uiImage {
                                    Image(uiImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(width: 65, height: 65)
                                        .clipShape(Circle())
                                } else if char.traits.isAnimal && char.traits.animalType == "cat" {
                                    Text("🐱")
                                        .font(.system(size: 38))
                                } else if char.isBuiltIn {
                                    Text("🐴")
                                        .font(.system(size: 38))
                                } else {
                                    Text(char.traits.gender == "female" ? "👩" : "🧑")
                                        .font(.system(size: 38))
                                }
                            }
                            
                            Text(char.name)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.25, green: 0.15, blue: 0.1))
                                .lineLimit(1)
                            
                            Text(char.style.rawValue)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(.orange)
                                .lineLimit(1)
                            
                            // Seç / Aktif Butonu
                            Button {
                                characterManager.selectCharacter(char)
                                dismiss()
                            } label: {
                                Text(isSelected ? "Aktif ✨" : "Seç")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundColor(.white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 4)
                                    .background(isSelected ? Color.orange : Color.green)
                                    .cornerRadius(10)
                            }
                        }
                        .padding(10)
                        .frame(width: 125, height: 160)
                        .background(isSelected ? Color(red: 1.0, green: 0.94, blue: 0.86) : Color.white)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(isSelected ? Color.orange : Color.gray.opacity(0.2), lineWidth: isSelected ? 2.5 : 1)
                        )
                        .shadow(color: Color.black.opacity(0.06), radius: 6)
                        .contextMenu {
                            if !char.isBuiltIn {
                                Button(role: .destructive) {
                                    characterManager.deleteCharacter(char)
                                } label: {
                                    Label("Karakteri Sil", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
            
            Spacer()
        }
        .background(Color(red: 1.0, green: 0.98, blue: 0.95))
        .cornerRadius(24)
    }
}
