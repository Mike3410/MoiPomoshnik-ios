import SwiftUI

struct CharacterView: View {
    let level: Int
    private var tier: Int {
        switch level { case 85...: 7; case 70...: 6; case 50...: 5; case 35...: 4; case 20...: 3; case 10...: 2; default: 1 }
    }
    private var accent: Color {
        switch tier { case 1: .gray; case 2: .cyan; case 3: .blue; case 4: .purple; case 5: .orange; case 6: .yellow; default: .mint }
    }

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle().fill(accent.opacity(0.13)).frame(width: 174, height: 174)
                Circle().stroke(accent.opacity(0.35), lineWidth: 2).frame(width: 174, height: 174)
                // Stylised human hockey player; equipment gains richer trim at milestone levels.
                ZStack {
                    Capsule().fill(Color(red: 0.10, green: 0.14, blue: 0.22)).frame(width: 42, height: 66).offset(x: -18, y: 48).rotationEffect(.degrees(13))
                    Capsule().fill(Color(red: 0.10, green: 0.14, blue: 0.22)).frame(width: 42, height: 66).offset(x: 18, y: 48).rotationEffect(.degrees(-13))
                    RoundedRectangle(cornerRadius: 18).fill(LinearGradient(colors: [accent, Color(red: 0.06, green: 0.13, blue: 0.28)], startPoint: .top, endPoint: .bottom)).frame(width: 88, height: 78).overlay {
                        VStack(spacing: 2) {
                            if tier >= 4 { Image(systemName: "crown.fill").font(.system(size: 13)).foregroundStyle(.yellow) }
                            Text(tier >= 5 ? "C" : "10").font(.system(size: 20, weight: .black, design: .rounded)).foregroundStyle(.white)
                        }
                    }.overlay(RoundedRectangle(cornerRadius: 18).stroke(accent.opacity(0.9), lineWidth: tier >= 3 ? 3 : 1))
                    Circle().fill(Color(red: 0.91, green: 0.72, blue: 0.57)).frame(width: 43, height: 43).offset(y: -58)
                    RoundedRectangle(cornerRadius: 14).fill(Color(red: 0.04, green: 0.08, blue: 0.15)).frame(width: 53, height: 28).overlay(Capsule().stroke(accent, lineWidth: 3)).offset(y: -70)
                    Capsule().fill(Color.white.opacity(0.8)).frame(width: 48, height: 5).offset(y: -55)
                    Capsule().fill(Color(red: 0.12, green: 0.15, blue: 0.2)).frame(width: 15, height: 52).rotationEffect(.degrees(-35)).offset(x: -55, y: 7)
                    Capsule().fill(Color(red: 0.12, green: 0.15, blue: 0.2)).frame(width: 15, height: 52).rotationEffect(.degrees(35)).offset(x: 55, y: 7)
                    Capsule().fill(Color.brown).frame(width: 5, height: 100).rotationEffect(.degrees(-35)).offset(x: 65, y: 42)
                    Capsule().fill(accent).frame(width: 27, height: 7).rotationEffect(.degrees(-12)).offset(x: 82, y: 91)
                    Capsule().fill(Color.white).frame(width: 35, height: 5).offset(x: -18, y: 91)
                    Capsule().fill(Color.white).frame(width: 35, height: 5).offset(x: 18, y: 91)
                }
            }
            Text(tier >= 7 ? "Легенда льда" : tier >= 5 ? "Профессионал" : tier >= 3 ? "Сильный игрок" : "Путь хоккеиста")
                .font(.headline).foregroundStyle(.white)
            Text("Экипировка улучшится на следующих уровнях").font(.caption).foregroundStyle(.white.opacity(0.65))
        }
        .padding(.vertical, 8)
    }
}
