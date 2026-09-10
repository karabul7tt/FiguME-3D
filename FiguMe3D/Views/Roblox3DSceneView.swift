import SwiftUI
import SceneKit

struct Roblox3DSceneView: UIViewRepresentable {
    @ObservedObject var gameState: GameState
    @ObservedObject var audioEngine: AudioEngineManager
    var traits: Avatar3DTraits
    
    var isFeeding: Bool
    var onPet: () -> Void
    
    func makeUIView(context: Context) -> SCNView {
        let scnView = SCNView()
        scnView.backgroundColor = .clear
        scnView.antialiasingMode = .multisampling4X
        scnView.autoenablesDefaultLighting = false
        scnView.allowsCameraControl = false
        
        let scene = SCNScene()
        scnView.scene = scene
        
        // 1. Kamera
        let cameraNode = SCNNode()
        cameraNode.camera = SCNCamera()
        cameraNode.camera?.fieldOfView = 46
        cameraNode.position = SCNVector3(x: 0, y: 0.22, z: 4.2)
        scene.rootNode.addChildNode(cameraNode)
        
        // 2. Işıklandırma (Pixar Stüdyo Işıkları)
        let mainLight = SCNNode()
        mainLight.light = SCNLight()
        mainLight.light?.type = .directional
        mainLight.light?.intensity = 1400
        mainLight.light?.castsShadow = true
        mainLight.position = SCNVector3(x: 2, y: 4.5, z: 3.5)
        mainLight.eulerAngles = SCNVector3(x: -Float.pi/4, y: Float.pi/6, z: 0)
        scene.rootNode.addChildNode(mainLight)
        
        let rimLight = SCNNode()
        rimLight.light = SCNLight()
        rimLight.light?.type = .directional
        rimLight.light?.intensity = 750
        rimLight.position = SCNVector3(x: -3, y: 2, z: -3)
        rimLight.eulerAngles = SCNVector3(x: Float.pi/6, y: -Float.pi/3, z: 0)
        scene.rootNode.addChildNode(rimLight)
        
        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light?.type = .ambient
        fillLight.light?.intensity = 700
        scene.rootNode.addChildNode(fillLight)
        
        // 3. 3D Zemin & Gölge
        let floorGeometry = SCNFloor()
        floorGeometry.reflectivity = 0.06
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor.clear
        floorGeometry.materials = [floorMaterial]
        let floorNode = SCNNode(geometry: floorGeometry)
        floorNode.position = SCNVector3(0, -1.35, 0)
        scene.rootNode.addChildNode(floorNode)
        
        // 4. 3D PİXAR FİGÜR VEYA 3D KEDİ MODELİ
        let charRoot = createCharacterNode(traits: traits)
        charRoot.name = "CharacterRoot"
        charRoot.position = SCNVector3(0, -0.32, 0)
        scene.rootNode.addChildNode(charRoot)
        
        let panGesture = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        scnView.addGestureRecognizer(panGesture)
        scnView.addGestureRecognizer(tapGesture)
        
        context.coordinator.scnView = scnView
        context.coordinator.charNode = charRoot
        context.coordinator.startIdleAnimation()
        context.coordinator.updateWardrobe(gameState: gameState)
        
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.gameState = gameState
        context.coordinator.audioEngine = audioEngine
        
        if context.coordinator.currentTraits != traits {
            context.coordinator.currentTraits = traits
            if let root = uiView.scene?.rootNode.childNode(withName: "CharacterRoot", recursively: false) {
                root.removeFromParentNode()
            }
            let newChar = createCharacterNode(traits: traits)
            newChar.name = "CharacterRoot"
            newChar.position = SCNVector3(0, -0.32, 0)
            uiView.scene?.rootNode.addChildNode(newChar)
            context.coordinator.charNode = newChar
            context.coordinator.startIdleAnimation()
        }
        
        context.coordinator.updateWardrobe(gameState: gameState)
        
        if audioEngine.isPlayingBack {
            context.coordinator.animateTalking()
        }
        
        if gameState.currentRoomMode == .bedroom {
            context.coordinator.lieDown()
        } else {
            context.coordinator.standUp()
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    // =========================================================================
    // KARAKTER DÖNÜŞTÜRÜCÜ (İnsan Figürü veya 3D Sevimli Kedi)
    // =========================================================================
    private func createCharacterNode(traits: Avatar3DTraits) -> SCNNode {
        if traits.isAnimal && traits.animalType == "cat" {
            return create3DCatFigurine(traits: traits)
        } else {
            return create3DPixarFigurine(traits: traits)
        }
    }
    
    // =========================================================================
    // 3D PIXAR / CHIBI FİGÜR GEOMETRİSİ (Birebir Saç, Sakal, Bıyık & Kıyafet)
    // =========================================================================
    private func create3DPixarFigurine(traits: Avatar3DTraits) -> SCNNode {
        let root = SCNNode()
        let isFemale = (traits.gender == "female")
        
        let skinColor = UIColor.fromHex(traits.skinColorHex)
        let hairColor = UIColor.fromHex(traits.hairColorHex)
        let shirtColor = UIColor.fromHex(traits.shirtColorHex)
        let pantsColor = UIColor.fromHex(traits.pantsColorHex)
        let beardColor = UIColor.fromHex(traits.beardColorHex)
        
        let skinMat = SCNMaterial()
        skinMat.diffuse.contents = skinColor
        skinMat.roughness.contents = isFemale ? 0.28 : 0.35
        skinMat.specular.contents = UIColor(white: 0.45, alpha: 1.0)
        
        let hairMat = SCNMaterial()
        hairMat.diffuse.contents = hairColor
        hairMat.roughness.contents = 0.3
        hairMat.specular.contents = UIColor(white: 0.5, alpha: 1.0)
        
        let clothMat = SCNMaterial()
        clothMat.diffuse.contents = shirtColor
        clothMat.roughness.contents = 0.65
        
        let pantsMat = SCNMaterial()
        pantsMat.diffuse.contents = pantsColor
        pantsMat.roughness.contents = 0.6
        
        // -------------------------------------------------------------
        // 1. KAFA & YANAKLAR
        // -------------------------------------------------------------
        let headGeo = SCNSphere(radius: 0.58)
        headGeo.materials = [skinMat]
        let headNode = SCNNode(geometry: headGeo)
        headNode.name = "Head"
        headNode.scale = isFemale ? SCNVector3(1.05, 1.02, 0.96) : SCNVector3(1.08, 1.0, 0.96)
        headNode.position = SCNVector3(0, 0.72, 0)
        
        // Kulaklar
        for i in [-1.0, 1.0] {
            let earGeo = SCNSphere(radius: isFemale ? 0.12 : 0.14)
            earGeo.materials = [skinMat]
            let earNode = SCNNode(geometry: earGeo)
            earNode.scale = SCNVector3(0.4, 0.9, 0.7)
            earNode.position = SCNVector3(Float(i) * (isFemale ? 0.54 : 0.56), 0.02, -0.05)
            headNode.addChildNode(earNode)
        }
        
        // Burun
        let noseGeo = SCNSphere(radius: isFemale ? 0.044 : 0.052)
        noseGeo.materials = [skinMat]
        let noseNode = SCNNode(geometry: noseGeo)
        noseNode.position = SCNVector3(0, -0.02, 0.54)
        headNode.addChildNode(noseNode)
        
        // Kadınlar İçin Allık
        if isFemale {
            let blushMat = SCNMaterial()
            blushMat.diffuse.contents = UIColor(red: 1.0, green: 0.45, blue: 0.6, alpha: 0.35)
            for i in [-1.0, 1.0] {
                let blushGeo = SCNSphere(radius: 0.11)
                blushGeo.materials = [blushMat]
                let blushNode = SCNNode(geometry: blushGeo)
                blushNode.position = SCNVector3(Float(i) * 0.32, -0.05, 0.45)
                blushNode.scale = SCNVector3(1.0, 0.5, 0.3)
                headNode.addChildNode(blushNode)
            }
        }
        
        // -------------------------------------------------------------
        // 2. GÖZLER & KİRPİKLER
        // -------------------------------------------------------------
        for i in [-1.0, 1.0] {
            let eyeGroup = SCNNode()
            eyeGroup.position = SCNVector3(Float(i) * 0.22, 0.08, 0.44)
            eyeGroup.eulerAngles = SCNVector3(0, Float(i) * 0.15, 0)
            
            let whiteGeo = SCNSphere(radius: 0.14)
            let whiteMat = SCNMaterial()
            whiteMat.diffuse.contents = UIColor.white
            whiteGeo.materials = [whiteMat]
            let whiteNode = SCNNode(geometry: whiteGeo)
            eyeGroup.addChildNode(whiteNode)
            
            let irisGeo = SCNSphere(radius: 0.10)
            let irisMat = SCNMaterial()
            irisMat.diffuse.contents = UIColor.fromHex(traits.eyeColorHex)
            irisMat.specular.contents = UIColor.white
            irisGeo.materials = [irisMat]
            let irisNode = SCNNode(geometry: irisGeo)
            irisNode.position = SCNVector3(0, 0, 0.055)
            
            // Göz Bebeği (Pupil)
            let pupilGeo = SCNSphere(radius: 0.052)
            let pupilMat = SCNMaterial()
            pupilMat.diffuse.contents = UIColor(white: 0.06, alpha: 1.0)
            pupilGeo.materials = [pupilMat]
            let pupilNode = SCNNode(geometry: pupilGeo)
            pupilNode.position = SCNVector3(0, 0, 0.065)
            irisNode.addChildNode(pupilNode)
            
            eyeGroup.addChildNode(irisNode)
            
            let gleam1 = SCNNode(geometry: SCNSphere(radius: 0.038))
            gleam1.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            gleam1.position = SCNVector3(0.035, 0.035, 0.125)
            eyeGroup.addChildNode(gleam1)
            
            let gleam2 = SCNNode(geometry: SCNSphere(radius: 0.02))
            gleam2.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            gleam2.position = SCNVector3(-0.03, -0.03, 0.125)
            eyeGroup.addChildNode(gleam2)
            
            if isFemale || traits.hasEyelashes {
                let lashGeo = SCNCapsule(capRadius: 0.015, height: 0.14)
                let lashMat = SCNMaterial()
                lashMat.diffuse.contents = UIColor.black
                lashGeo.materials = [lashMat]
                let lash1 = SCNNode(geometry: lashGeo)
                lash1.position = SCNVector3(Float(i) * 0.12, 0.12, 0.10)
                lash1.eulerAngles = SCNVector3(0, 0, Float(-i) * 0.6)
                eyeGroup.addChildNode(lash1)
            }
            
            headNode.addChildNode(eyeGroup)
            
            let browGeo = SCNCapsule(capRadius: isFemale ? 0.020 : 0.028, height: isFemale ? 0.22 : 0.24)
            browGeo.materials = [hairMat]
            let browNode = SCNNode(geometry: browGeo)
            browNode.position = SCNVector3(Float(i) * 0.22, isFemale ? 0.29 : 0.28, 0.46)
            browNode.eulerAngles = SCNVector3(0, 0, Float(-i) * (isFemale ? 0.30 : 0.22))
            headNode.addChildNode(browNode)
        }
        
        // Gülümseme
        let mouthGeo = SCNCylinder(radius: isFemale ? 0.12 : 0.14, height: 0.04)
        let mouthMat = SCNMaterial()
        mouthMat.diffuse.contents = isFemale ? UIColor(red: 0.95, green: 0.30, blue: 0.50, alpha: 1.0) : UIColor(red: 0.75, green: 0.25, blue: 0.30, alpha: 1.0)
        mouthGeo.materials = [mouthMat]
        let mouthNode = SCNNode(geometry: mouthGeo)
        mouthNode.name = "Mouth"
        mouthNode.position = SCNVector3(0, -0.22, 0.49)
        mouthNode.scale = SCNVector3(1.1, 0.35, 0.5)
        mouthNode.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
        headNode.addChildNode(mouthNode)
        
        // -------------------------------------------------------------
        // 3. SAÇ MODELLERİ (Kel, Kısa, Dalgalı, Kıvırcık, Uzun, At Kuyruğu)
        // -------------------------------------------------------------
        if traits.hairStyle != "bald" {
            let hairTopGeo = SCNSphere(radius: 0.59)
            hairTopGeo.materials = [hairMat]
            let hairTopNode = SCNNode(geometry: hairTopGeo)
            hairTopNode.position = SCNVector3(0, 0.14, -0.06)
            hairTopNode.scale = SCNVector3(1.08, 1.02, 1.02)
            headNode.addChildNode(hairTopNode)
            
            switch traits.hairStyle {
            case "long":
                // Uzun Omuz Saçları
                for i in [-1.0, 1.0] {
                    let lock = SCNNode(geometry: SCNCylinder(radius: 0.22, height: 1.05))
                    lock.geometry?.materials = [hairMat]
                    lock.position = SCNVector3(Float(i) * 0.48, -0.32, -0.05)
                    lock.eulerAngles = SCNVector3(0.1, 0, Float(-i) * 0.15)
                    headNode.addChildNode(lock)
                }
                let backHair = SCNNode(geometry: SCNSphere(radius: 0.65))
                backHair.geometry?.materials = [hairMat]
                backHair.position = SCNVector3(0, -0.25, -0.35)
                backHair.scale = SCNVector3(1.0, 1.4, 0.8)
                headNode.addChildNode(backHair)
                
            case "curly":
                // Kıvırcık Hacimli Bukleler
                for angle in stride(from: -Float.pi*0.7, to: Float.pi*0.7, by: Float.pi/4) {
                    let curl = SCNNode(geometry: SCNSphere(radius: 0.16))
                    curl.geometry?.materials = [hairMat]
                    curl.position = SCNVector3(sin(angle) * 0.45, 0.42, cos(angle) * 0.35)
                    headNode.addChildNode(curl)
                }
                
            case "ponytail":
                // Arkada At Kuyruğu / Topuz
                let bun = SCNNode(geometry: SCNSphere(radius: 0.28))
                bun.geometry?.materials = [hairMat]
                bun.position = SCNVector3(0, 0.38, -0.58)
                headNode.addChildNode(bun)
                
            case "wavy":
                // Dalgalı Havalı Ön Perçem (Pixar Figür Saçı)
                let swoop = SCNNode(geometry: SCNSphere(radius: 0.28))
                swoop.geometry?.materials = [hairMat]
                swoop.position = SCNVector3(0.08, 0.44, 0.32)
                swoop.scale = SCNVector3(1.3, 0.6, 0.8)
                swoop.eulerAngles = SCNVector3(-0.3, 0.2, -0.15)
                headNode.addChildNode(swoop)
                
                for i in [-1.0, 1.0] {
                    let side = SCNNode(geometry: SCNSphere(radius: 0.26))
                    side.geometry?.materials = [hairMat]
                    side.position = SCNVector3(Float(i) * 0.42, 0.24, 0.14)
                    side.scale = SCNVector3(0.6, 1.1, 0.8)
                    headNode.addChildNode(side)
                }
                
            default: // "short" - Modern Kısa Kesim
                let crop = SCNNode(geometry: SCNBox(width: 0.65, height: 0.18, length: 0.65, chamferRadius: 0.08))
                crop.geometry?.materials = [hairMat]
                crop.position = SCNVector3(0, 0.46, 0.04)
                headNode.addChildNode(crop)
                
                for i in [-1.0, 1.0] {
                    let side = SCNNode(geometry: SCNSphere(radius: 0.22))
                    side.geometry?.materials = [hairMat]
                    side.position = SCNVector3(Float(i) * 0.44, 0.20, 0.08)
                    side.scale = SCNVector3(0.4, 0.8, 0.7)
                    headNode.addChildNode(side)
                }
            }
        }
        
        // -------------------------------------------------------------
        // 3.5. 3D ŞAPKA / KEP / BERE (3D Baseball Cap / Beanie)
        // -------------------------------------------------------------
        if traits.hasHat {
            let hatMat = SCNMaterial()
            hatMat.diffuse.contents = UIColor.fromHex(traits.hatColorHex)
            hatMat.roughness.contents = 0.40
            hatMat.specular.contents = UIColor(white: 0.35, alpha: 1.0)
            
            let hatGroup = SCNNode()
            hatGroup.position = SCNVector3(0, 0.28, -0.02)
            
            // 1. Şapka Kubbesi (Crown)
            let crownGeo = SCNSphere(radius: 0.63)
            crownGeo.materials = [hatMat]
            let crownNode = SCNNode(geometry: crownGeo)
            crownNode.scale = SCNVector3(1.08, 0.95, 1.06)
            hatGroup.addChildNode(crownNode)
            
            // 2. Kavisli Siperlik (Visor / Bill)
            let visorGeo = SCNBox(width: 0.66, height: 0.038, length: 0.44, chamferRadius: 0.03)
            visorGeo.materials = [hatMat]
            let visorNode = SCNNode(geometry: visorGeo)
            visorNode.position = SCNVector3(0, -0.05, 0.54)
            visorNode.eulerAngles = SCNVector3(-0.24, 0, 0)
            hatGroup.addChildNode(visorNode)
            
            // 3. Tepe Düğmesi (Top Button Pin)
            let pinGeo = SCNSphere(radius: 0.052)
            pinGeo.materials = [hatMat]
            let pinNode = SCNNode(geometry: pinGeo)
            pinNode.position = SCNVector3(0, 0.60, 0)
            hatGroup.addChildNode(pinNode)
            
            headNode.addChildNode(hatGroup)
        }
        
        // -------------------------------------------------------------
        // 4. BIYIK VE SAKAL (BAĞIMSIZ 3D MODELLER)
        // -------------------------------------------------------------
        let beardMat = SCNMaterial()
        beardMat.diffuse.contents = beardColor
        beardMat.roughness.contents = 0.45
        
        // 3D Bıyık (Mustache)
        if traits.hasMustache {
            let stacheNode = SCNNode(geometry: SCNCapsule(capRadius: 0.045, height: 0.32))
            stacheNode.geometry?.materials = [beardMat]
            stacheNode.position = SCNVector3(0, -0.13, 0.53)
            stacheNode.eulerAngles = SCNVector3(0, 0, Float.pi/2)
            headNode.addChildNode(stacheNode)
        }
        
        // 3D Çene & Yanak Sakalı (Beard)
        if traits.hasBeard {
            let chinNode = SCNNode(geometry: SCNSphere(radius: 0.34))
            chinNode.geometry?.materials = [beardMat]
            chinNode.position = SCNVector3(0, -0.32, 0.28)
            chinNode.scale = SCNVector3(1.2, 0.7, 0.9)
            headNode.addChildNode(chinNode)
            
            // Yanak Sakalı Hatları
            for i in [-1.0, 1.0] {
                let jawBeard = SCNNode(geometry: SCNCylinder(radius: 0.10, height: 0.35))
                jawBeard.geometry?.materials = [beardMat]
                jawBeard.position = SCNVector3(Float(i) * 0.38, -0.20, 0.20)
                jawBeard.eulerAngles = SCNVector3(0.3, 0, Float(-i) * 0.4)
                headNode.addChildNode(jawBeard)
            }
        }
        
        // -------------------------------------------------------------
        // 5. GÖZLÜK
        // -------------------------------------------------------------
        if traits.hasGlasses {
            let frameMat = SCNMaterial()
            frameMat.diffuse.contents = isFemale ? UIColor(red: 0.85, green: 0.2, blue: 0.4, alpha: 1.0) : UIColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 1.0)
            for i in [-1.0, 1.0] {
                let lens = SCNCylinder(radius: 0.17, height: 0.04)
                lens.materials = [frameMat]
                let node = SCNNode(geometry: lens)
                node.position = SCNVector3(Float(i) * 0.22, 0.08, 0.52)
                node.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                headNode.addChildNode(node)
            }
            let bridge = SCNBox(width: 0.12, height: 0.03, length: 0.03, chamferRadius: 0.01)
            bridge.materials = [frameMat]
            let bridgeNode = SCNNode(geometry: bridge)
            bridgeNode.position = SCNVector3(0, 0.08, 0.52)
            headNode.addChildNode(bridgeNode)
        }
        
        root.addChildNode(headNode)
        
        // -------------------------------------------------------------
        // 6. GÖVDE & AYIRT EDİCİ 3D KIYAFET GEOMETRİSİ
        // (Hoodie / Gömlek / Takım Elbise / Tişört)
        // -------------------------------------------------------------
        let torsoGeo = SCNCylinder(radius: isFemale ? 0.35 : 0.38, height: 0.72)
        torsoGeo.materials = [clothMat]
        let torsoNode = SCNNode(geometry: torsoGeo)
        torsoNode.name = "Torso"
        torsoNode.position = SCNVector3(0, 0.02, 0)
        
        switch traits.outfitType {
        case "hoodie":
            // ==========================================
            // 🧥 3D HOODIE (SWEATSHIRT ŞAPKASI & KANGURU CEP)
            // ==========================================
            // 1. Belirgin 3D Sweatshirt Şapkası (Sırtta ve Boyun Arkasında Dökümlü Kapüşon)
            let hoodGeo = SCNSphere(radius: 0.46)
            hoodGeo.materials = [clothMat]
            let hoodNode = SCNNode(geometry: hoodGeo)
            hoodNode.name = "SweatshirtHood"
            hoodNode.position = SCNVector3(0, 0.40, -0.25)
            hoodNode.scale = SCNVector3(1.12, 0.88, 1.15)
            torsoNode.addChildNode(hoodNode)
            
            // 2. Yaka Etrafında Kalın Dökümlü Kumaş Kıvrımı (Rolled Collar Hem)
            let collarHemGeo = SCNCylinder(radius: 0.42, height: 0.14)
            collarHemGeo.materials = [clothMat]
            let collarHem = SCNNode(geometry: collarHemGeo)
            collarHem.position = SCNVector3(0, 0.36, -0.04)
            collarHem.scale = SCNVector3(1.08, 1.0, 1.18)
            torsoNode.addChildNode(collarHem)
            
            // 3. İki Adet Sarkan 3D Kapüşon İpi & Altın Bağcık Uçları (Aglets)
            let stringMat = SCNMaterial()
            stringMat.diffuse.contents = UIColor.white
            for i in [-1.0, 1.0] {
                let str = SCNNode(geometry: SCNCylinder(radius: 0.016, height: 0.30))
                str.geometry?.materials = [stringMat]
                str.position = SCNVector3(Float(i) * 0.10, 0.18, 0.39)
                torsoNode.addChildNode(str)
                
                let aglet = SCNNode(geometry: SCNCylinder(radius: 0.024, height: 0.05))
                aglet.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.9, green: 0.8, blue: 0.2, alpha: 1.0)
                aglet.position = SCNVector3(0, -0.15, 0)
                str.addChildNode(aglet)
            }
            
            // 4. Ön Kanguru Cebi
            let pocket = SCNNode(geometry: SCNBox(width: 0.46, height: 0.25, length: 0.10, chamferRadius: 0.03))
            pocket.geometry?.materials = [clothMat]
            pocket.position = SCNVector3(0, -0.13, 0.34)
            torsoNode.addChildNode(pocket)
            
            // 5. Etek Lastiği
            let band = SCNNode(geometry: SCNCylinder(radius: 0.40, height: 0.08))
            band.geometry?.materials = [clothMat]
            band.position = SCNVector3(0, -0.34, 0)
            torsoNode.addChildNode(band)
            
        case "shirt":
            // ==========================================
            // 👔 3D GÖMLEK (DÜĞMELİ, YAKALI, CEPLİ)
            // ==========================================
            // 1. Sivri 3D Yaka Kanatları
            let collarMat = SCNMaterial()
            collarMat.diffuse.contents = shirtColor
            for i in [-1.0, 1.0] {
                let wing = SCNNode(geometry: SCNBox(width: 0.20, height: 0.16, length: 0.045, chamferRadius: 0.015))
                wing.geometry?.materials = [collarMat]
                wing.position = SCNVector3(Float(i) * 0.16, 0.32, 0.36)
                wing.eulerAngles = SCNVector3(0.2, Float(-i) * 0.35, Float(i) * 0.45)
                torsoNode.addChildNode(wing)
            }
            
            // 2. Dikey Düğme Şeridi (Placket)
            let placket = SCNNode(geometry: SCNBox(width: 0.09, height: 0.68, length: 0.035, chamferRadius: 0.01))
            placket.geometry?.materials = [collarMat]
            placket.position = SCNVector3(0, 0.02, 0.38)
            torsoNode.addChildNode(placket)
            
            // 3. Parlak Beyaz 3D Düğmeler (Gerçek Düğme Kabartması ve İplik Detayı)
            let btnMat = SCNMaterial()
            btnMat.diffuse.contents = UIColor(white: 0.96, alpha: 1.0)
            btnMat.specular.contents = UIColor.white
            btnMat.roughness.contents = 0.2
            for b in [0.26, 0.12, -0.02, -0.16] {
                let btn = SCNNode(geometry: SCNCylinder(radius: 0.026, height: 0.018))
                btn.geometry?.materials = [btnMat]
                btn.position = SCNVector3(0, Float(b), 0.40)
                btn.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                
                // Düğme deliği / dikiş noktası
                let dot = SCNNode(geometry: SCNCylinder(radius: 0.008, height: 0.022))
                dot.geometry?.firstMaterial?.diffuse.contents = UIColor(white: 0.25, alpha: 1.0)
                btn.addChildNode(dot)
                
                torsoNode.addChildNode(btn)
            }
            
            // 4. Göğüs Cebi
            let chestPocket = SCNNode(geometry: SCNBox(width: 0.15, height: 0.16, length: 0.025, chamferRadius: 0.01))
            chestPocket.geometry?.materials = [collarMat]
            chestPocket.position = SCNVector3(0.20, 0.08, 0.36)
            torsoNode.addChildNode(chestPocket)
            
        case "suit":
            // ==========================================
            // 🤵 3D TAKIM ELBİSE & SMOKİN (CEKET DÜĞMELERİ & MENDİL)
            // ==========================================
            let whiteShirt = SCNNode(geometry: SCNBox(width: 0.26, height: 0.35, length: 0.04, chamferRadius: 0.01))
            whiteShirt.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            whiteShirt.position = SCNVector3(0, 0.18, 0.36)
            torsoNode.addChildNode(whiteShirt)
            
            for i in [-1.0, 1.0] {
                let lapel = SCNNode(geometry: SCNBox(width: 0.14, height: 0.42, length: 0.05, chamferRadius: 0.02))
                lapel.geometry?.materials = [clothMat]
                lapel.position = SCNVector3(Float(i) * 0.18, 0.14, 0.38)
                lapel.eulerAngles = SCNVector3(0, 0, Float(-i) * 0.35)
                torsoNode.addChildNode(lapel)
            }
            
            // Ceket Kapatma Düğmeleri
            let suitBtnMat = SCNMaterial()
            suitBtnMat.diffuse.contents = UIColor(white: 0.15, alpha: 1.0)
            for b in [-0.04, -0.18] {
                let sBtn = SCNNode(geometry: SCNCylinder(radius: 0.024, height: 0.016))
                sBtn.geometry?.materials = [suitBtnMat]
                sBtn.position = SCNVector3(0, Float(b), 0.40)
                sBtn.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                torsoNode.addChildNode(sBtn)
            }
            
            // Cep Mendili (Pocket Square)
            let squareNode = SCNNode(geometry: SCNBox(width: 0.09, height: 0.05, length: 0.02, chamferRadius: 0.005))
            squareNode.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            squareNode.position = SCNVector3(0.20, 0.18, 0.38)
            torsoNode.addChildNode(squareNode)
            
            let tieMat = SCNMaterial()
            tieMat.diffuse.contents = UIColor(red: 0.85, green: 0.15, blue: 0.25, alpha: 1.0)
            let tie = SCNNode(geometry: SCNBox(width: 0.09, height: 0.36, length: 0.03, chamferRadius: 0.01))
            tie.geometry?.materials = [tieMat]
            tie.position = SCNVector3(0, 0.10, 0.40)
            torsoNode.addChildNode(tie)
            
            let tieKnot = SCNNode(geometry: SCNSphere(radius: 0.045))
            tieKnot.geometry?.materials = [tieMat]
            tieKnot.position = SCNVector3(0, 0.28, 0.40)
            torsoNode.addChildNode(tieKnot)
            
        default:
            // ==========================================
            // 👕 3D TİŞÖRT (CREW-NECK T-SHIRT)
            // ==========================================
            let crewNeck = SCNNode(geometry: SCNCylinder(radius: 0.26, height: 0.06))
            let collarColor = UIColor.fromHex(traits.shirtColorHex).withAlphaComponent(0.85)
            crewNeck.geometry?.firstMaterial?.diffuse.contents = collarColor
            crewNeck.position = SCNVector3(0, 0.35, 0)
            torsoNode.addChildNode(crewNeck)
            
            // Tişört Göğüs Logosu / İkonu
            let badge = SCNNode(geometry: SCNSphere(radius: 0.05))
            badge.geometry?.firstMaterial?.diffuse.contents = UIColor.white.withAlphaComponent(0.8)
            badge.position = SCNVector3(0.18, 0.16, 0.36)
            torsoNode.addChildNode(badge)
        }
        
        root.addChildNode(torsoNode)
        
        // -------------------------------------------------------------
        // 7. KOLLAR & MANŞETLER (Tişörtte Kısa Kol, Diğerlerinde Uzun Kol)
        // -------------------------------------------------------------
        let isShortSleeve = (traits.outfitType == "tshirt")
        
        for i in [-1.0, 1.0] {
            let armGroup = SCNNode()
            armGroup.name = i < 0 ? "LeftArm" : "RightArm"
            armGroup.position = SCNVector3(Float(i) * (isFemale ? 0.40 : 0.44), 0.05, 0)
            armGroup.eulerAngles = SCNVector3(0, 0, Float(-i) * 0.12)
            
            if isShortSleeve {
                // Kısa Kol (Kıyafet) + Ön Kol (Ten Rengi)
                let sleeve = SCNNode(geometry: SCNCylinder(radius: isFemale ? 0.11 : 0.13, height: 0.28))
                sleeve.geometry?.materials = [clothMat]
                sleeve.position = SCNVector3(0, 0.14, 0)
                armGroup.addChildNode(sleeve)
                
                let bareArm = SCNNode(geometry: SCNCylinder(radius: isFemale ? 0.095 : 0.11, height: 0.32))
                bareArm.geometry?.materials = [skinMat]
                bareArm.position = SCNVector3(0, -0.14, 0)
                armGroup.addChildNode(bareArm)
            } else {
                // Tam Uzun Kol + Manşet
                let fullArm = SCNNode(geometry: SCNCylinder(radius: isFemale ? 0.10 : 0.12, height: 0.58))
                fullArm.geometry?.materials = [clothMat]
                armGroup.addChildNode(fullArm)
                
                let cuff = SCNNode(geometry: SCNCylinder(radius: isFemale ? 0.11 : 0.13, height: 0.06))
                cuff.geometry?.materials = [clothMat]
                cuff.position = SCNVector3(0, -0.26, 0)
                armGroup.addChildNode(cuff)
                
                // Gömlek Kol Manşet Düğmesi
                if traits.outfitType == "shirt" {
                    let cuffBtn = SCNNode(geometry: SCNCylinder(radius: 0.016, height: 0.012))
                    cuffBtn.geometry?.firstMaterial?.diffuse.contents = UIColor.white
                    cuffBtn.position = SCNVector3(Float(i) * 0.11, -0.26, 0.04)
                    cuffBtn.eulerAngles = SCNVector3(0, 0, Float.pi/2)
                    armGroup.addChildNode(cuffBtn)
                }
            }
            
            // Yuvarlak El
            let hand = SCNNode(geometry: SCNSphere(radius: isFemale ? 0.095 : 0.11))
            hand.geometry?.materials = [skinMat]
            hand.position = SCNVector3(0, -0.32, 0)
            armGroup.addChildNode(hand)
            
            root.addChildNode(armGroup)
        }
        
        // -------------------------------------------------------------
        // 8. BACAKLAR & AYAKKABILAR
        // -------------------------------------------------------------
        let shoeMat = SCNMaterial()
        shoeMat.diffuse.contents = isFemale ? UIColor(red: 0.9, green: 0.25, blue: 0.45, alpha: 1.0) : UIColor(red: 0.12, green: 0.12, blue: 0.15, alpha: 1.0)
        shoeMat.roughness.contents = 0.3
        
        for i in [-1.0, 1.0] {
            let legGeo = SCNCylinder(radius: isFemale ? 0.12 : 0.14, height: 0.54)
            legGeo.materials = [pantsMat]
            let legNode = SCNNode(geometry: legGeo)
            legNode.name = i < 0 ? "LeftLeg" : "RightLeg"
            legNode.position = SCNVector3(Float(i) * 0.18, -0.62, 0)
            
            let shoeGeo = SCNBox(width: 0.18, height: 0.14, length: 0.32, chamferRadius: 0.04)
            shoeGeo.materials = [shoeMat]
            let shoeNode = SCNNode(geometry: shoeGeo)
            shoeNode.position = SCNVector3(0, -0.28, 0.06)
            legNode.addChildNode(shoeNode)
            
            root.addChildNode(legNode)
        }
        
        return root
    }
    
