# fnox

---

## fnox build

build fnox from src@branch:main on fedora atomic

### toolbox

```bash
toolbox create fedora
toolbox enter fedora
sudo dnf install -y openssl openssl-libs openssl-devel pkg-config perl libudev-devel
```

```toml
"cargo:https://github.com/jdx/fnox" = { version = "branch:main" }
```

### pixi

```bash
# including gcc fixes some gnarly glibc version mismatch issues
# make sure to clear your mbx cache and pixi cache if you built some of the rust deps without gcc, then hit glibc
# errs. otherwise you'll see more problems from glibc symbol mismatches between crates
pixi init && pixi add openssl pkg-config perl libudev gcc
pixi exec mise use "cargo:https://github.com/jdx/fnox@branch:main"
```

```toml
# I think release builds of fnox usually set this FNOX_NO_PIE in its github action, so might be worth setting here
"cargo:https://github.com/jdx/fnox" = { version = "branch:main", install_env= { FNOX_NO_PIE = 1 }, bin = "fnox"}
# also works
"cargo:https://github.com/jdx/fnox" = { version = "branch:main"}
```


---

## fnox sync

sync global secrets to age provider for global fnox file

```bash
fnox sync --provider age -c ~/Projects/bootstrap/home/.config/fnox/config.toml -f
fnox sync -P rack4_newt --provider age -c ~/Projects/bootstrap/home/.config/fnox/config.toml --no-defaults -f
fnox sync -P vps0 --provider age -c ~/Projects/bootstrap/home/.config/fnox/config.toml --no-defaults -f
```

sync vault secrets to local file

```mise.toml
[tasks.ss]
description = "sync fnox secrets to age-encrypted plaintext local file"
run = "fnox sync --provider age --local-file -f"
dir = "{{cwd}}"

[tasks.ss_global]
description = "sync fnox secrets to age-encrypted plaintext global file"
run = "fnox sync --provider age -c ~/.config/fnox/config.toml -f"
dir = "{{cwd}}"
```

```justfile
# sync secrets to age home-level config
ss:
    fnox sync -p age -c ~/.config/fnox/config.toml
```


---

## fnox issues

todo: fnox bug; op provider is read-only per the docs, but error message from fnox calls out op as a compatible r/w provider type
doc is also confused https://fnox.jdx.dev/guide/files.html#store-a-file

todo: fnox bug; bitwarden provider; you only get the expected item-name-matching behavior when the fnox provider is scoped to a folder

ambiguous items found based on uri matching
fnox providers def: providers = {bw = {type = "bitwarden"}}
fnox secret def:    BW_SESSION = { provider = "bw", value = "warden/session"}
target item {name: "warden", field: "session", folder: none},      ambiguous item found {name: "bubbly", url: "bitwarden.com", folder: none}
target item {name: "warden", field: "session", folder: none},      ambiguous item found {name: "bubbly", url: "bitwarden.com", folder: "homelab"}
target item {name: "warden", field: "session", folder: "homelab"}, ambiguous item found {name: "bubbly", url: "bitwarden.com", folder: none}
target item {name: "warden", field: "session", folder: "homelab"}, ambiguous item found {name: "bubbly", url: "bitwarden.com", folder: "homelab"}

no ambiguous item found
fnox providers def: providers = {bw = {type = "bitwarden", folder = "homelab"}}
fnox secret def:    BW_SESSION = { provider = "bw", value = "warden/session"}
target item {name: "warden", field: "session", folder: "homelab"}, other item {name: "bubbly", url: "bitwarden.com", folder: none}
target item {name: "warden", field: "session", folder: "homelab"}, other item {name: "bubbly", url: "bitwarden.com", folder: "homelab"}


---

## fnox render secret files - workarounds

Apply ssh keys as dotfiles templates, rendering secrets from op.

Problems:

- rendered file matches permissions of .tera template file
- git does not track permissions of files (including .tera template files)
- have to set permissions manually with a hook
- fnox files write was stripping trailing newline from ssh private key file from op provider, breaking ssh git login

Solution:

- mise bootstrap added a 'permissions' key for dotfiles files
- op provider fnox files write trailing newline issue fixed

Solution (deprecated):

- use mise.bootstrap.files to apply secrets with correct permissions

```toml
[bootstrap.hooks]
pre-dotfiles = """
sudo chmod 600 \
~/Projects/bootstrap/home/.ssh/authorized_keys.tera \
~/Projects/bootstrap/home/.ssh/id_ed25519.tera \
~/Projects/bootstrap/home/.ssh/known_hosts.tera
"""

[dotfiles]
"~/.ssh/authorized_keys" = { source = "~/Projects/bootstrap/home/.ssh/authorized_keys.tera", mode = "template" }
"~/.ssh/id_ed25519.pub" = { source = "~/Projects/bootstrap/home/.ssh/id_ed25519.pub.tera", mode = "template" }
"~/.ssh/id_ed25519" = { source = "~/Projects/bootstrap/home/.ssh/id_ed25519.tera", mode = "template" }
"~/.ssh/known_hosts" = { source = "~/Projects/bootstrap/home/.ssh/known_hosts.tera", mode = "template" }
```
