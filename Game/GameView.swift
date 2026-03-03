 import SwiftUI
import Combine

struct SporeMagnetEffect: View {
    @State private var sporePhases:[Double]=(0..<12).map { _ in Double.random(in:0...1) }
    @State private var animate=false
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors:[Color.red.opacity(0.6),Color.orange.opacity(0.35),.clear],center:.center,startRadius:0,endRadius:45))
                .frame(width:90,height:90).scaleEffect(animate ? 1.2:0.85)
                .animation(.easeInOut(duration:0.75).repeatForever(autoreverses:true),value:animate)
            ForEach(0..<12,id:\.self) { i in SporeParticle(index:i,phase:sporePhases[i],animate:animate) }
            Circle().fill(RadialGradient(colors:[Color.white,Color.red.opacity(0.85),.clear],center:.center,startRadius:0,endRadius:14))
                .frame(width:24,height:24).scaleEffect(animate ? 1.35:0.75)
                .animation(.easeInOut(duration:0.55).repeatForever(autoreverses:true),value:animate)
        }.onAppear { animate=true }
    }
}
private struct SporeParticle: View {
    let index:Int; let phase:Double; let animate:Bool
    var angle:Double { Double(index)/12.0 * 2.0 * .pi + phase * .pi }
    var radius:CGFloat { animate ? CGFloat(10+Int.random(in:0...6)):CGFloat(42+index*3) }
    var body: some View {
        Circle().fill(Color(red:1,green:Double(index%3)*0.25+0.35,blue:0).opacity(0.9))
            .frame(width:CGFloat(6-index%3),height:CGFloat(6-index%3))
            .offset(x:cos(angle)*radius,y:sin(angle)*radius)
            .scaleEffect(animate ? 0.45:1.15)
            .animation(.easeIn(duration:0.5+phase*0.35).repeatForever(autoreverses:true).delay(phase*0.25),value:animate)
    }
}

struct FloatingTextItem: Identifiable {
    let id = UUID(); let text:String; let position:CGPoint; let color:Color
}
struct FloatingTextView: View {
    let text:String; let color:Color
    @State private var dy:CGFloat=0; @State private var opacity:Double=1
    var body: some View {
        Text(text).font(.system(size:20,weight:.bold,design:.monospaced))
            .foregroundColor(color).shadow(color:color,radius:5)
            .offset(y:dy).opacity(opacity)
            .onAppear { withAnimation(.easeOut(duration:1)) { dy = -80; opacity=0 } }
    }
}

struct ParticleEffect: View {
    let color:Color
    @State private var items:[(id:UUID,offset:CGSize,opacity:Double)] = []
    var body: some View {
        ZStack { ForEach(items,id:\.id) { p in Circle().fill(color).frame(width:6,height:6).offset(p.offset).opacity(p.opacity) } }
            .onAppear {
                items = (0..<10).map { _ in (UUID(), CGSize(width:CGFloat.random(in:-25...25),height:CGFloat.random(in:-25...25)), 1.0) }
                withAnimation(.easeOut(duration:0.6)) {
                    items = items.map { (id:$0.id, offset:CGSize(width:$0.offset.width*2.5,height:$0.offset.height*2.5), opacity:0) }
                }
            }
    }
}

