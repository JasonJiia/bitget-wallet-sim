import Foundation

final class AppStore: ObservableObject {
    @Published var data: DemoData {
        didSet { save() }
    }

    @Published var priceTickEnabled: Bool = false {
        didSet { updateTicker() }
    }

    private var timer: Timer?
    private let fileURL: URL

    init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = docs.appendingPathComponent("demo-data.json")
        if let raw = try? Data(contentsOf: fileURL),
           let decoded = try? JSONDecoder().decode(DemoData.self, from: raw) {
            data = decoded
        } else {
            data = DemoData.makeDefault()
        }
    }

    deinit {
        timer?.invalidate()
    }

    private func save() {
        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let raw = try encoder.encode(data)
            try raw.write(to: fileURL, options: .atomic)
        } catch {
            // Keep the simulator running even if persistence fails.
        }
    }

    func reset() {
        data = DemoData.makeDefault()
    }

    func exportJSON() -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        guard let raw = try? encoder.encode(data) else { return "{}" }
        return String(data: raw, encoding: .utf8) ?? "{}"
    }

    @discardableResult
    func importJSON(_ text: String) -> Bool {
        guard let raw = text.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(DemoData.self, from: raw) else {
            return false
        }
        data = decoded
        return true
    }

    private func updateTicker() {
        timer?.invalidate()
        timer = nil
        guard priceTickEnabled else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
            guard let self else { return }
            for index in self.data.assets.indices {
                let drift = Double.random(in: -0.0015...0.0015)
                let price = self.data.assets[index].price
                self.data.assets[index].price = max(price * (1 + drift), 0.00000001)
            }
            self.data.contractPrice = max(self.data.contractPrice * (1 + Double.random(in: -0.0008...0.0008)), 0.01)
        }
    }
}