    // =========================================================================
    // 🐾 3D PİXAR / SEVİMLİ KEDİ FİGÜRÜ GEOMETRİSİ & ANİMASYONLARI
    // =========================================================================
    private func create3DCatFigurine(traits: Avatar3DTraits) -> SCNNode {
        let root = SCNNode()
        
        let furColor = UIColor.fromHex(traits.hairColorHex)
        let secondaryColor = UIColor.fromHex(traits.secondaryColorHex)
        let eyeColor = UIColor.fromHex(traits.eyeColorHex)
        let collarColor = UIColor.fromHex(traits.shirtColorHex)
        let pinkColor = UIColor(red: 1.0, green: 0.65, blue: 0.72, alpha: 1.0)
        
        let furMat = SCNMaterial()
        furMat.diffuse.contents = furColor
        furMat.roughness.contents = 0.55
        furMat.specular.contents = UIColor(white: 0.25, alpha: 1.0)
        
        let bellyMat = SCNMaterial()
        bellyMat.diffuse.contents = secondaryColor
        bellyMat.roughness.contents = 0.6
        
        let pinkMat = SCNMaterial()
        pinkMat.diffuse.contents = pinkColor
        pinkMat.roughness.contents = 0.4
        
        // -------------------------------------------------------------
        // 1. KEDİ KAFASI (CHİBİ YUMURTA/KÜRESEL KAFA & TOMBUL YANAKLAR)
        // -------------------------------------------------------------
        let headGeo = SCNSphere(radius: 0.56)
        headGeo.materials = [furMat]
        let headNode = SCNNode(geometry: headGeo)
        headNode.name = "Head"
        headNode.scale = SCNVector3(1.16, 0.98, 1.02)
        headNode.position = SCNVector3(0, 0.52, 0)
        
        // Yanak Tüyleri (Fluffy Cheeks)
        for i in [-1.0, 1.0] {
            let cheekFluff = SCNNode(geometry: SCNCone(topRadius: 0.01, bottomRadius: 0.12, height: 0.24))
            cheekFluff.geometry?.materials = [furMat]
            cheekFluff.position = SCNVector3(Float(i) * 0.58, -0.08, 0.05)
            cheekFluff.eulerAngles = SCNVector3(0, 0, Float(-i) * 1.25)
            headNode.addChildNode(cheekFluff)
        }
        
        // -------------------------------------------------------------
        // 2. SİVRİ 3D KEDİ KULAKLARI & İÇ PEMBE DOKU
        // -------------------------------------------------------------
        for i in [-1.0, 1.0] {
            let earGroup = SCNNode()
            earGroup.name = i < 0 ? "LeftEar" : "RightEar"
            earGroup.position = SCNVector3(Float(i) * 0.32, 0.46, -0.04)
            earGroup.eulerAngles = SCNVector3(-0.10, Float(i) * 0.12, Float(-i) * 0.34)
            
            // Dış Kulak (Kürk Rengi)
            let outerEarGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.18, height: 0.34)
            outerEarGeo.materials = [furMat]
            let outerEar = SCNNode(geometry: outerEarGeo)
            outerEar.scale = SCNVector3(1.0, 1.0, 0.55)
            earGroup.addChildNode(outerEar)
            
            // İç Kulak (Açık Pembe Doku)
            let innerEarGeo = SCNCone(topRadius: 0.01, bottomRadius: 0.13, height: 0.26)
            innerEarGeo.materials = [pinkMat]
            let innerEar = SCNNode(geometry: innerEarGeo)
            innerEar.scale = SCNVector3(0.9, 0.9, 0.45)
            innerEar.position = SCNVector3(0, -0.02, 0.04)
            earGroup.addChildNode(innerEar)
            
            headNode.addChildNode(earGroup)
        }
        
