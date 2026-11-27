# Mother VPN for macOS

A native SwiftUI client for the Mother VPN AmneziaWG service. Import an AmneziaWG
configuration, then connect or disconnect and see the macOS tunnel status.
The app keeps one profile in the shared data-protection Keychain. The system
VPN configuration holds a persistent reference to that profile.

## Build with Xcode

1. Install Xcode, XcodeGen and Go. The pinned AmneziaWG engine requires Go 1.26.
   Bootstrap needs access to GitHub and the Go dependency downloads.
2. Run `./Scripts/bootstrap.sh` from the project directory. This fetches the
   pinned upstream engine, builds its Go bridge and generates the Xcode project.
3. Add `Config/Local.xcconfig` with your registered bundle ID and team:
   ```xcconfig
   MOTHER_BUNDLE_ID = com.example.MotherVPN
   DEVELOPMENT_TEAM = YOUR_TEAM_ID
   ```
4. Open `MotherVPN.xcodeproj`. Sign both targets with the same Apple Developer
   team. Both provisioning profiles must support Network Extensions
   (Packet Tunnel) and the shared Keychain group. Select the MotherVPN scheme.
5. Build and run. Use a dedicated macOS peer profile from Mother VPN, import the
   client-side `.conf` file, allow the macOS VPN configuration when prompted,
   then choose **Connect**.

The project uses a packet tunnel **app extension**, Apple's Mac App Store
packaging. A Developer ID distribution outside the store requires a system
extension and the corresponding entitlement. See [Apple TN3134](https://developer.apple.com/documentation/technotes/tn3134-network-extension-provider-deployment).

## Import an AmneziaWG profile

If your VPN provider has given you a client `.conf` for this Mac, open Mother VPN
and choose **Import Profile…**. The profile contains the credentials and settings
for your device. Keep the completed file private.

If you are configuring your own server, start with
[the example profile](Examples/AmneziaWG.conf.example). Create a peer on the server
for this Mac and use the values from that peer's client configuration:

| Field | Value |
| --- | --- |
| `PrivateKey` | The **client** private key for this Mac. Register the matching client public key on the server. |
| `Address` | The tunnel address assigned to this Mac, including the prefix length. |
| `PublicKey` | The VPN server's public key. |
| `Endpoint` | The server hostname or IP and UDP port. Use brackets around an IPv6 address. |
| `AllowedIPs` | The networks to route through the VPN, in CIDR notation. For a full dual-stack tunnel, use `0.0.0.0/0, ::/0` if your server provides both IP families. |

Copy the supplied DNS, preshared key and AmneziaWG options when present.
Replace all placeholders on active lines and save the completed file with a
`.conf` extension. The example contains no credentials and cannot connect as-is.

## Project layout

- `App/Domain` owns the profiles, connection snapshots and repository contracts.
  Each scenario has a use-case protocol and a matching `UseCaseImp` with
  `execute`: import a profile, control the connection or monitor its state.
- `App/Data` implements macOS file access and Network Extension configuration.
- `App/Presentation` contains the SwiftUI view, MVVM view model and app
  composition root.
- `Shared` contains the profile validator and Keychain adapter used by both processes.
- `Tunnel` hosts the real AmneziaWG engine through `NEPacketTunnelProvider`.
  [AmneziaWG Apple](https://github.com/amnezia-vpn/amneziawg-apple) supplies the
  packet engine and AmneziaWG configuration parser.

## Logs

The app and packet tunnel write to macOS Unified Logging under the `MotherVPN`
subsystem. Use the `App` and `PacketTunnel` categories to follow a connection.

```sh
log stream --level info --predicate 'subsystem == "MotherVPN"'
```

## Live verification

With a separate macOS peer configured on the server, connect using a dual-stack
profile. Compare the IPv4 and IPv6 egress addresses with the server's expected
addresses and verify DNS resolution. Disconnect and confirm regular network access
returns. Also try an invalid profile and a reconnect after switching networks.

This version implements the AmneziaWG import flow. Xray/VLESS and automatic
profile provisioning are outside this build. The project includes no server
credentials or client profile.
