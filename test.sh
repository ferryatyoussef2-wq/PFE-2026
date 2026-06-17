#!/bin/bash
set -e

echo "=========================================="
echo "  Final Test - 5 requests = BAN"
echo "=========================================="
echo ""

echo "1️⃣  Sending 5 requests (capacity=3)..."
for i in {1..5}; do
  curl -s -o /dev/null -w "%{http_code} "     -H "Host: whoami.localhost"     "http://localhost/?id=$i"
  sleep 0.3
done
echo ""

echo ""
echo "⏳ Waiting 15 seconds..."
sleep 15

echo ""
echo "2️⃣  Checking alerts..."
docker exec crowdsec cscli alerts list

echo ""
echo "3️⃣  Checking decisions..."
docker exec crowdsec cscli decisions list

echo ""
echo "=========================================="
echo "  Done"
echo "=========================================="
