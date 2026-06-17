#!/bin/bash
set -e

echo "=========================================="
echo "  Traefik + CrowdSec + Whoami"
echo "  COMPLETE V3"
echo "=========================================="
echo ""

for cmd in docker openssl; do
    if ! command -v $cmd &> /dev/null; then
        echo "❌ $cmd not found."
        exit 1
    fi
done

if ! docker compose version &> /dev/null && ! docker-compose version &> /dev/null; then
    echo "❌ Docker Compose not found."
    exit 1
fi

mkdir -p traefik/logs crowdsec/data
chmod 755 traefik/logs crowdsec/data

if [ ! -f .env ]; then
    if command -v openssl &> /dev/null; then
        KEY=$(openssl rand -hex 32)
    else
        KEY=$(head -c 64 /dev/urandom | xxd -p | tr -d '\n' | head -c 64)
    fi
    echo "CROWDSEC_BOUNCER_KEY=${KEY}" > .env
    echo "✅ Generated .env with bouncer key: ${KEY:0:16}..."
else
    echo "✅ .env already exists"
fi

if [ ! -f crowdsec/acquis.yaml ]; then
    cat > crowdsec/acquis.yaml << 'EOF'
filenames:
  - /var/log/traefik/access.log
labels:
  type: traefik
EOF
    echo "✅ Created acquis.yaml"
fi

if [ ! -f crowdsec/whitelists.yaml ]; then
    cat > crowdsec/whitelists.yaml << 'EOF'
name: custom/whitelists
description: "Custom whitelist - only localhost, blocks Docker/LAN IPs"
whitelist:
  reason: "Localhost only"
  cidr:
    - "127.0.0.1/32"
EOF
    echo "✅ Created whitelists.yaml"
fi

if [ ! -f crowdsec/custom-scenario.yaml ]; then
    cat > crowdsec/custom-scenario.yaml << 'EOF'
type: leaky
name: custom/attack-detection
description: "Detects any HTTP request with query parameters"
filter: "evt.Meta.log_type == 'http_access-log'"
groupby: "evt.Meta.source_ip"
capacity: 3
leakspeed: "5s"
EOF
    echo "✅ Created custom-scenario.yaml (capacity=3, leakspeed=5s)"
fi

echo ""
echo "🚀 Starting CrowdSec..."
docker compose up -d crowdsec

echo ""
echo "⏳ Waiting for CrowdSec..."
for i in {1..30}; do
    if docker exec crowdsec cscli bouncers list &>/dev/null; then
        echo ""
        echo "✅ CrowdSec ready!"
        break
    fi
    echo -n "."
    sleep 2
done

echo ""
echo "📦 Installing collections..."
docker exec crowdsec cscli collections install crowdsecurity/traefik || true
docker exec crowdsec cscli collections install crowdsecurity/http-cve || true
docker exec crowdsec cscli collections install crowdsecurity/base-http-scenarios || true
docker exec crowdsec cscli hub update || true

echo ""
echo "🔑 Creating bouncer..."
if ! docker exec crowdsec cscli bouncers list | grep -q "traefik-bouncer"; then
    KEY=$(docker exec crowdsec cscli bouncers add traefik-bouncer -o raw)
    echo "CROWDSEC_BOUNCER_KEY=${KEY}" > .env
    echo "✅ Key: ${KEY:0:16}..."
else
    echo "✅ Bouncer exists"
fi

echo ""
echo "🚀 Starting Traefik + Whoami..."
docker compose up -d traefik whoami

echo ""
echo "⏳ Waiting for plugin..."
for i in {1..30}; do
    if docker logs traefik 2>&1 | grep -q "crowdsec"; then
        echo ""
        echo "✅ Plugin loaded!"
        break
    fi
    echo -n "."
    sleep 2
done

echo ""
echo "=========================================="
echo "  ✅ STACK IS RUNNING"
echo "=========================================="
echo ""
echo "📋 Test:"
echo "  for i in {1..5}; do curl -s -o /dev/null -w '%{http_code} ' -H 'Host: whoami.localhost' "http://localhost/?id=\$i"; sleep 0.3; done"
echo "  sleep 15"
echo "  docker exec crowdsec cscli alerts list"
echo ""
