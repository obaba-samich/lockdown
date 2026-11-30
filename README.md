# Lockdown

A tiny iPhone app that locks you out of your apps for a set time, to ride out urges.

1. Allow Screen Time access (one time).
2. Pick which apps stay allowed (optional).
3. Spin the timer wheel and press **Lock**.

Once the lock starts there is **no cancel button**. Every app except the ones you allowed is blocked until the timer runs out. Phone calls and Settings are never blocked (iOS doesn't allow it).

## How it works
- Uses Apple's Screen Time APIs: FamilyControls (permission and the app picker), ManagedSettings (the block) and DeviceActivity (ends the block on time, even if the app is closed).
- The block survives restarting the phone. Deleting the app removes it.

## Building
No Mac needed: every push to `main` builds an unsigned IPA on GitHub Actions and puts it on the `latest` release. The project is generated with [XcodeGen](https://github.com/yonaskolb/XcodeGen) from `project.yml`.

To install it, sign the IPA with a profile that includes the **Family Controls** entitlement for both bundle ids (`com.obaba.lockdown` and `com.obaba.lockdown.monitor`). Without it, the permission request fails.

## Disclosure
Written with help from an AI assistant (Claude).

## License
MIT
