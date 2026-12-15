# ``OnLaunch``

Display update notices, warnings, and maintenance messages in iOS, macOS, tvOS, and visionOS apps.

## Overview

OnLaunch fetches messages from the OnLaunch service and presents them in SwiftUI, UIKit, or AppKit. Configure the client with your app's public key and customize its presentation through the client options and theme.

On tvOS, use the SwiftUI modifier or configure a UIKit host scene or view controller. tvOS supports dismiss, App Store, and system URL actions. In-app browser and share-sheet actions, including links with no explicit target, are omitted. System URLs require an installed app that handles the URL. The remote's Back button dismisses nonblocking messages.

On visionOS, use the SwiftUI modifier or configure a UIKit host scene or view controller. Browser links, including links with no explicit target, open in the system browser. Share-sheet actions use the system share sheet.

See the [integration guide](https://github.com/kula-app/OnLaunch-iOS-Client#usage) for SwiftUI and UIKit setup.

## Topics

### Client Configuration

- ``OnLaunch/OnLaunch``
- ``OnLaunch/Options``
- ``OnLaunch/ConfigurationHandler``

### SwiftUI Integration

- ``OnLaunchModifier``

### Appearance

- ``Theme``

### Errors

- ``OnLaunchError``