struct GameView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState

    @State private var player = Player(xPosition:0)
    @State private var objects:[FallingObject] = []
    @State private var score = 0
    @State private var coinsThisGame = 0
    @State private var isGameOver = false
    @State private var isPaused = false
    @State private var showTutorial = false
    @State private var gameStartTime = Date()
    @State private var isNewHighScore = false
    @State private var diffMult:Double = 1.0
    @State private var speedBase:Double = 5.0
    @State private var combo=0; @State private var comboTimer=0.0; @State private var maxCombo=0
    @State private var ruleTimer=0; @State private var ruleVisible=true
    @State private var currentRule:RuleType = .avoidColor(.red)
    @State private var nextRule:RuleType = .avoidColor(.green)
    @State private var screenSize:CGSize = .zero
    @State private var activePowerUp:ObjectType? = nil
    @State private var powerUpRemaining:CGFloat = 1.0
    @State private var powerUpTimer:Double = 0
    @State private var shieldCount = 0

    @State private var puSlots:[String?] = [nil, nil, nil]   
    @State private var bSlots:[String?]  = [nil, nil, nil]   

    @State private var slowMotionActive = false
    @State private var slowMotionTimer = 0.0
    @State private var spawnSuppressTimer = 0.0

    @State private var scoreMultiplier: Int = 1
    @State private var coinMultiplier: Int = 1
    @State private var luckyStartActive = false
    @State private var luckyStartTimer = 0.0

    @State private var showGemPrompt = false
    @State private var gemCountdown = 5
    @State private var gemTimer:Timer? = nil
    @State private var frozenObjects:[FallingObject] = []

    @State private var isResuming = false
    @State private var resumeCountdown = 3
    @State private var resumeTimer:Timer? = nil

    @State private var isFlashing=false; @State private var flashColor:Color = .cyan
    @State private var showExplosion=false; @State private var explosionPos=CGPoint.zero
    @State private var shakeOffset:CGFloat=0
    @State private var floatingTexts:[FloatingTextItem] = []
    @State private var particles:[(id:UUID,pos:CGPoint,color:Color)] = []

    @State private var nearMissesThisGame=0
    @State private var gemsUsedThisSession=0
    @State private var accumulatedGameTime: TimeInterval = 0

    @AppStorage("bestSingleGameTime") private var bestSingleGameTime: Double = 0
    @AppStorage("totalNearMissesAll") private var totalNearMissesAll: Int = 0
    @AppStorage("totalGemsEverOwned") private var totalGemsEverOwned: Int = 0

    let ticker = Timer.publish(every:0.03, on:.main, in:.common).autoconnect()
    let maxObjs = 25
    var theme:GameTheme { appState.selectedTheme }

    var iPadScale: CGFloat { UIDevice.isIPad ? 1.55 : 1.0 }
    var isIPad: Bool { UIDevice.isIPad }

    var body: some View {
        GeometryReader { proxy in
            let sz = proxy.size
            let topInset = proxy.safeAreaInsets.top
            ZStack {
                ThemedBackground(theme:theme)
                    .frame(width:sz.width+100,height:sz.height+100)
                    .clipped()

                ZStack {
                    ForEach(objects) { obj in shapeView(for:obj).position(obj.position) }
                    ForEach(particles,id:\.id) { p in ParticleEffect(color:p.color).position(p.pos) }
                    ForEach(floatingTexts) { t in FloatingTextView(text:t.text,color:t.color).position(t.position) }
                    if showExplosion { ExplosionView().position(explosionPos) }

                    ZStack {
                        if activePowerUp == .magnet { SporeMagnetEffect() }
                        if shieldCount > 0 { EnhancedShieldEffect(shieldCount:shieldCount) }
                        plateView()
                    }.position(x:player.xPosition, y:sz.height - (isIPad ? 160 : 100))

                    inventoryRow(sz:sz)
                    topHUD(sz:sz, topInset:topInset)

                    VStack {
                        Spacer().frame(height:sz.height*0.27)
                        ruleBox()
                        Spacer()
                    }

                    if isPaused && !isResuming   { neonPauseOverlay.zIndex(10) }
                    if isResuming  { resumeCountdownOverlay.zIndex(10) }
                    if showGemPrompt { gemPromptOverlay.zIndex(10) }
                    if isGameOver && !showGemPrompt { neonGameOverOverlay.zIndex(10) }
                    if showTutorial {
                        FixedTutorialOverlay { showTutorial=false; appState.hasSeenTutorial=true }.zIndex(10)
                    }
                }
                .frame(width:sz.width, height:sz.height)
                .clipped()
                .offset(x:shakeOffset)
            }
            .frame(width:sz.width, height:sz.height)
            .gesture(
                DragGesture(minimumDistance:0).onChanged { v in
                    guard !isPaused && !isResuming && !isGameOver && !showGemPrompt && !showTutorial else { return }
                    player.xPosition = min(max(50, v.location.x), sz.width-50)
                }
            )
            .onReceive(ticker) { _ in
                if !isPaused && !isResuming && !isGameOver && !showGemPrompt {
                    accumulatedGameTime += 0.03
                    gameLoop(sz:sz)
                }
            }
            .onAppear {
                nextRule = generateRule()
                changeRule()
                screenSize=sz; player.xPosition=sz.width/2; gameStartTime=Date()
                accumulatedGameTime = 0
                HapticManager.shared.prepare()
                loadSlots()
                if !appState.hasSeenTutorial {
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.5) { showTutorial=true }
                }
            }
        }
        .navigationBarHidden(true)
        .edgesIgnoringSafeArea(.all)
    }

    @ViewBuilder func topHUD(sz:CGSize, topInset:CGFloat) -> some View {
        VStack(spacing:0) {
            ZStack(alignment:.top) {

                HStack {
                    HStack(spacing: isIPad ? 8 : 6) {
                        Image(systemName:"bitcoinsign.circle.fill")
                            .foregroundColor(.yellow)
                            .font(.system(size: isIPad ? 26 : 18))
                        Text("\(coinsThisGame)")
                            .font(.system(size: isIPad ? 26 : 20, design:.monospaced))
                            .bold()
                    }
                    .padding(isIPad ? 14 : 10)
                    .background(Color.black.opacity(0.45))
                    .cornerRadius(isIPad ? 20 : 15)
                    .overlay(RoundedRectangle(cornerRadius: isIPad ? 20 : 15)
                        .stroke(theme.accent1.opacity(0.5), lineWidth: isIPad ? 1.5 : 1))
                    Spacer()
                }

                if combo > 1 {
                    HStack {
                        Spacer()
                        VStack(spacing:2) {
                            Text("COMBO")
                                .font(.system(size: isIPad ? 14 : 10, weight:.bold, design:.monospaced))
                                .foregroundColor(.orange)
                            Text("x\(combo)")
                                .font(.system(size: isIPad ? 32 : 22, weight:.black, design:.monospaced))
                                .foregroundColor(.yellow).shadow(color:.yellow,radius:8)
                        }
                        .padding(isIPad ? 12 : 8)
                        .background(Capsule().fill(Color.orange.opacity(0.25))
                            .overlay(Capsule().stroke(Color.yellow, lineWidth: isIPad ? 2 : 1.5)))
                        .scaleEffect(combo>=5 ? 1.1 : 1.0).animation(.spring(),value:combo)
                        Spacer()
                    }
                }

                HStack {
                    Spacer()
                    Button { isPaused = true } label: {
                        Image(systemName:"pause.fill")
                            .font(.system(size: isIPad ? 22 : 17))
                            .foregroundColor(.white)
                            .frame(width: isIPad ? 56 : 44, height: isIPad ? 56 : 44)
                            .background(Circle().fill(Color.black.opacity(0.5)))
                            .overlay(Circle().stroke(theme.accent1.opacity(0.6), lineWidth: isIPad ? 2 : 1.5))
                            .shadow(color:theme.accent1.opacity(0.4),radius:6)
                    }
                    .buttonStyle(PlainButtonStyle())

                    VStack(alignment:.trailing,spacing:2) {
                        Text("SCORE")
                            .font(.system(size: isIPad ? 13 : 10, design:.monospaced))
                            .tracking(2).opacity(0.7)
                        Text("\(score)")
                            .font(.system(size: isIPad ? 34 : 24, design:.monospaced))
                            .bold()
                    }.padding(.leading, isIPad ? 12 : 8)
                }
            }
            .foregroundColor(.white)
            .padding(.horizontal, isIPad ? 28 : 20)
            .padding(.top, topInset + (isIPad ? 24 : 65))

            if let pu = activePowerUp, pu != .shield {
                HStack(spacing: isIPad ? 14 : 10) {
                    Image(systemName: pu == .magnet ? "magnet.fill" : "hammer.fill")
                        .foregroundColor(puColor(pu))
                        .font(.system(size: isIPad ? 20 : 16))
                    ZStack(alignment:.leading) {
                        Capsule().fill(Color.white.opacity(0.2))
                            .frame(width: isIPad ? 200 : 130, height: isIPad ? 10 : 7)
                        Capsule().fill(puColor(pu))
                            .frame(width: max(0, (isIPad ? 200 : 130) * powerUpRemaining),
                                   height: isIPad ? 10 : 7)
                    }
                }.padding(.top, isIPad ? 12 : 8)
                    .transition(.move(edge:.top).combined(with:.opacity))
            } else if shieldCount > 0 {
                HStack(spacing: isIPad ? 8 : 6) {
                    ForEach(0..<shieldCount,id:\.self) { _ in
                        Image(systemName:"shield.fill")
                            .foregroundColor(.green)
                            .font(.system(size: isIPad ? 26 : 18))
                            .shadow(color:.green,radius:5)
                    }
                }
                .padding(isIPad ? 12 : 8)
                .background(Capsule().fill(Color.green.opacity(0.2)))
                .padding(.top, isIPad ? 12 : 8)
            }

            HStack {
                Spacer()
                HStack(spacing: isIPad ? 6 : 4) {
                    Image(systemName:"hexagon.fill")
                        .foregroundColor(.cyan)
                        .font(.system(size: isIPad ? 18 : 12))
                    Text("×\(appState.lifeGems)")
                        .font(.system(size: isIPad ? 18 : 12, weight:.bold, design:.monospaced))
                        .foregroundColor(.white)
                    Text("GEMS")
                        .font(.system(size: isIPad ? 13 : 9, weight:.bold, design:.monospaced))
                        .foregroundColor(.white.opacity(0.5))
                }
                .padding(.horizontal, isIPad ? 16 : 10)
                .padding(.vertical, isIPad ? 8 : 5)
                .background(Capsule().fill(Color.black.opacity(0.4)))
                .overlay(Capsule().stroke(Color.cyan.opacity(0.4), lineWidth: isIPad ? 1.5 : 1))
            }
            .padding(.horizontal, isIPad ? 28 : 20)
            .padding(.top, isIPad ? 10 : 6)

            if ruleTimer >= 200 {
                HStack {
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("NEXT IN \(Int(ceil(Double(300 - ruleTimer) * 0.03)))S")
                            .font(.system(size: isIPad ? 14 : 10, weight: .bold, design: .monospaced))
                            .foregroundColor(.yellow)
                        Text(RuleEngine.ruleText(for: nextRule))
                            .font(.system(size: isIPad ? 18 : 12, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                            .padding(.horizontal, isIPad ? 12 : 8)
                            .padding(.vertical, isIPad ? 6 : 4)
                            .background(Capsule().fill(nextRuleColor().opacity(0.8)))
                            .overlay(Capsule().stroke(Color.white, lineWidth: 1.5))
                    }
                }
                .padding(.horizontal, isIPad ? 28 : 20)
                .padding(.top, isIPad ? 10 : 6)
                .transition(.move(edge: .trailing).combined(with: .opacity))
                .animation(.spring(), value: ruleTimer)
            }

            Spacer()
        }
    }

    @ViewBuilder func ruleBox() -> some View {
        VStack(spacing: isIPad ? 6 : 4) {
            if activePowerUp == .ruleBreaker {
                HStack(spacing:4) {
                    Image(systemName:"hammer.fill")
                        .foregroundColor(.purple)
                        .font(.system(size: isIPad ? 16 : 13))
                    Text("RULES BROKEN")
                        .font(.system(size: isIPad ? 15 : 11, weight:.bold, design:.monospaced))
                        .foregroundColor(.purple)
                }
            }
            Text(RuleEngine.ruleText(for:currentRule))
                .font(.system(size: isIPad ? 24 : 17, weight:.black, design:.monospaced))
                .foregroundColor(.white)
                .padding(.horizontal, isIPad ? 26 : 18)
                .padding(.vertical, isIPad ? 13 : 9)
                .background(Capsule().fill(activePowerUp == .ruleBreaker ? Color.gray.opacity(0.6) : ruleColor().opacity(0.55)))
                .overlay(Capsule().stroke(Color.white.opacity(0.8), lineWidth: isIPad ? 2 : 1.5))
                .shadow(color:ruleColor(),radius:8)
                .opacity(ruleVisible ? 1 : 0)
        }
    }

    @ViewBuilder func inventoryRow(sz:CGSize) -> some View {
        let yPos: CGFloat = isIPad ? sz.height - 52 : sz.height - 48

        HStack(spacing: isIPad ? 12 : 8) {
            ForEach(Array(collapse(puSlots).enumerated()), id:\.offset) { idx, group in
                stackedSlotButton(name: group.name, count: group.count, color: .green, size: isIPad ? 68 : 46) {
                    activatePowerupSlot(appState.ownedPowerups.firstIndex(of: group.name) ?? idx)
                }
            }

            if !collapse(puSlots).isEmpty || !collapse(bSlots).isEmpty {
                Spacer().frame(width: isIPad ? 28 : 18)
            }

            ForEach(Array(collapse(bSlots).enumerated()), id:\.offset) { idx, group in
                stackedSlotButton(name: group.name, count: group.count, color: theme.accent1, size: isIPad ? 68 : 46) {
                    activateBoosterSlot(appState.ownedBoosters.firstIndex(of: group.name) ?? idx)
                }
            }
        }
        .frame(maxWidth: isIPad ? sz.width * 0.75 : sz.width * 0.92)
        .position(x: sz.width/2, y: yPos)
    }

    func collapse(_ slots:[String?]) -> [(name:String, count:Int)] {
        var seen:[String:Int] = [:]
        var order:[String] = []
        for s in slots { if let n = s { if seen[n] == nil { order.append(n); seen[n] = 0 }; seen[n]! += 1 } }
        return order.map { (name:$0, count:seen[$0]!) }
    }

    func stackedSlotButton(name:String, count:Int, color:Color, size:CGFloat, action:@escaping()->Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottomTrailing) {
                RoundedRectangle(cornerRadius: isIPad ? 14 : 10)
                    .fill(Color.black.opacity(0.6))
                    .frame(width: size, height: size)
                    .overlay(RoundedRectangle(cornerRadius: isIPad ? 14 : 10)
                        .stroke(color, lineWidth: isIPad ? 2 : 1.5))
                    .shadow(color: color.opacity(0.4), radius: 5)
                Image(systemName: iconForItem(name))
                    .font(.system(size: isIPad ? 32 : 22))
                    .foregroundColor(.white)
                    .frame(width: size, height: size)

                if count > 1 {
                    Text("×\(count)")
                        .font(.system(size: isIPad ? 13 : 10, weight: .black, design: .monospaced))
                        .foregroundColor(.black)
                        .padding(.horizontal, isIPad ? 5 : 3)
                        .padding(.vertical, isIPad ? 2 : 1)
                        .background(Capsule().fill(color))
                        .offset(x: isIPad ? 6 : 4, y: isIPad ? 6 : 4)
                }
            }
        }
    }

    func plateView() -> some View {
        ZStack {
            if activePowerUp != nil && activePowerUp != .shield {
                RoundedRectangle(cornerRadius: isIPad ? 16 : 12)
                    .stroke(puColor(activePowerUp), lineWidth:3)
                    .frame(width: isIPad ? 180 : 115, height: isIPad ? 44 : 30).blur(radius:8)
            }
            RoundedRectangle(cornerRadius: isIPad ? 14 : 10)
                .fill(isFlashing ? flashColor : theme.accent1)
                .frame(width: isIPad ? 175 : 110, height: isIPad ? 38 : 25)
                .blur(radius:isFlashing ? 25 : 5)
            RoundedRectangle(cornerRadius: isIPad ? 14 : 10)
                .stroke(Color.white, lineWidth: isIPad ? 4 : 3)
                .background(RoundedRectangle(cornerRadius: isIPad ? 14 : 10)
                    .fill(isFlashing ? flashColor.opacity(0.8) : theme.accent1.opacity(0.8)))
                .frame(width: isIPad ? 160 : 100, height: isIPad ? 32 : 20)
        }.scaleEffect(isFlashing ? 1.35 : 1.0)
    }

    var neonPauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing:0) {
                Text("PAUSED")
                    .font(.system(size: isIPad ? 58 : 44, weight:.black, design:.monospaced))
                    .foregroundColor(.white)
                    .shadow(color:theme.accent1,radius:20)
                    .padding(.bottom, isIPad ? 36 : 28)

                VStack(spacing: isIPad ? 18 : 12) {
                    neonStatRow("SCORE",    "\(score)",               theme.accent1)
                    neonStatRow("BEST",     "\(appState.highScore)",  .yellow)
                    neonStatRow("COMBO",    "x\(maxCombo)",           .orange)
                    neonStatRow("COINS",    "\(coinsThisGame)",       .green)
                }
                .padding(isIPad ? 30 : 22)
                .background(
                    RoundedRectangle(cornerRadius: isIPad ? 24 : 18).fill(Color.black.opacity(0.7))
                        .overlay(RoundedRectangle(cornerRadius: isIPad ? 24 : 18).stroke(
                            LinearGradient(colors:[theme.accent1,theme.accent2],startPoint:.topLeading,endPoint:.bottomTrailing),
                            lineWidth: isIPad ? 2.5 : 2))
                )
                .shadow(color:theme.accent1.opacity(0.35),radius:14)
                .frame(maxWidth: isIPad ? 520 : 360)
                .padding(.horizontal, isIPad ? 40 : 28)
                .padding(.bottom, isIPad ? 36 : 28)

                VStack(spacing: isIPad ? 18 : 14) {
                    GradientMenuButton(title:"RESUME",    gradColors:[.green,Color(red:0,green:0.8,blue:0.4)], isIPad:isIPad) { startResumeCountdown() }
                    GradientMenuButton(title:"TUTORIAL",  gradColors:[.blue,.purple],                          isIPad:isIPad) { isPaused=false; showTutorial=true }
                    GradientMenuButton(title:"RESTART",   gradColors:[.orange,.red],                           isIPad:isIPad) { restartGame(); isPaused=false }
                    GradientMenuButton(title:"MAIN MENU", gradColors:[.red,Color(red:0.5,green:0,blue:0)],     isIPad:isIPad) { dismiss() }
                }
            }.padding(.vertical, isIPad ? 56 : 40)
        }
    }

    var resumeCountdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.6).ignoresSafeArea()
            VStack(spacing: isIPad ? 24 : 16) {
                Text(resumeCountdown > 0 ? "\(resumeCountdown)" : "GO!")
                    .font(.system(size: isIPad ? 120 : 80, weight:.black, design:.monospaced))
                    .foregroundColor(resumeCountdown > 0 ? .yellow : .green)
                    .shadow(color: resumeCountdown > 0 ? .yellow : .green, radius: 20)
                    .scaleEffect(isResuming ? 1.2 : 0.8)
                    .animation(.spring(response:0.4, dampingFraction:0.5), value:resumeCountdown)
            }
        }
    }

    func startResumeCountdown() {
        isResuming = true
        resumeCountdown = 3

        resumeTimer?.invalidate()
        resumeTimer = Timer.scheduledTimer(withTimeInterval: 0.8, repeats: true) { timer in
            DispatchQueue.main.async {
                if resumeCountdown > 1 {
                    resumeCountdown -= 1
                } else if resumeCountdown == 1 {
                    resumeCountdown = 0
                } else {
                    timer.invalidate()
                    isResuming = false
                    isPaused = false
                }
            }
        }
    }

    var gemPromptOverlay: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            VStack(spacing: isIPad ? 30 : 22) {
                Image(systemName:"hexagon.fill")
                    .font(.system(size: isIPad ? 100 : 72))
                    .foregroundColor(.cyan).shadow(color:.cyan,radius:24)
                Text("USE A LIFE GEM?")
                    .font(.system(size: isIPad ? 42 : 32, weight:.black, design:.monospaced))
                    .foregroundColor(.white).shadow(color:.cyan,radius:10)
                Text("Continue from where you left off")
                    .font(.system(size: isIPad ? 18 : 13, weight:.medium, design:.monospaced))
                    .foregroundColor(.white.opacity(0.65))
                HStack(spacing: isIPad ? 18 : 12) {
                    ForEach(0..<3) { i in
                        Image(systemName: i < appState.lifeGems ? "hexagon.fill" : "hexagon")
                            .foregroundColor(i < appState.lifeGems ? .cyan : .gray.opacity(0.3))
                            .font(.system(size: isIPad ? 40 : 26))
                    }
                }
                let timerSize: CGFloat = isIPad ? 100 : 68
                ZStack {
                    Circle().stroke(Color.white.opacity(0.2), lineWidth: isIPad ? 8 : 6)
                        .frame(width:timerSize, height:timerSize)
                    Circle().trim(from:0,to:CGFloat(gemCountdown)/5)
                        .stroke(Color.cyan, style:StrokeStyle(lineWidth: isIPad ? 8 : 6, lineCap:.round))
                        .frame(width:timerSize, height:timerSize)
                        .rotationEffect(.degrees(-90))
                    Text("\(gemCountdown)")
                        .font(.system(size: isIPad ? 42 : 28, weight:.black, design:.monospaced))
                        .foregroundColor(.white)
                }
                VStack(spacing: isIPad ? 16 : 12) {
                    if appState.lifeGems > 0 {
                        GradientMenuButton(title:"USE GEM (\(appState.lifeGems))", gradColors:[.cyan,.blue], isIPad:isIPad) { useGem() }
                    }
                    GradientMenuButton(title:"GIVE UP", gradColors:[.red,Color(red:0.5,green:0,blue:0)], isIPad:isIPad) { declineGem() }
                }
            }.padding(isIPad ? 56 : 40)
        }
    }

    var neonGameOverOverlay: some View {
        ZStack {
            Color.black.opacity(0.88).ignoresSafeArea()
            VStack(spacing:0) {
                if isNewHighScore {
                    VStack(spacing: isIPad ? 12 : 8) {
                        Image(systemName:"crown.fill")
                            .font(.system(size: isIPad ? 80 : 55))
                            .foregroundColor(.yellow).shadow(color:.yellow,radius:24)
                        Text("NEW HIGH SCORE!")
                            .font(.system(size: isIPad ? 38 : 28, weight:.black, design:.monospaced))
                            .foregroundColor(.yellow).shadow(color:.yellow,radius:12)
                    }.padding(.bottom, isIPad ? 30 : 22)
                } else {
                    Text("GAME OVER")
                        .font(.system(size: isIPad ? 58 : 44, weight:.black, design:.monospaced))
                        .foregroundColor(.red).shadow(color:.red,radius:20)
                        .padding(.bottom, isIPad ? 30 : 22)
                }

                VStack(spacing: isIPad ? 18 : 12) {
                    neonStatRow("SCORE",      "\(score)",                                              theme.accent1)
                    neonStatRow("BEST",       "\(appState.highScore)",                                 .yellow)
                    neonStatRow("MAX COMBO",  "x\(maxCombo)",                                          .orange)
                    neonStatRow("COINS",      "\(coinsThisGame)",                                      .green)
                    neonStatRow("TIME",       String(format:"%.0fs", accumulatedGameTime), .purple)
                }
                .padding(isIPad ? 30 : 22)
                .background(
                    RoundedRectangle(cornerRadius: isIPad ? 24 : 18).fill(Color.black.opacity(0.7))
                        .overlay(RoundedRectangle(cornerRadius: isIPad ? 24 : 18).stroke(
                            LinearGradient(colors:[theme.accent1,theme.accent2],startPoint:.topLeading,endPoint:.bottomTrailing),
                            lineWidth: isIPad ? 2.5 : 2))
                )
                .shadow(color:theme.accent1.opacity(0.4),radius:14)
                .frame(maxWidth: isIPad ? 520 : 360)
                .padding(.horizontal, isIPad ? 40 : 28)
                .padding(.bottom, isIPad ? 36 : 28)

                VStack(spacing: isIPad ? 18 : 14) {
                    GradientMenuButton(title:"PLAY AGAIN", gradColors:[.green,Color(red:0,green:0.8,blue:0.4)], isIPad:isIPad) { restartGame() }
                    GradientMenuButton(title:"MAIN MENU",  gradColors:[.red,Color(red:0.5,green:0,blue:0)],     isIPad:isIPad) { dismiss() }
                }
            }.padding(.vertical, isIPad ? 56 : 40)
        }
    }

    func neonStatRow(_ label:String,_ value:String,_ color:Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: isIPad ? 18 : 13, weight:.bold, design:.monospaced))
                .foregroundColor(.white.opacity(0.55))
            Spacer()
            Text(value)
                .font(.system(size: isIPad ? 28 : 20, weight:.black, design:.monospaced))
                .foregroundColor(color).shadow(color:color,radius:5)
        }
    }

    struct GradientMenuButton: View {
        let title:String; let gradColors:[Color]; var isIPad:Bool = false; let action:()->Void
        @State private var shimmer:CGFloat = -1
        var btnW: CGFloat { isIPad ? 380 : 260 }
        var btnH: CGFloat { isIPad ? 72 : 54 }
        var body: some View {
            Button(action:action) {
                ZStack {
                    RoundedRectangle(cornerRadius: isIPad ? 18 : 14)
                        .fill(LinearGradient(colors:gradColors,startPoint:.leading,endPoint:.trailing))
                        .opacity(0.28).frame(width:btnW,height:btnH)
                    GeometryReader { g in
                        Rectangle()
                            .fill(LinearGradient(colors:[.clear,.white.opacity(0.22),.clear],startPoint:.leading,endPoint:.trailing))
                            .frame(width:g.size.width*0.4).offset(x:shimmer*g.size.width)
                            .onAppear { withAnimation(.linear(duration:2.2).repeatForever(autoreverses:false)) { shimmer=1.4 } }
                    }.clipShape(RoundedRectangle(cornerRadius: isIPad ? 18 : 14)).frame(width:btnW,height:btnH)
                    RoundedRectangle(cornerRadius: isIPad ? 18 : 14)
                        .stroke(LinearGradient(colors:gradColors,startPoint:.leading,endPoint:.trailing), lineWidth: isIPad ? 2.5 : 2)
                        .frame(width:btnW,height:btnH)
                        .shadow(color:gradColors.first?.opacity(0.5) ?? .clear,radius:8)
                    Text(title)
                        .font(.system(size: isIPad ? 22 : 17, weight:.bold, design:.monospaced))
                        .foregroundColor(.white)
                }
            }.buttonStyle(PlainButtonStyle())
        }
    }
}

