import SwiftUI

struct FarmerSignUpView: View {
    @StateObject private var vm = FarmerSignUpViewModel()

    var onSubmit: (() -> Void)? = nil
    var onSignInTap: (() -> Void)? = nil

    @FocusState private var focus: Field?
    enum Field { case fullName, email, phone, password, confirmPassword, farmCode }

    @State private var showPassword = false
    @State private var showConfirm  = false
    @State private var showError    = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Регистрация на фермер")
                        .font(.title2.bold())
                    Text("Създайте акаунт, за да влезете във вашата ферма")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                Group {
                    LabeledTextField(
                        title: "Име и фамилия",
                        text: $vm.fullName,
                        placeholder: "напр. Иван Иванов",
                        error: vm.fullNameError
                    )
                    .focused($focus, equals: .fullName)
                    .submitLabel(.next)
                    .onSubmit { focus = .email }

                    LabeledTextField(
                        title: "Имейл",
                        text: $vm.email,
                        placeholder: "name@example.com",
                        error: vm.emailError
                    )
                    .keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .textContentType(.emailAddress)
                    .focused($focus, equals: .email)
                    .submitLabel(.next)
                    .onSubmit { focus = .phone }

                    LabeledTextField(
                        title: "Телефон",
                        text: $vm.phone,
                        placeholder: "напр. 0888 123 456",
                        error: vm.phoneError
                    )
                    .keyboardType(.phonePad)
                    .textContentType(.telephoneNumber)
                    .focused($focus, equals: .phone)
                    .submitLabel(.next)
                    .onSubmit { focus = .password }

                    SecureLabeledField(
                        title: "Парола",
                        text: $vm.password,
                        placeholder: "••••••••",
                        error: vm.passwordError,
                        isSecure: !showPassword,
                        toggle: { showPassword.toggle() }
                    )
                    .focused($focus, equals: .password)
                    .submitLabel(.next)
                    .onSubmit { focus = .confirmPassword }

                    SecureLabeledField(
                        title: "Потвърди парола",
                        text: $vm.confirmPassword,
                        placeholder: "••••••••",
                        error: vm.confirmPasswordError,
                        isSecure: !showConfirm,
                        toggle: { showConfirm.toggle() }
                    )
                    .focused($focus, equals: .confirmPassword)
                    .submitLabel(.next)
                    .onSubmit { focus = .farmCode }

                    LabeledTextField(
                        title: "Код за вход към ферма",
                        text: $vm.farmCode,
                        placeholder: "например 137823",
                        error: vm.farmCodeError
                    )
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .focused($focus, equals: .farmCode)
                    .submitLabel(.done)
                }
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    Task {
                        let ok = await vm.submitRegistration()
                        if ok {
                            onSubmit?()
                        } else {
                            showError = true
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if vm.isSubmitting { ProgressView().scaleEffect(0.9) }
                        Text("Регистрирай се")
                    }
                }
                .buttonStyle(FilledPrimaryButtonStyle())
                .disabled(vm.isSubmitting)
                .opacity(vm.isSubmitting ? 0.6 : 1)

                HStack(spacing: 4) {
                    Text("Вече имате акаунт?")
                        .foregroundStyle(.secondary)
                    Button("Вход") {
                        Haptics.tap()
                        onSignInTap?()
                    }
                    .buttonStyle(.plain)
                    .underline()
                }
                .font(.footnote)
                .padding(.top, 2)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(.thinMaterial)
            .overlay(Divider(), alignment: .top)
        }
        .alert("Грешка", isPresented: $showError, actions: {
            Button("Опитайте отново") {
                Task {
                    let ok = await vm.submitRegistration()
                    if ok { onSubmit?() } else { showError = true }
                }
            }
            Button("Затвори", role: .cancel) { }
        }, message: {
            Text(vm.submitError ?? "Възникна грешка.")
        })
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { DispatchQueue.main.async { focus = .fullName } }
        .onChange(of: vm.fullName)          { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.email)             { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.phone)             { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.password)          { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.confirmPassword)   { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.farmCode)          { _ in vm.clearErrorsForValidFields() }
    }
}

// MARK: - Reusable fields
private struct LabeledTextField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .padding(12)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.ultraThinMaterial))
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(error == nil ? Color.secondary.opacity(0.15) : Color.red.opacity(0.6), lineWidth: 1)
                )
            if let err = error, !err.isEmpty {
                Text(err).font(.footnote).foregroundStyle(.red)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

private struct SecureLabeledField: View {
    let title: String
    @Binding var text: String
    let placeholder: String
    let error: String?
    let isSecure: Bool
    let toggle: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title).font(.subheadline).foregroundStyle(.secondary)
            HStack(spacing: 8) {
                Group {
                    if isSecure { SecureField(placeholder, text: $text) }
                    else        { TextField(placeholder, text: $text) }
                }
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                Button(action: toggle) {
                    Image(systemName: isSecure ? "eye.slash.fill" : "eye.fill")
                        .imageScale(.medium).foregroundStyle(.secondary).padding(6)
                }
                .buttonStyle(.plain)
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(.ultraThinMaterial))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(error == nil ? Color.secondary.opacity(0.15) : Color.red.opacity(0.6), lineWidth: 1)
            )
            if let err = error, !err.isEmpty {
                Text(err).font(.footnote).foregroundStyle(.red)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