        // -------------------------------------------------------------
        // 3. PARLAK ANİME KEDİ GÖZLERİ & GÖZ BEBEKLERİ
        // -------------------------------------------------------------
        for i in [-1.0, 1.0] {
            let eyeGroup = SCNNode()
            eyeGroup.position = SCNVector3(Float(i) * 0.23, 0.06, 0.46)
            eyeGroup.eulerAngles = SCNVector3(0, Float(i) * 0.16, 0)
            
            // Göz Akı / Yuvası
            let eyeWhiteGeo = SCNSphere(radius: 0.15)
            let eyeWhiteMat = SCNMaterial()
            eyeWhiteMat.diffuse.contents = UIColor.white
            eyeWhiteGeo.materials = [eyeWhiteMat]
            let eyeWhite = SCNNode(geometry: eyeWhiteGeo)
            eyeWhite.scale = SCNVector3(1.0, 1.15, 0.5)
            eyeGroup.addChildNode(eyeWhite)
            
            // Canlı Renkli İris (Emerald, Gold, Sapphire)
            let irisGeo = SCNSphere(radius: 0.12)
            let irisMat = SCNMaterial()
            irisMat.diffuse.contents = eyeColor
            irisMat.specular.contents = UIColor.white
            irisMat.roughness.contents = 0.15
            irisGeo.materials = [irisMat]
            let irisNode = SCNNode(geometry: irisGeo)
            irisNode.position = SCNVector3(0, 0, 0.04)
            irisNode.scale = SCNVector3(0.95, 1.05, 0.5)
            eyeGroup.addChildNode(irisNode)
            
            // Kedi Göz Bebeği (Dikey Elips / Pupil)
            let pupilGeo = SCNCapsule(capRadius: 0.032, height: 0.16)
            let pupilMat = SCNMaterial()
            pupilMat.diffuse.contents = UIColor.black
            pupilGeo.materials = [pupilMat]
            let pupil = SCNNode(geometry: pupilGeo)
            pupil.position = SCNVector3(0, 0, 0.09)
            eyeGroup.addChildNode(pupil)
            
            // Işıltı / Parıltı Noktaları (Gleams)
            let gleam1 = SCNNode(geometry: SCNSphere(radius: 0.04))
            gleam1.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            gleam1.position = SCNVector3(0.04, 0.045, 0.12)
            eyeGroup.addChildNode(gleam1)
            
            let gleam2 = SCNNode(geometry: SCNSphere(radius: 0.022))
            gleam2.geometry?.firstMaterial?.diffuse.contents = UIColor.white
            gleam2.position = SCNVector3(-0.035, -0.035, 0.12)
            eyeGroup.addChildNode(gleam2)
            
            headNode.addChildNode(eyeGroup)
        }
        
