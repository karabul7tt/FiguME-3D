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
        
        // 4. 3D PİXAR / CHIBI 3D FİGÜR MODELİ
        let charRoot = create3DPixarFigurine(traits: traits)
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
            let newChar = create3DPixarFigurine(traits: traits)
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
            irisMat.diffuse.contents = isFemale ? UIColor(red: 0.18, green: 0.12, blue: 0.25, alpha: 1.0) : UIColor(red: 0.12, green: 0.10, blue: 0.08, alpha: 1.0)
            irisMat.specular.contents = UIColor.white
            irisGeo.materials = [irisMat]
            let irisNode = SCNNode(geometry: irisGeo)
            irisNode.position = SCNVector3(0, 0, 0.055)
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
        // (Hoodie / Gömlek / Takım Elbise / Tişört / Ceket)
        // -------------------------------------------------------------
        let torsoGeo = SCNCylinder(radius: isFemale ? 0.35 : 0.38, height: 0.72)
        torsoGeo.materials = [clothMat]
        let torsoNode = SCNNode(geometry: torsoGeo)
        torsoNode.name = "Torso"
        torsoNode.position = SCNVector3(0, 0.02, 0)
        
        switch traits.outfitType {
        case "hoodie":
            // ==========================================
            // 🧥 3D HOODIE (KAPÜŞONLU SWEATSHIRT)
            // ==========================================
            // 1. Kalın 3D Kapüşon Kıvrımı
            let hood = SCNNode(geometry: SCNCylinder(radius: 0.44, height: 0.16))
            hood.geometry?.materials = [clothMat]
            hood.position = SCNVector3(0, 0.36, -0.08)
            hood.scale = SCNVector3(1.05, 1.0, 1.25)
            torsoNode.addChildNode(hood)
            
            // 2. İki Adet Sarkan 3D Kapüşon İpi
            let stringMat = SCNMaterial()
            stringMat.diffuse.contents = UIColor.white
            for i in [-1.0, 1.0] {
                let str = SCNNode(geometry: SCNCylinder(radius: 0.015, height: 0.28))
                str.geometry?.materials = [stringMat]
                str.position = SCNVector3(Float(i) * 0.09, 0.16, 0.39)
                torsoNode.addChildNode(str)
                
                let aglet = SCNNode(geometry: SCNCylinder(radius: 0.022, height: 0.045))
                aglet.geometry?.firstMaterial?.diffuse.contents = UIColor(red: 0.85, green: 0.75, blue: 0.2, alpha: 1.0)
                aglet.position = SCNVector3(0, -0.14, 0)
                str.addChildNode(aglet)
            }
            
            // 3. Ön Kanguru Cebi
            let pocket = SCNNode(geometry: SCNBox(width: 0.44, height: 0.24, length: 0.10, chamferRadius: 0.03))
            pocket.geometry?.materials = [clothMat]
            pocket.position = SCNVector3(0, -0.14, 0.34)
            torsoNode.addChildNode(pocket)
            
            // 4. Etek Lastiği
            let band = SCNNode(geometry: SCNCylinder(radius: 0.39, height: 0.08))
            band.geometry?.materials = [clothMat]
            band.position = SCNVector3(0, -0.34, 0)
            torsoNode.addChildNode(band)
            
        case "shirt":
            // ==========================================
            // 👔 3D GÖMLEK (BUTTON-DOWN SHIRT)
            // ==========================================
            // 1. Sivri 3D Yaka Kanatları
            let collarMat = SCNMaterial()
            collarMat.diffuse.contents = shirtColor
            for i in [-1.0, 1.0] {
                let wing = SCNNode(geometry: SCNBox(width: 0.18, height: 0.15, length: 0.04, chamferRadius: 0.01))
                wing.geometry?.materials = [collarMat]
                wing.position = SCNVector3(Float(i) * 0.16, 0.32, 0.36)
                wing.eulerAngles = SCNVector3(0.2, Float(-i) * 0.35, Float(i) * 0.45)
                torsoNode.addChildNode(wing)
            }
            
            // 2. Dikey Düğme Şeridi
            let placket = SCNNode(geometry: SCNBox(width: 0.08, height: 0.65, length: 0.03, chamferRadius: 0.01))
            placket.geometry?.materials = [collarMat]
            placket.position = SCNVector3(0, 0.02, 0.38)
            torsoNode.addChildNode(placket)
            
            // 3. Parlak Beyaz 3D Düğmeler
            let btnMat = SCNMaterial()
            btnMat.diffuse.contents = UIColor.white
            for b in [0.24, 0.10, -0.04, -0.18] {
                let btn = SCNNode(geometry: SCNCylinder(radius: 0.022, height: 0.015))
                btn.geometry?.materials = [btnMat]
                btn.position = SCNVector3(0, Float(b), 0.40)
                btn.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                torsoNode.addChildNode(btn)
            }
            
            // 4. Göğüs Cebi
            let chestPocket = SCNNode(geometry: SCNBox(width: 0.14, height: 0.15, length: 0.02, chamferRadius: 0.01))
            chestPocket.geometry?.materials = [collarMat]
            chestPocket.position = SCNVector3(0.20, 0.08, 0.36)
            torsoNode.addChildNode(chestPocket)
            
        case "suit":
            // ==========================================
            // 🤵 3D TAKIM ELBİSE & SMOKİN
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
            let crewNeck = SCNNode(geometry: SCNCylinder(radius: 0.25, height: 0.05))
            let collarColor = UIColor.fromHex(traits.shirtColorHex).withAlphaComponent(0.85)
            crewNeck.geometry?.firstMaterial?.diffuse.contents = collarColor
            crewNeck.position = SCNVector3(0, 0.35, 0)
            torsoNode.addChildNode(crewNeck)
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
            parent.onPet()
        }
        
        func startIdleAnimation() {
            guard let char = charNode,
                  let leftArm = char.childNode(withName: "LeftArm", recursively: true),
                  let rightArm = char.childNode(withName: "RightArm", recursively: true),
                  let head = char.childNode(withName: "Head", recursively: true) else { return }
            
            let breatheUp = SCNAction.scale(to: 1.02, duration: 1.2)
            breatheUp.timingMode = .easeInEaseOut
            let breatheDown = SCNAction.scale(to: 0.985, duration: 1.2)
            breatheDown.timingMode = .easeInEaseOut
            char.runAction(SCNAction.repeatForever(SCNAction.sequence([breatheUp, breatheDown])))
            
            let headTiltL = SCNAction.rotateBy(x: 0.04, y: 0, z: 0.05, duration: 1.4)
            headTiltL.timingMode = .easeInEaseOut
            let headTiltR = SCNAction.rotateBy(x: -0.04, y: 0, z: -0.05, duration: 1.4)
            headTiltR.timingMode = .easeInEaseOut
            head.runAction(SCNAction.repeatForever(SCNAction.sequence([headTiltL, headTiltR])))
            
            let armSwingF = SCNAction.rotateBy(x: 0.12, y: 0, z: 0, duration: 1.2)
            armSwingF.timingMode = .easeInEaseOut
            let armSwingB = SCNAction.rotateBy(x: -0.12, y: 0, z: 0, duration: 1.2)
            armSwingB.timingMode = .easeInEaseOut
            leftArm.runAction(SCNAction.repeatForever(SCNAction.sequence([armSwingF, armSwingB])))
            rightArm.runAction(SCNAction.repeatForever(SCNAction.sequence([armSwingB, armSwingF])))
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
