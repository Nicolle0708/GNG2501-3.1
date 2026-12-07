//
//  IconPickerView.swift
//  ClearCue Watch App
//  Shows 16 icons for personalisation so they dont have to choose an icon every single time for the same event

import SwiftUI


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
            symbol: "book.fill",
            name: "Book"
        ),


        IconOption(
            symbol: "atom",
            name: "Science"
        ),


        IconOption(
            symbol: "graduationcap.fill",
            name: "School"
        ),


        IconOption(
            symbol: "flask.fill",
            name: "Laboratory"
        ),


        IconOption(
            symbol: "laptopcomputer",
            name: "Computer"
        ),


        IconOption(
            symbol: "figure.run",
            name: "Sports"
        ),


        IconOption(
            symbol: "fork.knife",
            name: "Meal"
        ),


        IconOption(
            symbol: "music.note",
            name: "Music"
        ),


        IconOption(
            symbol: "bus.fill",
            name: "Bus"
        ),


        IconOption(
            symbol: "paintpalette.fill",
            name: "Art"
        ),


        IconOption(
            symbol: "cross.case.fill",
            name: "Medical"
        ),


        IconOption(
            symbol: "backpack.fill",
            name: "Backpack"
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
            symbol: "calendar",
            name: "Calendar"
        )
    ]
}


struct IconPickerView: View {


    @EnvironmentObject var appState: AppState


    @Environment(\.dismiss)
    private var dismiss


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


                Text("Choose an icon")
                    .font(.headline)


                LazyVGrid(
                    columns: columns,
                    spacing: 8
                ) {


                    ForEach(IconOption.options) { option in


                        Button {


                            appState.setIcon(
                                option.symbol,
                                for: eventTitle
                            )


                            appState.playHaptic()


                            dismiss()


                        } label: {


                            VStack(spacing: 5) {


                                Image(
                                    systemName: option.symbol
                                )


                                .font(.system(size: 38))


                                .foregroundStyle(.cyan)


                                Text(option.name)


                                    .font(.caption2)


                                    .foregroundStyle(.white)


                                    .lineLimit(1)
                            }


                            .frame(
                                maxWidth: .infinity
                            )


                            .padding(.vertical, 8)


                            .background(
                                RoundedRectangle(
                                    cornerRadius: 12
                                )


                                .fill(Color.white.opacity(0.08))
                            )
                        }


                        .buttonStyle(.plain)


                        .accessibilityLabel(option.name)
                    }
                }


                Button("Use automatic icon") {


                    appState.resetIcon(
                        for: eventTitle
                    )


                    dismiss()
                }
            }


            .padding(.horizontal, 4)
        }


        .background(Color.black)
    }
}
