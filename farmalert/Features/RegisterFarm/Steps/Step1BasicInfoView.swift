import SwiftUI

struct Step1BasicInfoView: View {
    @ObservedObject var vm: RegisterFarmViewModel
    var onNext: () -> Void

    @FocusState private var focusedField: Field?
    enum Field { case company, phone, email, workers }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header / progress
                VStack(alignment: .leading, spacing: 6) {
                    Text("Регистрация на ферма")
                        .font(.title2.bold())
                    Text("Стъпка 1 от 3")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    ProgressView(value: 1.0/3.0)
                }

                Group {
                    LabeledTextField(
                        title: "Име на корпорацията",
                        text: $vm.companyName,
                        placeholder: "напр. Агро Инвест АД",
                        error: vm.companyNameError
                    )
                    .focused($focusedField, equals: .company)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .phone }

                    LabeledTextField(
                        title: "Телефон за връзка",
                        text: $vm.contactPhone,
                        placeholder: "напр. 0888 123 456",
                        error: vm.contactPhoneError
                    )
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($focusedField, equals: .phone)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .email }

                    LabeledTextField(
                        title: "Имейл за връзка",
                        text: $vm.contactEmail,
                        placeholder: "name@example.com",
                        error: vm.contactEmailError
                    )
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.emailAddress)
                    .focused($focusedField, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focusedField = .workers }

                    LabeledTextField(
                        title: "Брой работници",
                        text: $vm.workerCount,
                        placeholder: "напр. 24",
                        error: vm.workerCountError
                    )
                    .keyboardType(.numberPad)
                    .focused($focusedField, equals: .workers)
                }

                Spacer(minLength: 8)
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button("Напред") {
                    Haptics.tap()
                    vm.assignStep1Errors()
                    if vm.step1IsValid { onNext() }
                }
                .buttonStyle(FilledPrimaryButtonStyle())
                .disabled(!vm.step1IsValid)
                .opacity(vm.step1IsValid ? 1 : 0.6)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(.thinMaterial)
            .overlay(Divider(), alignment: .top)
        }
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { DispatchQueue.main.async { focusedField = .company } }
        .onChange(of: vm.companyName) { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.contactPhone) { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.contactEmail) { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.workerCount) { _ in vm.clearErrorsForValidFields() }
    }
}

// MARK: - Reusable Labeled Field
private struct LabeledTextField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            TextField(placeholder, text: $text)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(.ultraThinMaterial)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(error == nil ? Color.secondary.opacity(0.15) : Color.red.opacity(0.6), lineWidth: 1)
                )

            if let err = error, !err.isEmpty {
                Text(err)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
