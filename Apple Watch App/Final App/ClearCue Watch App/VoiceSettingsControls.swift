import SwiftUI


struct VoiceSettingsControls: View {


    @EnvironmentObject var appState: AppState


    private let minimumSpeed = 0.30
    private let maximumSpeed = 0.55


    var body: some View {


        VStack(spacing: 10) {


            // MARK: - Language


            Text("Voice language")
                .font(.caption)
                .foregroundStyle(.white)


            languageButton(
                title: "English",
                language: "en-CA"
            )


            languageButton(
                title: "Français",
                language: "fr-CA"
            )


            Divider()


            // MARK: - Reading speed


            Text("Reading speed")
                .font(.caption)
                .foregroundStyle(.white)


            HStack(spacing: 6) {


                // Reduce reading speed


                Button {


                    changeSpeed(by: -0.05)


                } label: {


                    Image(systemName: "minus")
                        .font(
                            .system(
                                size: 19,
                                weight: .bold
                            )
                        )
                        .frame(
                            width: 44,
                            height: 44
                        )
                }
                .buttonStyle(.plain)
                .disabled(
                    appState.speechRate <=
                    minimumSpeed + 0.001
                )
                .accessibilityLabel("Decrease reading speed")


                Spacer(minLength: 0)


                Text(speedLabel)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .accessibilityLabel(
                        "Reading speed: \(speedLabel)"
                    )


                Spacer(minLength: 0)


                // Increase reading speed


                Button {


                    changeSpeed(by: 0.05)


                } label: {


                    Image(systemName: "plus")
                        .font(
                            .system(
                                size: 19,
                                weight: .bold
                            )
                        )
                        .frame(
                            width: 44,
                            height: 44
                        )
                }
                .buttonStyle(.plain)
                .disabled(
                    appState.speechRate >=
                    maximumSpeed - 0.001
                )
                .accessibilityLabel("Increase reading speed")
            }


            // Speed indicator


            ProgressView(
                value: min(
                    max(
                        appState.speechRate,
                        minimumSpeed
                    ),
                    maximumSpeed
                ) - minimumSpeed,


                total: maximumSpeed - minimumSpeed
            )
            .tint(.cyan)


            // MARK: - Test voice


            Button {


                testVoice()


            } label: {


                Label(
                    "Test voice",
                    systemImage: "speaker.wave.2.fill"
                )
                .foregroundStyle(.cyan)
            }
        }
    }


    // MARK: - Language button


    private func languageButton(
        title: String,
        language: String
    ) -> some View {


        let selected =
            appState.voiceLanguage == language


        return Button {


            appState.stopSpeaking()


            appState.voiceLanguage = language


            appState.playHaptic()


        } label: {


            HStack {


                Text(title)
                    .font(.headline)
                    .foregroundStyle(.white)


                Spacer()


                Image(


                    systemName: selected


                        ? "checkmark.circle.fill"


                        : "circle"
                )
                .font(.system(size: 20))
                .foregroundStyle(


                    selected


                        ? Color.green


                        : Color.gray
                )
            }
            .padding(.horizontal, 9)
            .frame(minHeight: 44)
            .background(


                RoundedRectangle(
                    cornerRadius: 12
                )
                .fill(
                    Color.white.opacity(0.12)
                )
            )
            .overlay(


                RoundedRectangle(
                    cornerRadius: 12
                )
                .strokeBorder(


                    selected


                        ? Color.green


                        : Color.clear,


                    lineWidth: 1.5
                )
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityAddTraits(
            selected ? .isSelected : []
        )
    }


    // MARK: - Reading speed


    private var speedLabel: String {


        let speed = appState.speechRate


        if speed < 0.325 {


            return "Very slow"


        } else if speed < 0.375 {


            return "Slower"


        } else if speed < 0.425 {


            return "Slow"


        } else if speed < 0.475 {


            return "Normal"


        } else if speed < 0.525 {


            return "Fast"


        } else {


            return "Faster"
        }
    }


    private func changeSpeed(
        by amount: Double
    ) {


        appState.stopSpeaking()


        appState.speechRate = min(


            maximumSpeed,


            max(


                minimumSpeed,


                appState.speechRate + amount
            )
        )


        appState.playHaptic()
    }


    // MARK: - Voice test


    private func testVoice() {


        if appState.voiceLanguage == "fr-CA" {


            appState.speak(
                "Bonjour. Bienvenue dans ClearCue. Voici un exemple de la vitesse de lecture."
            )


        } else {


            appState.speak(
                "Hello. Welcome to ClearCue. This is an example of your reading speed."
            )
        }
    }
}
