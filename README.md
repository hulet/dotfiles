# Dotfiles

## Install

```shell
git clone https://github.com/hulet/dotfiles && cd dotfiles && ./install
```

## Notes

Bazzite comes with `brew`, `git`, and other basic dependencies already installed.

Debian Trixie and Ubuntu 24.04 do not have our basic dependencies already installed.
Install with:

```shell
apt update && apt install -y sudo
sudo apt update
sudo DEBIAN_FRONTEND=noninteractive apt install -y build-essential curl git python3
git clone https://github.com/hulet/dotfiles.git
cd dotfiles
./install
```

## NAS mounts

Not handled by `./install`: the shares, mount points and credentials differ per
machine and this repo is public. Add them by hand.

One-time setup of the credentials file. Create it with its final permissions
first, then type the credentials into an editor — that keeps the password out of
shell history and off the terminal, which `printf ... | sudo tee` does not:

```shell
sudo install -m 400 -o root -g root /dev/null /etc/samba/nas-creds
sudoedit /etc/samba/nas-creds
```

```
username=USER
password=PASS
domain=WORKGROUP
```

Then one `/etc/fstab` line per share:

```shell
sudo mkdir -p /mnt/nas/SHARE
# //NAS_HOST/SHARE /mnt/nas/SHARE cifs credentials=/etc/samba/nas-creds,uid=1000,gid=1000,rw,dir_mode=0700,file_mode=0600,vers=3.0,x-systemd.requires=network-online.target,x-systemd.idle-timeout=10min,noauto,nofail 0 0
sudo systemctl daemon-reload
sudo mount /mnt/nas/SHARE
```

Notes on the options:

- `ro` instead of `rw` for read-only. `dir_mode=0755,file_mode=0644` if accounts
  other than `uid=1000` need to read the share.
- `nofail` stops an unreachable NAS from blocking boot. Keep it.
- `noauto` means "not at boot, mount it on demand". Drop it to mount at boot, or
  swap it for `x-systemd.automount` to mount on first access to the directory.
  Prefer that over hand-written `.automount` units: `systemd-fstab-generator`
  gets the boot ordering right, whereas an automount unit that waits on
  `network-online.target` forms an ordering cycle — automount units are ordered
  before `local-fs.target`, which the network comes after.
- `x-systemd.idle-timeout` unmounts the share after that long unused.
- Re-run `sudo systemctl daemon-reload` after every `/etc/fstab` edit: systemd
  mounts via units generated from that file, and won't notice otherwise.

Needs `cifs-utils` for `mount.cifs`. NFS exports work the same way with `nfs4`
and `vers=4.1` in place of the CIFS options and credentials.

On bootc systems (Bazzite) `/mnt` is a symlink to `/var/mnt`, so the generated
unit is `var-mnt-nas-SHARE.mount` — use that name with `systemctl status|stop`,
not `mnt-nas-SHARE.mount`. `systemd-escape -p --suffix=mount /var/mnt/nas/SHARE`
prints the right one — give it the canonical path, as it escapes the string
without resolving symlinks. A `-` in a share name becomes `\x2d`, since systemd
reads `-` in a unit name as a path separator.

## Thanks

Inspired by [atomantic's dotfiles](https://github.com/atomantic/dotfiles)

Some recipes by [kitchenplan's chef-osxdefaults](https://github.com/kitchenplan/chef-osxdefaults/tree/master/recipes)

Some ideas from [ptb's Mac-OS-X-Lion-Setup](https://github.com/ptb/Mac-OS-X-Lion-Setup) and [Mathias’s dotfiles](https://mths.be/dotfiles)
