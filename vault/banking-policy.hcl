# Least-privilege policy. Each microservice gets only its own path.
# Usage: vault policy write banking-<service> banking-policy.hcl
# after replacing <service> with the lowercase service name.

path "secret/data/banking/<service>/*" {
  capabilities = ["read"]
}

path "secret/metadata/banking/<service>/*" {
  capabilities = ["read", "list"]
}