        // -------------------------------------------------------------
        // 4. KEDİ AĞIZ/BURUN KABARTISI (MUZZLE), PEMBE BURUN & BIYIKLAR
        // -------------------------------------------------------------
        // İki taraf yanak yastıkları (Muzzle pads)
        for i in [-1.0, 1.0] {
            let padGeo = SCNSphere(radius: 0.10)
            padGeo.materials = [bellyMat]
            let pad = SCNNode(geometry: padGeo)
            pad.scale = SCNVector3(1.1, 0.85, 0.7)
            pad.position = SCNVector3(Float(i) * 0.08, -0.12, 0.50)
            headNode.addChildNode(pad)
            
            // Gerçek 3D Bıyıklar (3 adet ince bıyık teli)
            let whiskerMat = SCNMaterial()
            whiskerMat.diffuse.contents = UIColor(white: 0.95, alpha: 0.85)
            for w in [-1.0, 0.0, 1.0] {
                let whisker = SCNNode(geometry: SCNCylinder(radius: 0.005, height: 0.32))
                whisker.geometry?.materials = [whiskerMat]
                whisker.position = SCNVector3(Float(i) * 0.22, -0.11 + Float(w) * 0.03, 0.48)
                whisker.eulerAngles = SCNVector3(0, Float(i) * 0.3, Float.pi/2 + Float(-i) * (Float(w) * 0.15))
                headNode.addChildNode(whisker)
            }
        }
        
