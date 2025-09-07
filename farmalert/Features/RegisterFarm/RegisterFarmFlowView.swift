import SwiftUI

struct RegisterFarmFlowView: View {
    @StateObject private var vm = RegisterFarmViewModel()
    @State private var step: Step = .step1
    @Environment(\.dismiss) private var dismiss

    enum Step: Hashable {
        case step1
        case step2
        case step3
        case thankYou
    }

    var body: some View {
        Group {
            switch step {
            case .step1:
                Step1BasicInfoView(vm: vm) {
                    step = .step2
                }

            case .step2:
                Step2AnimalsView(vm: vm) {
                    step = .step3
                }

            case .step3:
                Step3MaterialBaseView(vm: vm) {
                    // TODO: submit payload to API here if needed.
                    // On success → go to Thank You screen:
                    step = .thankYou
                }

            case .thankYou:
                ThankYouView()
                    .safeAreaInset(edge: .bottom) {
                        // Optional: primary action to return home
                        VStack(spacing: 12) {
                            Button("Към начало") {
                                Haptics.tap()
                                // Close the flow
                                dismiss()
                            }
                            .buttonStyle(FilledPrimaryButtonStyle())
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 16)
                        .background(.thinMaterial)
                        .overlay(Divider(), alignment: .top)
                    }
            }
        }
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
    }
}
