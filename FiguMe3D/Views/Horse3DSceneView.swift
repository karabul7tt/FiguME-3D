import SwiftUI
import SceneKit

struct Horse3DSceneView: UIViewRepresentable {
    @ObservedObject var gameState: GameState
    @ObservedObject var audioEngine: AudioEngineManager
    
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
        cameraNode.camera?.fieldOfView = 48
        cameraNode.position = SCNVector3(x: 0, y: 0.25, z: 4.3)
        scene.rootNode.addChildNode(cameraNode)
        
        // 2. Işıklandırma
        let mainLight = SCNNode()
        mainLight.light = SCNLight()
        mainLight.light?.type = .directional
        mainLight.light?.intensity = 1300
        mainLight.light?.castsShadow = true
        mainLight.position = SCNVector3(x: 2, y: 4, z: 3)
        mainLight.eulerAngles = SCNVector3(x: -Float.pi/4, y: Float.pi/6, z: 0)
        scene.rootNode.addChildNode(mainLight)
        
        let fillLight = SCNNode()
        fillLight.light = SCNLight()
        fillLight.light?.type = .ambient
        fillLight.light?.intensity = 650
        scene.rootNode.addChildNode(fillLight)
        
        // 3. 3D Zemin & Gölge
        let floorGeometry = SCNFloor()
        floorGeometry.reflectivity = 0.05
        let floorMaterial = SCNMaterial()
        floorMaterial.diffuse.contents = UIColor.clear
        floorGeometry.materials = [floorMaterial]
        let floorNode = SCNNode(geometry: floorGeometry)
        floorNode.position = SCNVector3(0, -1.35, 0)
        scene.rootNode.addChildNode(floorNode)
        
        // 4. 3D Volumetrik At Karakteri (Merkezde)
        let horseRoot = create3DHorseModel()
        horseRoot.name = "HorseRoot"
        horseRoot.position = SCNVector3(0, -0.35, 0)
        scene.rootNode.addChildNode(horseRoot)
        
