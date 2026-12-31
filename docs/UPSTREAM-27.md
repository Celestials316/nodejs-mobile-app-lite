# Node.js 27 alpha upstream notes

## Pin

- Tag: `v27.0.0-alpha.0.6.0`
- Commit: `37cd311d603895eb0ca0c457dc2bde5252d7cfaf`
- Node: `27.0.0-alpha.0.6.0`
- V8: `15.6.75.60`
- nghttp2: `1.72.0`
- nghttp3: `1.19.0`
- OpenSSL: `4.1.1`
- Upstream release date: `2026-12-30`

The official Node.js release schedule places Node 27 Current in April 2027;
this alpha is experimental and may change ABI, diagnostics, test status or
dependencies before a stable release. The recipe therefore pins the exact tag
commit and does not follow a moving branch.

## Branch policy

`recipe` remains Node 24. `recipe-v27` is the isolated alpha port. It keeps
the Android-only lite flavor and does not enable iOS, full SDKs, npm,
Corepack or the Node 24 curated test suite. Shared fixes should be reviewed
separately for each line rather than merged blindly.

## Port notes

The Node 27 move required rebasing the mobile patch stack onto the alpha tag.
The test status patch and upstream workflow/document removal patches from
Node 24 were retired: they conflicted with Node 27 and do not contribute to
the App runtime. The test harness patch is retained because the emulator App
uses it. The QUIC default remains behind `OPENSSL_NO_QUIC`; FFI and Temporal
are disabled because danmu_api does not use them. The App does use ECH/H3, so
the reviewed Node 26 OpenSSL 4 ECH client patch was ported to Node 27 and the
first server QUIC read-time fix was retained. ECH-configured TLS and QUIC
connections require authenticated acceptance and never fall back to plaintext
SNI.

The `alpha.0.1.0` update rebases the same 22-patch stack onto upstream's
TLS/HTTP/2/QUIC fixes, X.509 and DNS updates, V8 `15.6.75.50`, nghttp2 1.71.0
and ngtcp2 1.26.0. OpenSSL remains 4.1.0. The runtime gate now checks the exact
Node, V8 and mobile metadata so a stale cached runtime cannot pass.

The `alpha.0.1.1` maintenance update adds nghttp3 1.19.0 and V8 backports for
memory-reducer and retained-context behavior. Node-API remains module version
153, V8 remains 15.6.75.50 and OpenSSL remains 4.1.0. The same 22-patch stack
applies without source conflicts. The runtime gate requires the exact alpha
version and nghttp3 1.19.0.

The `alpha.0.2.0` update advances V8 to 15.6.75.60 and updates HTTP/2, TLS
renegotiation controls, filesystem, zlib, zstd and Undici. One textual
conflict occurred where upstream changed TTY restoration to run only when
terminal state changed; the resolved patch retains that condition and the iOS
`tcsetattr` guard. ECH, QUIC receive-time and the other mobile patches apply
without additional conflicts.

The `alpha.0.4.0` update includes the upstream V8 JSON.parse fix for
CVE-2026-143945. The V8 base version remains 15.6.75.60. The materialized
`deps/v8/src/json` tree matches the upstream tag exactly.

The `alpha.0.3.0` update brings OpenSSL 4.1.1 and upstream TLS group
selection and handshake diagnostics. V8 remains 15.6.75.60. Upstream now
selects bundled or shared zlib for V8. The Android target needs
`ndk_cpufeatures` only when compiling the bundled zlib sources, so its
dependency now lives inside the bundled branch. The host tools and shared
zlib path keep the upstream configuration.

The `alpha.0.6.0` update includes the changes from `alpha.0.5.0` and upgrades
nghttp2 to 1.72.0. V8's revised layout check now handles interference sizes
below 64 bytes. The feature guard covers the entire check, including the
constant declaration, for host libraries that lack the C++17 constant.
The QUIC default patch preserves upstream's renamed `global_navigator` field.
The Android runtime test checks nghttp2 alongside nghttp3.

Node 27's V8 needs a Clang 19.1+ host toolchain for C++20 features that the
runner's default Clang 18 does not implement. CI installs Clang 20 and the
configure wrapper now honors explicit `CC_host`/`CXX_host` values. The arm
target also needs the host toolset linked with `-latomic`; V8 15.6
default-constructs an alias template (`SimdShuffle::ShuffleArray`) in a form
rejected by older compilers, so the patch spells out the existing 128-bit
size; and the 32-bit host standard library lacks the C++17 cache-line constant
used by one V8 layout assertion, so that non-functional assertion is
feature-gated. None of these changes alter libnode behavior or data layout.

The runtime gate checks that `process.versions.mobile` retains the upstream
prerelease metadata before the mobile rebuild suffix. OpenSSL 4.1, ECH
rejection without application-data leakage, QUIC/HTTP/3 and the native H3
round trip are validated on the API24 emulator. A successful SDK build
is not a claim that Node 27 is ready for the App: rebuild the JNI bridge and
run the App's startup/core tests before replacing Node 26.
