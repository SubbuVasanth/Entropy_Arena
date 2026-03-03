import SwiftUI

private let storeAccent: Color = Color(red: 0, green: 0.82, blue: 0.95)

extension UIDevice {
    static var isIPad: Bool {
        UIDevice.current.userInterfaceIdiom == .pad
    }
}

private struct FloatingOrb: View {
    let size: CGFloat
    let color: Color
    let xOffset: CGFloat
    let yOffset: CGFloat
    let duration: Double
    @State private var animate = false

    var body: some View {
        Ellipse()
            .fill(color.opacity(0.13))
            .frame(width: size, height: size * 0.7)
            .blur(radius: size * 0.35)
            .offset(x: xOffset + (animate ? 28 : -28),
                    y: yOffset + (animate ? -18 : 18))
            .animation(.easeInOut(duration: duration).repeatForever(autoreverses: true), value: animate)
            .onAppear { animate = true }
    }
}

private struct FloatingShape: View {
    enum Kind { case triangle, diamond, hexagon, plus }
    let kind: Kind
    let size: CGFloat
    let color: Color
    let x: CGFloat
    let y: CGFloat
    let rotDuration: Double
    let floatDuration: Double
    let delay: Double
    @State private var rot: Double = 0
    @State private var floatOffset: CGFloat = 0
    @State private var opacity: Double = 0

    var body: some View {
        Group {
            switch kind {
            case .triangle:
                TriangleShape()
                    .stroke(color.opacity(0.55), lineWidth: 1.5)
                    .frame(width: size, height: size)
            case .diamond:
                Rectangle()
                    .stroke(color.opacity(0.5), lineWidth: 1.5)
                    .frame(width: size * 0.7, height: size * 0.7)
                    .rotationEffect(.degrees(45))
            case .hexagon:
                HexOutline()
                    .stroke(color.opacity(0.5), lineWidth: 1.5)
                    .frame(width: size, height: size)
            case .plus:
                PlusShape()
                    .stroke(color.opacity(0.55), lineWidth: 2)
                    .frame(width: size, height: size)
            }
        }
        .rotationEffect(.degrees(rot))
        .offset(x: x, y: y + floatOffset)
        .opacity(opacity)
        .onAppear {
            withAnimation(.linear(duration: rotDuration).repeatForever(autoreverses: false).delay(delay)) {
                rot = 360
            }
            withAnimation(.easeInOut(duration: floatDuration).repeatForever(autoreverses: true).delay(delay)) {
                floatOffset = CGFloat.random(in: -22...22)
            }
            withAnimation(.easeIn(duration: 1.2).delay(delay)) {
                opacity = 1
            }
        }
    }
}

private struct HexOutline: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        for i in 0..<6 {
            let a = CGFloat(i) * .pi / 3 - .pi / 6
            let pt = CGPoint(x: c.x + r * cos(a), y: c.y + r * sin(a))
            if i == 0 { p.move(to: pt) } else { p.addLine(to: pt) }
        }
        p.closeSubpath()
        return p
    }
}
private struct PlusShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let t: CGFloat = rect.width * 0.28
        p.move(to: CGPoint(x: rect.midX - t, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX + t, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.midX + t, y: rect.midY - t))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY - t))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY + t))
        p.addLine(to: CGPoint(x: rect.midX + t, y: rect.midY + t))
        p.addLine(to: CGPoint(x: rect.midX + t, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX - t, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.midX - t, y: rect.midY + t))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY + t))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY - t))
        p.addLine(to: CGPoint(x: rect.midX - t, y: rect.midY - t))
        p.closeSubpath()
        return p
    }
}

private struct DashboardBackgroundShapes: View {
    @EnvironmentObject var appState: AppState
    let isIPad: Bool

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            let s: CGFloat = isIPad ? 1.0 : 0.55

            ZStack {

                FloatingOrb(size: 340 * s, color: appState.selectedTheme.accent1,
                            xOffset: -w * 0.28, yOffset: -h * 0.1, duration: 7)
                FloatingOrb(size: 280 * s, color: appState.selectedTheme.accent2,
                            xOffset: w * 0.25, yOffset: h * 0.18, duration: 9)
                FloatingOrb(size: 200 * s, color: .purple,
                            xOffset: w * 0.1, yOffset: -h * 0.25, duration: 11)

                FloatingShape(kind:.hexagon,  size:52*s, color:appState.selectedTheme.accent1,
                              x:-w*0.33, y:-h*0.3,  rotDuration:22, floatDuration:5.5, delay:0.2)
                FloatingShape(kind:.diamond,  size:36*s, color:appState.selectedTheme.accent2,
                              x: w*0.35, y:-h*0.38, rotDuration:18, floatDuration:6.2, delay:0.6)
                FloatingShape(kind:.triangle, size:44*s, color:.purple.opacity(0.8),
                              x:-w*0.38, y: h*0.22, rotDuration:28, floatDuration:7.0, delay:0.3)
                FloatingShape(kind:.plus,     size:28*s, color:appState.selectedTheme.accent1,
                              x: w*0.38, y: h*0.28, rotDuration:14, floatDuration:4.8, delay:1.0)
                FloatingShape(kind:.hexagon,  size:30*s, color:.cyan.opacity(0.7),
                              x:-w*0.15, y: h*0.35, rotDuration:20, floatDuration:5.9, delay:0.8)
                FloatingShape(kind:.diamond,  size:48*s, color:appState.selectedTheme.accent2,
                              x: w*0.42, y:-h*0.18, rotDuration:25, floatDuration:6.6, delay:0.4)
                FloatingShape(kind:.triangle, size:32*s, color:appState.selectedTheme.accent1,
                              x:-w*0.42, y:-h*0.08, rotDuration:16, floatDuration:8.0, delay:1.3)
                FloatingShape(kind:.plus,     size:22*s, color:.purple.opacity(0.7),
                              x: w*0.15, y:-h*0.42, rotDuration:12, floatDuration:4.2, delay:0.9)
                FloatingShape(kind:.hexagon,  size:40*s, color:appState.selectedTheme.accent2,
                              x: w*0.44, y: h*0.06, rotDuration:30, floatDuration:7.5, delay:0.1)
                FloatingShape(kind:.diamond,  size:26*s, color:.cyan.opacity(0.6),
                              x:-w*0.44, y: h*0.1,  rotDuration:19, floatDuration:5.1, delay:1.6)

                if isIPad {
                    FloatingShape(kind:.triangle, size:20, color:appState.selectedTheme.accent1,
                                  x: w*0.08, y: h*0.42, rotDuration:15, floatDuration:6.8, delay:2.0)
                    FloatingShape(kind:.plus,     size:34, color:appState.selectedTheme.accent2,
                                  x:-w*0.22, y:-h*0.42, rotDuration:21, floatDuration:5.4, delay:0.7)
                }
            }
            .frame(width: w, height: h)
        }
        .ignoresSafeArea()
    }
}

