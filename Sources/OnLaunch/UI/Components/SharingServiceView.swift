#if os(macOS)
    import AppKit
    import SwiftUI

    private struct SharingServiceView: NSViewRepresentable {
        @Binding var items: [Any]

        func makeNSView(context _: Context) -> NSView { NSView() }

        func makeCoordinator() -> Coordinator { Coordinator() }

        func updateNSView(_ view: NSView, context: Context) {
            guard !items.isEmpty, context.coordinator.picker == nil else { return }
            let picker = NSSharingServicePicker(items: items)
            context.coordinator.picker = picker
            picker.delegate = context.coordinator
            // Defer presentation and binding changes until SwiftUI finishes updating.
            DispatchQueue.main.async {
                items = []
                picker.show(relativeTo: view.bounds, of: view, preferredEdge: .minY)
            }
        }

        final class Coordinator: NSObject, NSSharingServicePickerDelegate {
            var picker: NSSharingServicePicker?

            func sharingServicePicker(_: NSSharingServicePicker, didChoose _: NSSharingService?) {
                picker = nil
            }
        }
    }

    extension View {
        func shareSheet(items: Binding<[Any]>) -> some View {
            background(SharingServiceView(items: items))
        }
    }
#endif
