import SwiftUI

struct CalendarView: View {
    @State private var events = MockData.events.sorted { $0.date < $1.date }

    var body: some View {
        NavigationStack {
            List(events) { event in
                VStack(alignment: .leading, spacing: 6) {
                    Text(event.title).font(.headline)
                    Text(event.date.formatted(date: .abbreviated, time: .shortened))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(event.location)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Text(event.details)
                        .font(.footnote)
                        .padding(.top, 2)
                }
                .padding(.vertical, 6)
            }
            .navigationTitle("Kalender")
        }
    }
}

#Preview {
    CalendarView()
}
