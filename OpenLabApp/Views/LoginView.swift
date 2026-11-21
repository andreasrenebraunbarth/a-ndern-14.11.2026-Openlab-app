import SwiftUI

struct AuthLoginView: View {
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isSecure: Bool = true

    var body: some View {
        NavigationStack {
            Form {
                Section("Anmeldung") {
                    TextField("E-Mail", text: $email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)

                    HStack {
                        if isSecure {
                            SecureField("Passwort", text: $password)
                        } else {
                            TextField("Passwort", text: $password)
                        }
                        Button {
                            isSecure.toggle()
                        } label: {
                            Image(systemName: isSecure ? "eye.slash" : "eye")
                                .foregroundColor(.gray)
                        }
                    }
                }
                Section {
                    Button("Login") {
                        // Placeholder action for login button
                    }
                    .disabled(email.isEmpty || password.isEmpty)
                } footer: {
                    Text("Bitte Zugangsdaten eingeben.")
                }
            }
            .navigationTitle("Login")
        }
    }
}

#Preview {
    AuthLoginView()
}
