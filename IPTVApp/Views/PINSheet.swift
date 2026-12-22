import SwiftUI

/// PIN belirleme, girme veya değiştirme penceresi.
struct PINSheet: View {

    enum Mode {
        case setup
        case unlock
        case change
    }

    let mode: Mode
    let parental: ParentalControl
    let onFinished: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var oldPIN = ""
    @State private var pin = ""
    @State private var confirmation = ""
    @State private var wrongPIN = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.title2.bold())

            Text(subtitle)
                .font(.callout)
                .foregroundStyle(.secondary)

            if mode == .change {
                SecureField("Mevcut PIN", text: $oldPIN)
                    .textFieldStyle(.roundedBorder)
            }

            SecureField(mode == .change ? "Yeni PIN" : "PIN", text: $pin)
                .textFieldStyle(.roundedBorder)

            if mode != .unlock {
                SecureField("PIN (tekrar)", text: $confirmation)
                    .textFieldStyle(.roundedBorder)
            }

            if wrongPIN {
                Text(mode == .change ? "Mevcut PIN yanlış." : "PIN yanlış.")
                    .font(.callout)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("İptal") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(mode == .unlock ? "Aç" : "Kaydet", action: submit)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!isValid)
            }
        }
        .padding(24)
        .frame(width: 360)
    }

    private var title: String {
        switch mode {
        case .setup: return "PIN Belirle"
        case .unlock: return "PIN Girin"
        case .change: return "PIN'i Değiştir"
        }
    }

    private var subtitle: String {
        switch mode {
        case .setup: return "Kilitli kategoriler için en az 4 haneli bir PIN belirleyin."
        case .unlock: return "Kilitli kategorileri açmak için PIN girin."
        case .change: return "Önce mevcut PIN'i, sonra yeni PIN'i girin."
        }
    }

    private var isValid: Bool {
        guard pin.count >= 4, pin.allSatisfy(\.isNumber) else { return false }
        switch mode {
        case .unlock:
            return true
        case .setup:
            return pin == confirmation
        case .change:
            return !oldPIN.isEmpty && pin == confirmation
        }
    }

    private func submit() {
        switch mode {
        case .setup:
            parental.setPIN(pin)
        case .unlock:
            guard parental.unlock(with: pin) else {
                wrongPIN = true
                pin = ""
                return
            }
        case .change:
            guard parental.changePIN(old: oldPIN, new: pin) else {
                wrongPIN = true
                oldPIN = ""
                return
            }
        }
        onFinished()
        dismiss()
    }
}