struct DashboardView: View {
    @EnvironmentObject var appState: AppState
    @State private var showProfile = false

    var body: some View {
        let isIPad = UIDevice.isIPad

        GeometryReader { geo in
            ZStack {
                ThemedBackground(theme: appState.selectedTheme)
                    .blur(radius: showProfile ? 8 : 0)

                DashboardBackgroundShapes(isIPad: isIPad)
                    .environmentObject(appState)
                    .blur(radius: showProfile ? 8 : 0)
                    .allowsHitTesting(false)

                VStack(spacing: 0) {

                    ZStack {
                        HStack {
                            Button { withAnimation(.spring()) { showProfile = true } } label: {
                                ProfileBadge(isIPad: isIPad)
                            }
                            Spacer()
                        }
                        HStack {
                            Spacer()
                            HStack(spacing: isIPad ? 16 : 10) {

                                HStack(spacing: isIPad ? 8 : 5) {
                                    Image(systemName:"bitcoinsign.circle.fill")
                                        .foregroundColor(.yellow)
                                        .font(.system(size: isIPad ? 26 : 18))
                                    Text("\(appState.totalCoinsCollected)")
                                        .font(.system(size: isIPad ? 22 : 15, weight:.bold, design:.monospaced))
                                        .foregroundColor(.white)
                                }
                                .padding(.horizontal, isIPad ? 20 : 12)
                                .padding(.vertical, isIPad ? 13 : 7)
                                .background(Capsule().fill(Color.black.opacity(0.45)))
                                .overlay(Capsule().stroke(Color.yellow.opacity(0.5), lineWidth: isIPad ? 2 : 1))

                                if isIPad {
                                    HStack(spacing: 8) {
                                        Image(systemName:"hexagon.fill")
                                            .foregroundColor(.cyan)
                                            .font(.system(size: 20))
                                        Text("×\(appState.lifeGems)")
                                            .font(.system(size: 20, weight:.bold, design:.monospaced))
                                            .foregroundColor(.white)
                                    }
                                    .padding(.horizontal, 18)
                                    .padding(.vertical, 13)
                                    .background(Capsule().fill(Color.black.opacity(0.45)))
                                    .overlay(Capsule().stroke(Color.cyan.opacity(0.4), lineWidth: 2))
                                }

                                NavigationLink(destination: DashboardSettingsView()) {
                                    Image(systemName:"gearshape.fill")
                                        .foregroundColor(.white.opacity(0.7))
                                        .font(.system(size: isIPad ? 28 : 20))
                                        .padding(isIPad ? 15 : 8)
                                        .background(Circle().fill(Color.black.opacity(0.4)))
                                }
                            }
                        }
                    }
                    .padding(.horizontal, isIPad ? 36 : 18)
                    .frame(height: isIPad ? 100 : 60)
                    .padding(.top, isIPad ? 56 : 60)

                    if !isIPad {
                        HStack {
                            Spacer()
                            HStack(spacing: 4) {
                                ForEach(0..<3, id:\.self) { i in
                                    Image(systemName: i < appState.lifeGems ? "hexagon.fill" : "hexagon")
                                        .foregroundColor(i < appState.lifeGems ? .cyan : .white.opacity(0.25))
                                        .font(.system(size: 14))
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(Capsule().fill(Color.black.opacity(0.35)))
                            .overlay(Capsule().stroke(Color.cyan.opacity(0.35), lineWidth: 1))
                        }
                        .padding(.horizontal, 18)
                        .padding(.top, 6)
                    }

                    Spacer()

                    VStack(spacing:-4) {
                        FlickeringTitleRow(text:"ENTROPY", color:appState.selectedTheme.accent1, isIPad: isIPad)
                        FlickeringTitleRow(text:"ARENA",   color:appState.selectedTheme.accent2, flickerLast:true, isIPad: isIPad)
                    }

                    Spacer()

                    VStack(spacing: isIPad ? 20 : 16) {
                        NavigationLink(destination: GameView().environmentObject(appState)) {
                            iPadMenuButton(title:"PLAY GAME", subtitle:"RULES WILL CHANGE",
                                           color:appState.selectedTheme.accent1, isIPad:isIPad,
                                           icon:"gamecontroller.fill")
                        }
                        NavigationLink(destination: AchievementsView().environmentObject(appState)) {
                            iPadMenuButton(title:"ACHIEVEMENTS", subtitle:"TRACK YOUR PROGRESS",
                                           color:.orange, isIPad:isIPad,
                                           icon:"trophy.fill")
                        }
                        NavigationLink(destination: EntropyStoreView().environmentObject(appState)) {
                            iPadMenuButton(title:"STORE", subtitle:"GEAR UP",
                                           color:appState.selectedTheme.storeColor, isIPad:isIPad,
                                           icon:"bag.fill")
                        }
                    }
                    .padding(.horizontal, isIPad ? 80 : 50)
                    .padding(.bottom, geo.size.height * 0.06 + 25)
                }
                .blur(radius: showProfile ? 10 : 0)
                .allowsHitTesting(!showProfile)

                if showProfile {
                    ProfilePopupView(isPresented: $showProfile)
                        .environmentObject(appState)
                        .transition(.opacity.combined(with:.scale(scale:0.92)))
                        .zIndex(100)
                }
            }
        }
        .ignoresSafeArea()
    }
}

private struct iPadMenuButton: View {
    let title: String
    let subtitle: String
    let color: Color
    let isIPad: Bool
    let icon: String
    @State private var flow: CGFloat = -1
    @State private var pulse: Bool = false

    var body: some View {
        if isIPad {
            ZStack {
                RoundedRectangle(cornerRadius: 20)
                    .fill(color.opacity(0.08))
                RoundedRectangle(cornerRadius: 20)
                    .stroke(
                        LinearGradient(colors: [color, color.opacity(0.4), color.opacity(0.7)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 2.5
                    )
                    .shadow(color: color.opacity(0.5), radius: pulse ? 14 : 7)

                GeometryReader { g in
                    Rectangle()
                        .fill(LinearGradient(colors: [.clear, .white.opacity(0.18), .clear],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: g.size.width * 0.38)
                        .offset(x: flow * g.size.width)
                        .onAppear {
                            withAnimation(.linear(duration: 3).repeatForever(autoreverses: false)) {
                                flow = 1.5
                            }
                        }
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))

                HStack(spacing: 20) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12)
                            .fill(color.opacity(0.18))
                            .frame(width: 52, height: 52)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(color.opacity(0.5), lineWidth: 1.5)
                            )
                        Image(systemName: icon)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(color)
                            .shadow(color: color, radius: 6)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(title)
                            .font(.system(size: 22, weight: .black, design: .monospaced))
                            .foregroundColor(.white)
                        Text(subtitle)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(.white.opacity(0.5))
                    }

                    Spacer()

                    Image(systemName: "chevron.right")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(color.opacity(0.7))
                        .padding(.trailing, 8)
                }
                .padding(.horizontal, 20)
            }
            .frame(height: 82)
            .onAppear {
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            }
        } else {
            FlowingMenuButton(title: title, subtitle: subtitle, color: color, icon: icon)
        }
    }
}

