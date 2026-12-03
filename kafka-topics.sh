#!/usr/bin/env bash
# Creates the Parte III event topics in a local Kafka broker.
# Kafka must already be running, e.g. via the Podman/Kubernetes manifest in infrastructure/k8s/kafka.yaml.
set -euo pipefail

BOOTSTRAP="${KAFKA_BOOTSTRAP:-localhost:${KAFKA_PORT:-9092}}"
TOPICS=(
  "banking.credit.overdue.v1"
  "banking.credit.payment-requested.v1"
  "banking.account.opened.v1"
  "banking.account.primary-changed.v1"
  "banking.debit-card.created.v1"
  "banking.debit-card.payment-requested.v1"
  "banking.yanki.wallet.created.v1"
  "banking.yanki.transfer-requested.v1"
  "banking.yanki.wallet-associated.v1"
)

for topic in "${TOPICS[@]}"; do
  /opt/kafka/bin/kafka-topics.sh \
    --bootstrap-server "$BOOTSTRAP" \
    --create --if-not-exists \
    --topic "$topic" \
    --partitions 3 \
    --replication-factor 1
done

/opt/kafka/bin/kafka-topics.sh --bootstrap-server "$BOOTSTRAP" --list
