# ``OnLaunch``

Display update notices, warnings, and maintenance messages in iOS, macOS, tvOS, and visionOS apps.

## Overview

OnLaunch fetches messages from the OnLaunch service and presents them in SwiftUI, UIKit, or AppKit. Configure the client with your app's public key and customize its presentation through the client options and theme.

On tvOS, use the SwiftUI modifier or configure a UIKit host scene or view controller. tvOS supports dismiss, App Store, and system URL actions. In-app browser and share-sheet actions, including links with no explicit target, are omitted. System URLs require an installed app that handles the URL. The remote's Back button dismisses nonblocking messages.

On visionOS, use the SwiftUI modifier or configure a UIKit host scene or view controller. Browser links, including links with no explicit target, open in the system browser. Share-sheet actions use the system share sheet.

See the [integration guide](https://github.com/kula-app/OnLaunch-iOS-Client#usage) for SwiftUI and UIKit setup.

## Coordinate SwiftUI presentations

Set `presentationPolicy` to ``OnLaunch/PresentationPolicy/deferred`` on `configureOnLaunch` to keep fetched notices pending while onboarding, a purchase dialog, or another app presentation owns the interface. Keep the policy deferred through the other presentation's dismissal and restore ``OnLaunch/PresentationPolicy/automatic`` from that presentation's `onDismiss`. Restoring automatic presentation shows the pending notice without another request. Deferring does not dismiss a notice that is already visible.

Pass an `isPresented` binding to defer your own dialogs while an OnLaunch notice is visible or dismissing. The binding is output-only. Use the SDK's message actions to dismiss notices. The SDK advances its queue and records a notice as presented only after the sheet's `onDismiss` callback. Blocking notices prevent interactive dismissal.

```swift
ContentView()
    .configureOnLaunch(
        isEnabled: !isUITest,
        presentationPolicy: appOwnsPresentation ? .deferred : .automatic,
        isPresented: $isPresentingNotice
    ) { options in
        options.publicKey = publicAppKey
    }
```

A disabled integration does not configure the SDK, start automatic checks, or present new notices. Disabling an integration that was already configured does not cancel an in-flight request or dismiss a visible notice.

Automatic checks run when the view appears in an active scene and on subsequent scene activations. Set `checksOnActivation: false` to own check timing and call ``OnLaunch/check()`` after the modifier has configured the client. Apps that configure ``OnLaunch`` before attaching the modifier must set ``OnLaunch/Options/shouldCheckOnConfigure`` to `false` and wait for the SwiftUI host to attach before checking.

## Topics

### Client Configuration

- ``OnLaunch/OnLaunch``
- ``OnLaunch/Options``
- ``OnLaunch/ConfigurationHandler``

### SwiftUI Integration

- ``OnLaunchModifier``
- ``OnLaunch/PresentationPolicy``

### Appearance

- ``Theme``

### Errors

- ``OnLaunchError``