extension GameView {
    func gameLoop(sz:CGSize) {
        updateDifficulty()
        updateComboTimer()
        updateRules()
        updatePowerUps()
        spawnObjects(sz:sz)
        moveObjects(sz:sz)
        checkCollisions(sz:sz)
        checkNearMiss(sz:sz)
        checkRealTimeAchievements()
        cleanObjects(sz:sz)
        cleanEffects()
    }

    func checkRealTimeAchievements() {
        if accumulatedGameTime > bestSingleGameTime { bestSingleGameTime = accumulatedGameTime }
        appState.updateAchievementProgress("score_master", progress: max(score, appState.highScore))
        appState.updateAchievementProgress("combo_king", progress: max(maxCombo, appState.highestCombo))
        appState.updateAchievementProgress("survivor", progress: max(Int(accumulatedGameTime), Int(bestSingleGameTime)))
        appState.updateAchievementProgress("sharpshooter", progress: totalNearMissesAll + nearMissesThisGame)
    }

    func updateDifficulty() {
        let t = accumulatedGameTime
        let slowFactor: Double = slowMotionActive ? 0.65 : 1.0
        diffMult  = (1.0 + (t/60)*0.5) * slowFactor
        let baseStartSpeed: Double = isIPad ? 8.5 : 5.0
        speedBase = (baseStartSpeed + t/30) * slowFactor
        if slowMotionActive {
            slowMotionTimer -= 0.03
            spawnSuppressTimer = max(0, spawnSuppressTimer - 0.03)
            if slowMotionTimer <= 0 { slowMotionActive = false; spawnSuppressTimer = 0 }
        }
    }

