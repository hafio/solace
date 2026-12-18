# Solace-MySQL Connector

Setup for the Solace PubSub+ Connector for Database (SQL) as a **MySQL sink**: messages published on Solace topics are inserted as rows into MySQL tables.

Covers connector image `pubsubplus-connector-database-sql:v1.5.0`.

# Documents

- [doc.md](doc.md) -- step-by-step configuration guide: broker, database, connections, workflow, topic-to-SQL mapping, mapper file, failure handling, running, testing, troubleshooting.
- [property-reference-1.5.0.md](property-reference-1.5.0.md) -- every configuration key with type, default and description, plus the connector's baked-in defaults.

# Quick start

1. Get the image archive `pubsubplus-connector-database-sqlv1.5.0.tar` from Solace and load it: `docker load -i pubsubplus-connector-database-sqlv1.5.0.tar`
2. On the broker, create the queue and its topic subscription, and an error queue subscribed to `RD/>` ([doc.md, Step 1](doc.md#step-1-prepare-the-broker)).
3. In MySQL, run `sql/schema.sql` and create an insert-only user ([Step 2](doc.md#step-2-prepare-mysql)).
4. Edit the files in `config/` for your hosts, topics and table ([Steps 3 to 7](doc.md#step-3-set-the-connections)).
5. Create `log/` and `secrets/`; put one file per password in `secrets/` ([Step 8](doc.md#step-8-run-the-connector)).
6. Execute `docker compose up -d`, then publish a test message ([Step 9](doc.md#step-9-test-and-verify)).

Podman Quadlet and Kubernetes: same steps 1 to 4, then follow [Step 8](doc.md#step-8-run-the-connector).

# Files

| Path | Purpose |
|---|---|
| `config/application-operator.yml` | Connections, bindings, workflow, failure handling |
| `config/application-db-processor.yml` | Topic to SQL mapping |
| `config/mapper/event_order_event_mapper.yml` | Message field to SQL parameter mapping |
| `sql/schema.sql` | Example table |
| `docker-compose.yml` | Docker Compose: config files as `configs`, passwords as `secrets` |
| `Podman/solace-mysql-sink.container` | Podman Quadlet: rootless systemd user service; config files and passwords as Podman secrets |
| `Kubernetes/deploy-sample.yaml` | Kubernetes: Namespace, Secret (config files and passwords), Deployment, Service in one file |

The sample files implement the order-event example used throughout `doc.md`. `secrets/`, `log/` and `*.tar` are git-ignored.

# Notes

- The MySQL JDBC driver is bundled in the image; no extra libraries are needed.
- The connector never creates queues, subscriptions or tables.
- Passwords are read from secret files, never from the YAML. The container samples set no environment variables.