private struct ProfileBadge: View {
    @EnvironmentObject var appState: AppState
    let isIPad: Bool

    var body: some View {
        HStack(spacing: isIPad ? 14 : 8) {
            ZStack {
                Circle()
                    .fill(appState.selectedTheme.accent1.opacity(0.2))
                    .frame(width: isIPad ? 56 : 36, height: isIPad ? 56 : 36)
                    .overlay(
                        Circle()
                            .stroke(appState.selectedTheme.accent1.opacity(0.6),
                                    lineWidth: isIPad ? 2 : 1.5)
                    )

                if AvatarPickerView.avatarMap.values.contains(appState.avatar) {
                    Image(appState.avatar)
                        .resizable()
                        .scaledToFill()
                        .frame(width: isIPad ? 52 : 32, height: isIPad ? 52 : 32)
                        .clipShape(Circle())
                } else {
                    Image(systemName: appState.avatar.isEmpty ? "person.fill" : appState.avatar)
                        .font(.system(size: isIPad ? 30 : 20))
                        .foregroundColor(appState.selectedTheme.accent1)
                }
            }
            VStack(alignment: .leading, spacing: isIPad ? 3 : 1) {
                Text(appState.playerName)
                    .font(.system(size: isIPad ? 20 : 12, weight: .bold))
                    .foregroundColor(.white)
                Text("LVL \(appState.level)")
                    .font(.system(size: isIPad ? 13 : 8))
                    .foregroundColor(.white.opacity(0.5))
            }
        }
        .padding(.horizontal, isIPad ? 20 : 12)
        .padding(.vertical, isIPad ? 12 : 7)
        .background(Capsule().fill(Color.black.opacity(0.45)))
        .overlay(Capsule().stroke(appState.selectedTheme.accent1.opacity(0.5),
                                  lineWidth: isIPad ? 2 : 1))
    }
}

struct ProfilePopupView: View {
    @Binding var isPresented: Bool
    @EnvironmentObject var appState: AppState
    @State private var showAvatarPicker = false

    var xpInfo: XPLevel { appState.xpLevel }

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
                .onTapGesture { withAnimation(.spring()) { isPresented=false } }

            ScrollView {
                VStack(spacing:20) {
                    HStack {
                        Text("PROFILE").font(.system(size:13,weight:.black,design:.monospaced))
                            .foregroundColor(appState.selectedTheme.accent1).shadow(color:appState.selectedTheme.accent1,radius:5)
                        Spacer()
                        Button { withAnimation(.spring()) { isPresented=false } } label: {
                            Image(systemName:"xmark.circle.fill").foregroundColor(appState.selectedTheme.accent1).font(.system(size:22))
                        }
                    }

                    Button { showAvatarPicker = true } label: {
                        ZStack {
                            Circle().stroke(LinearGradient(colors:[appState.selectedTheme.accent1,appState.selectedTheme.accent2],
                                                           startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:3)
                            .frame(width:90,height:90).shadow(color:appState.selectedTheme.accent1,radius:10)
                            Circle().fill(Color.black.opacity(0.8)).frame(width:80,height:80)
                            if AvatarPickerView.avatarMap.values.contains(appState.avatar) {
                                Image(appState.avatar)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width:76, height:76)
                                    .clipShape(Circle())
                            } else {
                                Image(systemName: appState.avatar.isEmpty ? "person.fill" : appState.avatar)
                                    .font(.system(size:35))
                                    .foregroundColor(appState.selectedTheme.accent1)
                            }
                        }
                    }

                    VStack(spacing:4) {
                        TextField("NAME", text:Binding(
                            get: { appState.playerName },
                            set: { appState.playerName=String($0.prefix(15)) }
                        ))
                        .font(.system(size:16,weight:.bold,design:.monospaced))
                        .multilineTextAlignment(.center).foregroundColor(.white)
                        .padding(.vertical,10).padding(.horizontal,16)
                        .background(Color.black.opacity(0.6))
                        .overlay(RoundedRectangle(cornerRadius:12)
                            .stroke(LinearGradient(colors:[appState.selectedTheme.accent1,appState.selectedTheme.accent2],
                                                   startPoint:.leading,endPoint:.trailing),lineWidth:2))
                        .cornerRadius(12)

                        Text("\(appState.playerName.count)/15")
                            .font(.system(size:9,design:.monospaced))
                            .foregroundColor(.white.opacity(0.35))
                            .frame(maxWidth:.infinity,alignment:.trailing)
                    }

                    VStack(spacing:8) {
                        HStack {
                            Text("LEVEL \(xpInfo.level)").font(.system(size:16,weight:.black,design:.monospaced)).foregroundColor(appState.selectedTheme.accent1).shadow(color:appState.selectedTheme.accent1,radius:6)
                            Spacer()
                            Text("\(appState.totalXP - xpInfo.xpRequired) / \(xpInfo.xpForNext) XP")
                                .font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.5))
                        }
                        GeometryReader { g in
                            ZStack(alignment:.leading) {
                                Capsule().fill(Color.white.opacity(0.12)).frame(height:10)
                                Capsule().fill(LinearGradient(colors:[appState.selectedTheme.accent1,appState.selectedTheme.accent2],
                                                              startPoint:.leading,endPoint:.trailing))
                                .frame(width:g.size.width * xpInfo.progressToNext, height:10)
                                .shadow(color:appState.selectedTheme.accent1,radius:4)
                            }
                        }.frame(height:10)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius:14).fill(Color.black.opacity(0.55))
                        .overlay(RoundedRectangle(cornerRadius:14).stroke(appState.selectedTheme.accent1.opacity(0.4),lineWidth:1.5)))

                    HStack(spacing:10) {
                        profileStat("BEST",   "\(appState.highScore)",         .yellow)
                    }

                    VStack(alignment:.leading,spacing:8) {
                        Text("THEME").font(.system(size:10,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.45))
                        ScrollView(.horizontal,showsIndicators:false) {
                            HStack(spacing:10) {
                                ForEach(GameTheme.allCases,id:\.self) { t in themeChip(t) }
                            }
                        }
                    }
                }
                .padding(24)
            }
            .frame(width:340, height:min(620, UIScreen.main.bounds.height * 0.85))
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius:28,style:.continuous)
                        .fill(LinearGradient(colors:[Color(red:0.05,green:0.05,blue:0.15),Color(red:0.02,green:0.02,blue:0.08)],
                                             startPoint:.topLeading,endPoint:.bottomTrailing)).opacity(0.97)
                    RoundedRectangle(cornerRadius:28,style:.continuous)
                        .stroke(LinearGradient(colors:[appState.selectedTheme.accent1,appState.selectedTheme.accent2],
                                               startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:2)
                        .shadow(color:appState.selectedTheme.accent1,radius:8)
                }
            )
            .shadow(color:.black.opacity(0.5),radius:30,x:0,y:20)
        }
        .sheet(isPresented:$showAvatarPicker) { AvatarPickerView().environmentObject(appState) }
    }

    func profileStat(_ label:String,_ val:String,_ color:Color) -> some View {
        VStack(spacing:5) {
            Text(val).font(.system(size:17,weight:.black,design:.monospaced)).foregroundColor(color).shadow(color:color,radius:5)
            Text(label).font(.system(size:8,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.45))
        }
        .frame(maxWidth:.infinity).padding(.vertical,12)
        .background(RoundedRectangle(cornerRadius:12).fill(Color.black.opacity(0.55))
            .overlay(RoundedRectangle(cornerRadius:12).stroke(color.opacity(0.4),lineWidth:1.5)))
    }

    func themeChip(_ t:GameTheme) -> some View {
        let unlocked = appState.isThemeUnlocked(t)
        let selected = appState.selectedTheme == t
        return Button {
            guard unlocked else { return }
            withAnimation { appState.selectedTheme = t }
        } label: {
            HStack(spacing:5) {
                Image(systemName: unlocked ? t.icon : "lock.fill").font(.system(size:12))
                    .foregroundColor(selected ? .black : (unlocked ? t.accent1 : .white.opacity(0.3)))
                Text(t.rawValue).font(.system(size:11,weight:.bold,design:.monospaced))
                    .foregroundColor(selected ? .black : (unlocked ? .white : .white.opacity(0.3)))
            }
            .padding(.horizontal,12).padding(.vertical,7)
            .background(Capsule().fill(selected ? t.accent1 : Color.white.opacity(unlocked ? 0.08 : 0.04)))
            .overlay(Capsule().stroke(unlocked ? t.accent1.opacity(selected ? 0 : 0.5) : Color.white.opacity(0.1),lineWidth:1))
        }
    }
}

