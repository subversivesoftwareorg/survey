import SwiftUI

struct RiskBadge: View {
    let level: ThreatLevel

    var body: some View {
        Text(level.displayName)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(backgroundColor)
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }

    private var backgroundColor: Color {
        switch level {
        case .high: .red
        case .medium: .orange
        case .low: .yellow
        case .info: .blue
        }
    }
}

struct WiFiRiskBadge: View {
    let level: WiFiThreatLevel

    var body: some View {
        Text(level.displayName)
            .font(.caption2)
            .fontWeight(.semibold)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(backgroundColor)
            .foregroundStyle(.white)
            .clipShape(Capsule())
    }

    private var backgroundColor: Color {
        switch level {
        case .high: .red
        case .medium: .orange
        case .low: .yellow
        case .safe: .green
        }
    }
}

struct SecurityGradeBadge: View {
    let grade: SecurityGrade

    var body: some View {
        Text(grade.rawValue)
            .font(.caption2)
            .fontWeight(.bold)
            .frame(width: 22, height: 22)
            .background(backgroundColor)
            .foregroundStyle(.white)
            .clipShape(RoundedRectangle(cornerRadius: 5))
    }

    private var backgroundColor: Color {
        switch grade {
        case .a: .green
        case .b: Color(red: 0.2, green: 0.8, blue: 0.6)
        case .c: .yellow
        case .d: .orange
        case .f: .red
        }
    }
}

#Preview {
    VStack(spacing: 12) {
        RiskBadge(level: .high)
        RiskBadge(level: .medium)
        RiskBadge(level: .low)
        RiskBadge(level: .info)
        WiFiRiskBadge(level: .high)
        WiFiRiskBadge(level: .safe)
        HStack(spacing: 8) {
            SecurityGradeBadge(grade: .a)
            SecurityGradeBadge(grade: .b)
            SecurityGradeBadge(grade: .c)
            SecurityGradeBadge(grade: .d)
            SecurityGradeBadge(grade: .f)
        }
    }
}
