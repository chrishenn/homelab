# NFS Fedora

## server (fedora)

all packages/kernels for nfs over rdma server are included ootb, but the server does not autostart on boot

```bash
# first edit the conf file
sudo nano /etc/nfs.conf
# rdma=on
# rdma-port=20049

# then export the shares
sudo exportfs -ra

# then enable the server. There's some bug that was messing up this sequence - might be fixed already
sudo systemctl enable --now nfs-server
```

## client (fedora)

all packages/kernels for nfs over rdma client are included ootb

## problem (fedora)

```bash
systemctl status nfs-server
# Dependency failed for nfs-server.service - NFS server and services
sudo journalctl -xe
sudo journalctl -xeu nfs-server

# /var/mnt/f ntfs dirty flag set and -force not specified
sudo ntfsfix -d /dev/sda1
sudo mount -a
lsblk
sudo systemctl restart nfs-server
```

## selinux (fedora)

Out of the box, fedora-ublue allows these nfs ports. But just in case:

```bash
sudo semanage port -l | grep nfs_port_t
nfs_port_t                     tcp      2049, 20048-20049
nfs_port_t                     udp      2049, 20048-20049

# note: udp deprecated for nfs4. Not sure about the syntax to set those port ranges above.
sudo semanage port -a -t nfs_port_t -p tcp 2049
sudo semanage port -a -t nfs_port_t -p udp 2049
```