struct AvatarPickerView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss

    static let avatarMap: [String:String] = [
        "Cyber Sentinel" : "Cyber_Sentinel",
        "Dark Overlord"  : "Dark_Overlord",
        "Frost Sniper"   : "Frost_Sniper",
        "Neon Blaze"     : "Neon_Blaze",
        "Neon Punk"      : "Neon_Punk",
        "Pixel Rebel"    : "Pixel_Rebel",
        "Shadow Agent"   : "Shadow_Agent",
        "Punk Valkyrie"  : "Punk_Valkyrie",
        "Void Assassin"  : "Void_Assassin"
    ]

    static let defaultAvatarSymbol = "person.fill"

    var availableAvatars: [String] {
        appState.purchasedItems.compactMap { Self.avatarMap[$0] }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red:0.02,green:0.02,blue:0.08).ignoresSafeArea()
                if availableAvatars.isEmpty {
                    VStack(spacing:16) {
                        Image(systemName:"bag.fill").font(.system(size:48)).foregroundColor(.white.opacity(0.3))
                        Text("No avatars purchased yet").font(.system(size:14,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.4))
                        Text("Visit the Store → Avatars").font(.system(size:11)).foregroundColor(.white.opacity(0.25))
                    }
                } else {
                    LazyVGrid(columns:[GridItem(.adaptive(minimum:90))],spacing:16) {
                        ForEach(availableAvatars, id:\.self) { filename in
                            Button { appState.avatar = filename; dismiss() } label: {
                                ZStack {
                                    Circle()
                                        .fill(appState.avatar == filename
                                              ? appState.selectedTheme.accent1.opacity(0.25)
                                              : Color.white.opacity(0.07))
                                        .frame(width:84, height:84)
                                        .overlay(Circle().stroke(
                                            appState.avatar == filename
                                                ? appState.selectedTheme.accent1
                                                : Color.white.opacity(0.15),
                                            lineWidth:2.5))
                                    Image(filename)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width:78, height:78)
                                        .clipShape(Circle())
                                }
                                .shadow(color: appState.avatar == filename
                                        ? appState.selectedTheme.accent1.opacity(0.6) : .clear,
                                        radius:10)
                            }
                        }
                    }.padding(20)
                }
            }
            .navigationTitle("Select Avatar").navigationBarTitleDisplayMode(.inline)
        }
    }
}

