# Traefik + CrowdSec + Whoami — COMPLETE V3

## Files Included

- `docker-compose.yml` — Stack with `forwardedHeaders.insecure=true` + custom scenario mount
- `setup.sh` — One-command setup
- `test.sh` — Automated test
- `crowdsec/acquis.yaml` — Log acquisition
- `crowdsec/whitelists.yaml` — Blocks Docker/LAN IPs
- `crowdsec/custom-scenario.yaml` — **THE KEY: capacity=3, leakspeed=5s**

## Quick Start

```bash
cd traefik-crowdsec-complete-v3
chmod +x setup.sh
./setup.sh
```

## Test

```bash
chmod +x test.sh
./test.sh
```

## Test with Different IPs

```bash
for ip in 203.0.113.50 198.51.100.75 192.0.2.100; do
  curl -H "X-Forwarded-For: $ip" -H "Host: whoami.localhost" "http://localhost/?id=1"
done
```

## Check Results

```bash
docker exec crowdsec cscli alerts list
docker exec crowdsec cscli decisions list
```
