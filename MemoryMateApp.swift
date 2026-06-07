import SwiftUI
import Firebase
import FirebaseAppCheck
import SwiftData

@main
struct MemoryMateApp: App {

    init() {
        FirebaseApp.configure()

        #if DEBUG
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #else
        AppCheck.setAppCheckProviderFactory(DeviceCheckProviderFactory())
        #endif
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(
            for: [
                Item.self,
                QuestionAnswer.self,
                AnswerAttempt.self
            ]
        )
    }
}

