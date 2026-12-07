import SwiftUI


// MARK: - Available icons


struct IconOption: Identifiable {


    let symbol: String
    let name: String


    var id: String { symbol }


    static let options: [IconOption] = [


        IconOption(
            symbol: "function",
            name: "Math"
        ),


        IconOption(
            symbol: "atom",
            name: "Science"
        ),


        IconOption(
            symbol: "book.fill",
            name: "Reading"
        ),


        IconOption(
            symbol: "globe",
            name: "Languages"
        ),


        IconOption(
            symbol: "graduationcap.fill",
            name: "School"
        ),


        IconOption(
            symbol: "pencil",
            name: "Writing"
        ),


        IconOption(
            symbol: "laptopcomputer",
            name: "Computer"
        ),


        IconOption(
            symbol: "flask.fill",
            name: "Laboratory"
        ),


        IconOption(
            symbol: "fork.knife",
            name: "Meal"
        ),


        IconOption(
            symbol: "bus.fill",
            name: "Bus"
        ),


        IconOption(
            symbol: "music.note",
            name: "Music"
        ),


        IconOption(
            symbol: "paintpalette.fill",
            name: "Art"
        ),


        IconOption(
            symbol: "figure.run",
            name: "Sports"
        ),


        IconOption(
            symbol: "cross.case.fill",
            name: "Medical"
        ),


        IconOption(
            symbol: "person.2.fill",
            name: "Meeting"
        ),


        IconOption(
            symbol: "house.fill",
            name: "Home"
        ),


        IconOption(
            symbol: "cart.fill",
            name: "Shopping"
        ),


        IconOption(
            symbol: "cup.and.saucer.fill",
            name: "Break"
        ),


        IconOption(
            symbol: "checklist",
            name: "Exam"
        ),


        IconOption(
            symbol: "calendar",
            name: "Calendar"
        ),


        IconOption(
            symbol: "backpack.fill",
            name: "Backpack"
        ),


        IconOption(
            symbol: "clock.fill",
            name: "Appointment"
        ),


        IconOption(
            symbol: "figure.walk",
            name: "Walking"
        ),


        IconOption(
            symbol: "car.fill",
            name: "Car"
        ),


        IconOption(
            symbol: "phone.fill",
            name: "Phone"
        ),


        IconOption(
            symbol: "heart.fill",
            name: "Family"
        ),


        IconOption(
            symbol: "pills.fill",
            name: "Medication"
        ),


        IconOption(
            symbol: "bed.double.fill",
            name: "Rest"
        )
    ]
}


// MARK: - Icon picker screen


struct IconPickerView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


    @State private var showDeleteConfirmation = false


    let eventTitle: String


    private let columns = [


        GridItem(.flexible()),


        GridItem(.flexible())
    ]


    var body: some View {


        ScrollView {


            VStack(spacing: 12) {


                Text(eventTitle)


                    .font(.title3)


                    .foregroundStyle(
                        Color(hex: 0xEBF74A)
                    )


                    .multilineTextAlignment(.center)


                // Large icon preview


                Image(


                    systemName:
                        appState.iconForTitle(eventTitle)
                )


                .resizable()


                .scaledToFit()


                .frame(
                    width: 85,
                    height: 85
                )


                .foregroundStyle(.cyan)


                Text("Selected icon")


                    .font(.caption)


                    .foregroundStyle(.white)


                Divider()


                Text("Choose an icon")


                    .font(.headline)


                // Icon choices


                LazyVGrid(


                    columns: columns,


                    spacing: 8


                ) {


                    ForEach(IconOption.options) { option in


                        iconButton(option)
                    }
                }


                Divider()


                // Restore default icon


                Button("Restore automatic icon") {


                    appState.resetIcon(
                        for: eventTitle
                    )


                    appState.playHaptic()
                }


                // Remove personalization


                Button(


                    "Delete customization",


                    role: .destructive


                ) {


                    showDeleteConfirmation = true
                }


                // Finish configuration


                Button {


                    dismiss()


                } label: {


                    Label(


                        "Done",


                        systemImage:
                            "checkmark.circle.fill"
                    )


                    .foregroundStyle(.green)
                }
            }


            .padding(.horizontal, 5)
        }


        .background(Color.black)


        .confirmationDialog(


            "Delete customization?",


            isPresented: $showDeleteConfirmation,


            titleVisibility: .visible


        ) {


            Button(


                "Delete",


                role: .destructive


            ) {


                appState.deleteActivity(eventTitle)


                dismiss()
            }


            Button(


                "Cancel",


                role: .cancel


            ) {}


        } message: {


            Text(
                "The Apple Calendar event will not be deleted."
            )
        }
    }


    // MARK: - Individual icon


    private func iconButton(
        _ option: IconOption
    ) -> some View {


        let selected =
            appState.iconForTitle(eventTitle)
            == option.symbol


        return Button {


            appState.setIcon(


                option.symbol,


                for: eventTitle
            )


            appState.playHaptic()


        } label: {


            VStack(spacing: 5) {


                Image(
                    systemName: option.symbol
                )


                .font(.system(size: 36))


                .foregroundStyle(.cyan)


                Text(option.name)


                    .font(.caption2)


                    .foregroundStyle(.white)


                    .lineLimit(1)


                if selected {


                    Image(


                        systemName:
                            "checkmark.circle.fill"
                    )


                    .foregroundStyle(.green)


                } else {


                    Color.clear


                        .frame(height: 15)
                }
            }


            .frame(maxWidth: .infinity)


            .padding(.vertical, 8)


            .background(


                RoundedRectangle(
                    cornerRadius: 12
                )


                .fill(
                    Color.white.opacity(0.08)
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


                    lineWidth: 2
                )
            )
        }


        .buttonStyle(.plain)


        .accessibilityLabel(option.name)


        .accessibilityAddTraits(


            selected


            ? .isSelected


            : []
        )
    }
}
