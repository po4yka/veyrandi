#if os(iOS)
    import SwiftUI

    struct NativeLifePagePresence: UIViewControllerRepresentable {
        let onChange: (Bool) -> Void

        func makeUIViewController(context: Context) -> Probe {
            let probe = Probe()
            probe.view.isUserInteractionEnabled = false
            probe.onChange = onChange
            return probe
        }

        func updateUIViewController(_ probe: Probe, context: Context) { probe.onChange = onChange }

        final class Probe: UIViewController {
            var onChange: (Bool) -> Void = { _ in }

            override func viewWillAppear(_ animated: Bool) {
                super.viewWillAppear(animated)
                if transitionCoordinator?.initiallyInteractive != true { onChange(true) }
            }

            override func viewDidAppear(_ animated: Bool) {
                super.viewDidAppear(animated)
                onChange(true)
            }

            override func viewDidDisappear(_ animated: Bool) {
                super.viewDidDisappear(animated)
                onChange(false)
            }
        }
    }
#endif
