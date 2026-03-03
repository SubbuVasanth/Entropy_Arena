import SwiftUI
import CoreHaptics
import AVFoundation
import UIKit

enum GameTheme: String, CaseIterable {
    case supernova = "Supernova"
    case neonCity  = "Neon City"
    case ocean     = "Ocean"
    case sunset    = "Sunset"

    var bgColors: [Color] {
        switch self {
        case .supernova: return [Color(red:0.01,green:0.01,blue:0.08), Color(red:0.05,green:0,blue:0.12)]
        case .neonCity:  return [Color(red:0.02,green:0.02,blue:0.06), Color(red:0,green:0.05,blue:0.1)]
        case .ocean:     return [Color(red:0,green:0.06,blue:0.15),    Color(red:0,green:0.1,blue:0.2)]
        case .sunset:    return [Color(red:0.15,green:0.04,blue:0.02), Color(red:0.12,green:0.06,blue:0)]
        }
    }
    var nebula1: Color {
        switch self {
        case .supernova: return .purple
        case .neonCity:  return .cyan
        case .ocean:     return Color(red:0,green:0.5,blue:1)
        case .sunset:    return .orange
        }
    }
    var nebula2: Color {
        switch self {
        case .supernova: return .blue
        case .neonCity:  return .green
        case .ocean:     return .teal
        case .sunset:    return .red
        }
    }
    var accent1: Color {
        switch self {
        case .supernova: return .cyan
        case .neonCity:  return .green
        case .ocean:     return Color(red:0,green:0.8,blue:1)
        case .sunset:    return .orange
        }
    }
    var accent2: Color {
        switch self {
        case .supernova: return .purple
        case .neonCity:  return Color(red:1,green:0,blue:0.6)
        case .ocean:     return .blue
        case .sunset:    return Color(red:1,green:0.3,blue:0)
        }
    }
    var icon: String {
        switch self {
        case .supernova: return "sparkles"
        case .neonCity:  return "building.2.fill"
        case .ocean:     return "water.waves"
        case .sunset:    return "sun.max.fill"
        }
    }

    var isBuiltIn: Bool { self == .supernova }

    var storeColor: Color {
        switch self {
        case .supernova: return Color(red:1.0,green:0.6,blue:0)  
        case .neonCity:  return Color(red:0,green:0.82,blue:0.95)
        case .ocean:     return Color(red:0.5,green:0.85,blue:1)
        case .sunset:    return Color(red:0,green:0.82,blue:0.95)
        }
    }
}

struct XPLevel {
    let level: Int
    let xpRequired: Int   
    let xpForNext: Int    

    static func forTotalXP(_ xp: Int) -> XPLevel {
        var level = 1
        var threshold = 0
        while true {
            let needed = xpNeededForLevel(level + 1)
            if xp < threshold + needed { break }
            threshold += needed
            level += 1
        }
        let needed = xpNeededForLevel(level + 1)
        return XPLevel(level: level, xpRequired: threshold, xpForNext: needed)
    }

    static func xpNeededForLevel(_ level: Int) -> Int {

        return Int(Double(300) * pow(1.20, Double(level - 2)))
    }

    var progressToNext: Double {
        let current = (AppState.shared.totalXP) - xpRequired
        return min(1.0, max(0, Double(current) / Double(xpForNext)))
    }
}

struct AchievementLevel: Identifiable {
    let id = UUID()
    let requirement: Int
    let coinReward: Int
    let levelName: String
    let color: String

    var displayColor: Color {
        switch color {
        case "bronze": return Color(red:0.8,green:0.5,blue:0.2)
        case "silver": return Color(red:0.75,green:0.75,blue:0.75)
        case "gold":   return Color(red:1,green:0.84,blue:0)
        default:       return .gray
        }
    }
}

struct DashboardAchievement: Identifiable {
    let id: String
    let title: String
    let icon: String
    let category: String
    var levels: [AchievementLevel]
    var currentProgress: Int = 0
    var claimedLevels: [Int] = []

