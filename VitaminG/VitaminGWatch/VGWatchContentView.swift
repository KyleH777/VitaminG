import SwiftUI

// Root navigation for the Vitamin G watchOS app.
// Uses a vertical page-style TabView (the watchOS default).
struct VGWatchContentView: View {
    var body: some View {
        TabView {
            TodayGlanceView()
                .tag(0)
            WatchGoalListView()
                .tag(1)
            // CommunityGlanceView is intentionally not shown: there is no real group-progress
            // data source yet, and the screen's numbers were placeholders. Re-add it once
            // WatchSnapshot carries live community data.
            WatchFaceView()
                .tag(2)
        }
        .tabViewStyle(.page)
    }
}

#Preview {
    VGWatchContentView()
}
