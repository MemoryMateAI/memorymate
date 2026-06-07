import SwiftUI
import FirebaseFunctions

struct CogniFitWebContainerView: View {
    /// CogniFit activity mode: "assessmentMode" | "trainingMode" | "gameMode"
    let activityMode: String

    /// CogniFit activity key (example in docs: "MAHJONG")
    let activityKey: String

    @State private var htmlToLoad: String?
    @State private var errorMessage: String?

    // Use the same region you’re using elsewhere (your PhotoRecall uses us-central1)
    private let functions = Functions.functions(region: "us-central1")

    var body: some View {
        Group {
            if let htmlToLoad {
                HTMLWebView(html: htmlToLoad)
            } else if let errorMessage {
                ContentUnavailableView(
                    "Unable to load CogniFit",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
            } else {
                ProgressView("Loading CogniFit…")
            }
        }
        .navigationTitle("CogniFit")
        .navigationBarTitleDisplayMode(NavigationBarItem.TitleDisplayMode.inline)
        .task {
            await loadCogniFit()
        }
    }

    @MainActor
    private func loadCogniFit() async {
        do {
            // 1) Get credentials from your Firebase Callable Function (server-side secret safe)
            let result = try await functions.httpsCallable("cognifitAccessToken").call([:])

            guard
                let data = result.data as? [String: Any],
                let clientId = data["clientId"] as? String,
                let accessToken = data["accessToken"] as? String,
                let sdkVersion = data["sdkVersion"] as? String
            else {
                self.errorMessage = "Unexpected response from cognifitAccessToken."
                return
            }

            // 2) Build HTML according to CogniFit “Apps Frontend Integration”:
            //    - load https://{prejs/js}.cognifit.com/{VERSION}/html5Loader.js
            //    - call HTML5JS.loadMode(VERSION, mode, key, elementId, {clientId, accessToken, appType:"app"})
            let envPrefix = "js" // "prejs" for staging per docs

            self.htmlToLoad = """
            <!doctype html>
            <html>
              <head>
                <meta name="viewport" content="width=device-width, initial-scale=1.0"/>
                <style>
                  html, body { margin: 0; padding: 0; height: 100%; width: 100%; background: #fff; }
                  #cogniFitContent { height: 100vh; width: 100vw; }
                </style>
              </head>
              <body>
                <div id="cogniFitContent"></div>

                <script src="https://\(envPrefix).cognifit.com/\(sdkVersion)/html5Loader.js"></script>

                <script>
                  HTML5JS.loadMode(
                    "\(sdkVersion)",
                    "\(activityMode)",
                    "\(activityKey)",
                    "cogniFitContent",
                    { "clientId": "\(clientId)", "accessToken": "\(accessToken)", "appType": "app" }
                  );
                </script>
              </body>
            </html>
            """
        } catch {
            self.errorMessage = error.localizedDescription
        }
    }
}