    var currentLevel: Int {
        levels.enumerated().reduce(0) { acc, pair in
            currentProgress >= pair.element.requirement ? pair.offset + 1 : acc
        }
    }
    var nextLevel: AchievementLevel? {
        currentLevel < levels.count ? levels[currentLevel] : nil
    }
    var isMaxLevel: Bool { currentLevel >= levels.count }
    var progressToNext: Double {
        guard let next = nextLevel else { return 1.0 }
        let prev  = currentLevel > 0 ? levels[currentLevel-1].requirement : 0
        let range = next.requirement - prev
        let prog  = currentProgress - prev
        return min(1.0, max(0, Double(prog) / Double(range)))
    }
    var claimableLevelIndices: [Int] {
        (0..<currentLevel).filter { !claimedLevels.contains($0) }
    }
}

enum StoreCategory: String, CaseIterable {
    case avatars  = "Avatars"
    case themes   = "Themes"
    case powerups = "Power-ups"  
    case boosters = "Boosters"   
}

struct StoreItem: Identifiable {
    let id = UUID()
    let name: String
    let description: String
    let icon: String
    let price: Int
    let category: StoreCategory
    var isConsumable: Bool = false  
}

class AppState: ObservableObject {
    static let shared = AppState()

    @AppStorage("playerName")          var playerName: String = "Player"
    @AppStorage("avatar")              var avatar: String = "person.fill"  
    @AppStorage("highScore")           var highScore: Int = 0
    @AppStorage("totalCoinsCollected") var totalCoinsCollected: Int = 5000
    @AppStorage("totalXP")             var totalXP: Int = 0
    @AppStorage("totalGamesPlayed")    var totalGamesPlayed: Int = 0
    @AppStorage("hapticsEnabled")      var hapticsEnabled: Bool = true
    @AppStorage("soundEnabled")        var soundEnabled: Bool = true
    @AppStorage("selectedThemeRaw")    var selectedThemeRaw: String = GameTheme.supernova.rawValue
    @AppStorage("claimedAchievements") var claimedAchievementsRaw: String = ""
    @AppStorage("ownedPowerupsRaw")    var ownedPowerupsRaw: String = ""   
    @AppStorage("ownedBoostersRaw")    var ownedBoostersRaw: String = ""   
    @AppStorage("purchasedItemsRaw")   var purchasedItemsRaw: String = ""
    @AppStorage("hasSeenTutorial")     var hasSeenTutorial: Bool = false
    @AppStorage("lifeGems")            var lifeGems: Int = 3               
    @AppStorage("totalGemsUsed")    var totalGemsUsed:Int=0
    @AppStorage("totalNearMisses")  var totalNearMisses:Int=0
    @AppStorage("highestCombo")     var highestCombo:Int=0

    var selectedTheme: GameTheme {
        get { GameTheme(rawValue: selectedThemeRaw) ?? .supernova }
        set { selectedThemeRaw = newValue.rawValue }
    }

    var xpLevel: XPLevel { XPLevel.forTotalXP(totalXP) }
    var level: Int { xpLevel.level }

    @Published var achievements: [DashboardAchievement] = []
    @Published var pendingAchievementToast:String?=nil

    init() { setupAchievements(); loadClaimedAchievements() }

    func setupAchievements() {
        achievements = [
            DA("score_master",   "Score Master",   "star.fill",          "Score",         [(1500,20),(3000,50),(4500,100)]),
            DA("combo_king",     "Combo King",     "flame.fill",         "Highest Combo", [(40,20),(60,50),(100,100)]),
            DA("survivor",       "Survivor",       "shield.fill",        "Seconds",       [(120,20),(180,50),(240,100)]),
            DA("sharpshooter",   "Sharpshooter",   "scope",              "Near Misses",   [(30,20),(100,50),(250,100)]),
            DA("gem_hoarder",    "Gem Hoarder",    "hexagon.fill",       "Gems Used",     [(5,20),(15,50),(40,100)]),
            DA("veteran",        "Veteran",        "gamecontroller.fill","Games Played",  [(15,20),(50,50),(150,100)])
        ]
    }

    private func DA(_ id:String,_ title:String,_ icon:String,_ cat:String,_ lvls:[(Int,Int)]) -> DashboardAchievement {
        let colors = ["bronze","silver","gold"]; let names = ["Bronze","Silver","Gold"]
        let levels = lvls.enumerated().map { i,l in AchievementLevel(requirement:l.0,coinReward:l.1,levelName:names[i],color:colors[i]) }
        return DashboardAchievement(id:id,title:title,icon:icon,category:cat,levels:levels)
    }

