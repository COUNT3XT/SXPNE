import SwiftUI

struct SplashView: View {
    var onFinish: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x05070C), Color(hex: 0x0C1A2B), Color(hex: 0x05070C)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                planet
                Spacer()
                VStack(spacing: 8) {
                    Text("SXPNE")
                        .font(.system(size: 40, weight: .black))
                        .foregroundColor(.textPrimary)
                        .kerning(4)
                    Text("Цены и скидки пяти магазинов")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.textSecondary)
                }
                Text(SupportContacts.copyright)
                    .font(.system(size: 11))
                    .foregroundColor(.textSecondary.opacity(0.8))
                    .padding(.top, 18)
                    .padding(.bottom, 28)
            }
        }
        .onAppear {
            appeared = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) {
                onFinish()
            }
        }
    }

    private var planet: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0x4FA8FF), Color(hex: 0x16345E), Color(hex: 0x05070C)], center: .init(x: 0.35, y: 0.3), startRadius: 6, endRadius: 120))
                .frame(width: 180, height: 180)
                .shadow(color: Color(hex: 0x3D9BFF).opacity(0.55), radius: 36)
            Ellipse()
                .stroke(Color(hex: 0x8FD0FF).opacity(0.55), lineWidth: 1.5)
                .frame(width: 290, height: 74)
                .rotationEffect(.degrees(-18))
        }
        .frame(width: 300, height: 220)
        .scaleEffect(appeared ? 1.0 : 0.86)
        .opacity(appeared ? 1.0 : 0.4)
        .animation(.easeOut(duration: 1.0), value: appeared)
    }
}
