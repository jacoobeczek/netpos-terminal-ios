import SwiftUI
import UIKit

enum TerminalState {
    case waiting   // Ekran: Zbliż kartę
    case processing // Ekran: Przetwarzanie
    case approved  // Ekran: Zaakceptowano
}

struct ContentView: View {
    @AppStorage("pcIP") private var pcIP: String = "192.168.1.112"
    @AppStorage("pcPort") private var pcPort: String = "8795"
    @State private var amount: String = "24,99 PLN"
    @State private var state: TerminalState = .waiting
    @State private var pulse: Bool = false
    @State private var showSettings: Bool = false

    var body: some View {
        ZStack {
            // Obudowa terminala
            Color(red: 0.08, green: 0.09, blue: 0.12).ignoresSafeArea()

            VStack(spacing: 24) {
                // Górny pasek terminala
                HStack {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 10, height: 10)
                        Text("NETPOS EFT TERMINAL")
                            .font(.caption.bold())
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    Button(action: { showSettings.toggle() }) {
                        Image(systemName: "gearshape.fill")
                            .foregroundColor(.gray)
                            .font(.title3)
                    }
                }
                .padding(.horizontal)

                // Wyświetlacz kwoty (ekran LCD terminala)
                VStack(spacing: 8) {
                    Text("DO ZAPŁATY")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    TextField("Kwota", text: $amount)
                        .font(.system(size: 40, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .foregroundColor(.white)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)
                .background(Color(red: 0.13, green: 0.15, blue: 0.20))
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
                .padding(.horizontal)

                Spacer()

                // Główny ekran animacji zbliżania / akceptacji
                Group {
                    switch state {
                    case .waiting:
                        VStack(spacing: 24) {
                            ZStack {
                                Circle()
                                    .stroke(Color.blue.opacity(0.3), lineWidth: 4)
                                    .frame(width: 170, height: 170)
                                    .scaleEffect(pulse ? 1.2 : 0.95)
                                    .opacity(pulse ? 0.0 : 0.8)
                                    .animation(.easeOut(duration: 1.5).repeatForever(autoreverses: false), value: pulse)

                                Circle()
                                    .fill(Color.blue.opacity(0.15))
                                    .frame(width: 150, height: 150)

                                Image(systemName: "wave.3.right.circle.fill")
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: 90, height: 90)
                                    .foregroundColor(.blue)
                            }
                            .onAppear { pulse = true }

                            Text("ZBLIŻ KARTĘ LUB TELEFON")
                                .font(.title3.bold())
                                .foregroundColor(.white)

                            Text("Dotknij ekranu, aby zasymulować zbliżenie")
                                .font(.footnote)
                                .foregroundColor(.gray)
                        }
                        .onTapGesture {
                            simulateCardTap()
                        }

                    case .processing:
                        VStack(spacing: 20) {
                            ProgressView()
                                .scaleEffect(2.0)
                                .tint(.orange)
                                .padding()
                            Text("AUTORYZACJA TRANSAKCJI...")
                                .font(.headline)
                                .foregroundColor(.orange)
                        }

                    case .approved:
                        VStack(spacing: 20) {
                            Image(systemName: "checkmark.circle.fill")
                                .resizable()
                                .scaledToFit()
                                .frame(width: 110, height: 110)
                                .foregroundColor(.green)
                                .transition(.scale)

                            Text("ZAAKCEPTOWANO")
                                .font(.title.bold())
                                .foregroundColor(.green)

                            Text("Dziękujemy za płatność")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                    }
                }

                Spacer()

                // Dolny pasek z logo kart płatniczych
                HStack(spacing: 20) {
                    Label("VISA", systemImage: "creditcard.fill")
                    Label("Mastercard", systemImage: "creditcard")
                    Label("BLIK", systemImage: "iphone.radiowaves.left.and.right")
                }
                .font(.caption.bold())
                .foregroundColor(.gray)
                .padding(.bottom, 16)
            }
            .padding(.top)
        }
        .sheet(isPresented: $showSettings) {
            NavigationView {
                Form {
                    Section(header: Text("Połączenie z komputerem POS")) {
                        TextField("Adres IP komputera", text: $pcIP)
                        TextField("Port (domyślnie 8795)", text: $pcPort)
                    }
                }
                .navigationTitle("Ustawienia Terminala")
                .toolbar {
                    Button("Gotowe") { showSettings = false }
                }
            }
        }
    }

    func simulateCardTap() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()

        withAnimation { state = .processing }
        sendApprovalToPC()

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            let successGen = UINotificationFeedbackGenerator()
            successGen.notificationOccurred(.success)
            withAnimation { state = .approved }

            // Powrót do ekranu "Zbliż kartę" po 3 sekundach
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                withAnimation { state = .waiting }
            }
        }
    }

    func sendApprovalToPC() {
        guard let url = URL(string: "http://\(pcIP):\(pcPort)/pay?status=approved") else { return }
        URLSession.shared.dataTask(with: url).resume()
    }
}