        // Küçük Pembe Üçgen Burun
        let noseGeo = SCNCone(topRadius: 0.01, bottomRadius: 0.045, height: 0.055)
        noseGeo.materials = [pinkMat]
        let noseNode = SCNNode(geometry: noseGeo)
        noseNode.position = SCNVector3(0, -0.06, 0.55)
        noseNode.eulerAngles = SCNVector3(Float.pi, 0, 0)
        headNode.addChildNode(noseNode)
        
        // Sevimli Kedi Ağzı
        let mouthGeo = SCNCylinder(radius: 0.06, height: 0.02)
        let mouthMat = SCNMaterial()
        mouthMat.diffuse.contents = UIColor(red: 0.85, green: 0.3, blue: 0.4, alpha: 1.0)
        mouthGeo.materials = [mouthMat]
        let mouthNode = SCNNode(geometry: mouthGeo)
        mouthNode.name = "Mouth"
        mouthNode.position = SCNVector3(0, -0.19, 0.50)
        mouthNode.scale = SCNVector3(1.0, 0.35, 0.6)
        mouthNode.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
        headNode.addChildNode(mouthNode)
        
        root.addChildNode(headNode)
        
        // -------------------------------------------------------------
        // 5. ŞIK TASMA VE PARILTI ALTIN ZİL (BELL)
        // -------------------------------------------------------------
        let collarMat = SCNMaterial()
        collarMat.diffuse.contents = collarColor
        collarMat.roughness.contents = 0.4
        
