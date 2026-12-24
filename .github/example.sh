# Builds examples/over_ssh with this checkout, and copies a file to a real OpenSSH server and back.
set -euo pipefail
repo=$PWD
work=$(mktemp -d)

sudo mkdir -p /run/sshd
sudo useradd -m visitor
sudo usermod -p '*' visitor # no password, but not locked
ssh-keygen -q -t ed25519 -N '' -f "$work/host"
ssh-keygen -q -t ed25519 -N '' -f "$work/mine"
sudo install -d -o visitor -m 700 ~visitor/.ssh
sudo install -o visitor -m 600 "$work/mine.pub" ~visitor/.ssh/authorized_keys
sudo chown root "$work/host"
sudo /usr/sbin/sshd -f /dev/null -h "$work/host" -p 2222 -o ListenAddress=127.0.0.1 -o "Subsystem=sftp internal-sftp" -E "$work/log"
echo "[127.0.0.1]:2222 $(cut -d' ' -f1,2 "$work/host.pub")" > "$work/known"

# The example names a tag of this library: here it is this checkout.
git tag -f "v$(grep -oP 'version: "\K[^"]+' package.blood)" > /dev/null
cp -r examples/over_ssh "$work/app"
cd "$work/app"
sed -i "s|https://github.com/msalexms/blood-sftp|file://$repo|" package.blood
blood pkg lock
blood build over_ssh.main -o over_ssh

sudo -u visitor mkdir ~visitor/folder
head -c 3000000 /dev/urandom > data
./over_ssh 127.0.0.1 2222 visitor "$work/mine" "$work/known" data /home/visitor/folder > out || { sudo cat "$work/log"; exit 1; }
diff out <(echo "copy.bin 3000000")
cmp data data.back
sudo cmp data /home/visitor/folder/copy.bin
echo "ok: uploaded, listed and downloaded, the same bytes"
