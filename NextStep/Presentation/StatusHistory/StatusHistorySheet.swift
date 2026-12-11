import SwiftUI

struct StatusHistorySheet: UIViewControllerRepresentable {
    let repository: any ApplicationRepository
    let applicationID: UUID

    func makeUIViewController(context: Context) -> UINavigationController {
        UINavigationController(
            rootViewController: StatusHistoryViewController(
                repository: repository,
                applicationID: applicationID
            )
        )
    }

    func updateUIViewController(_ uiViewController: UINavigationController, context: Context) {}
}