        let collarGeo = SCNCylinder(radius: 0.36, height: 0.08)
        collarGeo.materials = [collarMat]
        let collarNode = SCNNode(geometry: collarGeo)
        collarNode.position = SCNVector3(0, 0.16, -0.02)
        root.addChildNode(collarNode)
        
        // Altın Zil
        let goldMat = SCNMaterial()
        goldMat.diffuse.contents = UIColor(red: 1.0, green: 0.82, blue: 0.12, alpha: 1.0)
        goldMat.metalness.contents = 0.95
        goldMat.roughness.contents = 0.18
        let bellGeo = SCNSphere(radius: 0.075)
        bellGeo.materials = [goldMat]
        let bellNode = SCNNode(geometry: bellGeo)
        bellNode.position = SCNVector3(0, 0.14, 0.36)
        
        let bellSlot = SCNNode(geometry: SCNCylinder(radius: 0.015, height: 0.04))
        bellSlot.geometry?.firstMaterial?.diffuse.contents = UIColor.black
        bellSlot.position = SCNVector3(0, -0.025, 0.065)
        bellSlot.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
        bellNode.addChildNode(bellSlot)
        root.addChildNode(bellNode)
        
        // -------------------------------------------------------------
        // 6. GÖVDE & BEYAZ GÖĞÜS/GÖBEK TÜYLERİ
        // -------------------------------------------------------------
        let bodyGeo = SCNSphere(radius: 0.44)
        bodyGeo.materials = [furMat]
        let bodyNode = SCNNode(geometry: bodyGeo)
        bodyNode.name = "Torso"
        bodyNode.scale = SCNVector3(0.98, 1.18, 0.92)
        bodyNode.position = SCNVector3(0, -0.12, -0.04)
        
