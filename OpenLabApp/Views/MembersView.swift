import SwiftUI

struct MembersView: View {
    @State private var members = MockData.members

    var body: some View {
        NavigationStack {
            List(members) { member in
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(member.name).font(.headline)
                        Text(member.role).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    statusBadge(member.status)
                }
                .padding(.vertical, 4)
            }
            .navigationTitle("Mitglieder")
        }
    }

    @ViewBuilder
    private func statusBadge(_ status: MemberStatus) -> some View {
        Text(status.rawValue)
            .font(.caption)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(color(for: status).opacity(0.15))
            .foregroundStyle(color(for: status))
            .clipShape(Capsule())
    }

    private func color(for status: MemberStatus) -> Color {
        switch status {
        case .active: return .green
        case .supporting: return .blue
        case .inactive: return .gray
        }
    }
}

#Preview {
    MembersView()
}
