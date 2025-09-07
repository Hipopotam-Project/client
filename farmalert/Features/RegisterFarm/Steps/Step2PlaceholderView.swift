import SwiftUI

struct Step2AnimalsView: View {
    @ObservedObject var vm: RegisterFarmViewModel
    var onNext: () -> Void

    @FocusState private var focused: Field?
    enum Field { case cattle, small, pigs, horses, poultry }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header / progress
                VStack(alignment: .leading, spacing: 6) {
                    Text("Типове отглеждани животни")
                        .font(.title2.bold())
                    Text("Стъпка 2 от 3")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ProgressView(value: 2.0/3.0)
                }

                // Inputs
                VStack(spacing: 12) {
                    NumberRow(icon: "🐄", title: "Едър рогат", text: $vm.cattle, error: vm.cattleError)
                        .focused($focused, equals: .cattle)
                        .submitLabel(.next)
                        .onSubmit { focused = .small }

                    NumberRow(icon: "🐑", title: "Дребен рогат", text: $vm.smallRuminants, error: vm.smallRuminantsError)
                        .focused($focused, equals: .small)
                        .submitLabel(.next)
                        .onSubmit { focused = .pigs }

                    NumberRow(icon: "🐖", title: "Прасета", text: $vm.pigs, error: vm.pigsError)
                        .focused($focused, equals: .pigs)
                        .submitLabel(.next)
                        .onSubmit { focused = .horses }

                    NumberRow(icon: "🐎", title: "Коневъдство", text: $vm.horses, error: vm.horsesError)
                        .focused($focused, equals: .horses)
                        .submitLabel(.next)
                        .onSubmit { focused = .poultry }

                    NumberRow(icon: "🐔", title: "Птицевъдство", text: $vm.poultry, error: vm.poultryError)
                        .focused($focused, equals: .poultry)
                        .submitLabel(.done)
                }
                .padding(16)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(.secondary.opacity(0.15), lineWidth: 1)
                )

                Spacer(minLength: 8)
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button("Напред") {
                    Haptics.tap()
                    vm.assignStep2Errors()
                    if vm.step2IsValid { onNext() }
                }
                .buttonStyle(FilledPrimaryButtonStyle())
                .disabled(!vm.step2IsValid)
                .opacity(vm.step2IsValid ? 1 : 0.6)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(.thinMaterial)
            .overlay(Divider(), alignment: .top)
        }
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { DispatchQueue.main.async { focused = .cattle } }
        .onChange(of: vm.cattle) { _ in vm.clearStep2ErrorsForValidFields() }
        .onChange(of: vm.smallRuminants) { _ in vm.clearStep2ErrorsForValidFields() }
        .onChange(of: vm.pigs) { _ in vm.clearStep2ErrorsForValidFields() }
        .onChange(of: vm.horses) { _ in vm.clearStep2ErrorsForValidFields() }
        .onChange(of: vm.poultry) { _ in vm.clearStep2ErrorsForValidFields() }
    }
}

// Reusable number row with icon (same as before)
private struct NumberRow: View {
    let icon: String
    let title: String
    @Binding var text: String
    let error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 12) {
                Text(icon)
                    .font(.system(size: 20))
                    .frame(width: 28, height: 28)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    TextField("0", text: $text)
                        .keyboardType(.numberPad)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .padding(10)
                        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(.thinMaterial))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(error == nil ? Color.secondary.opacity(0.15) : Color.red.opacity(0.6), lineWidth: 1)
                        )
                }
            }

            if let err = error, !err.isEmpty {
                Text(err).font(.footnote).foregroundStyle(.red)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
