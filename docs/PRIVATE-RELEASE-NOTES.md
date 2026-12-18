# Private Android App lite 27.0.0-5 with HTTP/3

This SDK is built exclusively for the owner's Android danmu_api App from
Node.js 27.0.0-alpha.0.4.0, pinned to
`7c14245ae82613eb286cd763a40b0b9848bcbdc8`. It is an experimental alpha
snapshot.

- Includes the upstream V8 JSON.parse security fix for CVE-2026-143945.
  Rebuild applications against this SDK and restart running Node.js processes.
- Retain OpenSSL 4.1.1, V8 15.6.75.60, ngtcp2 1.26.0,
  nghttp2 1.71.0 and nghttp3 1.19.0. The runtime gate checks Node, mobile,
  OpenSSL, V8 and nghttp3 versions.
- Rebase the 22 mobile patches onto the new alpha. Preserve upstream TLS
  group selection and diagnostics. Link NDK CPU features for Android
  targets using V8's bundled zlib.
- Keep native QUIC/HTTP/3 enabled by default through `node:quic`.
  Existing fetch and node-fetch requests retain their transports.
- Keep the complete ICU API with the reviewed danmu data profile, all web
  encodings including GBK/Big5, Chinese collation and Unicode normalization.
- Preserve JIT/native WebAssembly, HTTP/HTTPS/TLS/HTTP2, mandatory ECH with
  QUIC/HTTP3, crypto, DNS, compression, workers, external processes,
  filesystem/module loading, VM and Node-API exports.
- Omit npm/Corepack, the iOS polywasm fallback, Amaro, Inspector,
  SQLite/Web Storage, SEA, V8 object-print helpers, FFI and V8 Temporal.
- Expose the reviewed OpenSSL 4 ECH client API for TLS and QUIC. Configured ECH
  is mandatory, requires certificate verification and never falls back to
  plaintext SNI.
- Build with Clang 20 host tools from LLVM's official apt repository (Node 27
  requires Clang 19.1+) and the pinned NDK r29 cross compiler.
- Use API23-compatible APS2 relocation packing and ABI-preserving SDK
  stripping; retain the API24 floor, 16 KB segment alignment, RELRO/NOW and
  GNU build IDs.
- Build only Android arm64-v8a, armeabi-v7a and x86_64. Publish only after
  the API24 App dependency, HTTP/3, TLS, Worker, compression and native-addon
  gates pass. The unadapted Node 24 curated suite and physical-device
  validation are not claimed.

Verify the archive with SHA256SUMS. BUILD-INFO.json records the source tree,
recipe commit, run and per-ABI binary checksums. Rebuild the App JNI bridge
against this SDK's headers before integration. Do not embed repository
credentials in an APK.
