# NFS RDMA

## Mellanox

Mellanox nfs rdma setup, including (nonworking) pfc

```bash
gh repo clone Mellanox/mlnx-tools
cd mlnx-tools
./sbin/show_gids

# workstation
export ifname=enp15s0np0
export dev=mlx5_0

# rack4
export ifname=nic0
export dev=rocep1s0

# fix broken python import
cp -r ./python/Python/* ./python

# use L3 PFC, default=pcp (L2 PFC)
sudo ./python/mlnx_qos -i $ifname --trust dscp

# enable PFC on PFC Priority 3
sudo ./python/mlnx_qos -i $ifname --pfc 0,0,0,1,0,0,0,0
# service lldpad start # lldptool -T -i eth1 -V PFC enabled=3

# set default ToS (= DSCP value * 4) for RoCE traffic (DSCP value = 26)
echo 104 | sudo tee /sys/class/infiniband/$dev/tc/1/traffic_class
sudo ./sbin/cma_roce_tos -d $dev -t 104

# transciever cable length in meters (fiber or copper only?)
sudo ./python/mlnx_qos -i $ifname --cable_len=100 # workstation
sudo ./python/mlnx_qos -i $ifname --cable_len=5   # rack4 server

# find cable length. note: it did not know how long the cable is lmao nvm
mstdev=/dev/mst/mt4119_pciconf0
sudo mlxlink -d $mstdev -m -c -e | grep -i "distance"
```

verify

```bash
# view
sudo ./python/mlnx_qos -i $ifname -a
cat /sys/class/infiniband/$dev/ports/1/link_layer
sudo ./sbin/cma_roce_mode -d $dev

# verify pfc is working
ethtool -S $ifname | grep prio3
ethtool -S $ifname | grep -Ei 'pfc|pause|stopped|drop|disc'
ls /dev/infiniband/

# set mtu to 9216?
# network-qos MTU for the RoCE class had been 4200; it was later changed to 9216
```

---

## Nvidia DOCA

Nonworking on fedora atomic

https://networking-docs.nvidia.com/doca/archive/3-4-0/doca-host-installation-and-upgrade#DOCA-Extra-Package-and-doca-kernel-support

install

```bash
# no dice with this either
curl -Lo doca.rpm https://www.mellanox.com/downloads/DOCA/DOCA_v3.4.0/host/doca-host-3.4.0-085000_26.04_rhel10.x86_64.rpm
sudo rpm-ostree install doca.rpm
rm doca.rpm

# did not work; build failed with cryptic err
curl -Lo abi.rpm https://dl.rockylinux.org/pub/rocky/10/BaseOS/x86_64/os/Packages/k/kernel-abi-stablelists-6.12.0-211.34.1.el10_2.noarch.rpm
sudo rpm-ostree install abi.rpm
rm abi.rpm
sudo rpm-ostree install doca-extra
sudo rpm-ostree install createrepo rpm-build autoconf automake libtool kernel-rpm-macros
sudo /opt/mellanox/doca/tools/doca-kernel-support
```

uninstall

```bash
sudo rpm-ostree remove doca-host
```
