import SwiftUI

struct WikiView: View {
    @State private var articles = MockData.wikiArticles

    var body: some View {
        NavigationStack {
            List(articles) { article in
                NavigationLink(value: article) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(article.title).font(.headline)
                        Text(article.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Wiki")
            .navigationDestination(for: WikiArticle.self) { article in
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(article.title).font(.title2.bold())
                        Text(article.content).font(.body)
                    }
                    .padding()
                }
                .navigationTitle(article.title)
                .navigationBarTitleDisplayMode(.inline)
            }
        }
    }
}

#Preview {
    WikiView()
}