    private func loadClaimedAchievements() {
        let claimed = claimedAchievementsRaw.split(separator:",").map(String.init)
        for i in achievements.indices {
            achievements[i].claimedLevels = claimed.compactMap { token -> Int? in
                let parts = token.split(separator:":").map(String.init)
                guard parts.count==2, parts[0]==achievements[i].id else { return nil }
                return Int(parts[1])
            }
        }
    }

    func updateAchievementProgress(_ id:String,progress:Int) {
        if let i=achievements.firstIndex(where:{$0.id==id}) {
            let before=achievements[i].currentLevel
            achievements[i].currentProgress=max(achievements[i].currentProgress,progress)
            let after=achievements[i].currentLevel
            if after>before {
                let lvName=achievements[i].levels[after-1].levelName
                pendingAchievementToast="🏆 \(achievements[i].title) — \(lvName)!"

                DispatchQueue.main.asyncAfter(deadline:.now()+0.1) { self.pendingAchievementToast=nil }
            }
        }
    }

    func claimAchievementLevel(_ id:String, levelIndex:Int) -> Int {
        guard let i = achievements.firstIndex(where:{$0.id==id}) else { return 0 }
        guard !achievements[i].claimedLevels.contains(levelIndex) else { return 0 }
        let reward = achievements[i].levels[levelIndex].coinReward
        achievements[i].claimedLevels.append(levelIndex)
        totalCoinsCollected += reward
        saveClaimedAchievements()
        return reward
    }

    private func saveClaimedAchievements() {
        let tokens = achievements.flatMap { a in a.claimedLevels.map { "\(a.id):\($0)" } }
        claimedAchievementsRaw = tokens.joined(separator:",")
    }

    var ownedPowerups: [String] {
        get { ownedPowerupsRaw.isEmpty ? [] : ownedPowerupsRaw.split(separator:",").map(String.init) }
        set { ownedPowerupsRaw = newValue.joined(separator:",") }
    }

    func addPowerup(_ name:String) {
        var p = ownedPowerups
        if p.count < 3 { p.append(name); ownedPowerups = p }
    }

    func consumePowerup(_ name:String) -> Bool {
        var p = ownedPowerups
        if let idx = p.firstIndex(of:name) { p.remove(at:idx); ownedPowerups = p; return true }
        return false
    }

    var ownedBoosters: [String] {
        get { ownedBoostersRaw.isEmpty ? [] : ownedBoostersRaw.split(separator:",").map(String.init) }
        set { ownedBoostersRaw = newValue.joined(separator:",") }
    }

    func addBooster(_ name:String) {
        var b = ownedBoosters
        if b.count < 3 { b.append(name); ownedBoosters = b }
    }

    func consumeBooster(_ name:String) -> Bool {
        var b = ownedBoosters
        if let idx = b.firstIndex(of:name) { b.remove(at:idx); ownedBoosters = b; return true }
        return false
    }

    var purchasedItems: [String] {
        get { purchasedItemsRaw.isEmpty ? [] : purchasedItemsRaw.split(separator:",").map(String.init) }
        set { purchasedItemsRaw = newValue.joined(separator:",") }
    }

    func isThemeUnlocked(_ theme: GameTheme) -> Bool {
        theme.isBuiltIn || purchasedItems.contains(theme.rawValue + " Theme")
    }

    var unlockedAvatarIcons: [String] {
        let avatarMap: [String:String] = [
            "Avatar 1":"figure.wave","Avatar 2":"person.fill.checkmark",
            "Avatar 3":"person.crop.circle.fill.badge.plus","Avatar 4":"theatermasks.fill","Avatar 5":"person.2.fill"
        ]
        return purchasedItems.compactMap { avatarMap[$0] }
    }

    func recordGame(score:Int,coins:Int,maxCombo:Int,timePlayed:Double,nearMisses:Int,gemsUsed:Int) {
        totalCoinsCollected+=coins; totalXP+=score; totalGamesPlayed+=1
        if score>highScore { highScore=score }
        totalNearMisses+=nearMisses; totalGemsUsed+=gemsUsed
        highestCombo=max(highestCombo,maxCombo)
        updateAchievementProgress("score_master",  progress:highScore)
        updateAchievementProgress("combo_king",     progress:highestCombo)
        updateAchievementProgress("survivor",       progress:Int(timePlayed))
        updateAchievementProgress("sharpshooter",   progress:totalNearMisses)
        updateAchievementProgress("gem_hoarder",    progress:totalGemsUsed)
        updateAchievementProgress("veteran",        progress:totalGamesPlayed)
    }
}