    func updateComboTimer() {
        if comboTimer > 0 { comboTimer -= 0.03 }
        else if combo > 0 { combo = 0 }
    }

    func updateRules() {
        if luckyStartActive && accumulatedGameTime < 40 {
            ruleVisible = true
            return
        }
        guard activePowerUp != .ruleBreaker else { ruleVisible=true; return }
        ruleTimer += 1
        if ruleTimer >= 233 { if ruleTimer%10==0 { ruleVisible.toggle() } } else { ruleVisible=true }
        if ruleTimer >= 300 { changeRule(); ruleTimer=0; ruleVisible=true }
    }

    func updatePowerUps() {
        guard let pu = activePowerUp, pu != .shield else { return }
        powerUpTimer -= 0.03
        powerUpRemaining = CGFloat(powerUpTimer / puDuration(pu))
        if powerUpTimer <= 0 { activePowerUp=nil }
    }

    func spawnObjects(sz:CGSize) {
        guard objects.count < maxObjs else { return }
        if slowMotionActive && objects.count > 8 { return }
        let chance = max(4, 20 - Int((diffMult - 1.0) * 10))
        guard Int.random(in:0...chance) == 0 else { return }
        let rand = Int.random(in:0...100)
        let t = accumulatedGameTime

        let type:ObjectType
        if luckyStartActive && t < 30 && rand > 97 {
            type = .coin 
        } else if rand < 12 { type = .coin }
        else if rand > 97 { type = .bomb }
        else if t > 20 {
            if rand == 95 { type = .ruleBreaker } 
            else if rand >= 91 && rand <= 92 { type = .shield }
            else { type = .shape }
        } else { type = .shape }
        let colors:[Color] = [.red,.green,.yellow]
        objects.append(FallingObject(type:type, shape:ShapeType.allCases.randomElement()!,
                                     color:colors.randomElement()!,
                                     position:CGPoint(x:CGFloat.random(in:50...(sz.width-50)),y:-50)))
    }