        // Ön Göbek/Göğüs Açık Renk Yaması
        let chestGeo = SCNSphere(radius: 0.36)
        chestGeo.materials = [bellyMat]
        let chestNode = SCNNode(geometry: chestGeo)
        chestNode.scale = SCNVector3(0.72, 1.05, 0.40)
        chestNode.position = SCNVector3(0, 0.02, 0.32)
        bodyNode.addChildNode(chestNode)
        root.addChildNode(bodyNode)
        
        // -------------------------------------------------------------
        // 7. ÖN PATİLER & PEMBE PATİ YASTIKÇIKLARI
        // -------------------------------------------------------------
        for i in [-1.0, 1.0] {
            let frontArm = SCNNode()
            frontArm.name = i < 0 ? "LeftArm" : "RightArm"
            frontArm.position = SCNVector3(Float(i) * 0.20, -0.10, 0.22)
            frontArm.eulerAngles = SCNVector3(0.12, 0, Float(-i) * 0.06)
            
            let pawLeg = SCNNode(geometry: SCNCylinder(radius: 0.085, height: 0.44))
            pawLeg.geometry?.materials = [bellyMat]
            pawLeg.position = SCNVector3(0, -0.12, 0)
            frontArm.addChildNode(pawLeg)
            
            // Pati ucu
            let pawTip = SCNNode(geometry: SCNSphere(radius: 0.095))
            pawTip.geometry?.materials = [bellyMat]
            pawTip.scale = SCNVector3(1.0, 0.75, 1.2)
            pawTip.position = SCNVector3(0, -0.32, 0.04)
            frontArm.addChildNode(pawTip)
            
            // Pati altı pembe yastıkçık
            let pad = SCNNode(geometry: SCNCylinder(radius: 0.04, height: 0.01))
            pad.geometry?.materials = [pinkMat]
            pad.position = SCNVector3(0, -0.38, 0.03)
            frontArm.addChildNode(pad)
            
            root.addChildNode(frontArm)
        }
        
        // -------------------------------------------------------------
        // 8. ARKA PATİLER / BUTLAR (HİND LEGS)
        // -------------------------------------------------------------
        for i in [-1.0, 1.0] {
            let hindLeg = SCNNode()
            hindLeg.name = i < 0 ? "LeftLeg" : "RightLeg"
            hindLeg.position = SCNVector3(Float(i) * 0.32, -0.42, -0.06)
            
            let thigh = SCNNode(geometry: SCNSphere(radius: 0.18))
            thigh.geometry?.materials = [furMat]
            thigh.scale = SCNVector3(0.7, 1.2, 1.0)
            hindLeg.addChildNode(thigh)
            
            let foot = SCNNode(geometry: SCNBox(width: 0.14, height: 0.10, length: 0.26, chamferRadius: 0.04))
            foot.geometry?.materials = [bellyMat]
            foot.position = SCNVector3(0, -0.16, 0.10)
            hindLeg.addChildNode(foot)
            
            root.addChildNode(hindLeg)
        }
        
        // -------------------------------------------------------------
        // 9. DALGALANAN 3D KEDİ KUYRUĞU & CANLI SALINIM ANİMASYONU
        // -------------------------------------------------------------
        let tailBase = SCNNode()
        tailBase.name = "Tail"
        tailBase.position = SCNVector3(0, -0.36, -0.36)
        tailBase.eulerAngles = SCNVector3(-0.4, 0, 0)
        
        let tailGeo = SCNCapsule(capRadius: 0.055, height: 0.65)
        tailGeo.materials = [furMat]
        let tailNode = SCNNode(geometry: tailGeo)
        tailNode.position = SCNVector3(0, 0.26, -0.12)
        tailNode.eulerAngles = SCNVector3(0.5, 0, 0)
        
        // Kuyruk ucu beyazı
        let tipGeo = SCNSphere(radius: 0.06)
        tipGeo.materials = [bellyMat]
        let tipNode = SCNNode(geometry: tipGeo)
        tipNode.position = SCNVector3(0, 0.30, 0)
        tailNode.addChildNode(tipNode)
        
        tailBase.addChildNode(tailNode)
        
        // Kuyruk Canlı Sallanma Animasyonu (Cat Tail Swish)
        let swayL = SCNAction.rotateBy(x: 0, y: 0.35, z: 0.18, duration: 1.1)
        swayL.timingMode = .easeInEaseOut
        let swayR = SCNAction.rotateBy(x: 0, y: -0.70, z: -0.36, duration: 2.2)
        swayR.timingMode = .easeInEaseOut
        let swayBack = SCNAction.rotateBy(x: 0, y: 0.35, z: 0.18, duration: 1.1)
        swayBack.timingMode = .easeInEaseOut
        let tailAnimation = SCNAction.repeatForever(SCNAction.sequence([swayL, swayR, swayBack]))
        tailBase.runAction(tailAnimation)
        
        root.addChildNode(tailBase)
        
