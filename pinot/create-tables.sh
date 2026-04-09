#!/bin/bash
# Bootstrap Pinot: upload schema and create realtime table
# Run after docker-compose up and after Pinot controller is healthy

set -euo pipefail

PINOT_CONTROLLER="${PINOT_CONTROLLER:-http://localhost:9000}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "==> Waiting for Pinot Controller at $PINOT_CONTROLLER ..."
until curl -sf "$PINOT_CONTROLLER/health" > /dev/null; do
    sleep 3
done
echo "    Controller is up."

echo ""
echo "==> Uploading schema ..."
curl -sf -X POST \
    "$PINOT_CONTROLLER/schemas" \
    -H "Content-Type: application/json" \
    -d @"$SCRIPT_DIR/schema.json" \
    | python3 -c "import sys,json; r=json.load(sys.stdin); print('    Schema:', r.get('schemaName', r))"

echo ""
echo "==> Creating realtime table ..."
curl -sf -X POST \
    "$PINOT_CONTROLLER/tables" \
    -H "Content-Type: application/json" \
    -d @"$SCRIPT_DIR/table-config.json" \
    | python3 -c "import sys,json; r=json.load(sys.stdin); print('    Table:', r)"

echo ""
echo "==> Verifying table was created ..."
TABLES=$(curl -sf "$PINOT_CONTROLLER/tables" | python3 -c "import sys,json; print(json.load(sys.stdin)['tables'])")
echo "    Tables: $TABLES"

echo ""
echo "================================================================"
echo "  Pinot setup complete!"
echo "  Query console: $PINOT_CONTROLLER"
echo "  Table: clickstream_REALTIME"
echo "  Try: SELECT COUNT(*) FROM clickstream"
echo "================================================================"
