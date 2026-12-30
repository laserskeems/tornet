# tornet - run things safely over Tor

### **NOTE**: This is experimental software.
I wanted to get this out before christmas time (it's today look at that!).  Please audit it before use.<br>
Expect configuration and behaviour changes in coming versions.

## Don't leak your IP, dummy! Use **tornet**!
Scripts to setup and use a highly restricted (but easy to use/configure!) firewalled network namespace for Tor.

Does not have problems with DNS, IPv6, and lack of local trusted networking like [torsocks](https://gitlab.torproject.org/tpo/core/torsocks/) does.

By default, everything goes over Tor.  Exclusions can be made with [custom rules](config/tornet.conf).

### Prerequisites
`tor` installed. DUH!

Running tor daemon with TPROXY enabled.  Right now the DNS/TPROXY ports are hardcoded.  I intend to add conf vars for them shortly.
Here's the configuration it expects:
```
HTTPTunnelPort 0.0.0.0:9111 KeepAliveIsolateSOCKSAuth

TransProxyType TPROXY
TransPort 0.0.0.0:9429 IPv6Traffic
TransPort [::]:9429 IPv6Traffic
DNSPort 0.0.0.0:9453 IPv6Traffic
DNSPort [::]:9453 IPv6Traffic
```
You should use the normal tor proxy ports for applications that support proxies.
e.g.:
```
SocksPort 0.0.0.0:9050 KeepAliveIsolateSOCKSAuth
SocksPort 0.0.0.0:9055 KeepAliveIsolateSOCKSAuth IsolateDestAddr
SocksPort 0.0.0.0:9060 IPv6Traffic PreferIPv6 KeepAliveIsolateSOCKSAuth
SocksPort 0.0.0.0:9065 IPv6Traffic PreferIPv6 KeepAliveIsolateSOCKSAuth IsolateDestAddr
```
*tor supports multiple listening addresses.*

Feel free to change listening addresses to the host namespace's IP in [tornet.conf](config/tornet.conf)

GNU coreutils, `nft`, `nftables (kernel modules)`, `bash`, `iproute2`, and `jq`.  `sudo`, `doas`, or `su`.  Probably a bunch of other crap I've forgotten to name.  - Works on my system!

It is intended that you make a nopassword override for the torexec script.  Change `TORNET_CONFIG_ELEVATE` to the command used for privilege escalation.  `torexec` will try to escalate privileges itself, then will set-uid back to the user that invoked it.

tor must have permissions to listen on `IP_TRANSPARENT` sockets.  If tor is running unprivileged or in sandbox it may not have perms.<br>
This is how you can fix it on Debian Trixie:
```
$ systemctl edit tor@default.service
[Service]
AmbientCapabilities=CAP_NET_RAW
CapabilityBoundingSet=
CapabilityBoundingSet=CAP_NET_RAW CAP_SETUID CAP_SETGID CAP_NET_BIND_SERVICE CAP_DAC_READ_SEARCH
```

### Installing
`make install` as root

see `make help` for more usage.

If not using `sudo`, change `TORNET_CONFIG_ELEVATE` in `/etc/tornet/tornet.conf`.

### Usage
`tornet up` - sets up the namespace, links, routes, and firewall rules.<br>
`tornet down` - brings everything down.<br>
`tornet reload firewall` - atomically reloads firewall rules.

Once the network is up, run
`torexec [COMMAND [ARG]...]`
to launch command (or a shell with no args when run on a terminal) inside the network namespace.

Optionally, customize your own [hooks](config/torexec-hooks.d) to run when `torexec` gets invoked.

### Security Notes
By default, `torexec` [adds proxies to environment variables](config/torexec-hooks.d/env/proxies.bash).  This prevents multiple programs in the namespace from using the same circuits.  It's also the *proper* setup.  <small>The randomly generated username password pairs are 190 bits of entropy.</small><br>
However, programs not supporting libcurl proxies will share the same circuits!
I will eventually fix by using sub-namespaces with random IPv6 and random IPv4-mapped-IPv6 addresses (protected by default IsolateClientAddr tor config).

`torexec` [disables insecure git protocols](config/torexec-hooks.d/env/secure-git.bash) over Tor to prevent exit nodes from tampering with your git cloned files.

tornet only manages firewalling for its namespace.  It does *not* touch the system firewall.
Add system firewall rules if you don't want software in the tornet namespace to be able to connect to your host namespace sockets.


### Known issues / TODO
Quite a few in individual files: `grep -r TODO`.
- As previously mentioned, ability to specify ports for TPROXY.
- Unless you logged into the root account you can't run the script as root as it will try to always set-uid back to user who invoked sudo/doas/su.
  + I believe this would only be fixable using sudo reading `$SUDO_COMMAND`.  I could also just make `torexec` a setuid binary.


Commands to reload firewall rules and routes.
- CI/CD runners for leak testing.
- I2P config options

My long term goal is to make using Tor, I2P, and Monero as easy as possible.<br>
I want newbies to hit the ground running.


### Donate
If you like my shitty script and want to toss me some coin: you can do so at<br>
`49bP6stpNZ3iLJ2FMcHUUp2RoQQimQqPQdPVPfoKHnXW25dpq3kvKYyF6Y8EbAom9HQQdhc8KBsxgWyZaMfy9pU8BN3V563` Monero (XMR)