struct AchievementsView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var claimFlash:String? = nil

    var body: some View {
        ZStack {
            ThemedBackground(theme:appState.selectedTheme).ignoresSafeArea()
            ScrollView {
                VStack(spacing:20) {
                    customHeader
                    HStack(spacing:12) {
                        miniStat("COMBO",  "\(appState.highestCombo)",        "flame.fill",            .orange)
                        miniStat("GAMES",  "\(appState.totalGamesPlayed)",    "gamecontroller.fill",   appState.selectedTheme.accent1)
                        miniStat("COINS",  "\(appState.totalCoinsCollected)", "bitcoinsign.circle.fill",.green)
                    }.padding(.top,8)
                    ForEach($appState.achievements) { $ach in
                        AchievementCard(achievement:$ach, theme:appState.selectedTheme) { idx in
                            let r=appState.claimAchievementLevel(ach.id,levelIndex:idx)
                            claimFlash="+\(r) coins!"; DispatchQueue.main.asyncAfter(deadline:.now()+2){ claimFlash=nil }
                        }
                    }
                    Spacer(minLength:60)
                }.padding(.horizontal,22)
            }
            if let msg=claimFlash {
                VStack { Spacer()
                    Text(msg).font(.system(size:18,weight:.black,design:.monospaced)).foregroundColor(.yellow).shadow(color:.yellow,radius:10)
                        .padding(.horizontal,24).padding(.vertical,12)
                        .background(RoundedRectangle(cornerRadius:14).fill(Color.black.opacity(0.85))
                            .overlay(RoundedRectangle(cornerRadius:14).stroke(Color.yellow,lineWidth:2)))
                        .padding(.bottom,50)
                }.transition(.move(edge:.bottom).combined(with:.opacity)).animation(.spring(),value:claimFlash)
            }
        }
        .navigationBarHidden(true)
        .onAppear {

            let bestSingleGameTime = UserDefaults.standard.double(forKey: "bestSingleGameTime")
            let totalNearMissesAll = UserDefaults.standard.integer(forKey: "totalNearMissesAll")
            let totalGemsEverOwned = UserDefaults.standard.integer(forKey: "totalGemsEverOwned")

            appState.updateAchievementProgress("score_master",   progress: appState.highScore)

            appState.updateAchievementProgress("combo_king",     progress: appState.highestCombo)

            appState.updateAchievementProgress("survivor",       progress: Int(bestSingleGameTime))

            appState.updateAchievementProgress("sharpshooter",   progress: totalNearMissesAll)

            appState.updateAchievementProgress("gem_hoarder",    progress: totalGemsEverOwned)

            appState.updateAchievementProgress("veteran",        progress: appState.totalGamesPlayed)

            appState.updateAchievementProgress("coin_collector", progress: appState.totalCoinsCollected)
        }
    }

    var customHeader: some View {
        VStack(spacing:10) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName:"chevron.backward.circle.fill")
                        .font(.system(size:32))
                        .foregroundColor(appState.selectedTheme.accent1)
                }
                Spacer()
            }
            Text("ACHIEVEMENTS")
                .font(.system(size:24,weight:.black,design:.monospaced))
                .foregroundColor(appState.selectedTheme.accent2)
                .shadow(color:appState.selectedTheme.accent2,radius:8)
        }
        .padding(.horizontal, 22).padding(.top, 14).padding(.bottom, 6)
    }

    func miniStat(_ t:String,_ v:String,_ i:String,_ c:Color) -> some View {
        VStack(spacing:6) {
            Image(systemName:i).font(.system(size:22)).foregroundColor(c).shadow(color:c,radius:8)
            Text(v).font(.system(size:18,weight:.black,design:.monospaced)).foregroundColor(c)
            Text(t).font(.system(size:8,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth:.infinity).padding(.vertical,16)
        .background(RoundedRectangle(cornerRadius:14).fill(Color.black.opacity(0.55))
            .overlay(RoundedRectangle(cornerRadius:14).stroke(c.opacity(0.4),lineWidth:1.5)))
    }
}

private struct AchievementCard: View {
    @Binding var achievement: DashboardAchievement
    let theme: GameTheme
    let onClaim: (Int)->Void

    var body: some View {
        VStack(alignment:.leading,spacing:14) {
            HStack(spacing:12) {
                Image(systemName:achievement.icon).font(.system(size:26)).foregroundColor(theme.accent1).shadow(color:theme.accent1,radius:5)
                VStack(alignment:.leading,spacing:2) {
                    Text(achievement.title).font(.system(size:16,weight:.bold,design:.monospaced)).foregroundColor(.white)
                    Text(achievement.category).font(.system(size:10)).foregroundColor(.white.opacity(0.5))
                }
                Spacer()
                if !achievement.claimableLevelIndices.isEmpty {
                    Text("CLAIM!").font(.system(size:10,weight:.black,design:.monospaced)).foregroundColor(.black)
                        .padding(.horizontal,10).padding(.vertical,5).background(Capsule().fill(Color.yellow))
                }
            }
            HStack(spacing:10) {
                ForEach(achievement.levels.indices,id:\.self) { i in
                    let lv=achievement.levels[i]
                    let achieved=achievement.currentProgress>=lv.requirement
                    let claimed=achievement.claimedLevels.contains(i)
                    let claimable=achieved && !claimed
                    VStack(spacing:4) {
                        ZStack {
                            Circle().fill(achieved ? lv.displayColor : Color.gray.opacity(0.25)).frame(width:50,height:50)
                            if claimed       { Image(systemName:"checkmark").font(.system(size:20,weight:.bold)).foregroundColor(.white) }
                            else if achieved { Image(systemName:"gift.fill").font(.system(size:21)).foregroundColor(.white) }
                            else             { Image(systemName:"lock.fill").font(.system(size:19)).foregroundColor(.white.opacity(0.3)) }
                        }
                        .shadow(color:achieved ? lv.displayColor : .clear,radius:7)
                        .overlay(claimable ? Circle().stroke(Color.yellow,lineWidth:2.5) : nil)
                        Text(lv.levelName.uppercased()).font(.system(size:9,weight:.bold,design:.monospaced))
                            .foregroundColor(achieved ? lv.displayColor : .white.opacity(0.3))
                        if claimable {
                            Button { onClaim(i) } label: {
                                Text("+\(lv.coinReward)₿").font(.system(size:10,weight:.bold,design:.monospaced))
                                    .foregroundColor(.black).padding(.horizontal,7).padding(.vertical,3)
                                    .background(Capsule().fill(Color.yellow))
                            }
                        } else {
                            Text("\(lv.requirement)").font(.system(size:9,weight:.medium,design:.monospaced)).foregroundColor(.white.opacity(0.3))
                        }
                    }
                }
            }
            if !achievement.isMaxLevel {
                VStack(spacing:4) {
                    HStack {
                        Text("\(achievement.currentProgress)").font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(theme.accent1)
                        Text("/ \(achievement.nextLevel?.requirement ?? 0)").font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.4))
                        Spacer()
                        if let nl=achievement.nextLevel { Text("next: +\(nl.coinReward)₿").font(.system(size:10,design:.monospaced)).foregroundColor(.yellow) }
                    }
                    GeometryReader { g in
                        ZStack(alignment:.leading) {
                            Capsule().fill(Color.white.opacity(0.15)).frame(height:7)
                            Capsule().fill(LinearGradient(colors:[theme.accent1,theme.accent2],startPoint:.leading,endPoint:.trailing))
                                .frame(width:g.size.width*achievement.progressToNext,height:7)
                        }
                    }.frame(height:7)
                }
            } else {
                HStack { Text("MAX LEVEL").font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(.yellow); Spacer()
                    Image(systemName:"checkmark.seal.fill").foregroundColor(.green) }
            }
        }
        .padding(17)
        .background(RoundedRectangle(cornerRadius:17).fill(Color.black.opacity(0.6))
            .overlay(RoundedRectangle(cornerRadius:17).stroke(
                LinearGradient(colors:[theme.accent1.opacity(0.55),theme.accent2.opacity(0.55)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5)))
        .shadow(color:theme.accent1.opacity(0.22),radius:8)
    }
}

struct EntropyStoreView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    @State private var selectedCat: StoreCategory = .avatars
    @State private var toastMsg: String? = nil

    let allItems: [StoreItem] = [
        StoreItem(name:"Cyber Sentinel", description:"Armoured cyber warrior",    icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Dark Overlord",  description:"Glowing-eyed villain",      icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Frost Sniper",   description:"Ice-cold precision shooter",icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Neon Blaze",     description:"Orange neon fighter",       icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Neon Punk",      description:"Cyan street rebel",         icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Pixel Rebel",    description:"Pink punk with attitude",   icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Shadow Agent",   description:"Silent purple operative",   icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Punk Valkyrie",  description:"Mohawk warrior goddess",    icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Void Assassin",  description:"Masked interdimensional",   icon:"person.crop.square.fill", price:50, category:.avatars),
        StoreItem(name:"Neon City Theme",  description:"Cyberpunk vibes",  icon:"building.2.fill", price:50, category:.themes),
        StoreItem(name:"Ocean Theme",      description:"Deep blue seas",   icon:"water.waves",     price:50, category:.themes),
        StoreItem(name:"Sunset Theme",     description:"Golden hour",      icon:"sun.max.fill",    price:50, category:.themes),
        StoreItem(name:"Extra Shield",     description:"Add a shield to your next game",   icon:"shield.fill",   price:40,  category:.powerups, isConsumable:true),
        StoreItem(name:"Slow Motion",      description:"0.65× speed for 8s (tap in-game)",icon:"tortoise.fill", price:50,  category:.powerups, isConsumable:true),
        StoreItem(name:"Life Gem",         description:"One extra continue gem (max 3)",   icon:"hexagon.fill",  price:80,  category:.powerups, isConsumable:true),
        StoreItem(name:"Rule Breaker Boost", description:"+1.5s to Rule Breaker effect",    icon:"hammer.fill",            price:40, category:.boosters, isConsumable:true),
        StoreItem(name:"Double Coins",     description:"2× coins this game",       icon:"dollarsign.circle.fill", price:60, category:.boosters, isConsumable:true),
        StoreItem(name:"Score Multiplier", description:"2× score this game",     icon:"multiply.circle.fill",   price:75, category:.boosters, isConsumable:true),
        StoreItem(name:"Lucky Start",      description:"No bombs & no rules for early game",   icon:"sparkles",               price:80, category:.boosters, isConsumable:true),
    ]

    var filteredItems:[StoreItem] { allItems.filter { $0.category==selectedCat } }

    var body: some View {
        ZStack {
            ThemedBackground(theme:appState.selectedTheme).ignoresSafeArea()
            VStack(spacing:0) {
                VStack(spacing:10) {
                     HStack {
                         Button { dismiss() } label: {
                             Image(systemName:"chevron.backward.circle.fill").font(.system(size:32)).foregroundColor(storeAccent)
                         }
                         Spacer()
                         HStack(spacing:6) {
                            Image(systemName:"bitcoinsign.circle.fill").foregroundColor(.yellow)
                            Text("\(appState.totalCoinsCollected)").font(.system(size:17,weight:.bold,design:.monospaced)).foregroundColor(.yellow)
                        }
                        .padding(.horizontal,14).padding(.vertical,8)
                        .background(Capsule().fill(Color.black.opacity(0.4)))
                        .overlay(Capsule().stroke(Color.yellow.opacity(0.5),lineWidth:1.5))
                     }
                     Text("STORE").font(.system(size:24,weight:.black,design:.monospaced))
                        .foregroundColor(storeAccent).shadow(color:storeAccent,radius:8)
                }.padding(.horizontal,22).padding(.top,16).padding(.bottom,6)

                ScrollView(.horizontal,showsIndicators:false) {
                    HStack(spacing:12) {
                        ForEach(StoreCategory.allCases,id:\.self) { cat in
                            Button { selectedCat=cat } label: {
                                Text(cat.rawValue).font(.system(size:13,weight:.bold,design:.monospaced))
                                    .foregroundColor(selectedCat==cat ? .black : .white)
                                    .padding(.horizontal,18).padding(.vertical,9)
                                    .background(Capsule().fill(selectedCat==cat ? storeAccent : Color.white.opacity(0.1)))
                            }
                        }
                    }.padding(.horizontal,22)
                }.padding(.vertical,12)

                if selectedCat == .powerups {
                    VStack(spacing: 2) {
                        inventoryBar(label:"Power-up slots", count:appState.ownedPowerups.count, max:3, color:.green)
                        inventoryBar(label:"Life Gems", count:appState.lifeGems, max:3, color:.cyan)
                    }
                } else if selectedCat == .boosters {
                    inventoryBar(label:"Booster slots", count:appState.ownedBoosters.count, max:3, color:storeAccent)
                }

                ScrollView {
                    LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:14) {
                        ForEach(filteredItems) { item in
                            StoreItemCard(item:item, storeAccent:storeAccent) { tryBuy(item) }
                        }
                    }.padding(.horizontal,22).padding(.bottom,50)
                }
            }

            if let msg=toastMsg {
                VStack { Spacer()
                    Text(msg).font(.system(size:13,weight:.bold,design:.monospaced)).foregroundColor(.white)
                        .padding(.horizontal,20).padding(.vertical,12)
                        .background(RoundedRectangle(cornerRadius:12).fill(Color.black.opacity(0.9))
                            .overlay(RoundedRectangle(cornerRadius:12).stroke(storeAccent,lineWidth:2)))
                        .padding(.bottom,50)
                }.transition(.move(edge:.bottom).combined(with:.opacity)).animation(.spring(),value:toastMsg)
            }
        }
        .navigationBarHidden(true)
    }

    func inventoryBar(label:String, count:Int, max:Int, color:Color) -> some View {
        HStack(spacing:6) {
            Image(systemName:"bag.fill").foregroundColor(color).font(.system(size:13))
            Text("\(label): \(count)/\(max)").font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.7))
            Spacer()
        }.padding(.horizontal,22).padding(.bottom,6)
    }

    func tryBuy(_ item:StoreItem) {
        guard appState.totalCoinsCollected >= item.price else { showToast("Not enough coins!"); return }
        if item.category == .themes {
            guard !appState.purchasedItems.contains(item.name) else { showToast("Already owned!"); return }
            appState.totalCoinsCollected -= item.price
            var owned=appState.purchasedItems; owned.append(item.name); appState.purchasedItems=owned
            if let t=GameTheme.allCases.first(where:{ $0.rawValue+" Theme"==item.name }) { appState.selectedTheme=t }
            showToast("Theme unlocked!"); return
        }
        if item.category == .avatars {
            guard !appState.purchasedItems.contains(item.name) else { showToast("Already owned!"); return }
            appState.totalCoinsCollected -= item.price
            var owned=appState.purchasedItems; owned.append(item.name); appState.purchasedItems=owned

            if let filename = AvatarPickerView.avatarMap[item.name] { appState.avatar = filename }
            showToast("\(item.name) equipped!"); return
        }
        if item.category == .powerups {
            if item.name == "Life Gem" {
                guard appState.lifeGems < 3 else { showToast("Already at max gems!"); return }
                appState.totalCoinsCollected -= item.price; appState.lifeGems += 1
                showToast("Life Gem added! (\(appState.lifeGems)/3)"); return
            }
            guard appState.ownedPowerups.count < 3 else { showToast("Power-up slots full!"); return }
            appState.totalCoinsCollected -= item.price; appState.addPowerup(item.name)
            showToast("\(item.name) added!"); return
        }
        if item.category == .boosters {
            guard appState.ownedBoosters.count < 3 else { showToast("Booster slots full!"); return }
            appState.totalCoinsCollected -= item.price; appState.addBooster(item.name)
            showToast("\(item.name) added!"); return
        }
    }

    func showToast(_ msg:String) {
        toastMsg=msg; DispatchQueue.main.asyncAfter(deadline:.now()+2.5) { toastMsg=nil }
    }
}

