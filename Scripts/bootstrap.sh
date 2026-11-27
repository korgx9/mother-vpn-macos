#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

engine="Vendor/amneziawg-apple"
revision="3bca528aca844bbe6b665d8ab5c6724cd261fd54"

for command in git go xcodegen; do
    command -v "$command" >/dev/null || { echo "Install $command before running bootstrap." >&2; exit 1; }
done

if [[ ! -d "$engine/.git" ]]; then
    mkdir -p "$engine"
    git -C "$engine" init --quiet
    git -C "$engine" remote add origin https://github.com/amnezia-vpn/amneziawg-apple.git
fi

if ! git -C "$engine" cat-file -e "$revision^{commit}" 2>/dev/null; then
    git -C "$engine" fetch --depth=1 origin "$revision"
fi
git -C "$engine" checkout --detach --quiet "$revision"

# Keep the queue's strong capture explicit and the monitor callback weak.
adapter_patch="$PWD/Scripts/wireguard-explicit-self.patch"
if ! git -C "$engine" apply --reverse --check "$adapter_patch" 2>/dev/null; then
    git -C "$engine" apply "$adapter_patch"
fi

# Compile the upstream profile parser inside WireGuardKit so it can access
# the engine's configuration types while exposing its initializer to the extension.
parser="Sources/Shared/Model/TunnelConfiguration+WgQuickConfig.swift"
staged="$engine/Sources/WireGuardKit/MotherVPNProfileParser.swift"
sed 's/^    convenience init(fromWgQuickConfig/    public convenience init(fromWgQuickConfig/' \
    "$engine/$parser" > "$staged"
cat >> "$staged" <<'SWIFT'

// The upstream app provides this convenience in its shared string extensions.
private extension String {
    func splitToArray(trimmingCharacters characters: CharacterSet) -> [String] {
        split(separator: ",").map { $0.trimmingCharacters(in: characters) }
    }
}
SWIFT

# Use the toolchain selected by go.mod directly so Make can patch its own copy.
bridge="$PWD/$engine/Sources/WireGuardKitGo"
goroot="$(cd "$bridge" && go env GOROOT)"
# Downloaded Go toolchains are read-only. The upstream Makefile patches a copy.
mkdir -p "$bridge/.tmp"
bridge_makefile="$bridge/.tmp/MotherVPN.Makefile"
# This client links the AmneziaWG bridge only. The upstream HTTP/2 patch
# applies to Xray, which this target does not include.
awk '
    /^[[:space:]]*cat goruntime-/ {
        print "\tchmod -R u+w \"$(GOROOT)\""
        sub(/goruntime-\*\.diff/, "goruntime-boottime-over-monotonic.diff")
    }
    /go build .*buildmode c-archive/ { $0 = $0 " api-apple.go" }
    { print }
' "$bridge/Makefile" > "$bridge_makefile"
# Match the XcodeGen macOS deployment target for both CGO architectures.
minimum_macos_version="14.0"
TMPDIR="$bridge/.tmp" PATH="$goroot/bin:$PATH" GOTOOLCHAIN=local \
    MACOSX_DEPLOYMENT_TARGET="$minimum_macos_version" \
    make -C "$bridge" -f "$bridge_makefile" \
        DEPLOYMENT_TARGET_CLANG_FLAG_NAME=mmacosx-version-min \
        DEPLOYMENT_TARGET_CLANG_ENV_NAME=MACOSX_DEPLOYMENT_TARGET \
        CONFIGURATION_TEMP_DIR="$bridge/.tmp/macos-$minimum_macos_version" build
xcodegen generate