        return root
    }
    
    // =========================================================================
    // COORDINATOR
    // =========================================================================
    @MainActor
    class Coordinator: NSObject {
        var parent: Roblox3DSceneView
        var scnView: SCNView?
        var charNode: SCNNode?
        var gameState: GameState?
        var audioEngine: AudioEngineManager?
        var currentTraits: Avatar3DTraits?
        
        private var lastPanX: Float = 0
        private var isSpinning: Bool = false
        private var lastHeadwear: String = ""
        private var lastOutfit: String = ""
        private var lastAccessory: String = ""
        
        init(_ parent: Roblox3DSceneView) {
            self.parent = parent
        }
        
        func updateWardrobe(gameState: GameState) {
            guard let char = charNode, let head = char.childNode(withName: "Head", recursively: true) else { return }
            
            if lastHeadwear != gameState.currentHeadwear {
                lastHeadwear = gameState.currentHeadwear
                head.childNode(withName: "AttachedHeadwear", recursively: false)?.removeFromParentNode()
                if let headNode = createHeadwearNode(id: gameState.currentHeadwear) {
                    headNode.name = "AttachedHeadwear"
                    head.addChildNode(headNode)
                }
            }
            
            if lastOutfit != gameState.currentOutfit {
                lastOutfit = gameState.currentOutfit
                char.childNode(withName: "AttachedCape", recursively: true)?.removeFromParentNode()
                if gameState.currentOutfit == "superhero_cape" {
                    let cape = createCapeNode()
                    cape.name = "AttachedCape"
                    char.addChildNode(cape)
                }
            }
            
            if lastAccessory != gameState.currentAccessory {
                lastAccessory = gameState.currentAccessory
                char.childNode(withName: "AttachedAccessory", recursively: true)?.removeFromParentNode()
                if let acc = createAccessoryNode(id: gameState.currentAccessory) {
                    acc.name = "AttachedAccessory"
                    char.addChildNode(acc)
                }
            }
        }
        
        private func createHeadwearNode(id: String) -> SCNNode? {
            let container = SCNNode()
            switch id {
            case "golden_crown":
                let goldMat = SCNMaterial()
                goldMat.diffuse.contents = UIColor(red: 1.0, green: 0.82, blue: 0.1, alpha: 1.0)
                goldMat.metalness.contents = 0.95
                let crown = SCNCylinder(radius: 0.36, height: 0.18)
                crown.materials = [goldMat]
                let node = SCNNode(geometry: crown)
                node.position = SCNVector3(0, 0.58, 0)
                container.addChildNode(node)
                return container
            case "cowboy_hat":
                let leatherMat = SCNMaterial()
                leatherMat.diffuse.contents = UIColor(red: 0.45, green: 0.25, blue: 0.12, alpha: 1.0)
                let brim = SCNCylinder(radius: 0.68, height: 0.04)
                brim.materials = [leatherMat]
                let brimNode = SCNNode(geometry: brim)
                brimNode.position = SCNVector3(0, 0.52, 0)
                container.addChildNode(brimNode)
                let top = SCNCylinder(radius: 0.36, height: 0.34)
                top.materials = [leatherMat]
                let topNode = SCNNode(geometry: top)
                topNode.position = SCNVector3(0, 0.68, 0)
                container.addChildNode(topNode)
                return container
            case "sunglasses":
                let glassMat = SCNMaterial()
                glassMat.diffuse.contents = UIColor(red: 0.1, green: 0.6, blue: 0.9, alpha: 0.85)
                for i in [-1.0, 1.0] {
                    let lens = SCNBox(width: 0.22, height: 0.14, length: 0.03, chamferRadius: 0.02)
                    lens.materials = [glassMat]
                    let node = SCNNode(geometry: lens)
                    node.position = SCNVector3(Float(i) * 0.22, 0.08, 0.58)
                    container.addChildNode(node)
                }
                return container
            default: return nil
            }
        }
        
        private func createCapeNode() -> SCNNode {
            let capeNode = SCNNode()
            let redMat = SCNMaterial()
            redMat.diffuse.contents = UIColor(red: 0.9, green: 0.15, blue: 0.2, alpha: 1.0)
            let geo = SCNBox(width: 0.85, height: 0.95, length: 0.04, chamferRadius: 0.02)
            geo.materials = [redMat]
            let node = SCNNode(geometry: geo)
            node.position = SCNVector3(0, -0.05, -0.32)
            node.eulerAngles = SCNVector3(0.12, 0, 0)
            capeNode.addChildNode(node)
            return capeNode
        }
        
        private func createAccessoryNode(id: String) -> SCNNode? {
            let container = SCNNode()
            switch id {
            case "gold_medal":
                let goldMat = SCNMaterial()
                goldMat.diffuse.contents = UIColor(red: 1.0, green: 0.85, blue: 0.1, alpha: 1.0)
                let medal = SCNCylinder(radius: 0.16, height: 0.03)
                medal.materials = [goldMat]
                let node = SCNNode(geometry: medal)
                node.position = SCNVector3(0, 0.15, 0.36)
                node.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                container.addChildNode(node)
                return container
            default: return nil
            }
        }
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let char = charNode else { return }
            let translation = gesture.translation(in: scnView)
            
            if gesture.state == .began {
                lastPanX = Float(translation.x)
            } else if gesture.state == .changed {
                let deltaX = Float(translation.x) - lastPanX
                char.eulerAngles.y += deltaX * 0.015
                lastPanX = Float(translation.x)
            } else if gesture.state == .ended {
                let returnAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.6)
                returnAction.timingMode = .easeOut
                char.runAction(returnAction)
            }
        }
        
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            triggerJoyCelebration()
            
            // Kedi ise miyavlasın ve kulaklarını titretsin
            if parent.traits.isAnimal && parent.traits.animalType == "cat" {
                SoundEffectsSynthesizer.shared.playMeow()
                if let char = charNode {
                    if let lEar = char.childNode(withName: "LeftEar", recursively: true),
                       let rEar = char.childNode(withName: "RightEar", recursively: true) {
                        let twitchL = SCNAction.sequence([
                            SCNAction.rotateBy(x: 0, y: 0, z: -0.25, duration: 0.08),
                            SCNAction.rotateBy(x: 0, y: 0, z: 0.25, duration: 0.08)
                        ])
                        let twitchR = SCNAction.sequence([
                            SCNAction.rotateBy(x: 0, y: 0, z: 0.25, duration: 0.08),
                            SCNAction.rotateBy(x: 0, y: 0, z: -0.25, duration: 0.08)
                        ])
                        lEar.runAction(SCNAction.repeat(twitchL, count: 2))
                        rEar.runAction(SCNAction.repeat(twitchR, count: 2))
                    }
                }
            }
            
            parent.onPet()
        }
        
        func startIdleAnimation() {
            guard let char = charNode else { return }
            
            let breatheUp = SCNAction.scale(to: 1.02, duration: 1.2)
            breatheUp.timingMode = .easeInEaseOut
            let breatheDown = SCNAction.scale(to: 0.985, duration: 1.2)
            breatheDown.timingMode = .easeInEaseOut
            char.runAction(SCNAction.repeatForever(SCNAction.sequence([breatheUp, breatheDown])))
            
            if let head = char.childNode(withName: "Head", recursively: true) {
                let headTiltL = SCNAction.rotateBy(x: 0.04, y: 0, z: 0.05, duration: 1.4)
                headTiltL.timingMode = .easeInEaseOut
                let headTiltR = SCNAction.rotateBy(x: -0.04, y: 0, z: -0.05, duration: 1.4)
                headTiltR.timingMode = .easeInEaseOut
                head.runAction(SCNAction.repeatForever(SCNAction.sequence([headTiltL, headTiltR])))
            }
            
            if let leftArm = char.childNode(withName: "LeftArm", recursively: true),
               let rightArm = char.childNode(withName: "RightArm", recursively: true) {
                let armSwingF = SCNAction.rotateBy(x: 0.12, y: 0, z: 0, duration: 1.2)
                armSwingF.timingMode = .easeInEaseOut
                let armSwingB = SCNAction.rotateBy(x: -0.12, y: 0, z: 0, duration: 1.2)
                armSwingB.timingMode = .easeInEaseOut
                leftArm.runAction(SCNAction.repeatForever(SCNAction.sequence([armSwingF, armSwingB])))
                rightArm.runAction(SCNAction.repeatForever(SCNAction.sequence([armSwingB, armSwingF])))
            }
        }
        
        func triggerJoyCelebration() {
            guard let char = charNode, !isSpinning else { return }
            isSpinning = true
            
            let jumpUp = SCNAction.moveBy(x: 0, y: 0.75, z: 0, duration: 0.28)
            jumpUp.timingMode = .easeOut
            let jumpDown = SCNAction.moveBy(x: 0, y: -0.75, z: 0, duration: 0.28)
            jumpDown.timingMode = .easeIn
            
            let spin = SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 0.56)
            spin.timingMode = .easeInEaseOut
            
            let group = SCNAction.group([SCNAction.sequence([jumpUp, jumpDown]), spin])
            char.runAction(group) { [weak self] in
                Task { @MainActor in
                    self?.isSpinning = false
                }
            }
        }
        
        func animateTalking() {
            guard let char = charNode, let mouth = char.childNode(withName: "Mouth", recursively: true) else { return }
            let mouthOpen = SCNAction.scale(to: 1.7, duration: 0.08)
            let mouthClose = SCNAction.scale(to: 1.0, duration: 0.08)
            mouth.runAction(SCNAction.sequence([mouthOpen, mouthClose]))
        }
        
        func lieDown() {
            guard let char = charNode else { return }
            let lieAction = SCNAction.rotateTo(x: CGFloat.pi/4, y: 0, z: CGFloat.pi/6, duration: 0.5)
            char.runAction(lieAction)
        }
        
        func standUp() {
            guard let char = charNode else { return }
            let standAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.4)
            char.runAction(standAction)
        }
    }
}
