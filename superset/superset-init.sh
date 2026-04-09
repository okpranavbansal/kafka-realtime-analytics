#!/bin/bash
# Initialize Apache Superset with Pinot datasource and demo dashboard
# Run after docker-compose up: docker-compose exec superset bash /app/superset-init.sh

set -e

echo "==> Waiting for Superset to be ready..."
until curl -sf http://localhost:8088/health > /dev/null; do
    sleep 2
done

echo "==> Initializing Superset DB..."
superset db upgrade

echo "==> Creating admin user..."
superset fab create-admin \
    --username admin \
    --firstname Admin \
    --lastname User \
    --email admin@example.com \
    --password admin 2>/dev/null || echo "Admin user already exists"

echo "==> Running init..."
superset init

echo "==> Adding Pinot datasource..."
superset set-database-uri \
    -d "Apache Pinot (local)" \
    -u "pinot+http://pinot-broker:8099/query?controller=http://pinot-controller:9000" \
    2>/dev/null || true

# Alternative: use the Superset REST API
SUPERSET_TOKEN=$(curl -sf -X POST http://localhost:8088/api/v1/security/login \
    -H "Content-Type: application/json" \
    -d '{"username":"admin","password":"admin","provider":"db","refresh":true}' \
    | python3 -c "import sys,json; print(json.load(sys.stdin)['access_token'])")

echo "==> Adding Pinot database via API..."
curl -sf -X POST http://localhost:8088/api/v1/database/ \
    -H "Authorization: Bearer $SUPERSET_TOKEN" \
    -H "Content-Type: application/json" \
    -d '{
        "database_name": "Apache Pinot",
        "sqlalchemy_uri": "pinot+http://pinot-broker:8099/query?controller=http://pinot-controller:9000",
        "expose_in_sqllab": true,
        "allow_ctas": false,
        "allow_cvas": false,
        "allow_dml": false,
        "force_ctas_schema": null
    }' > /dev/null && echo "Pinot database added" || echo "Pinot database already exists"

echo "==> Importing dashboard..."
if [ -f /app/dashboards/clickstream-overview.json ]; then
    superset import-dashboards \
        --path /app/dashboards/clickstream-overview.json \
        --username admin 2>/dev/null || echo "Dashboard import skipped (may already exist)"
fi

echo ""
echo "================================================================"
echo "  Superset initialized successfully!"
echo "  Open: http://localhost:8088"
echo "  Username: admin"
echo "  Password: admin"
echo "================================================================"
