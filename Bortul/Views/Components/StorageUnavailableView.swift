import SwiftUI

struct StorageUnavailableView: View {
    var body: some View {
        ContentUnavailableView {
            Label {
                Text("Location storage unavailable").font(MissionTypography.title)
            } icon: {
                Image(systemName: "externaldrive.badge.exclamationmark")
            }
        }
    }
}

#Preview {
    StorageUnavailableView()
}
