# ``ComposableTimeStore``

Time-travel debugging for Composable Architecture apps.

## Overview

Wrap your root reducer with ``TimeStore(initialState:maxCount:reducer:)`` and install
the overlay with `.timeTravel(_:)`. Every action's resulting state is recorded
as a value copy, so scrubbing to step N is an O(1) assignment with no effects
re-firing.

## Topics

### Getting started
- <doc:GettingStarted>
- <doc:HowItWorks>

### Beyond TCA
- <doc:WithoutTCA>

### Shipping
- <doc:ReleaseBuilds>

### Troubleshooting a build error
- <doc:Troubleshooting>