    func moveObjects(sz:CGSize) {
        let plateY: CGFloat = sz.height - (isIPad ? 160 : 100)
        for i in objects.indices {
            if activePowerUp == .magnet && objects[i].type == .coin {
                let dx=player.xPosition-objects[i].position.x
                let dy=plateY-objects[i].position.y
                let dist=sqrt(dx*dx+dy*dy)
                if dist<250 { objects[i].position.x+=dx*0.25; objects[i].position.y+=dy*0.15 }
            }
            objects[i].position.y += speedBase * diffMult
        }
    }

    func checkCollisions(sz:CGSize) {
        let plateY: CGFloat = sz.height - (isIPad ? 160 : 100)
        let hitW: CGFloat = isIPad ? 90 : 58   
        let hitH: CGFloat = isIPad ? 44 : 35
        let hit=objects.filter { abs($0.position.x-player.xPosition)<hitW && abs($0.position.y-plateY)<hitH }
        for obj in hit { handleHit(obj,pos:obj.position) }
        let ids=Set(hit.map{$0.id}); objects.removeAll { ids.contains($0.id) }
    }

    func handleHit(_ obj:FallingObject, pos:CGPoint) {
        switch obj.type {
        case .coin:
            let earned = 1 * coinMultiplier
            coinsThisGame += earned; score += 5 * scoreMultiplier
            flash(.yellow); addText("+\(5 * scoreMultiplier)",pos:pos,color:.yellow); spark(pos,.yellow)
            if appState.hapticsEnabled { HapticManager.shared.impact(.medium) }
            if appState.soundEnabled   { SoundManager.shared.play("coin") }
        case .bomb: handleBomb(pos:pos)
        case .shield:
            if shieldCount<3 { shieldCount+=1; if shieldCount==1 { activePowerUp = .shield } }
            flash(.green); spark(pos,.green)
            if appState.hapticsEnabled { HapticManager.shared.impact(.heavy) }
            if appState.soundEnabled   { SoundManager.shared.play("shield") }
        case .magnet,.ruleBreaker:
            activePowerUp=obj.type; powerUpTimer=puDuration(obj.type)
            flash(puColor(obj.type)); spark(pos,puColor(obj.type))
            if appState.hapticsEnabled { HapticManager.shared.impact(.heavy) }
            if appState.soundEnabled {
                SoundManager.shared.play(obj.type == .ruleBreaker ? "rulebreaker" : "shield")
            }
        case .shape: handleShape(obj,pos:pos)
        }
    }

