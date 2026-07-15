import Foundation
import UIKit
import GameController

// This class is a coordinator (and module entrance), coordinating other concrete classes

class PlayInput {
    static let shared = PlayInput()

    static var touchQueue = DispatchQueue.init(label: "playcover.toucher",
                                               qos: .userInteractive,
                                               autoreleaseFrequency: .workItem)

    @objc func drainMainDispatchQueue() {
        _dispatch_main_queue_callback_4CF(nil)
    }

    func initialize() {
        // drain the dispatch queue every frame for responding to GCController events
        let displaylink = CADisplayLink(target: self, selector: #selector(drainMainDispatchQueue))
        displaylink.add(to: .main, forMode: .common)

        if PlaySettings.shared.disableBuiltinMouse {
            simulateGCMouseDisconnect()
        }

        // Native path: no touch keymapping — Option grabs mouse + orange reticle
        if !PlaySettings.shared.keymapping {
            NativePointerAssist.shared.install()
            return
        }

        let centre = NotificationCenter.default
        let main = OperationQueue.main

        centre.addObserver(forName: NSNotification.Name(rawValue: "NSWindowDidBecomeKeyNotification"), object: nil,
            queue: main) { _ in
            if mode.cursorHidden() {
                AKInterface.shared!.warpCursor()
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 5, qos: .utility) {
            if mode.cursorHidden() || !ActionDispatcher.cursorHideNecessary {
                return
            }
            Toast.initialize()
        }
        mode.initialize()
    }

    private func simulateGCMouseDisconnect() {
        NotificationCenter.default.addObserver(
            forName: .GCMouseDidConnect,
            object: nil,
            queue: .main
        ) { nofitication in
            guard let mouse = nofitication.object as? GCMouse else {
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(1)) {
                NotificationCenter.default.post(name: .GCMouseDidDisconnect, object: mouse)
                mouse.mouseInput?.leftButton.pressedChangedHandler = nil
                mouse.mouseInput?.leftButton.valueChangedHandler = nil
                mouse.mouseInput?.rightButton?.pressedChangedHandler = nil
                mouse.mouseInput?.rightButton?.valueChangedHandler = nil
                mouse.mouseInput?.middleButton?.pressedChangedHandler = nil
                mouse.mouseInput?.middleButton?.valueChangedHandler = nil
                mouse.mouseInput?.auxiliaryButtons?.forEach { button in
                    button.pressedChangedHandler = nil
                    button.valueChangedHandler = nil
                }
                mouse.mouseInput?.scroll.valueChangedHandler = nil
                mouse.mouseInput?.mouseMovedHandler = nil
            }
        }
    }
}

/// Mouse capture for apps that want native (non-keymapped) input.
/// Option toggles grab; while grabbed, OS cursor is hidden and an orange dot marks the aim point.
final class NativePointerAssist {
    static let shared = NativePointerAssist()

    private var captured = false
    private weak var reticle: UIView?
    private weak var hostWindow: UIWindow?
    private var installed = false

    func install() {
        guard !installed else { return }
        installed = true

        guard let plugin = AKInterface.shared else {
            // Plugin loads with the app; retry shortly if needed
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                self?.installed = false
                self?.install()
            }
            return
        }

        // keyboard handler always returns false so keys pass through to the game.
        // swapMode handles Option for grab/ungrab and returns true to consume Option.
        plugin.setupKeyboard(
            keyboard: { _, _, _, _ in false },
            swapMode: { [weak self] in
                self?.toggleCapture()
                return true
            }
        )

        // Keep reticle centered when window becomes key while grabbed
        NotificationCenter.default.addObserver(
            forName: NSNotification.Name(rawValue: "NSWindowDidBecomeKeyNotification"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            guard let self, self.captured else { return }
            AKInterface.shared?.warpCursor()
            self.layoutReticle()
        }

        // Delay toast so window exists
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            Toast.showHint(
                title: "Native mouse",
                text: ["Press ⌥ Option to grab / release the cursor",
                       "Orange dot = aim while grabbed"],
                timeout: 4
            )
        }
    }

    private func toggleCapture() {
        captured.toggle()
        if captured {
            grab()
        } else {
            release()
        }
    }

    private func grab() {
        AKInterface.shared?.hideCursor()
        showReticle()
    }

    private func release() {
        AKInterface.shared?.unhideCursor()
        hideReticle()
    }

    private func showReticle() {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.ensureReticle()
            self.reticle?.isHidden = false
            self.layoutReticle()
        }
    }

    private func hideReticle() {
        DispatchQueue.main.async { [weak self] in
            self?.reticle?.isHidden = true
        }
    }

    private func ensureReticle() {
        if let reticle, reticle.superview != nil {
            return
        }
        guard let window = screen.keyWindow ?? UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first(where: { $0.isKeyWindow }) ?? UIApplication.shared.connectedScenes
            .compactMap({ $0 as? UIWindowScene })
            .flatMap({ $0.windows })
            .first else {
            return
        }
        hostWindow = window

        let size: CGFloat = 12
        let dot = UIView(frame: CGRect(x: 0, y: 0, width: size, height: size))
        dot.backgroundColor = UIColor.orange
        dot.layer.cornerRadius = size / 2
        dot.layer.borderWidth = 1.5
        dot.layer.borderColor = UIColor.white.withAlphaComponent(0.9).cgColor
        dot.isUserInteractionEnabled = false
        dot.layer.zPosition = 10_000
        // Soft glow
        dot.layer.shadowColor = UIColor.orange.cgColor
        dot.layer.shadowOpacity = 0.9
        dot.layer.shadowRadius = 4
        dot.layer.shadowOffset = .zero

        window.addSubview(dot)
        reticle = dot
    }

    private func layoutReticle() {
        guard let reticle else { return }
        let window = reticle.superview ?? hostWindow
        guard let window else { return }
        // Aim point is window center while mouse is associated (warp keeps CG cursor there)
        reticle.center = CGPoint(x: window.bounds.midX, y: window.bounds.midY)
        window.bringSubviewToFront(reticle)
    }
}
