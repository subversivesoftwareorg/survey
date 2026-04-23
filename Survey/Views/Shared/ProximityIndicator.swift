import SwiftUI

struct ProximityIndicator: View {
    let rssi: Int

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<4) { index in
                RoundedRectangle(cornerRadius: 1)
                    .fill(index < signalBars ? barColor : Color.gray.opacity(0.3))
                    .frame(width: 4, height: CGFloat(6 + index * 4))
            }
        }
        .accessibilityLabel("Signal strength: \(proximityText)")
    }

    private var signalBars: Int {
        switch rssi {
        case -50...0: 4
        case -65..<(-50): 3
        case -80..<(-65): 2
        case -90..<(-80): 1
        default: 0
        }
    }

    private var barColor: Color {
        switch rssi {
        case -50...0: .red      // Very close = privacy concern
        case -65..<(-50): .orange
        case -80..<(-65): .yellow
        default: .green          // Far away = less concern
        }
    }

    private var proximityText: String {
        switch rssi {
        case -50...0: "Very Close"
        case -65..<(-50): "Nearby"
        case -80..<(-65): "Far"
        default: "Very Far"
        }
    }
}

#Preview {
    VStack(spacing: 20) {
        ProximityIndicator(rssi: -30)
        ProximityIndicator(rssi: -55)
        ProximityIndicator(rssi: -75)
        ProximityIndicator(rssi: -95)
    }
}
