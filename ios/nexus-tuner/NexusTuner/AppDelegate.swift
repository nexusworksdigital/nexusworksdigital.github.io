import UIKit
import AVFoundation

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Microfone e som ao mesmo tempo (afinador + metrônomo + nota de referência),
        // saindo pelo alto-falante e não pelo fone de ouvido do telefone.
        let s = AVAudioSession.sharedInstance()
        try? s.setCategory(.playAndRecord, mode: .default,
                           options: [.defaultToSpeaker, .allowBluetoothA2DP, .mixWithOthers])
        try? s.setActive(true)

        let w = UIWindow(frame: UIScreen.main.bounds)
        w.rootViewController = WebViewController()
        w.makeKeyAndVisible()
        window = w
        return true
    }

    func applicationDidBecomeActive(_ application: UIApplication) {
        // tela sempre acesa enquanto o app está aberto (afinar e tocar com o metrônomo)
        application.isIdleTimerDisabled = true
        (window?.rootViewController as? WebViewController)?.resume()
    }

    func applicationWillResignActive(_ application: UIApplication) {
        application.isIdleTimerDisabled = false
        (window?.rootViewController as? WebViewController)?.pause()
    }
}
