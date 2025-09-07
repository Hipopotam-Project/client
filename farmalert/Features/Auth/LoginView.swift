import SwiftUI

struct LoginView: View {
    @StateObject private var vm = LoginViewModel()
    var onSubmit: (() -> Void)? = nil
    var onBackToSignUp: (() -> Void)? = nil

    @FocusState private var focus: Field?
    enum Field { case email, password }

    @State private var showPassword = false
    @State private var showError    = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Вход")
                        .font(.title2.bold())
                    Text("Въведете имейл и парола, за да продължите")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                LabeledTextField(
                    title: "Имейл",
                    text: $vm.email,
                    placeholder: "name@example.com",
                    error: vm.emailError
                )
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .textContentType(.username)
                .focused($focus, equals: .email)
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
                .textContentType(.password)
                .focused($focus, equals: .password)
                .submitLabel(.go)
                .onSubmit {
                    Task {
                        let ok = await vm.submitLogin()
                        if ok { onSubmit?() } else { showError = true }
                    }
                }
            }
            .padding(20)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    Task {
                        let ok = await vm.submitLogin()
                        if ok {
                            onSubmit?()
                        } else {
                            showError = true
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if vm.isSubmitting { ProgressView().scaleEffect(0.9) }
                        Text("Вход")
                    }
                }
                .buttonStyle(FilledPrimaryButtonStyle())
                .disabled(vm.isSubmitting)
                .opacity(vm.isSubmitting ? 0.6 : 1)

                HStack(spacing: 4) {
                    Text("Нямате акаунт?")
                        .foregroundStyle(.secondary)
                    Button("Регистрирайте се") {
                        Haptics.tap()
                        onBackToSignUp?()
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
                    let ok = await vm.submitLogin()
                    if ok { onSubmit?() } else { showError = true }
                }
            }
            Button("Затвори", role: .cancel) { }
        }, message: {
            Text(vm.submitError ?? "Възникна грешка.")
        })
        .navigationTitle("Вход")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { DispatchQueue.main.async { focus = .email } }
        .onChange(of: vm.email)    { _ in vm.clearErrorsForValidFields() }
        .onChange(of: vm.password) { _ in vm.clearErrorsForValidFields() }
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
