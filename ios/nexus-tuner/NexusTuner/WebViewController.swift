import UIKit
import WebKit

/// Mostra o Nexus Tuner (o mesmo app web do site, embutido no app) e liga a
/// ponte `window.NexusAndroid` — mesmo nome do app Android, para o JavaScript
/// não precisar saber em que aparelho está.
final class WebViewController: UIViewController, WKUIDelegate, WKNavigationDelegate, WKScriptMessageHandler {
    static let scheme = "app"
    static let host = "localhost"
    private static let fundo = UIColor(red: 0x0B / 255, green: 0x0E / 255, blue: 0x13 / 255, alpha: 1)

    private var web: WKWebView!
    private let pro = ProStore()

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func loadView() {
        let root = UIView()
        root.backgroundColor = Self.fundo
        view = root

        let cfg = WKWebViewConfiguration()
        cfg.setURLSchemeHandler(LocalFiles(), forURLScheme: Self.scheme)
        cfg.allowsInlineMediaPlayback = true
        cfg.mediaTypesRequiringUserActionForPlayback = []
        cfg.applicationNameForUserAgent = "NexusTunerApp/\(Self.versionName) NexusTunerIOS"

        let ucc = cfg.userContentController
        ucc.add(self, name: "nexus")
        // A ponte precisa existir antes do script da página rodar.
        ucc.addUserScript(WKUserScript(source: Self.bridgeJS(pro.statusJSON()),
                                       injectionTime: .atDocumentStart, forMainFrameOnly: true))

        web = WKWebView(frame: .zero, configuration: cfg)
        web.isOpaque = false
        web.backgroundColor = Self.fundo
        web.scrollView.backgroundColor = Self.fundo
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        web.uiDelegate = self
        web.navigationDelegate = self
        web.allowsLinkPreview = false
        web.translatesAutoresizingMaskIntoConstraints = false
        root.addSubview(web)
        // longe da barra de status, da ilha da câmera e da barra de início
        let g = root.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            web.topAnchor.constraint(equalTo: g.topAnchor),
            web.bottomAnchor.constraint(equalTo: g.bottomAnchor),
            web.leadingAnchor.constraint(equalTo: g.leadingAnchor),
            web.trailingAnchor.constraint(equalTo: g.trailingAnchor),
        ])
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        pro.onChange = { [weak self] json in self?.js("window.nexusPro && window.nexusPro(\(json))") }
        pro.start()
        web.load(URLRequest(url: URL(string: "\(Self.scheme)://\(Self.host)/index.html")!))
    }

    func pause() { js("window.nexusPause && window.nexusPause()") }
    func resume() { js("window.nexusResume && window.nexusResume()") }

    private func js(_ code: String) {
        DispatchQueue.main.async { self.web?.evaluateJavaScript(code, completionHandler: nil) }
    }

    static var versionName: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
    static var versionCode: Int {
        Int(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1") ?? 1
    }

    /// `window.NexusAndroid` com as mesmas funções do Android. As chamadas que
    /// precisam responder na hora (status do Pro, versão) usam valores já
    /// conhecidos; as respostas da App Store chegam por `window.nexusPro(...)`.
    private static func bridgeJS(_ proJSON: String) -> String {
        """
        (function(){
          var post = function(m){ try { window.webkit.messageHandlers.nexus.postMessage(m); } catch(e){} };
          window.__nexusProStatus = \(proJSON);
          window.NexusAndroid = {
            versionCode: function(){ return \(versionCode); },
            versionName: function(){ return '\(versionName)'; },
            canSelfUpdate: function(){ return false; },
            startUpdate: function(){},
            proStatus: function(){ return JSON.stringify(window.__nexusProStatus || {}); },
            buyPro: function(){ post({cmd:'buy'}); },
            restorePro: function(){ post({cmd:'restore'}); }
          };
          var prev = null;
          Object.defineProperty(window, 'nexusPro', {
            configurable: true,
            get: function(){ return function(o){ window.__nexusProStatus = Object.assign({}, window.__nexusProStatus, o, {state:''}); if (prev) prev(o); }; },
            set: function(f){ prev = f; }
          });
        })();
        """
    }

    // MARK: mensagens do JavaScript
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any], let cmd = body["cmd"] as? String else { return }
        switch cmd {
        case "buy": pro.buy()
        case "restore": pro.restore()
        default: break
        }
    }

    // MARK: microfone (iOS 15+): o próprio app já pediu a permissão do sistema
    @available(iOS 15.0, *)
    func webView(_ webView: WKWebView, requestMediaCapturePermissionFor origin: WKSecurityOrigin,
                 initiatedByFrame frame: WKFrameInfo, type: WKMediaCaptureType,
                 decisionHandler: @escaping (WKPermissionDecision) -> Void) {
        decisionHandler(origin.host == Self.host ? .grant : .deny)
    }

    // MARK: links externos (site, e-mail, loja) abrem fora do app
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.cancel) }
        if url.scheme == Self.scheme { return decisionHandler(.allow) }
        if navigationAction.navigationType == .linkActivated || navigationAction.targetFrame == nil {
            UIApplication.shared.open(url)
            return decisionHandler(.cancel)
        }
        decisionHandler(.allow)
    }

    // window.open(...) → abre no Safari
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                 for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url { UIApplication.shared.open(url) }
        return nil
    }

    // página carregada: manda o status atual do Pro (preço vindo da App Store)
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        js("window.nexusPro && window.nexusPro(\(pro.statusJSON()))")
    }

    // se o sistema matar o processo da página (pouca memória), recarrega
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) { webView.reload() }
}

/// Serve os arquivos do app (pasta "www" dentro do pacote) em app://localhost/.
final class LocalFiles: NSObject, WKURLSchemeHandler {
    private let root = Bundle.main.resourceURL!.appendingPathComponent("www")

    func webView(_ webView: WKWebView, start task: WKURLSchemeTask) {
        guard let url = task.request.url else { return }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let file = root.appendingPathComponent(String(path.dropFirst())).standardizedFileURL
        guard file.path.hasPrefix(root.standardizedFileURL.path),
              let data = try? Data(contentsOf: file) else {
            task.didReceive(HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
            task.didFinish()
            return
        }
        let headers = ["Content-Type": Self.mime(file.pathExtension),
                       "Content-Length": String(data.count),
                       "Cache-Control": "no-cache"]
        task.didReceive(HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: headers)!)
        task.didReceive(data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: WKURLSchemeTask) {}

    private static func mime(_ ext: String) -> String {
        switch ext.lowercased() {
        case "html": return "text/html; charset=utf-8"
        case "js": return "text/javascript; charset=utf-8"
        case "css": return "text/css; charset=utf-8"
        case "json", "webmanifest": return "application/json"
        case "png": return "image/png"
        case "svg": return "image/svg+xml"
        case "woff": return "font/woff"
        case "woff2": return "font/woff2"
        case "mp3": return "audio/mpeg"
        case "wav": return "audio/wav"
        default: return "application/octet-stream"
        }
    }
}
