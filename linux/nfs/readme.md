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
# see other nfs stats
nfsstat --help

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

sudo systemctl status rpcbind
sudo systemctl status nfs-server
sudo systemctl status nfs-mountd
sudo systemctl status rpc-gssd
sudo systemctl status nfs-idmapd

# client kernel modules
lsmod | grep nfsd

# note: nfsv3 only. Show advertised mounts findable from the client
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
opt="auto,nofail,soft,x-systemd.automount,x-systemd.mount-timeout=1s,timeo=10,retrans=3,_netdev,x-systemd.after=network-online.target,defaults,proto=rdma,async,noatime,nodiratime"
opt="auto,nofail,hard,x-systemd.after=network-online.target,x-systemd.automount,x-systemd.mount-timeout=1s,timeo=10,retrans=3,_netdev,defaults,proto=rdma,async,noatime,nodiratime"
opt="proto=rdma,auto,hard,timeo=20,retrans=1,_netdev,defaults,async,noatime,nodiratime"

sudo mount -v -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o proto=tcp,vers=3
sudo mount -v -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o proto=tcp,vers=4
sudo mount -v -t nfs 192.168.1.142:/var/mnt/h /var/mnt/h -o proto=rdma,vers=4

# for nfs4 only
sudo systemctl mask --now rpc-statd.service rpcbind.service rpcbind.socket
sudo systemctl daemon-reload
sudo systemctl restart nfs-mountd nfs-server
sudo cat /proc/fs/nfsd/versions

# other
sudo umount /var/mnt/h

sudo nano /etc/nfs.conf
sudo nano /etc/exports
sudo systemctl daemon-reload
sudo systemctl restart nfs-server nfs-mountd
sudo systemctl status nfs-server nfs-mountd
sudo exportfs -ra
sudo exportfs -v

# default server options
async,wdelay,hide,no_subtree_check,rw,secure,root_squash,no_all_squash

# server versions
sudo cat /proc/fs/nfsd/versions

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

# nfs listener ports
sudo nfsdctl listener
# rdma:[::]:20049
# rdma:0.0.0.0:20049
# tcp:[::]:2049
# tcp:0.0.0.0:2049
```

## nfsv4 only

Not sure why the mount command would hang indefinitely on a configuration problem, but I think it's fair to say that
this is not well-designed software. You get what you pay for I guess.

These below are executed by mise bootstrap, but for reference:

```bash
sudo nfsconf --set nfsd vers3 n
sudo systemctl stop rpc-statd.service rpcbind.service rpcbind.socket
sudo systemctl mask --now rpc-statd.service rpcbind.service rpcbind.socket

sudo mkdir -p /etc/systemd/system/nfs-mountd.service.d
sudoedit /etc/systemd/system/nfs-mountd.service.d/v4only.conf

[Service]
ExecStart=
ExecStart=/usr/sbin/rpc.mountd --no-tcp --no-udp

sudo systemctl daemon-reload
sudo systemctl restart nfs-server
```

I just write the whole nfs.conf file using mise.bootstrap instead of this

```toml
[bootstrap.hooks.final]
run = '''
sudo nfsconf --set nfsd vers3 n
sudo nfsconf --set nfsd udp n
sudo nfsconf --set nfsd tcp y
sudo nfsconf --set nfsd vers4.2 y
sudo nfsconf --set nfsd rdma y
sudo exportfs -ra
'''
```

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

https://www.simplified.guide/nfs/server-nfsv4-only-configure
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

## nfsv4 upgrade broke /etc/exports

Clients were timing out or hanging indefinitely, for any proto (rdma, tcp, udp). No useful errors in the service logs.
Solution: despite what I read on random internet blogs, nfsv4 (in this case) requires the virtual fs root, indicated as
an export in /etc/exports maked with `fsid=0` or `fsid=root`. Then, mounting folders under that virutal root would use
a path relative to that root. Folders elsewhere on the server would bind mount the shared folder to a place under the
virtual root, for, um, permissions, and security ... reasons. Why not.

```bash
# shows that a failed nfs4 mount is sitting in some kernel queue
sudo nfsdctl status

# I restarted the server and it showed a client connection sitting in nfs-mounts nfsctl status?

sudo journalctl -f -u nfs-mountd
# failed v4
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: sunrpc_notify_handler: cache_mask=1
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: v4root_create: path '/' flags 0x12403
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: v4root_create: path '/var' flags 0x10403
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: v4root_create: path '/var/mnt' flags 0x10403
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: cache_nl_process_ip_map: 1 pending ip_map requests
Nov 29 15:25:47 rack4 rpc.mountd[1047643]: successful authentication for IP 192.168.1.220 as 192.168.1.0/24
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: v4.2 client attached: 0x9f27d3496b0c985a from "192.168.1.220:865"
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: nfsd_notify_handler: cache_mask=2
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: cache_nl_process_expkey: 1 pending expkey requests
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: nfsd_notify_handler: cache_mask=1
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: cache_nl_process_export: 1 pending export requests
Nov 29 15:25:49 rack4 rpc.mountd[1047643]: cache_nl_set_reqs: SET_REQS failed: -7

# sucess mount v3, then umount
Nov 29 15:22:43 rack4 rpc.mountd[963882]: Received NULL request from 192.168.1.220
Nov 29 15:22:43 rack4 rpc.mountd[963882]: Received NULL request from 192.168.1.220
Nov 29 15:22:43 rack4 rpc.mountd[963882]: Received MNT3(/var/mnt/h) request from 192.168.1.220
Nov 29 15:22:43 rack4 rpc.mountd[963882]: v4root_create: path '/' flags 0x12403
Nov 29 15:22:43 rack4 rpc.mountd[963882]: v4root_create: path '/var' flags 0x10403
Nov 29 15:22:43 rack4 rpc.mountd[963882]: v4root_create: path '/var/mnt' flags 0x10403
Nov 29 15:22:43 rack4 rpc.mountd[963882]: authenticated mount request from 192.168.1.220:1017 for /var/mnt/h (/var/mnt/h)
Nov 29 15:22:43 rack4 rpc.mountd[963882]: granted access to /var/mnt/h for 192.168.1.0/24
Nov 29 15:22:43 rack4 rpc.mountd[963882]: nfsd_notify_handler: cache_mask=2
Nov 29 15:22:43 rack4 rpc.mountd[963882]: cache_nl_process_expkey: 1 pending expkey requests
Nov 29 15:23:36 rack4 rpc.mountd[963882]: Received NULL request from 192.168.1.220
Nov 29 15:23:36 rack4 rpc.mountd[963882]: Received UMNT(/var/mnt/h) request from 192.168.1.220
Nov 29 15:23:36 rack4 rpc.mountd[963882]: authenticated unmount request from 192.168.1.220:746 for /var/mnt/h (/var/mnt/h)
```
