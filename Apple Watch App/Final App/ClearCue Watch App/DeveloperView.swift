import SwiftUI


struct DeveloperView: View {


    @EnvironmentObject var appState: AppState


    let onFinish: () -> Void


    var body: some View {


        ScrollView {


            VStack(spacing: 12) {


                Text("Developer")
                    .font(.title3)
                    .foregroundStyle(Color(hex: 0xEBF74A))


                Text("Prototype testing")
                    .font(.caption)
                    .foregroundStyle(.secondary)


                Button("Test notification") {


                    Task {
                        await appState.test()
                        onFinish()
                    }
                }


                Button("Test Python API") {


                    Task {
                        await appState.test(useAPI: true)
                        onFinish()
                    }
                }


                Button("Demo history") {


                    Task {
                        await appState.createDemoHistory()
                        onFinish()
                    }
                }


                Divider()


                Button("Clear demo data") {
                    appState.clearDemoEvents()
                }
                .foregroundStyle(.red)


                Text(appState.status)
                    .font(.caption2)
                    .multilineTextAlignment(.center)


                if appState.busy {
                    ProgressView()
                }


                Button("Close") {
                    onFinish()
                }
            }
            .padding(.horizontal, 5)
            .disabled(appState.busy)
        }
        .background(Color.black)
    }
}