class HapticManager {
    static let shared = HapticManager()

    private let lightGen = UIImpactFeedbackGenerator(style: .light)
    private let mediumGen = UIImpactFeedbackGenerator(style: .medium)
    private let heavyGen = UIImpactFeedbackGenerator(style: .heavy)
    private let notifGen = UINotificationFeedbackGenerator()

    func prepare() {
        lightGen.prepare()
        mediumGen.prepare()
        heavyGen.prepare()
        notifGen.prepare()
    }

    func impact(_ style:UIImpactFeedbackGenerator.FeedbackStyle) {
        switch style {
        case .light: lightGen.impactOccurred()
        case .medium: mediumGen.impactOccurred()
        case .heavy: heavyGen.impactOccurred()
        default: UIImpactFeedbackGenerator(style: style).impactOccurred()
        }
    }

    func notification(_ type:UINotificationFeedbackGenerator.FeedbackType) {
        notifGen.notificationOccurred(type)
    }
}

class SoundManager {
    static let shared = SoundManager()

    private var players: [String: AVAudioPlayer] = [:]

    private let soundFiles: [String: String] = [
        "coin"        : "coin",
        "rulebreaker" : "rulebreaker",
        "shield"      : "shield",
        "gem"         : "gem",
        "gameover"    : "gameover",
        "explosion"   : "gameover",   
        "highscore"   : "gameover",   
        "powerup"     : "gem",        
    ]

    private let extensions = ["mp3", "wav", "caf", "m4a"]

    init() {

        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .default, options: [])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("SoundManager: AVAudioSession setup failed — \(error)")
        }

        preload()
    }

    private func preload() {
        for (key, filename) in soundFiles {

            if let asset = NSDataAsset(name: filename) {
                do {
                    let player = try AVAudioPlayer(data: asset.data)
                    player.prepareToPlay()
                    players[key] = player
                    continue
                } catch {
                    print("SoundManager: could not load asset '\(filename)' — \(error)")
                }
            }

            if let url = bundleURL(for: filename) {
                do {
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.prepareToPlay()
                    players[key] = player
                } catch {
                    print("SoundManager: could not load '\(filename)' — \(error)")
                }
            } else {
                print("SoundManager: '\(filename)' not found in bundle or Assets")
            }
        }
    }

    func play(_ key: String) {
        DispatchQueue.main.async { [weak self] in
            guard let self, let player = self.players[key] else { return }
            if player.isPlaying { player.currentTime = 0 }   
            player.play()
        }
    }

    private func bundleURL(for filename: String) -> URL? {
        for ext in extensions {
            if let url = Bundle.main.url(forResource: filename, withExtension: ext) {
                return url
            }
        }
        return nil
    }
}

struct ThemedBackground: View {
    let theme: GameTheme
    @State private var pulse = false
    var body: some View {
        ZStack {
            LinearGradient(colors:theme.bgColors, startPoint:.top, endPoint:.bottom).ignoresSafeArea()
            RadialGradient(colors:[theme.nebula1.opacity(0.35),theme.nebula2.opacity(0.15),.clear],
                           center:.center, startRadius:10, endRadius:600)
            .scaleEffect(pulse ? 1.3 : 1.0)
            .onAppear { withAnimation(.easeInOut(duration:6).repeatForever(autoreverses:true)) { pulse=true } }
            ForEach(0..<35, id:\.self) { _ in BgStar(theme:theme) }
        }
    }
}

private struct BgStar: View {
    let theme: GameTheme
    @State private var opacity = Double.random(in:0.1...0.6)
    let pos = CGPoint(x:CGFloat.random(in:0...500), y:CGFloat.random(in:0...1000))
    var body: some View {
        Circle().fill(Color.white).frame(width:2).position(pos).opacity(opacity)
            .onAppear { withAnimation(.easeInOut(duration:Double.random(in:1...4)).repeatForever(autoreverses:true)) { opacity=0.9 } }
    }
}