        // 3D Dokunmatik Döndürme & Etkileşim
        let panGesture = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePan(_:)))
        let tapGesture = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        scnView.addGestureRecognizer(panGesture)
        scnView.addGestureRecognizer(tapGesture)
        
        context.coordinator.scnView = scnView
        context.coordinator.horseNode = horseRoot
        context.coordinator.startIdleAnimation()
        context.coordinator.updateWardrobe(gameState: gameState)
        
        return scnView
    }
    
    func updateUIView(_ uiView: SCNView, context: Context) {
        context.coordinator.gameState = gameState
        context.coordinator.audioEngine = audioEngine
        
        // Gardırop Değişimini Canlı 3D Olarak Karakter Üstünde Güncelle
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
    
    private func create3DHorseModel() -> SCNNode {
        let root = SCNNode()
        
        let furMaterial = SCNMaterial()
        furMaterial.diffuse.contents = UIColor(red: 0.65, green: 0.42, blue: 0.25, alpha: 1.0)
        furMaterial.roughness.contents = 0.6
        
        let snoutMaterial = SCNMaterial()
        snoutMaterial.diffuse.contents = UIColor(red: 0.48, green: 0.30, blue: 0.18, alpha: 1.0)
        
        let towelMaterial = SCNMaterial()
        towelMaterial.diffuse.contents = UIColor.white
        towelMaterial.roughness.contents = 0.8
        
        let darkMaterial = SCNMaterial()
        darkMaterial.diffuse.contents = UIColor(red: 0.15, green: 0.12, blue: 0.10, alpha: 1.0)
        
        let phoneMaterial = SCNMaterial()
        phoneMaterial.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 1.0)
        phoneMaterial.metalness.contents = 0.8
        
        // 1. Gövde
        let bodyGeo = SCNSphere(radius: 0.75)
        bodyGeo.materials = [furMaterial]
        let bodyNode = SCNNode(geometry: bodyGeo)
        bodyNode.name = "Body"
        bodyNode.scale = SCNVector3(1.0, 1.15, 0.95)
        bodyNode.position = SCNVector3(0, 0, 0)
        root.addChildNode(bodyNode)
        
        // 2. Havlu / Kıyafet Tabanı
        let towelGeo = SCNCylinder(radius: 0.78, height: 0.55)
        towelGeo.materials = [towelMaterial]
        let towelNode = SCNNode(geometry: towelGeo)
        towelNode.name = "OutfitNode"
        towelNode.position = SCNVector3(0, -0.35, 0)
        root.addChildNode(towelNode)
        
        // 3. Kafa
        let headGeo = SCNSphere(radius: 0.48)
        headGeo.materials = [furMaterial]
        let headNode = SCNNode(geometry: headGeo)
        headNode.name = "Head"
        headNode.position = SCNVector3(0, 0.95, 0.15)
        
        // 4. Burun / Ağız
        let snoutGeo = SCNCylinder(radius: 0.26, height: 0.45)
        snoutGeo.materials = [snoutMaterial]
        let snoutNode = SCNNode(geometry: snoutGeo)
        snoutNode.name = "Snout"
        snoutNode.eulerAngles = SCNVector3(Float.pi/3, 0, 0)
        snoutNode.position = SCNVector3(0, -0.15, 0.32)
        headNode.addChildNode(snoutNode)
        
        // 5. Kulaklar
        for i in [-1.0, 1.0] {
            let earGeo = SCNCone(topRadius: 0.02, bottomRadius: 0.12, height: 0.35)
            earGeo.materials = [furMaterial]
            let earNode = SCNNode(geometry: earGeo)
            earNode.position = SCNVector3(Float(i) * 0.28, 0.45, -0.05)
            earNode.eulerAngles = SCNVector3(0, 0, Float(-i) * 0.3)
            headNode.addChildNode(earNode)
        }
        
        // 6. Gözler
        for i in [-1.0, 1.0] {
            let eyeGeo = SCNSphere(radius: 0.065)
            eyeGeo.materials = [darkMaterial]
            let eyeNode = SCNNode(geometry: eyeGeo)
            eyeNode.position = SCNVector3(Float(i) * 0.25, 0.08, 0.38)
            headNode.addChildNode(eyeNode)
        }
        
        // 7. Yele
        let maneGeo = SCNBox(width: 0.14, height: 0.5, length: 0.3, chamferRadius: 0.05)
        maneGeo.materials = [darkMaterial]
        let maneNode = SCNNode(geometry: maneGeo)
        maneNode.position = SCNVector3(0, 0.25, -0.32)
        headNode.addChildNode(maneNode)
        
        root.addChildNode(headNode)
        
        // 8. Kollar & Selfie Telefonu
        let armRGeo = SCNCylinder(radius: 0.13, height: 0.55)
        armRGeo.materials = [furMaterial]
        let armRNode = SCNNode(geometry: armRGeo)
        armRNode.position = SCNVector3(0.55, 0.2, 0.35)
        armRNode.eulerAngles = SCNVector3(Float.pi/3, 0, -Float.pi/5)
        root.addChildNode(armRNode)
        
        let phoneGeo = SCNBox(width: 0.22, height: 0.38, length: 0.04, chamferRadius: 0.02)
        phoneGeo.materials = [phoneMaterial]
        let phoneNode = SCNNode(geometry: phoneGeo)
        phoneNode.name = "PhoneNode"
        phoneNode.position = SCNVector3(0.35, 0.45, 0.65)
        phoneNode.eulerAngles = SCNVector3(-0.2, 0.25, 0.1)
        root.addChildNode(phoneNode)
        
        let armLGeo = SCNCylinder(radius: 0.13, height: 0.55)
        armLGeo.materials = [furMaterial]
        let armLNode = SCNNode(geometry: armLGeo)
        armLNode.position = SCNVector3(-0.65, 0.1, 0.1)
        armLNode.eulerAngles = SCNVector3(0, 0, Float.pi/6)
        root.addChildNode(armLNode)
        
        // 9. Bacaklar & Toynaklar
        for i in [-1.0, 1.0] {
            let legGeo = SCNCylinder(radius: 0.15, height: 0.6)
            legGeo.materials = [furMaterial]
            let legNode = SCNNode(geometry: legGeo)
            legNode.position = SCNVector3(Float(i) * 0.35, -0.85, 0)
            
            let hoofGeo = SCNCylinder(radius: 0.17, height: 0.15)
            hoofGeo.materials = [darkMaterial]
            let hoofNode = SCNNode(geometry: hoofGeo)
            hoofNode.position = SCNVector3(0, -0.25, 0)
            legNode.addChildNode(hoofNode)
            
            root.addChildNode(legNode)
        }
        
        return root
    }
    
    @MainActor
    class Coordinator: NSObject {
        var parent: Horse3DSceneView
        var scnView: SCNView?
        var horseNode: SCNNode?
        var gameState: GameState?
        var audioEngine: AudioEngineManager?
        
        private var lastPanX: Float = 0
        private var isSpinning: Bool = false
        private var lastHeadwear: String = ""
        private var lastOutfit: String = ""
        private var lastAccessory: String = ""
        
        init(_ parent: Horse3DSceneView) {
            self.parent = parent
        }
        
        // =========================================================================
        // CANLI GARDIROP GÜNCELLEMESİ (3D Şapka, Kıyafet, Aksesuarlar)
        // =========================================================================
        func updateWardrobe(gameState: GameState) {
            guard let horse = horseNode, let head = horse.childNode(withName: "Head", recursively: true) else { return }
            
            // 1. ŞAPKA & BAŞLIK GÜNCELLEMESİ
            if lastHeadwear != gameState.currentHeadwear {
                lastHeadwear = gameState.currentHeadwear
                head.childNode(withName: "AttachedHeadwear", recursively: false)?.removeFromParentNode()
                
                if let headwearNode = create3DHeadwear(id: gameState.currentHeadwear) {
                    headwearNode.name = "AttachedHeadwear"
                    head.addChildNode(headwearNode)
                }
            }
            
            // 2. KIYAFET & KOSTÜM GÜNCELLEMESİ
            if lastOutfit != gameState.currentOutfit {
                lastOutfit = gameState.currentOutfit
                if let outfitNode = horse.childNode(withName: "OutfitNode", recursively: true) {
                    applyOutfitMaterial(node: outfitNode, id: gameState.currentOutfit)
                }
                
                horse.childNode(withName: "AttachedCape", recursively: true)?.removeFromParentNode()
                if gameState.currentOutfit == "superhero_cape" {
                    let cape = create3DCape()
                    cape.name = "AttachedCape"
                    horse.addChildNode(cape)
                }
            }
            
            // 3. AKSESUAR GÜNCELLEMESİ
            if lastAccessory != gameState.currentAccessory {
                lastAccessory = gameState.currentAccessory
                horse.childNode(withName: "AttachedAccessory", recursively: true)?.removeFromParentNode()
                
                if let accNode = create3DAccessory(id: gameState.currentAccessory) {
                    accNode.name = "AttachedAccessory"
                    horse.addChildNode(accNode)
                }
            }
        }
        
        // 3D Başlıklar
        private func create3DHeadwear(id: String) -> SCNNode? {
            let container = SCNNode()
            
            switch id {
            case "sunglasses":
                let glassMat = SCNMaterial()
                glassMat.diffuse.contents = UIColor(red: 0.1, green: 0.6, blue: 0.9, alpha: 0.85)
                glassMat.metalness.contents = 0.9
                
                let frameMat = SCNMaterial()
                frameMat.diffuse.contents = UIColor.black
                
                for i in [-1.0, 1.0] {
                    let lens = SCNBox(width: 0.18, height: 0.12, length: 0.03, chamferRadius: 0.02)
                    lens.materials = [glassMat]
                    let lensNode = SCNNode(geometry: lens)
                    lensNode.position = SCNVector3(Float(i) * 0.14, 0.08, 0.46)
                    container.addChildNode(lensNode)
                }
                let bridge = SCNBox(width: 0.10, height: 0.02, length: 0.02, chamferRadius: 0.01)
                bridge.materials = [frameMat]
                let bridgeNode = SCNNode(geometry: bridge)
                bridgeNode.position = SCNVector3(0, 0.08, 0.46)
                container.addChildNode(bridgeNode)
                return container
                
            case "golden_crown":
                let goldMat = SCNMaterial()
                goldMat.diffuse.contents = UIColor(red: 1.0, green: 0.82, blue: 0.1, alpha: 1.0)
                goldMat.metalness.contents = 0.9
                goldMat.roughness.contents = 0.2
                
                let crownBase = SCNCylinder(radius: 0.32, height: 0.18)
                crownBase.materials = [goldMat]
                let crownNode = SCNNode(geometry: crownBase)
                crownNode.position = SCNVector3(0, 0.48, 0)
                container.addChildNode(crownNode)
                
                for i in 0..<5 {
                    let angle = Float(i) * (Float.pi * 2 / 5)
                    let spike = SCNCone(topRadius: 0.01, bottomRadius: 0.06, height: 0.18)
                    spike.materials = [goldMat]
                    let spikeNode = SCNNode(geometry: spike)
                    spikeNode.position = SCNVector3(sin(angle) * 0.28, 0.60, cos(angle) * 0.28)
                    container.addChildNode(spikeNode)
                }
                return container
                
            case "cowboy_hat":
                let leatherMat = SCNMaterial()
                leatherMat.diffuse.contents = UIColor(red: 0.45, green: 0.25, blue: 0.12, alpha: 1.0)
                
                let brim = SCNCylinder(radius: 0.58, height: 0.04)
                brim.materials = [leatherMat]
                let brimNode = SCNNode(geometry: brim)
                brimNode.position = SCNVector3(0, 0.42, 0)
                container.addChildNode(brimNode)
                
                let top = SCNCylinder(radius: 0.32, height: 0.32)
                top.materials = [leatherMat]
                let topNode = SCNNode(geometry: top)
                topNode.position = SCNVector3(0, 0.58, 0)
                container.addChildNode(topNode)
                return container
                
            case "top_hat":
                let blackMat = SCNMaterial()
                blackMat.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.12, alpha: 1.0)
                
                let brim = SCNCylinder(radius: 0.50, height: 0.04)
                brim.materials = [blackMat]
                let brimNode = SCNNode(geometry: brim)
                brimNode.position = SCNVector3(0, 0.42, 0)
                container.addChildNode(brimNode)
                
                let top = SCNCylinder(radius: 0.28, height: 0.45)
                top.materials = [blackMat]
                let topNode = SCNNode(geometry: top)
                topNode.position = SCNVector3(0, 0.66, 0)
                container.addChildNode(topNode)
                return container
                
            case "baseball_cap":
                let redMat = SCNMaterial()
                redMat.diffuse.contents = UIColor(red: 0.9, green: 0.2, blue: 0.25, alpha: 1.0)
                
                let cap = SCNSphere(radius: 0.42)
                cap.materials = [redMat]
                let capNode = SCNNode(geometry: cap)
                capNode.position = SCNVector3(0, 0.36, 0)
                container.addChildNode(capNode)
                
                let visor = SCNBox(width: 0.44, height: 0.03, length: 0.32, chamferRadius: 0.02)
                visor.materials = [redMat]
                let visorNode = SCNNode(geometry: visor)
                visorNode.position = SCNVector3(0, 0.26, 0.42)
                visorNode.eulerAngles = SCNVector3(-0.15, 0, 0)
                container.addChildNode(visorNode)
                return container
                
            case "pink_bow":
                let pinkMat = SCNMaterial()
                pinkMat.diffuse.contents = UIColor(red: 1.0, green: 0.35, blue: 0.65, alpha: 1.0)
                
                let center = SCNSphere(radius: 0.08)
                center.materials = [pinkMat]
                let centerNode = SCNNode(geometry: center)
                centerNode.position = SCNVector3(0.24, 0.42, 0.15)
                container.addChildNode(centerNode)
                
                for i in [-1.0, 1.0] {
                    let wing = SCNCone(topRadius: 0.14, bottomRadius: 0.02, height: 0.22)
                    wing.materials = [pinkMat]
                    let wingNode = SCNNode(geometry: wing)
                    wingNode.position = SCNVector3(0.24 + Float(i) * 0.14, 0.42, 0.15)
                    wingNode.eulerAngles = SCNVector3(0, 0, Float(-i) * Float.pi/3)
                    container.addChildNode(wingNode)
                }
                return container
                
            default:
                return nil
            }
        }
        
        private func applyOutfitMaterial(node: SCNNode, id: String) {
            let mat = SCNMaterial()
            
            switch id {
            case "tuxedo":
                mat.diffuse.contents = UIColor(red: 0.1, green: 0.1, blue: 0.15, alpha: 1.0)
                mat.roughness.contents = 0.4
            case "hawaii_shorts":
                mat.diffuse.contents = UIColor(red: 0.2, green: 0.8, blue: 0.7, alpha: 1.0)
                mat.roughness.contents = 0.5
            case "superhero_cape":
                mat.diffuse.contents = UIColor(red: 0.15, green: 0.25, blue: 0.8, alpha: 1.0)
            case "karate_gi":
                mat.diffuse.contents = UIColor(red: 0.95, green: 0.95, blue: 0.95, alpha: 1.0)
            case "bath_robe_pink":
                mat.diffuse.contents = UIColor(red: 1.0, green: 0.55, blue: 0.75, alpha: 1.0)
            default:
                mat.diffuse.contents = UIColor.white
                mat.roughness.contents = 0.8
            }
            node.geometry?.materials = [mat]
        }
        
        private func create3DCape() -> SCNNode {
            let capeNode = SCNNode()
            let redMat = SCNMaterial()
            redMat.diffuse.contents = UIColor(red: 0.9, green: 0.15, blue: 0.2, alpha: 1.0)
            
            let capeGeo = SCNBox(width: 0.95, height: 1.2, length: 0.05, chamferRadius: 0.03)
            capeGeo.materials = [redMat]
            let node = SCNNode(geometry: capeGeo)
            node.position = SCNVector3(0, 0, -0.65)
            node.eulerAngles = SCNVector3(0.1, 0, 0)
            capeNode.addChildNode(node)
            return capeNode
        }
        
        private func create3DAccessory(id: String) -> SCNNode? {
            let container = SCNNode()
            
            switch id {
            case "gold_medal":
                let goldMat = SCNMaterial()
                goldMat.diffuse.contents = UIColor(red: 1.0, green: 0.85, blue: 0.1, alpha: 1.0)
                goldMat.metalness.contents = 0.95
                
                let medal = SCNCylinder(radius: 0.18, height: 0.03)
                medal.materials = [goldMat]
                let medalNode = SCNNode(geometry: medal)
                medalNode.position = SCNVector3(0, 0.35, 0.72)
                medalNode.eulerAngles = SCNVector3(Float.pi/2, 0, 0)
                container.addChildNode(medalNode)
                return container
                
            case "rock_guitar":
                let redMat = SCNMaterial()
                redMat.diffuse.contents = UIColor(red: 0.95, green: 0.2, blue: 0.2, alpha: 1.0)
                let body = SCNBox(width: 0.35, height: 0.55, length: 0.08, chamferRadius: 0.05)
                body.materials = [redMat]
                let bodyNode = SCNNode(geometry: body)
                bodyNode.position = SCNVector3(-0.45, -0.1, 0.6)
                bodyNode.eulerAngles = SCNVector3(0, 0, -Float.pi/4)
                container.addChildNode(bodyNode)
                return container
                
            case "pink_balloon":
                let balloonMat = SCNMaterial()
                balloonMat.diffuse.contents = UIColor(red: 1.0, green: 0.4, blue: 0.7, alpha: 0.9)
                let balloon = SCNSphere(radius: 0.32)
                balloon.materials = [balloonMat]
                let balloonNode = SCNNode(geometry: balloon)
                balloonNode.position = SCNVector3(-0.85, 1.3, 0.3)
                container.addChildNode(balloonNode)
                return container
                
            default:
                return nil
            }
        }
        
        @objc func handlePan(_ gesture: UIPanGestureRecognizer) {
            guard let horse = horseNode else { return }
            let translation = gesture.translation(in: scnView)
            
            if gesture.state == .began {
                lastPanX = Float(translation.x)
            } else if gesture.state == .changed {
                let deltaX = Float(translation.x) - lastPanX
                horse.eulerAngles.y += deltaX * 0.015
                lastPanX = Float(translation.x)
            } else if gesture.state == .ended {
                let returnAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.6)
                returnAction.timingMode = .easeOut
                horse.runAction(returnAction)
            }
        }
        
        @objc func handleTap(_ gesture: UITapGestureRecognizer) {
            triggerJoyCelebration()
            parent.onPet()
        }
        
        func startIdleAnimation() {
            guard let horse = horseNode, let head = horse.childNode(withName: "Head", recursively: true) else { return }
            
            let breatheUp = SCNAction.scale(to: 1.03, duration: 1.2)
            breatheUp.timingMode = .easeInEaseOut
            let breatheDown = SCNAction.scale(to: 0.98, duration: 1.2)
            breatheDown.timingMode = .easeInEaseOut
            let breatheSeq = SCNAction.sequence([breatheUp, breatheDown])
            horse.runAction(SCNAction.repeatForever(breatheSeq))
            
            let nodUp = SCNAction.rotateBy(x: 0.08, y: 0, z: 0, duration: 1.4)
            nodUp.timingMode = .easeInEaseOut
            let nodDown = SCNAction.rotateBy(x: -0.08, y: 0, z: 0, duration: 1.4)
            nodDown.timingMode = .easeInEaseOut
            let nodSeq = SCNAction.sequence([nodUp, nodDown])
            head.runAction(SCNAction.repeatForever(nodSeq))
        }
        
        func triggerJoyCelebration() {
            guard let horse = horseNode, !isSpinning else { return }
            isSpinning = true
            
            let jumpUp = SCNAction.moveBy(x: 0, y: 0.7, z: 0, duration: 0.28)
            jumpUp.timingMode = .easeOut
            let jumpDown = SCNAction.moveBy(x: 0, y: -0.7, z: 0, duration: 0.28)
            jumpDown.timingMode = .easeIn
            
            let spin = SCNAction.rotateBy(x: 0, y: CGFloat.pi * 2, z: 0, duration: 0.56)
            spin.timingMode = .easeInEaseOut
            
            let group = SCNAction.group([SCNAction.sequence([jumpUp, jumpDown]), spin])
            horse.runAction(group) { [weak self] in
                self?.isSpinning = false
            }
        }
        
        func animateTalking() {
            guard let horse = horseNode, let snout = horse.childNode(withName: "Snout", recursively: true) else { return }
            
            let talkHop = SCNAction.moveBy(x: 0, y: 0.08, z: 0, duration: 0.08)
            let talkDown = SCNAction.moveBy(x: 0, y: -0.08, z: 0, duration: 0.08)
            let seq = SCNAction.sequence([talkHop, talkDown])
            snout.runAction(seq)
        }
        
        func lieDown() {
            guard let horse = horseNode else { return }
            let lieAction = SCNAction.rotateTo(x: CGFloat.pi/4, y: 0, z: CGFloat.pi/6, duration: 0.5)
            horse.runAction(lieAction)
        }
        
        func standUp() {
            guard let horse = horseNode else { return }
            let standAction = SCNAction.rotateTo(x: 0, y: 0, z: 0, duration: 0.4)
            horse.runAction(standAction)
        }
    }
}
