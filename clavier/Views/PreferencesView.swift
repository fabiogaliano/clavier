import SwiftUI

struct PreferencesView: View {
    var body: some View {
        TabView {
            HintsTabView()
                .tabItem {
                    Label { Text("Hints") } icon: { Image(glyph: .hints, size: 20) }
                }

            ScrollingTabView()
                .tabItem {
                    Label { Text("Scrolling") } icon: { Image(glyph: .scroll, size: 20) }
                }

            AppearanceTabView()
                .tabItem {
                    Label { Text("Appearance") } icon: { Image(glyph: .appearance, size: 20) }
                }

            GeneralTabView()
                .tabItem {
                    Label { Text("General") } icon: { Image(glyph: .general, size: 20) }
                }
        }
        .frame(width: 540, height: 620)
        .scenePadding(.horizontal)
    }
}

#Preview {
    PreferencesView()
}
