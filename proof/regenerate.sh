#!/bin/bash
# 1. The command from the pull request, run on main's files with the openssl of the image the generator script uses, gives the committed file.
# 2. The generator script, without a root to start from, makes one that lasts 20 years and a certificate that verifies against it.
set -eu
cd "$(git rev-parse --show-toplevel)"
w=$(mktemp -d); chmod 755 "$w"
git show "$MAIN:test/certs/ca-root.crt" > "$w/ca-root.crt"; cp test/certs/ca-root.key "$w/"; chmod 644 "$w"/*
docker run --rm -v "$w:/work" -w /work nginx:1.31.11 bash -c '
openssl version
cat > /tmp/ca.ext <<"END"
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always
basicConstraints = critical, CA:true
keyUsage = critical, digitalSignature, cRLSign, keyCertSign
END
openssl x509 -in ca-root.crt -key ca-root.key -clrext -extfile /tmp/ca.ext \
  -not_before 20170110000851Z -not_after 20470110000851Z -out new.crt'
cmp "$w/new.crt" test/certs/ca-root.crt && echo "same as test/certs/ca-root.crt"
cmp "$w/new.crt" test/test_ocsp-stapling/certs/nginx-proxy.tld.chain.pem && echo "same as the copy in test_ocsp-stapling"
s=$(mktemp -d); chmod 755 "$s"; cp test/certs/create_server_certificate.sh test/certs/ca-root.key "$s/"; chmod 644 "$s/ca-root.key"
bash "$s/create_server_certificate.sh" www.example.com > "$s/log" 2>&1 || { cat "$s/log"; exit 1; }
openssl x509 -in "$s/ca-root.crt" -noout -subject -dates
openssl verify -CAfile "$s/ca-root.crt" "$s/www.example.com.crt"
