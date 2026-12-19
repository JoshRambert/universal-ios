import SwiftUI

struct StorageUnavailableView: View {
    var body: some View {
        ContentUnavailableView("Location storage unavailable", systemImage: "externaldrive.badge.exclamationmark")
    }
}

#Preview {
    StorageUnavailableView()
}
