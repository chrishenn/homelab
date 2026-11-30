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
sudo modprobe rpcrdma svcrdma xprtrdma

# necessary?
# echo 'RPCNFSDOPTS="--rdma=20049"' | sudo tee -a /etc/default/nfs-kernel-server

sudo nano /etc/nfs.conf
# rdma=on
# rdma-port=20049

sudo exportfs -ra
sudo systemctl restart nfs-kernel-server
```

## client (ubuntu)

```bash
sudo apt install -y nfs-common rdma-core
echo 'rpcrdma' | sudo tee /etc/modules-load.d/rdma.conf
sudo modprobe rpcrdma svcrdma xprtrdma
```