private struct StoreItemCard: View {
    @EnvironmentObject var appState:AppState
    let item:StoreItem; let storeAccent:Color; let onBuy:()->Void

    var isPermanentlyOwned:Bool {
        guard !item.isConsumable else { return false }
        return appState.purchasedItems.contains(item.name)
    }
    var isSlotFull:Bool {
        guard item.isConsumable else { return false }
        if item.name == "Life Gem" { return false } 
        if item.category == .powerups { return appState.ownedPowerups.count >= 3 }
        if item.category == .boosters { return appState.ownedBoosters.count >= 3 }
        return false
    }
    var isGemFull:Bool { item.name=="Life Gem" && appState.lifeGems>=3 }
    var cantAfford:Bool { appState.totalCoinsCollected < item.price }
    var blocked:Bool { isPermanentlyOwned || isSlotFull || isGemFull }

    var body: some View {
        VStack(spacing:10) {
            ZStack {

                if item.category == .avatars, let filename = AvatarPickerView.avatarMap[item.name] {
                    Circle()
                        .fill(isPermanentlyOwned ? Color.green.opacity(0.15) : Color.black.opacity(0.4))
                        .frame(width:72, height:72)
                        .overlay(Circle().stroke(
                            isPermanentlyOwned ? Color.green.opacity(0.6) : storeAccent.opacity(0.4),
                            lineWidth:2))
                    Image(filename)
                        .resizable()
                        .scaledToFill()
                        .frame(width:66, height:66)
                        .clipShape(Circle())
                        .opacity(isPermanentlyOwned ? 0.7 : 1.0)
                } else {
                    Circle().fill(isPermanentlyOwned ? Color.green.opacity(0.2) : storeAccent.opacity(0.15)).frame(width:64,height:64)
                    Image(systemName:item.icon).font(.system(size:28)).foregroundColor(isPermanentlyOwned ? .green : storeAccent)
                        .shadow(color:isPermanentlyOwned ? .green : storeAccent,radius:8)
                }
                if isPermanentlyOwned {
                    VStack { Spacer(); HStack { Spacer()
                        Image(systemName:"checkmark.circle.fill").foregroundColor(.green).background(Circle().fill(Color.black))
                    }}.frame(width:72,height:72)
                }
                if item.isConsumable && !isPermanentlyOwned {
                    VStack { HStack { Spacer()
                        Text("×").font(.system(size:8,weight:.black,design:.monospaced)).foregroundColor(.black)
                            .padding(3).background(Circle().fill(storeAccent))
                    }; Spacer()}.frame(width:64,height:64)
                }
            }
            Text(item.name).font(.system(size:12,weight:.bold,design:.monospaced)).foregroundColor(.white)
                .multilineTextAlignment(.center).lineLimit(2).minimumScaleFactor(0.8)
            Text(item.description).font(.system(size:9)).foregroundColor(.white.opacity(0.5))
                .multilineTextAlignment(.center).lineLimit(2)

            Button(action:onBuy) {
                HStack(spacing:4) {
                    if isPermanentlyOwned  { Text("OWNED").font(.system(size:11,weight:.bold,design:.monospaced)) }
                    else if isSlotFull || isGemFull { Text("FULL").font(.system(size:11,weight:.bold,design:.monospaced)) }
                    else {
                        Text("\(item.price)").font(.system(size:11,weight:.bold,design:.monospaced))
                        Image(systemName:"bitcoinsign.circle.fill").font(.system(size:11))
                    }
                }
                .foregroundColor(blocked ? .green : (cantAfford ? .red : .black))
                .padding(.horizontal,14).padding(.vertical,7)
                .background(Capsule().fill(blocked ? Color.green.opacity(0.22) : (cantAfford ? Color.red.opacity(0.15) : storeAccent)))
            }.disabled(blocked)
        }
        .padding(13).frame(maxWidth:.infinity)
        .background(RoundedRectangle(cornerRadius:14).fill(Color.black.opacity(0.6))
            .overlay(RoundedRectangle(cornerRadius:14).stroke(
                isPermanentlyOwned ? Color.green.opacity(0.4) : storeAccent.opacity(0.3),lineWidth:1.5)))
        .shadow(color:isPermanentlyOwned ? .green.opacity(0.2) : storeAccent.opacity(0.18),radius:7)
    }
}

