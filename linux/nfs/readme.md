# NFS

## troubleshooting

```bash
sudo ibstat
sudo iblinkinfo
sudo apt install nfstest -y
nfstest_rdma --server 192.168.1.142
rpc.nfsd --rdma=20049

cat /proc/fs/nfsd/portlist
# rdma 20049
# rdma 20049
# tcp 2049
# tcp 2049

# verify rdma link status
rdma link
# Verify RDMA device information. Ensure the device state is PORT_ACTIVE and link layer is Ethernet
ibv_devinfo
# mount an nfs share, then verify the mount uses RDMA. Look for 'proto=rdma,port=20049' in the output
nfsstat -m

# server service (most linux)
systemctl status nfs-server
# ubuntu
systemctl status nfs-kernel-server
# should show "exited with code0". There is no userspace daemon

# to find kernel threads running nfs, do
sudo cat /proc/fs/nfsd/threads
sudo cat /proc/fs/nfsd/versions

# show rpc services on server. The version under column 'vers' should be the nfs version of the svc (?)
rpcinfo -p 192.168.1.142

# these services must be running on nfs server
ps axf | grep lockd
ps axf | grep nfsd
ps axf | grep rpcbind
ps axf | grep rpc.mountd
ps axf | grep rpc.nfsd
ps axf | grep rpc.rquotad
ps axf | grep rpc.idmapd
ps axf | grep rpc.statd
ps axf | grep gssproxy
ps axf | grep nfsdcld

systemctl status rpcbind
systemctl status nfs-server
systemctl status nfs-mountd

# client kernel modules
lsmod | grep nfsd

# to show advertised mounts findable from the client
showmount -e 192.168.1.142

# server client bw test (switch observe: packets with DSCP 26)
ib_write_bw -d $dev -F
ib_write_bw -d $dev -F --report_gbits <serverip>
ib_write_bw -d mlx5_1 -F -a
ib_write_bw -d mlx5_1 -F --report_gbits -a <serverip>
rping -s -a 10.13.150.2 -v -d
rping -c -a 10.13.150.2 -C 10 -v -d

# mount tmp
sudo mkdir -p /mnt/tmp
sudo mount -t nfs 192.168.1.142:/tmp /mnt/tmp -o "$opt" -vvvv

# mount options
sudo mount -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o "proto=rdma" -vvvv
sudo mount -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o "proto=tcp" -vvvv
sudo mount -t nfs -o vers=4.2,proto=tcp 192.168.1.142:/var/mnt/h /var/mnt/h

opt="auto,nofail,soft,x-systemd.automount,x-systemd.mount-timeout=1s,timeo=10,retrans=3,_netdev,x-systemd.after=network-online.target,defaults,proto=rdma,async,noatime,nodiratime"

opt="proto=rdma,auto,soft,timeo=20,retrans=1,_netdev,defaults,async,noatime,nodiratime"

sudo mount -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o proto=tcp,vers=3 -vvvv 
sudo mount -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o proto=tcp,vers=4 -vvvv

sudo umount /var/mnt/h

# default server options
async,wdelay,hide,no_subtree_check,rw,secure,root_squash,no_all_squash

# network test connection
nc -vz -w 5 192.168.1.142 2049
# Connection to 192.168.1.142 2049 port [tcp/nfs] succeeded!

# confirm server is listening on 2049
ss -ltn 'sport = :2049'

# run a packet cap while trying to mount
sudo rm /tmp/nfs.pcap
sudo tcpdump -s0 -i enp15s0np0 host 192.168.1.142 -w /tmp/nfs.pcap
sudo mount -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -vvvv -o proto=tcp,vers=4
sudo pkill tcpdump

# see nfs stats
nfsstat
```

---

---

---

## status

- nfs over rdma is working on both fedora and ubuntu
- Proiority Flow Control (PFC) is needed for a "lossless" network
    - ~~should be~~ enabled on mikrotik switch
    - can't set Traffic Class (TC) for all ways that connections can be opened
        - (nonworking) this config is used by some: `echo 104 | sudo tee /sys/class/infiniband/$dev/tc/1/traffic_class`
        - (working) this is used by others: `sudo ./sbin/cma_roce_tos -d $dev -t 104`
    - on ubuntu, `/sys/class/infiniband/$dev/tc` will appear when doca-host is installed, but doca is not supported on
      current releases, and partial installs (smaller than doca-all) provide a broken mix of system+mlx packages
    - on fedora aurora, doca-host appears to have installed, but I'm not convinced that all pkgs are working
        - although nfs over rdma is NOT broken, so that's a start
    - mlx_qos and mlx_tos settings must be run at each boot
    - there are extensive methods to verify PFC - I've done none of these - see refs

status: PFC is nonworking because I cannot get the mellanox ofed driver to build.
without the ofed driver, I cannot set the nic to mark traffic_class 3 with prio3 pause PFC/ECN markers

status: I was able to install doca-host, doca-ofed, and doca-roce. However, the kernel modules rpcrdma and nvmet_rdma
will not load because of "unknown symbol" errors in dmesg. This is probably because the entire network stack has not
been replaced by doca packages. Why not install doca-networking or a larger package 'profile' (package set)? Well,
one of the packages in doca-networking depends on some apt package libcppjson25, which does not ship in ubuntu 25.10 -
it's been replaced with libcppjson26.

## ref

https://manpages.ubuntu.com/manpages/noble/man1/nfstest_rdma.1.html
http://www.unstructureddatatips.com/onefs-nfs-over-rdma-client-configuration/
https://forum.level1techs.com/t/does-anybody-here-have-experience-setting-up-nfsordma-in-ubuntu-18-04-lts-with-the-inbox-driver/152774/33
https://blog.chlc.cc/p/nfs-over-rdma/
https://blog.sparktour.me/en/posts/2023/08/24/mount-nfs-via-rdma-on-mlnx-card/
https://blog.mylab.cc/2023/07/24/Enable-L3-PFC-DCQCN-for-RoCE-on-Mellanox-ConnectX-NICs/
https://github.com/Mellanox/mlnx-tools
https://docs.oracle.com/en/learn/gpudirect-rdma-ib-write-bw/index.html#objectives
https://enterprise-support.nvidia.com/s/article/lossless-roce-configuration-for-linux-drivers-in-dscp-based-qos-mode

https://enterprise-support.nvidia.com/s/article/How-To-Enable-Verify-and-Troubleshoot-RDMA
https://enterprise-support.nvidia.com/s/article/mellanox-linux-driver-modules-relationship--mlnx-ofed-x
https://enterprise-support.nvidia.com/s/article/howto-configure-nfs-over-rdma--roce-x
https://enterprise-support.nvidia.com/s/article/howto-configure-nvme-over-fabrics

https://forums.developer.nvidia.com/t/pfc-not-working-with-rdma-over-rocev2-and-connectx-7/368378/2

- https://docs.nvidia.com/networking/display/mlnxofedv497100lts/rdma+over+converged+ethernet+(roce)
- https://enterprise-support.nvidia.com/s/article/recommended-network-configuration-examples-for-roce-deployment
- https://enterprise-support.nvidia.com/s/article/howto-set-egress-tos-dscp-on-rdma-cm-qps
