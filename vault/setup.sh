#!/usr/bin/env bash
# Configures Vault for the banking platform: KV v2, per-service policies,
# Kubernetes auth roles and optional secret seeding.
# Requires VAULT_ADDR and VAULT_TOKEN in the environment (operator credentials).
# NO secret value is stored in this repository: values are read from the environment.
set -euo pipefail

: "${VAULT_ADDR:?VAULT_ADDR is required}"
: "${VAULT_TOKEN:?VAULT_TOKEN is required}"

SERVICES="api-gateway config-server eureka-server customer-service account-service credit-service transaction-service debit-card-service yanki-service"
NAMESPACES="${VAULT_K8S_NAMESPACES:-banking-dev banking-cert}"
K8S_AUTH="${VAULT_K8S_AUTH_PATH:-kubernetes}"

echo "Enabling KV v2 at secret/ (no-op when already enabled)"
vault secrets enable -path=secret -version=2 kv 2>/dev/null || true

echo "Enabling Kubernetes auth at ${K8S_AUTH}/"
vault auth enable -path="${K8S_AUTH}" kubernetes 2>/dev/null || true

vault write "auth/${K8S_AUTH}/config" \
  kubernetes_host="${KUBERNETES_HOST:-https://kubernetes.default.svc}"

for service in ${SERVICES}; do
  policy="banking-${service}"

  echo "Writing policy ${policy}"
  sed "s|<service>|${service}|g" "$(dirname "$0")/banking-policy.hcl" \
    | vault policy write "${policy}" -

  for ns in ${NAMESPACES}; do
    echo "Binding ${policy} to ServiceAccount ${service} in ${ns}"
    vault write "auth/${K8S_AUTH}/role/${service}-${ns}" \
      bound_service_account_names="${service}" \
      bound_service_account_namespaces="${ns}" \
      policies="${policy}" \
      ttl=1h
  done

  if [[ "${SEED_SECRETS:-false}" == "true" ]]; then
    # Secrets come from the environment, never from a committed file.
    # Example variable: SECRET_ACCOUNT_SERVICE_DB_PASSWORD
    env_name="SECRET_$(echo "${service}" | tr '[:lower:]-' '[:upper:]_')_DB_PASSWORD"
    password="${!env_name:-}"
    if [[ -n "${password}" ]]; then
      echo "Seeding secret/banking/${service}/config"
      vault kv put "secret/banking/${service}/config" DB_PASSWORD="${password}"
    fi
  fi
done

echo "Vault setup finished."