    func handleBomb(pos:CGPoint) {
        if shieldCount>0 {
            shieldCount-=1; if shieldCount==0 { activePowerUp=nil }
            explosionPos=pos; showExplosion=true
            flash(.orange); spark(pos,.orange); addText("BLOCKED!",pos:pos,color:.green)
            if appState.hapticsEnabled { HapticManager.shared.impact(.heavy) }
            DispatchQueue.main.asyncAfter(deadline:.now()+0.5) { showExplosion=false }
        } else {
            explosionPos=pos; showExplosion=true; triggerShake()
            if appState.hapticsEnabled { HapticManager.shared.notification(.error) }
            if appState.soundEnabled   { SoundManager.shared.play("explosion") }
            triggerGameEnd()
        }
    }

    func handleShape(_ obj:FallingObject, pos:CGPoint) {
        if activePowerUp != .ruleBreaker && RuleEngine.violates(rule:currentRule,object:obj) {
            if shieldCount>0 {
                shieldCount-=1; if shieldCount==0 { activePowerUp=nil }
                flash(.red); addText("WRONG!",pos:pos,color:.red)
                if appState.hapticsEnabled { HapticManager.shared.impact(.heavy) }
            } else {
                triggerShake()
                if appState.hapticsEnabled { HapticManager.shared.notification(.error) }
                triggerGameEnd()
            }
        } else {
            combo+=1; comboTimer=2.0; maxCombo=max(maxCombo,combo)
            let mult:Int
            if combo>=20      { mult=4 }
            else if combo>=10 { mult=3 }
            else if combo>=5  { mult=2 }
            else              { mult=1 }
            let pts = (10 * mult) * scoreMultiplier
            score += pts
            flash(theme.accent1); addText("+\(pts)",pos:pos,color:combo>=5 ? .yellow : theme.accent1); spark(pos,obj.color)

        }
    }

    func checkNearMiss(sz:CGSize) {
        let py: CGFloat = sz.height - (isIPad ? 160 : 100)
        for obj in objects where obj.type == .bomb {
            let d=abs(obj.position.x-player.xPosition)
            if d>58 && d<90 && abs(obj.position.y-py)<10 {
                score+=5; addText("CLOSE!",pos:CGPoint(x:player.xPosition,y:py-40),color:.cyan)
                nearMissesThisGame += 1
            }
        }
    }

    func cleanObjects(sz:CGSize) { objects.removeAll { $0.position.y > sz.height+100 } }
    func cleanEffects() {
        if floatingTexts.count>10 { floatingTexts.removeFirst() }
        if particles.count>6 { particles.removeFirst() }
    }

    func triggerGameEnd() {
        frozenObjects = objects
        if appState.lifeGems > 0 {
            showGemPrompt=true; gemCountdown=5
            gemTimer?.invalidate()
            gemTimer = Timer.scheduledTimer(withTimeInterval:1.0, repeats:true) { _ in
                DispatchQueue.main.async {
                    if gemCountdown>1 { gemCountdown-=1 } else { declineGem() }
                }
            }
        } else {
            finalizeGame()
        }
    }

    func finalizeGame() {
        isGameOver=true
        appState.recordGame(score:score,coins:coinsThisGame,maxCombo:maxCombo,
                            timePlayed:accumulatedGameTime,
                            nearMisses:nearMissesThisGame,
                            gemsUsed:gemsUsedThisSession)

        isNewHighScore = score > 0 && score >= appState.highScore
        if appState.soundEnabled { SoundManager.shared.play("gameover") }
    }

    func useGem() {
        gemTimer?.invalidate(); gemTimer=nil
        appState.lifeGems -= 1
        gemsUsedThisSession += 1
        showGemPrompt=false; objects=frozenObjects
        shieldCount=max(shieldCount,1)
        if appState.soundEnabled   { SoundManager.shared.play("gem") }
        if appState.hapticsEnabled { HapticManager.shared.notification(.success) }
    }

    func declineGem() {
        gemTimer?.invalidate(); gemTimer=nil
        showGemPrompt=false
        finalizeGame()
    }

