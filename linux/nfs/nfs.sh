#!/bin/bash

# shares: tmp
sudo tee -a /etc/exports >/dev/null <<-END
	/tmp 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash)
END

# shares
sudo tee -a /etc/exports >/dev/null <<-END
	/var/mnt/f 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash,mp)
	/var/mnt/h 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash,mp)
	/var/mnt/k 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash,mp)
	/var/mnt/r 192.168.1.0/24(rw,async,insecure,no_subtree_check,no_root_squash,mp)
END

# tmp share
echo '/tmp *(rw,async,insecure,no_subtree_check,no_root_squash)' | sudo tee -a /etc/exports

# zfs shares: These write to /etc/exports.d/zfs.exports
sudo zfs set sharenfs="rw=@192.168.1.0/24,async,insecure,no_subtree_check,no_root_squash" pool1
# zfs shares: turn it off
sudo zfs set sharenfs=off pool1

# pick up /etc/exports
sudo exportfs -ra
sudo systemctl restart nfs-server

# verify exported shares
sudo exportfs -v

# client mounts
sudo mkdir -p \
	/var/mnt/f \
	/var/mnt/h \
	/var/mnt/k \
	/var/mnt/r

# minimal options
192.168.1.142:/var/mnt/f /var/mnt/f nfs defaults,proto=rdma,async,noatime,nodiratime 0 0

# mount with fstab
opt="auto,nofail,soft,intr,x-systemd.automount,x-systemd.mount-timeout=1s,timeo=10,retrans=3,_netdev,x-systemd.after=network-online.target,defaults,proto=rdma,async,noatime,nodiratime"
sudo tee -a /etc/fstab >/dev/null <<-END
	192.168.1.142:/var/mnt/f /var/mnt/f nfs $opt 0 0
	192.168.1.142:/var/mnt/h /var/mnt/h nfs $opt 0 0
	192.168.1.142:/var/mnt/k /var/mnt/k nfs $opt 0 0
	192.168.1.142:/var/mnt/r /var/mnt/r nfs $opt 0 0
END

# mount tmp with fstab
sudo tee -a /etc/fstab >/dev/null <<-END
	192.168.1.142:/tmp /mnt/tmp nfs defaults,proto=rdma,async,noatime,nodiratime 0 0
END

sudo systemctl daemon-reload
sudo mount -a
