# Privacy Policy — ReelMind

**Last Updated:** December 2, 2026

ReelMind is built with a privacy-first, local-first architecture.

## 1. Data Storage
- All saved links, notes, prompts, and vault items are stored locally on your device inside the iOS sandbox and App Group container.
- Sensitive credentials (such as an optional Google Gemini API key or self-hosted server token) are stored exclusively in the encrypted Apple Keychain.

## 2. Optional AI & Self-Hosted Connections
- **On-Device / Direct Gemini Mode:** When you provide your own Google Gemini API key, requests are sent directly over HTTPS from your device to Google's Gemini API.
- **Optional Self-Hosted Mode:** Disabled by default. Only enabled if you explicitly configure your own server URL in Settings.
- ReelMind does not operate any third-party analytics, ad networks, or tracking SDKs.

## 3. Biometric Lock
- Optional Face ID / Touch ID locking uses Apple's `LocalAuthentication` framework. Biometric data never leaves your device's Secure Enclave.

## 4. Contact & Support
For privacy questions or support, please open an issue at:
- https://github.com/Wacko87/reelmind-ios/issues
