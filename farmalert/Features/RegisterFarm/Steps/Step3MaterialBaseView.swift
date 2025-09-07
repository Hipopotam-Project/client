import SwiftUI
import CoreLocation

struct Step3MaterialBaseView: View {
    @ObservedObject var vm: RegisterFarmViewModel
    var onRegister: () -> Void

    @State private var isDrawing = false
    @State private var showError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header / progress
            VStack(alignment: .leading, spacing: 6) {
                Text("Материална база")
                    .font(.title2.bold())
                Text("Стъпка 3 от 3")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                ProgressView(value: 3.0/3.0)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            // Draw mode toggle
            HStack(spacing: 12) {
                if isDrawing {
                    Button("Спри чертане") {
                        Haptics.tap()
                        isDrawing.toggle()
                    }
                    .buttonStyle(FilledPrimaryButtonStyle())
                    .accessibilityLabel("Спри чертане")
                } else {
                    Button("Режим чертане") {
                        Haptics.tap()
                        isDrawing.toggle()
                    }
                    .buttonStyle(OutlineSecondaryButtonStyle())
                    .accessibilityLabel("Режим чертане")
                }

                Text(isDrawing
                     ? "Плъзнете върху картата, за да очертаете правоъгълник."
                     : "Включете „Режим чертане“, за да изберете област.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)

            // Map + drawing
            RectDrawingMapView(
                southWest: $vm.boundsSouthWest,
                northEast: $vm.boundsNorthEast,
                isDrawing: $isDrawing
            )
            .frame(height: 360)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .padding(.horizontal, 20)

            // Coordinates summary
            Group {
                if let sw = vm.boundsSouthWest, let ne = vm.boundsNorthEast {
                    let numFmt = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(5))
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Избрана област:")
                            .font(.subheadline.bold())
                        Text("SW: \(sw.latitude.formatted(numFmt)), \(sw.longitude.formatted(numFmt))")
                        Text("NE: \(ne.latitude.formatted(numFmt)), \(ne.longitude.formatted(numFmt))")
                    }
                    .font(.footnote)
                } else {
                    Text("Не е избрана област.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 20)

            Spacer(minLength: 0)
        }
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 12) {
                Button {
                    Haptics.tap()
                    isDrawing = false
                    Task {
                        let ok = await vm.submitRegistration()
                        if ok {
                            onRegister()
                        } else {
                            showError = true
                        }
                    }
                } label: {
                    HStack(spacing: 8) {
                        if vm.isSubmitting {
                            ProgressView()
                                .scaleEffect(0.9)
                        }
                        Text("Регистрирай ферма")
                    }
                }
                .buttonStyle(FilledPrimaryButtonStyle())
                .disabled(!vm.step3IsValid || vm.isSubmitting)
                .opacity((vm.step3IsValid && !vm.isSubmitting) ? 1 : 0.6)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(.thinMaterial)
            .overlay(Divider(), alignment: .top)
        }
        .alert("Грешка", isPresented: $showError, actions: {
            Button("Добре", role: .cancel) {}
        }, message: {
            Text(vm.submitError ?? "Възникна грешка.")
        })
        .navigationTitle("Регистрация")
        .navigationBarTitleDisplayMode(.inline)
    }
}