    func restartGame() {
        resumeTimer?.invalidate(); resumeTimer = nil
        score=0; coinsThisGame=0; combo=0; maxCombo=0
        objects.removeAll(); frozenObjects.removeAll()
        isGameOver=false; isNewHighScore=false; showGemPrompt=false; isResuming=false
        showExplosion=false; ruleTimer=0; activePowerUp=nil; shieldCount=0
        diffMult=1; speedBase=5; slowMotionActive=false; spawnSuppressTimer=0
        scoreMultiplier=1; coinMultiplier=1; luckyStartActive=false
        accumulatedGameTime=0; nearMissesThisGame=0; gemsUsedThisSession=0
        changeRule(); gameStartTime=Date()
        floatingTexts.removeAll(); particles.removeAll()
        loadSlots()

        for i in 0..<bSlots.count {
            if let bName = bSlots[i] {

                applyItem(bName, isAutoStart: true)
                _ = appState.consumeBooster(bName)
                bSlots[i] = nil
            }
        }
    }

    func generateRule() -> RuleType {
        let colors:[Color]=[.red,.green,.yellow]
        return Bool.random() ? .avoidColor(colors.randomElement()!) : .avoidShape(ShapeType.allCases.randomElement()!)
    }

    func changeRule() {
        currentRule = nextRule
        nextRule = generateRule()
        while RuleEngine.ruleText(for: currentRule) == RuleEngine.ruleText(for: nextRule) {
            nextRule = generateRule()
        }
    }

    func loadSlots() {
        let pu = appState.ownedPowerups
        puSlots = (0..<3).map { $0 < pu.count ? pu[$0] : nil }
        let b = appState.ownedBoosters
        bSlots  = (0..<3).map { $0 < b.count  ? b[$0]  : nil }
    }

    func activatePowerupSlot(_ index:Int) {
        let pu = appState.ownedPowerups
        guard index < pu.count else { return }
        let name = pu[index]
        guard appState.consumePowerup(name) else { return }
        let newPu = appState.ownedPowerups
        puSlots = (0..<3).map { $0 < newPu.count ? newPu[$0] : nil }
        applyItem(name)
    }

    func activateBoosterSlot(_ index:Int) {
        let b = appState.ownedBoosters
        guard index < b.count else { return }
        let name = b[index]
        guard appState.consumeBooster(name) else { return }
        let newB = appState.ownedBoosters
        bSlots = (0..<3).map { $0 < newB.count ? newB[$0] : nil }
        applyItem(name, isAutoStart: false)
    }

    func applyItem(_ name:String, isAutoStart: Bool = false) {
        switch name {
        case "Extra Shield":     shieldCount=min(shieldCount+1,3)
        case "Slow Motion":      slowMotionActive=true; slowMotionTimer=8.0; spawnSuppressTimer=8.0
        case "Rule Breaker Boost":
             activePowerUp = .ruleBreaker
             if powerUpTimer > 0 {
                 powerUpTimer += 1.5
             } else {
                 powerUpTimer = puDuration(.ruleBreaker) + 1.5
             }
        case "Double Coins":     coinMultiplier = 2
        case "Score Multiplier": scoreMultiplier = 2  
        case "Lucky Start":      
            if isAutoStart || accumulatedGameTime <= 12 {
                luckyStartActive = true
            }
        default: break
        }
        if name == "Score Multiplier" {

            scoreMultiplier = 2 
        }

        flash(theme.accent1)
        if appState.hapticsEnabled { HapticManager.shared.impact(.heavy) }
        if appState.soundEnabled   { SoundManager.shared.play("powerup") }
    }

    func iconForItem(_ name:String) -> String {
        switch name {
        case "Extra Shield":     return "shield.fill"
        case "Slow Motion":      return "tortoise.fill"
        case "Rule Breaker Boost": return "hammer.fill"
        case "Double Coins":     return "dollarsign.circle.fill"
        case "Score Multiplier": return "multiply.circle.fill"
        case "Lucky Start":      return "sparkles"
        default: return "star.fill"
        }
    }

    func flash(_ c:Color) { flashColor=c; isFlashing=true; DispatchQueue.main.asyncAfter(deadline:.now()+0.15) { isFlashing=false } }
    func triggerShake() {
        withAnimation(.easeInOut(duration:0.1).repeatCount(4,autoreverses:true)) { shakeOffset=10 }
        DispatchQueue.main.asyncAfter(deadline:.now()+0.4) { shakeOffset=0 }
    }
    func addText(_ t:String,pos:CGPoint,color:Color) {
        let item=FloatingTextItem(text:t,position:pos,color:color); floatingTexts.append(item)
        DispatchQueue.main.asyncAfter(deadline:.now()+1.1) { floatingTexts.removeAll { $0.id==item.id } }
    }
    func spark(_ pos:CGPoint,_ color:Color) {
        let p=(id:UUID(),pos:pos,color:color); particles.append(p)
        DispatchQueue.main.asyncAfter(deadline:.now()+0.65) { particles.removeAll { $0.id==p.id } }
    }
    func ruleColor() -> Color { switch currentRule { case .avoidColor(let c): return c; case .avoidShape: return .blue } }
    func nextRuleColor() -> Color { switch nextRule { case .avoidColor(let c): return c; case .avoidShape: return .blue } }
    func puColor(_ type:ObjectType?) -> Color {
        switch type { case .magnet: return .red; case .ruleBreaker: return .purple; case .shield: return .green; default: return .blue }
    }
    func puDuration(_ type:ObjectType) -> Double {
        switch type { case .magnet: return 8; case .ruleBreaker: return 6; default: return 8 }
    }
}

extension GameView {
    @ViewBuilder func shapeView(for obj:FallingObject) -> some View {
        switch obj.type {
        case .coin:
            ZStack {
                Circle().fill(Color.yellow).frame(width:25,height:25).shadow(color:.yellow,radius:10)
                Circle().stroke(Color.white,lineWidth:2).frame(width:30,height:30)
                Text("₿").font(.system(size:13,weight:.black)).foregroundColor(.orange)
            }
        case .magnet: CompactMagnetView()
        case .ruleBreaker:
            Image(systemName:"hammer.circle.fill").resizable().foregroundColor(.purple)
                .frame(width:35,height:35).background(Circle().fill(.white)).shadow(color:.purple,radius:10)
        case .bomb: PolishedBombView()
        case .shield:
            Image(systemName:"shield.checkerboard").resizable().foregroundColor(.green)
                .frame(width:35,height:35).background(Circle().fill(.white)).shadow(color:.green,radius:10)
        case .shape:
            Group {
                switch obj.shape {
                case .circle:   Circle().fill(obj.color)
                case .square:   Rectangle().fill(obj.color)
                case .triangle: Triangle().fill(obj.color)
                }
            }.frame(width:30,height:30).shadow(color:obj.color.opacity(0.6),radius:5)
        }
    }
}

struct FixedTutorialOverlay: View {
    let onDismiss:()->Void
    @State private var page=0
    @Environment(\.horizontalSizeClass) var hsc
    var compact:Bool { hsc == .compact }

