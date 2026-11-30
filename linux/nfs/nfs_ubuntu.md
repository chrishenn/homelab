# NFS Ubuntu

## server (ubuntu)

```bash
sudo apt install -y \
    nfs-kernel-server nfs-common rdma-core \
    infiniband-diags srptools perftest opensm-doc librdmacm-dev rdmacm-utils librdmacm1 ibacm \
    libibmad-dev libibmad5 libibumad-dev libibumad3 ibverbs-utils libibverbs-dev libibverbs1 opensm librbd1 \
	librados2 libibnetdisc5 ibverbs-providers
sudo systemctl enable --now nfs-kernel-server

echo 'rpcrdma' | sudo tee /etc/modules-load.d/rdma.conf
echo 'rdma 20049' | sudo tee /proc/fs/nfsd/portlist
sudo modprobe rpcrdma svcrdma xprtrdma

# necessary?
# echo 'RPCNFSDOPTS="--rdma=20049"' | sudo tee -a /etc/default/nfs-kernel-server

sudo nano /etc/nfs.conf
# rdma=on
# rdma-port=20049

sudo systemctl restart nfs-kernel-server

# shares: regular
echo '/tmp *(rw,async,insecure,no_subtree_check,no_root_squash)' | sudo tee -a /etc/exports
echo '/tmp 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash)' | sudo tee -a /etc/exports
# shares: zfs. note: exports from zfs go into /etc/exports.d/zfs.exports
sudo zfs set sharenfs="rw=@192.168.1.0/24,async,insecure,no_subtree_check,no_root_squash" pool1
# turn it off using zfs
# sudo zfs set sharenfs=off pool1

# reload exports
sudo exportfs -a
sudo systemctl restart nfs-kernel-server
```

## client (ubuntu)

```bash
sudo apt install -y nfs-common rdma-core
echo 'rpcrdma' | sudo tee /etc/modules-load.d/rdma.conf
echo 'rdma 20049' | sudo tee /proc/fs/nfsd/portlist
sudo modprobe rpcrdma svcrdma xprtrdma

# mount fstab
sudo nano /etc/fstab
192.168.1.142:/tmp /mnt/tmp nfs defaults,proto=rdma,async,noatime,nodiratime 0 0
```