struct DashboardSettingsView: View {
    @EnvironmentObject var appState:AppState
    @State private var showResetAlert=false; @State private var showAbout=false

    var body: some View {
        ZStack {
            ThemedBackground(theme:appState.selectedTheme).ignoresSafeArea()
            ScrollView {
                VStack(spacing:22) {
                    neonToggle("waveform.path.ecg","HAPTICS","Vibration feedback",  isOn:$appState.hapticsEnabled, color:.cyan)
                    neonToggle("speaker.wave.3.fill","SOUND","Audio effects",       isOn:$appState.soundEnabled,   color:.purple)
                    neonAction("info.circle.fill","ABOUT","Game information", color:.blue)  { showAbout=true }
                    neonAction("arrow.counterclockwise.circle.fill","RESET","Clear all progress",color:.red) { showResetAlert=true }
                    Spacer(minLength:60)
                }.padding(.horizontal,24).padding(.top,20)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement:.principal) {
                Text("SETTINGS")
                    .font(.system(size:18,weight:.black,design:.monospaced))
                    .foregroundColor(appState.selectedTheme.accent1)
                    .shadow(color:appState.selectedTheme.accent1,radius:6)
            }
        }
        .alert("RESET GAME?",isPresented:$showResetAlert) {
            Button("CANCEL",role:.cancel){}
            Button("RESET",role:.destructive) {
                appState.highScore=0; appState.totalCoinsCollected=0; appState.totalXP=0
                appState.totalGamesPlayed=0; appState.playerName="Player"; appState.avatar="person.fill"
                appState.lifeGems=3; appState.setupAchievements()
                appState.ownedPowerups=[]; appState.ownedBoosters=[]; appState.purchasedItems=[]
                appState.claimedAchievementsRaw=""; appState.selectedThemeRaw=GameTheme.supernova.rawValue
            }
        } message: { Text("This will erase all progress, coins, XP, and achievements.") }
        .sheet(isPresented:$showAbout) { EntropyAboutView().environmentObject(appState) }
    }

