import Foundation

extension GatewaySettingsSection {
    func deploySuccessSuffix(pairingLink: String?) -> String {
        pairingLink == nil
            ? "" : " The installer printed a pairing code."
    }

    func tailscaleTokenHint(authToken: String?) -> String {
        (authToken?.isEmpty == false)
            ? " Bearer token captured into the form."
            : " Paste the bearer token from the host if auth is enabled."
    }
}
