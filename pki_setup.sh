#!/bin/bash

# ==============================================================================
# PKI Infrastructure Setup Script
# HW #7 - Security
# ==============================================================================

# 1. Clean up previous runs
echo "Cleaning up old files..."
rm -rf pki
mkdir -p pki/{root,signing,server}

# ==============================================================================
# STEP 1: Root CA (The Trust Anchor)
# ==============================================================================
echo "Generating Root CA..."

# Generate Root CA Private Key
openssl genrsa -out pki/root/root-ca.key 4096

# Generate Root CA Certificate (Self-Signed)
# Valid for 10 years (3650 days)
openssl req -x509 -new -nodes -key pki/root/root-ca.key \
  -sha256 -days 3650 -out pki/root/root-ca.crt \
  -subj "/C=US/ST=State/L=City/O=MyRootOrg/OU=Security/CN=RootCA"

echo "Root CA created."

# ==============================================================================
# STEP 2: Signing CA (Intermediate CA)
# ==============================================================================
echo "Generating Signing CA..."

# Generate Signing CA Private Key
openssl genrsa -out pki/signing/signing-ca.key 4096

# Generate Signing CA Certificate Signing Request (CSR)
openssl req -new -key pki/signing/signing-ca.key \
  -out pki/signing/signing-ca.csr \
  -subj "/C=US/ST=State/L=City/O=MyRootOrg/OU=Security/CN=SigningCA"

# Sign the Signing CA CSR with the Root CA Key
# We need a basic extension file to define this as a CA
cat > pki/signing/signing-ca.ext <<EOF
basicConstraints=CA:TRUE
keyUsage=keyCertSign, cRLSign
subjectKeyIdentifier=hash
authorityKeyIdentifier=keyid,issuer
EOF

openssl x509 -req -in pki/signing/signing-ca.csr \
  -CA pki/root/root-ca.crt -CAkey pki/root/root-ca.key -CAcreateserial \
  -out pki/signing/signing-ca.crt -days 1825 -sha256 \
  -extfile pki/signing/signing-ca.ext

echo "Signing CA created."

# ==============================================================================
# STEP 3: TLS Server Certificate (Leaf Certificate)
# ==============================================================================
echo "Generating Server Certificate..."

# Generate Server Private Key
openssl genrsa -out pki/server/server.key 2048

# Generate Server CSR
# NOTE: CN (Common Name) is usually the domain, e.g., localhost or example.com
openssl req -new -key pki/server/server.key \
  -out pki/server/server.csr \
  -subj "/C=US/ST=State/L=City/O=MyCompany/OU=IT/CN=localhost"

# Create extension file for Subject Alternative Name (SAN)
# Modern browsers (Chrome) require SAN for valid SSL
cat > pki/server/server.ext <<EOF
basicConstraints=CA:FALSE
keyUsage=digitalSignature, keyEncipherment
subjectAltName = @alt_names
[alt_names]
DNS.1 = localhost
IP.1 = 127.0.0.1
EOF

# Sign the Server CSR with the Signing CA (NOT the Root CA)
openssl x509 -req -in pki/server/server.csr \
  -CA pki/signing/signing-ca.crt -CAkey pki/signing/signing-ca.key -CAcreateserial \
  -out pki/server/server.crt -days 365 -sha256 \
  -extfile pki/server/server.ext

echo "Server Certificate created."

# ==============================================================================
# STEP 4: Verification & Bundling for Tomcat
# ==============================================================================
echo "Verifying Chain of Trust..."
openssl verify -CAfile pki/root/root-ca.crt -untrusted pki/signing/signing-ca.crt pki/server/server.crt

echo "Creating PKCS12 Keystore for Tomcat..."
# Tomcat works best with PKCS12 or JKS formats.
# We bundle the Server Key, Server Cert, and the Chain (Root + Signing)
openssl pkcs12 -export -out pki/server/tomcat_keystore.p12 \
  -inkey pki/server/server.key \
  -in pki/server/server.crt \
  -certfile pki/signing/signing-ca.crt \
  -name "tomcat" \
  -passout pass:changeit

echo "======================================================="
echo "DONE. Files located in 'pki/' directory."
echo "Tomcat Keystore: pki/server/tomcat_keystore.p12"
echo "Password: changeit"
echo "======================================================="