    func neonToggle(_ icon:String,_ title:String,_ sub:String,isOn:Binding<Bool>,color:Color) -> some View {
        HStack(spacing:15) {
            iconCircle(icon,color)
            VStack(alignment:.leading,spacing:3) {
                Text(title).font(.system(size:15,weight:.bold,design:.monospaced)).foregroundColor(.white)
                Text(sub).font(.system(size:10)).foregroundColor(.white.opacity(0.45))
            }
            Spacer()
            Toggle("",isOn:isOn).labelsHidden().tint(color)
        }.settingsCard(color:color)
    }
    func neonAction(_ icon:String,_ title:String,_ sub:String,color:Color,action:@escaping()->Void) -> some View {
        Button(action:action) {
            HStack(spacing:15) {
                iconCircle(icon,color)
                VStack(alignment:.leading,spacing:3) {
                    Text(title).font(.system(size:15,weight:.bold,design:.monospaced)).foregroundColor(.white)
                    Text(sub).font(.system(size:10)).foregroundColor(.white.opacity(0.45))
                }
                Spacer()
                Image(systemName:"chevron.right").foregroundColor(color.opacity(0.6))
            }.settingsCard(color:color)
        }
    }
    func iconCircle(_ icon:String,_ color:Color) -> some View {
        ZStack { Circle().fill(color.opacity(0.2)).frame(width:48,height:48)
            Image(systemName:icon).font(.system(size:20)).foregroundColor(color).shadow(color:color,radius:4) }
    }
}

private extension View {
    func settingsCard(color:Color) -> some View {
        self.padding(18)
            .background(RoundedRectangle(cornerRadius:16).fill(Color.black.opacity(0.6))
                .overlay(RoundedRectangle(cornerRadius:16)
                    .stroke(LinearGradient(colors:[color.opacity(0.55),color.opacity(0.15)],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5)))
            .shadow(color:color.opacity(0.25),radius:7)
    }
}

struct EntropyAboutView: View {
    @EnvironmentObject var appState:AppState
    @Environment(\.dismiss) var dismiss
    var body: some View {
        ZStack {
            ThemedBackground(theme:appState.selectedTheme).ignoresSafeArea()
            VStack(spacing:26) {
                HStack { Spacer()
                    Button { dismiss() } label: { Image(systemName:"xmark.circle.fill").font(.system(size:26)).foregroundColor(appState.selectedTheme.accent1) }
                }
                Spacer()
                VStack(spacing:-2) {
                    Text("ENTROPY").font(.system(size:48,weight:.black,design:.monospaced)).foregroundColor(appState.selectedTheme.accent1).shadow(color:appState.selectedTheme.accent1,radius:14)
                    Text("ARENA").font(.system(size:48,weight:.black,design:.monospaced)).foregroundColor(appState.selectedTheme.accent2).shadow(color:appState.selectedTheme.accent2,radius:14)
                }
                VStack(spacing:14) {
                    infoRow("VERSION","1.0.0"); infoRow("BUILD","02.2026"); infoRow("ENGINE","SwiftUI")
                }.padding(22).background(RoundedRectangle(cornerRadius:18).fill(Color.black.opacity(0.6))
                    .overlay(RoundedRectangle(cornerRadius:18).stroke(LinearGradient(colors:[appState.selectedTheme.accent1,appState.selectedTheme.accent2],startPoint:.topLeading,endPoint:.bottomTrailing),lineWidth:1.5)))
                Text("Master the chaos. Adapt to ever-changing rules!").font(.system(size:13)).foregroundColor(.white.opacity(0.6)).multilineTextAlignment(.center).padding(.horizontal,36)
                Spacer()
                Text("© 2026 ENTROPY ARENA").font(.system(size:9,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.25))
            }.padding(28)
        }
    }
    func infoRow(_ l:String,_ v:String) -> some View {
        HStack {
            Text(l).font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(.white.opacity(0.45))
            Spacer()
            Text(v).font(.system(size:11,weight:.bold,design:.monospaced)).foregroundColor(appState.selectedTheme.accent1)
        }
    }
}

private struct FlickeringTitleRow: View {
    let text:String
    let color:Color
    var flickerLast=false
    let isIPad: Bool

    var body: some View {
        HStack(spacing:3) {
            ForEach(Array(text.enumerated()),id:\.offset) { i,ch in
                FlickeringLetter(
                    letter:String(ch),
                    color:color,
                    delay:Double(i)*0.14,
                    flickerRandom:flickerLast&&i==text.count-1,
                    isIPad: isIPad
                )
            }
        }
    }
}

private struct FlickeringLetter: View {
    let letter:String
    let color:Color
    let delay:Double
    let flickerRandom:Bool
    let isIPad: Bool
    @State private var on=false
    @State private var alpha=0.0

    var body: some View {
        Text(letter)
            .font(.system(size: isIPad ? 96 : 58, weight:.black, design:.monospaced))
            .foregroundColor(on ? .white : color.opacity(0.1))
            .shadow(color:color.opacity(on ? 0.8 : 0),radius:10)
            .opacity(alpha)
            .onAppear {
                DispatchQueue.main.asyncAfter(deadline:.now()+delay) {
                    alpha=1
                    for t in [0.05,0.1,0.15,0.2] {
                        DispatchQueue.main.asyncAfter(deadline:.now()+t) { on.toggle() }
                    }
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.3) {
                        on=true
                        if flickerRandom { blink() }
                    }
                }
            }
    }
    func blink() {
        DispatchQueue.main.asyncAfter(deadline:.now()+Double.random(in:2...5)) {
            on=false
            DispatchQueue.main.asyncAfter(deadline:.now()+0.12) {
                on=true
                blink()
            }
        }
    }
}

private struct FlowingMenuButton: View {
    let title:String; let subtitle:String; let color:Color; let icon:String
    @State private var flow:CGFloat = -1
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius:14).fill(color.opacity(0.13)).overlay(RoundedRectangle(cornerRadius:14).stroke(color.opacity(0.8),lineWidth:2))
            GeometryReader { g in
                Rectangle().fill(LinearGradient(colors:[.clear,.white.opacity(0.32),.clear],startPoint:.leading,endPoint:.trailing))
                    .frame(width:g.size.width*0.38).offset(x:flow*g.size.width)
                    .onAppear { withAnimation(.linear(duration:3).repeatForever(autoreverses:false)) { flow=1.5 } }
            }.clipShape(RoundedRectangle(cornerRadius:14))
            HStack(spacing:14) {
                ZStack {
                    RoundedRectangle(cornerRadius:8)
                        .fill(color.opacity(0.18))
                        .frame(width:36,height:36)
                        .overlay(RoundedRectangle(cornerRadius:8).stroke(color.opacity(0.5),lineWidth:1))
                    Image(systemName:icon)
                        .font(.system(size:16,weight:.bold))
                        .foregroundColor(color)
                        .shadow(color:color,radius:4)
                }
                VStack(alignment:.leading,spacing:2) {
                    Text(title).font(.system(size:17,weight:.black,design:.monospaced))
                    Text(subtitle).font(.system(size:9,weight:.bold)).opacity(0.65)
                }
                Spacer()
                Image(systemName:"chevron.right")
                    .font(.system(size:13,weight:.bold))
                    .foregroundColor(color.opacity(0.6))
                    .padding(.trailing,4)
            }
            .foregroundColor(.white)
            .padding(.horizontal,14)
        }.frame(height:62)
    }
}

struct TriangleShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}
