# 🎨 FiguMe 3D - Talking Friends & AI 3D Avatars

**FiguMe** is a 3D Talking Pet & AI-powered 3D Figurine Studio iOS app built natively with **SwiftUI**, **SceneKit**, and **Apple Vision**.

Turn yourself and your friends into adorable 3D Pixar / Chibi-style figurines from a single photo or selfie, with accurate hair, facial hair, skin tone, and clothing replication!

---

## 🌟 Key Features

* **🎭 3D Pixar Figurine Engine (`SceneKit`)**: Volumetric 3D Chibi characters with glossy catchlight Pixar eyes, expressive brows, animated speaking mouth, and physics-based interactions.
* **📸 1:1 Trait & Clothing AI Detection (`Apple Vision & CoreImage`)**:
  * Accurate **Skin Tone** sampling from un-occluded facial zones.
  * **Hair Style & Color**: Wavy, Short, Curly, Long, Ponytail, Bald.
  * **Beard & Mustache**: Independent detection of upper-lip mustache and jawline/chin beards.
  * **Distinct 3D Outfits**: Custom geometries for **Hoodies** (drawstrings with metal aglets, kangaroo pocket), **Button-down Shirts** (pointed collar wings, vertical button placket), **Suits** (lapels and red silk tie), and **T-Shirts** (crewneck, short sleeves).
  * **Person Masking**: Eliminates background wall interference to capture 1:1 true clothing colors.
* **🐴 3D Meme Horse Character**: Classic talking pet mode with interactive feeding, bathing, sleeping, and voice pitch-shifting mimic engine (`AVAudioEngine`).
* **🎡 24-Hour Daily Lucky Wheel**: Spin once every 24 hours with live countdown timer and reward animations.
* **👗 4-Category Wardrobe System**: Hats, outfits, accessories, and themed 3D rooms (Castle, Galaxy, Beach, Candy).

---

## 🛠️ Tech Stack & Requirements

* **Language**: Swift 5.0+
* **Frameworks**: SwiftUI, SceneKit, Apple Vision, CoreImage, AVFoundation
* **iOS Target**: iOS 16.0+
* **IDE**: Xcode 15.0+

---

## 🚀 Getting Started

1. Clone the repository:
   ```bash
   git clone https://github.com/<your-username>/FiguMe.git
   ```
2. Open `TalkingHelloKitty.xcodeproj` in Xcode.
3. Select your development team under **Signing & Capabilities**.
4. Build and run on your physical iPhone or Simulator (**⌘R**).

---

## 📄 License
MIT License
