# Signing

Every build signs with a **stable self-signed identity** called `Tinycast Self-Signed`. Keeping the
_same_ identity on every build is what makes macOS remember the Accessibility permission across
rebuilds; ad-hoc signing changes every build and macOS forgets the grant. Create it once (§1).

## 1. Create the `Tinycast Self-Signed` identity (once)

Run these in a terminal. They generate a self-signed code-signing certificate and import it into your
login keychain:

```sh
# Generate a self-signed code-signing cert (10-year, codeSigning use).
openssl req -x509 -newkey rsa:2048 -nodes -days 3650 \
  -keyout /tmp/tc-key.pem -out /tmp/tc-cert.pem \
  -subj "/CN=Tinycast Self-Signed" \
  -addext "basicConstraints=critical,CA:false" \
  -addext "keyUsage=critical,digitalSignature" \
  -addext "extendedKeyUsage=critical,codeSigning"

# Bundle it as a .p12 (the non-empty password keeps `security import` happy).
# -legacy: OpenSSL 3's default PKCS12 algorithms fail `security import` with "MAC verification failed".
openssl pkcs12 -export -legacy -inkey /tmp/tc-key.pem -in /tmp/tc-cert.pem \
  -name "Tinycast Self-Signed" -out /tmp/tc.p12 -passout pass:tinycast

# Import into the login keychain so codesign can use it without prompting.
security import /tmp/tc.p12 -k ~/Library/Keychains/login.keychain-db \
  -P tinycast -A -T /usr/bin/codesign

rm -f /tmp/tc-key.pem /tmp/tc-cert.pem /tmp/tc.p12
```

Verify it's there:

```sh
security find-identity -p codesigning | grep "Tinycast Self-Signed"
```

Now local builds (Xcode, VS Code F5, `xcodebuild`) sign with it, and you grant Accessibility once.

## iCloud Sync

CloudKit and push are restricted entitlements that need an Apple Developer team and a provisioning
profile. A self-signed build has neither, so `TINYCAST_ENTITLEMENTS` stays
`Tinycast/Tinycast.entitlements` and the iCloud Sync pane says it needs a signed build.

## Hardened runtime

**Release only**, on both targets: `ENABLE_HARDENED_RUNTIME: YES`, which notarization requires. Debug
must stay without it: hardened runtime turns on library validation, and Xcode's
`Tinycast Dev.debug.dylib` is refused at launch because a self-signed identity carries no Team ID for
the loader to match. The flag is not part of the designated requirement, so turning it on costs no
Accessibility grant. Each entitlement in `Tinycast/Tinycast.entitlements` earns its place:

| Entitlement                                         | Without it                                                                                                                                                               |
| --------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| `com.apple.security.cs.allow-jit`                   | JavaScriptCore cannot JIT, and every extension command runs on the interpreter                                                                                           |
| `com.apple.security.automation.apple-events`        | Every Apple event is refused with `-1743` and no prompt; Get Info, the Finder selection an extension reads, and the System Events–driven system actions all die silently |
| `com.apple.security.device.camera`                  | The camera prompt never appears and access resolves as denied                                                                                                            |
| `com.apple.security.personal-information.calendars` | `requestFullAccessToEvents()` returns `false` in milliseconds with no dialog, and Tinycast never appears under System Settings › Calendars                               |

**A usage string is not enough under the hardened runtime.** `tccd` checks the matching entitlement
_before_ it prompts, and without it logs "requires entitlement … but it is missing" and denies on the
spot: no dialog, no error, status still `.notDetermined`. A grant saved before the hardened runtime
arrived keeps working, since `tccd` does not re-check it, which is why this surfaces only on fresh
installs. Adding a protected resource therefore means adding its usage string _and_ its entitlement.

Nothing else is needed: the only `dlopen` is Apple's own IOBluetooth, so library validation is left
on, and `node`, `ray` and shell commands are separate processes it never reaches.

## Quarantine

A self-signed build is never notarized. Built and installed on the same Mac it carries no quarantine
flag, so Gatekeeper never sees it; a copy downloaded elsewhere would be blocked.