    let pages:[(String,String,String)] = [
        ("👆","DRAG TO MOVE","Slide your finger left and right to move the plate"),
        ("🎯","FOLLOW THE RULE","Catch shapes that don't violate the rule shown"),
        ("💣","AVOID BOMBS","Bombs end your game — shields can save you!"),
        ("⭐","POWER-UPS","Tap your inventory slots below the plate to activate"),
        ("💎","LIFE GEMS","Use a Life Gem after losing to continue playing"),
        ("🔥","BUILD COMBOS","Chain correct catches for score multipliers!"),
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.95).ignoresSafeArea()
            GeometryReader { geo in
                VStack(spacing: compact ? 18 : 26) {
                    Spacer(minLength:0)
                    Text(pages[page].0).font(.system(size: compact ? 54 : 74))
                    Text(pages[page].1)
                        .font(.system(size: compact ? 17 : 23, weight:.black, design:.monospaced))
                        .foregroundColor(.cyan).shadow(color:.cyan,radius:6).multilineTextAlignment(.center)
                    Text(pages[page].2)
                        .font(.system(size: compact ? 13 : 15, weight:.medium))
                        .foregroundColor(.white.opacity(0.8)).multilineTextAlignment(.center)
                        .fixedSize(horizontal:false,vertical:true)
                        .frame(maxWidth: geo.size.width * 0.78)
                    HStack(spacing:8) {
                        ForEach(0..<pages.count,id:\.self) { i in
                            Circle().fill(i==page ? Color.cyan : Color.white.opacity(0.3)).frame(width:9,height:9)
                        }
                    }
                    HStack(spacing:12) {
                        if page>0 { tutBtn("BACK",color:.gray) { withAnimation { page-=1 } } }
                        tutBtn(page==pages.count-1 ? "LET'S GO" : "NEXT", color:.cyan) {
                            if page==pages.count-1 { onDismiss() } else { withAnimation { page+=1 } }
                        }
                    }
                    Spacer(minLength:0)
                }
                .padding(.horizontal, compact ? 22 : 46)
                .frame(width:geo.size.width, height:geo.size.height)
            }
        }
    }
    func tutBtn(_ title:String,color:Color,action:@escaping()->Void) -> some View {
        Button(action:action) {
            Text(title).font(.system(size:compact ? 14 : 17,weight:.bold,design:.monospaced)).foregroundColor(.white)
                .frame(width:compact ? 128 : 176, height:compact ? 44 : 54)
                .background(color.opacity(0.28)).cornerRadius(12)
                .overlay(RoundedRectangle(cornerRadius:12).stroke(color,lineWidth:2))
        }
    }
}

struct CompactMagnetView: View {
    var body: some View {
        Path { p in
            p.move(to:CGPoint(x:0,y:0)); p.addLine(to:CGPoint(x:0,y:15))
            p.addArc(center:CGPoint(x:15,y:15),radius:15,startAngle:.degrees(180),endAngle:.degrees(0),clockwise:true)
            p.addLine(to:CGPoint(x:30,y:0))
        }
        .stroke(LinearGradient(colors:[.red,.red,.blue,.blue],startPoint:.leading,endPoint:.trailing),
                style:StrokeStyle(lineWidth:9,lineCap:.round)).frame(width:30,height:30)
    }
}

struct EnhancedMagnetEffect: View {
    @State private var rot=0.0; @State private var pulse:CGFloat=1.0
    var body: some View {
        ZStack {
            ForEach(0..<8) { i in
                Capsule().fill(LinearGradient(colors:[.red.opacity(0.6),.blue.opacity(0.6)],startPoint:.leading,endPoint:.trailing))
                    .frame(width:55,height:4).offset(x:28).rotationEffect(.degrees(Double(i)*45+rot))
            }
            Circle().fill(RadialGradient(colors:[.yellow,.orange,.clear],center:.center,startRadius:0,endRadius:38))
                .frame(width:76,height:76).scaleEffect(pulse).blur(radius:7)
        }
        .onAppear {
            withAnimation(.linear(duration:2).repeatForever(autoreverses:false)) { rot=360 }
            withAnimation(.easeInOut(duration:0.8).repeatForever(autoreverses:true)) { pulse=1.3 }
        }
    }
}

struct EnhancedShieldEffect: View {
    let shieldCount:Int
    @State private var rot=0.0; @State private var innerRot=0.0
    var body: some View {
        ZStack {
            HexShape().stroke(LinearGradient(colors:[.green,.cyan,.green],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:4)
                .frame(width:138,height:138).rotationEffect(.degrees(rot))
            HexShape().stroke(LinearGradient(colors:[.cyan.opacity(0.6),.green.opacity(0.6)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:3)
                .frame(width:108,height:108).rotationEffect(.degrees(-innerRot))
            ForEach(0..<6) { i in
                Circle().fill(Color.green).frame(width:6,height:6).offset(x:58)
                    .rotationEffect(.degrees(Double(i)*60+rot*2)).shadow(color:.green,radius:4)
            }
            ZStack {
                Circle().fill(Color.green.opacity(0.3)).frame(width:48,height:48)
                Text("\(shieldCount)").font(.system(size:22,weight:.black,design:.monospaced)).foregroundColor(.white).shadow(color:.green,radius:8)
            }
        }
        .onAppear {
            withAnimation(.linear(duration:4).repeatForever(autoreverses:false)) { rot=360 }
            withAnimation(.linear(duration:3).repeatForever(autoreverses:false)) { innerRot=360 }
        }
    }
}

struct HexShape: Shape {
    func path(in rect:CGRect) -> Path {
        var p=Path(); let c=CGPoint(x:rect.midX,y:rect.midY); let r=min(rect.width,rect.height)/2
        for i in 0..<6 {
            let a=CGFloat(i) * .pi/3
            let pt=CGPoint(x:c.x+r*cos(a),y:c.y+r*sin(a))
            if i==0 { p.move(to:pt) } else { p.addLine(to:pt) }
        }
        p.closeSubpath(); return p
    }
}

struct PolishedBombView: View {
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors:[Color(white:0.3),.black],center:.topLeading,startRadius:2,endRadius:20))
                .frame(width:32,height:32).overlay(Circle().stroke(Color.white.opacity(0.2),lineWidth:1))
            Circle().fill(RadialGradient(colors:[.white,.yellow,.orange,.clear],center:.center,startRadius:0,endRadius:5))
                .frame(width:8,height:8).offset(x:10,y:-15)
        }
    }
}

struct ExplosionView: View {
    @State private var scale:CGFloat=0.1; @State private var opacity=1.0
    var body: some View {
        ZStack {
            Circle().fill(RadialGradient(colors:[.white,.yellow,.orange,.red,.clear],center:.center,startRadius:0,endRadius:40))
                .scaleEffect(scale).opacity(opacity)
            ForEach(0..<8) { i in
                Rectangle().fill(Color.orange).frame(width:4,height:14)
                    .offset(y:-18*scale).rotationEffect(.degrees(Double(i)*45)).opacity(opacity)
            }
        }.onAppear { withAnimation(.easeOut(duration:0.5)) { scale=3; opacity=0 } }
    }
}
