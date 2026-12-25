#!/bin/sh
# GitHub releases for the linux/amd64 toolbox. Run as root at image build time.
#
# When bumping a version, verify each asset against its published checksum.
# The SOPS checksum list omits the RPM; use its GitHub release asset digest.
set -eu

ORAS_VERSION=1.5.0
ORAS_SHA256=a3f9600ede822fa0eacc1160cb27243c1253f62cf2ddada7bebe203c551e6bb6
CFSSL_VERSION=1.7.2
K9S_VERSION=v0.60.0
K9S_SHA256=5834af5ec32e3125267b8c8402409994a183b5f04d894b8eb2346186fc09fe73
SOPS_VERSION=3.13.3
SOPS_SHA256=f362eabc5b17b84894952fc57737eccf26ef8a4321453c165f4b1205b5544123

# cfssl linux_amd64 assets, in the order installed below.
CFSSL_SHA256='
cfssl          1b48416f782180ba3b9bb5ac5be2612a430008d0455a108149db26b0a94ad200
cfssljson      2575d36f3a5b7ee458ae438cdf653689fdb1d5000de475ce93de483e76ec9d1c
multirootca    0013a5d0a4df3a0b263d596a1ff7e524eb15f4934582ce96ceb79ecb4ec88f96
cfssl-bundle   da23acaf5e01b7fa463cd987de62e9697aa3a4dec421626449777100644503a3
cfssl-certinfo 827ae7ef70217fce203184afa6990d92d5a09fba04276dca9e60ad33088b641b
cfssl-newkey   1ca0f2fc40af15764c782a98e5a229d30535323133260ef6ca12a8f5b05690e8
cfssl-scan     efbf3de4056d960a50c97e33f98fe199ceb1103db009ae929bd1a9f523f42f94
mkbundle       41244f5d3d6a62972ce1185d658b0f104f542ad3db0c80373ea1aa3a56865b4e
'

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# fetch URL SHA256 DEST: download to a temp file (so a failed or truncated
# transfer can never be partially consumed) and verify before moving on.
fetch() {
    curl -fsSL -o "$3" "$1"
    echo "$2  $3" | sha256sum -c --quiet -
}

fetch "https://github.com/oras-project/oras/releases/download/v${ORAS_VERSION}/oras_${ORAS_VERSION}_linux_amd64.tar.gz" \
    "$ORAS_SHA256" "$work/oras.tar.gz"
tar -xz -C /usr/local/bin -f "$work/oras.tar.gz" oras
chmod 0755 /usr/local/bin/oras
echo /usr/local/bin/oras

echo "$CFSSL_SHA256" | while read -r b sum; do
    [ -n "$b" ] || continue
    # Upstream ships mkbundle unprefixed; install it as cfssl-mkbundle.
    case $b in mkbundle) dest=/usr/local/bin/cfssl-mkbundle ;; *) dest=/usr/local/bin/$b ;; esac
    fetch "https://github.com/cloudflare/cfssl/releases/download/v${CFSSL_VERSION}/${b}_${CFSSL_VERSION}_linux_amd64" \
        "$sum" "$dest"
    chmod 0755 "$dest"
    echo "$dest"
done

fetch "https://github.com/derailed/k9s/releases/download/${K9S_VERSION}/k9s_linux_amd64.rpm" \
    "$K9S_SHA256" "$work/k9s.rpm"
fetch "https://github.com/getsops/sops/releases/download/v${SOPS_VERSION}/sops-${SOPS_VERSION}-1.x86_64.rpm" \
    "$SOPS_SHA256" "$work/sops.rpm"
dnf install -y "$work/k9s.rpm" "$work/sops.rpm"
echo /usr/bin/k9s
echo /usr/bin/sops
