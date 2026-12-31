# Private Android App lite 27.0.0-6 with HTTP/3

This SDK is built exclusively for the owner's Android danmu_api App from
Node.js 27.0.0-alpha.0.6.0, pinned to
`37cd311d603895eb0ca0c457dc2bde5252d7cfaf`. It is an experimental alpha
snapshot.

- Update nghttp2 to 1.72.0 and check it in the Android runtime test alongside
  Node, mobile, OpenSSL, V8 and nghttp3.
- Keep OpenSSL 4.1.1, V8 15.6.75.60, ngtcp2 1.26.0 and nghttp3 1.19.0.
- Rebase all 22 mobile patches. Guard the revised V8 cache-line check on
  32-bit hosts without the C++17 interference constant and keep the upstream
  navigator option rename.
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
