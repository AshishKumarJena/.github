import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NearbyListView()
                .tag(0)
            SpottingLogView()
                .tag(1)
        }
        .tabViewStyle(.page)
    }
}

#Preview {
    ContentView()
        .environmentObject(WatchConnectivityManager())
        .environmentObject(SpottingLogStore())
}
