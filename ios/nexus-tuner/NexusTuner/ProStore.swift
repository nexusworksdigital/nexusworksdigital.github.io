import Foundation
import StoreKit

/// Nexus Tuner Pro na App Store: compra única (não consumível) "nexus_tuner_pro",
/// com StoreKit 2. Responde ao JavaScript no mesmo formato do Android:
/// `{owned, price, available, state}`.
final class ProStore {
    static let productId = "nexus_tuner_pro"
    private static let ownedKey = "nexusProOwned"

    var onChange: ((String) -> Void)?

    private var owned = UserDefaults.standard.bool(forKey: ProStore.ownedKey)
    private var price = ""
    private var available = false
    private var product: Product?
    private var updates: Task<Void, Never>?

    func statusJSON(state: String = "") -> String {
        let o: [String: Any] = ["owned": owned, "price": price, "available": available, "state": state]
        let d = (try? JSONSerialization.data(withJSONObject: o)) ?? Data("{}".utf8)
        return String(data: d, encoding: .utf8) ?? "{}"
    }

    private func emit(_ state: String = "") {
        let json = statusJSON(state: state)
        DispatchQueue.main.async { self.onChange?(json) }
    }

    private func setOwned(_ v: Bool) {
        owned = v
        UserDefaults.standard.set(v, forKey: Self.ownedKey)
    }

    func start() {
        // compras feitas fora do app (outro aparelho, pedido aprovado depois, reembolso)
        updates = Task.detached { [weak self] in
            for await result in Transaction.updates {
                await self?.handle(result)
            }
        }
        Task { await self.load() }
    }

    private func load() async {
        do {
            let list = try await Product.products(for: [Self.productId])
            product = list.first
            available = product != nil
            if let p = product { price = p.displayPrice }
        } catch {
            available = false
        }
        await refreshEntitlement()
        emit()
    }

    /// Confere, sem pedir senha, se esta Apple ID já tem o Pro.
    private func refreshEntitlement() async {
        var has = false
        for await result in Transaction.currentEntitlements {
            if case .verified(let t) = result, t.productID == Self.productId, t.revocationDate == nil {
                has = true
            }
        }
        // só desliga se a App Store respondeu (sem internet, mantém o que estava salvo)
        if has || available { setOwned(has) }
    }

    private func handle(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let t) = result, t.productID == Self.productId else { return }
        setOwned(t.revocationDate == nil)
        await t.finish()
        emit()
    }

    func buy() {
        Task {
            if product == nil { await load() }
            guard let p = product else { emit("unavailable"); return }
            do {
                switch try await p.purchase() {
                case .success(let result):
                    if case .verified(let t) = result {
                        setOwned(true)
                        await t.finish()
                        emit()
                    } else {
                        emit("error")
                    }
                case .pending:
                    emit("pending")
                case .userCancelled:
                    emit()
                @unknown default:
                    emit()
                }
            } catch {
                emit("error")
            }
        }
    }

    /// "Já comprei: restaurar compra" — sincroniza com a App Store (pode pedir a senha).
    func restore() {
        Task {
            try? await AppStore.sync()
            await refreshEntitlement()
            emit(owned ? "" : "notfound")
        }
    }
}
