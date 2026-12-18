# Solace PubSub+ Connector for Database (SQL) -- MySQL Sink Configuration Guide

> **What this covers:** taking messages from a Solace topic and inserting one row per message into a MySQL table, in nine steps.
>
> **Verified against:** image `pubsubplus-connector-database-sql:v1.5.0` (jar `1.5.0-SNAPSHOT`, built 2026-12-16: database binder `1.5.0-SNAPSHOT`, connector framework `4.4.2`, Solace binder `6.2.0`, Spring Boot `4.2.0`, MySQL Connector/J `8.4.0`).
>
> **Every key, type and default:** [property-reference-1.5.0.md](property-reference-1.5.0.md).

> [!IMPORTANT]
> **Verification status.** Key names, defaults and file conventions were read from the jar. The mapping approach (Steps 4 to 6) follows a configuration that ran successfully. The sample files in this folder, including the Compose, Quadlet and Kubernetes files, were written for this guide and have not been run as a set. Statements tagged **[unverified]** were deduced from the jar only.

## Contents

- [How it works](#how-it-works)
- [What you need](#what-you-need)
- [Files you will edit](#files-you-will-edit)
- [Step 1. Prepare the broker](#step-1-prepare-the-broker)
- [Step 2. Prepare MySQL](#step-2-prepare-mysql)
- [Step 3. Set the connections](#step-3-set-the-connections)
- [Step 4. Define the workflow](#step-4-define-the-workflow)
- [Step 5. Map topics to SQL](#step-5-map-topics-to-sql)
- [Step 6. Write the mapper file](#step-6-write-the-mapper-file)
- [Step 7. Decide what happens to failed messages](#step-7-decide-what-happens-to-failed-messages)
- [Step 8. Run the connector](#step-8-run-the-connector)
- [Step 9. Test and verify](#step-9-test-and-verify)
- [Adding another topic or table](#adding-another-topic-or-table)
- [Troubleshooting](#troubleshooting)
- [Going further](#going-further)

---

## How it works

```
publisher --> topic --> queue --> connector workflow 0 ----------------------> MySQL table
                        (topic     input-0   reads the queue in batches
                      subscription) transform copies the topic header
                                   output-0  picks the SQL by topic,
                                             fills :parameters from the mapper file
                                       |
                                       +-- SQL fails --> RD/<topic> --> error queue
```

- One **workflow** moves messages from one queue to one sink binding. Workflows are numbered 0 to 19.
- The **topic** a message was published on selects the SQL statement.
- The **mapper file** says which message field fills which SQL parameter.
- A message is removed from the queue only after its row is committed, or after it is redirected.

The running example stores order events:

| | |
|---|---|
| Topic | `acme/store/<region>/<storeId>/order/created` |
| Queue | `q.order.created` |
| Table | `order_event` |
| Payload | `{"orderId":"ORD-10001","status":"CREATED","customer":{"customerId":"CUST-42"}}` |

## What you need

| Item | Detail |
|---|---|
| Connector image | `pubsubplus-connector-database-sqlv1.5.0.tar`, supplied by Solace. Contains Java 21 and the MySQL driver |
| Solace event broker | Messaging port (default `55555`) reachable from the connector; rights to create queues |
| MySQL 8.0+ | Rights to create a table and a user |
| Somewhere to run it | Docker Compose, Podman (Quadlet) or Kubernetes; or Java 17+ to run the jar directly |

## Files you will edit

```
mysql/
|-- config/
|   |-- application-operator.yml          Steps 3, 4, 7: connections, workflow, failure handling
|   |-- application-db-processor.yml      Step 5: topic -> SQL
|   +-- mapper/
|       +-- event_order_event_mapper.yml  Step 6: message field -> SQL parameter
|-- sql/schema.sql                        Step 2: table
|-- docker-compose.yml                    Step 8: run with Docker Compose
|-- Podman/solace-mysql-sink.container    Step 8: run with Podman Quadlet
+-- Kubernetes/deploy-sample.yaml         Step 8: run on Kubernetes
```

The three files in `config/` must stay together: the connector finds the other two relative to `application-operator.yml`.

---

## Step 1. Prepare the broker

The connector does not create queues or subscriptions. Create these first:

| Object | Example | Settings |
|---|---|---|
| Client username | `sqlconn` | The connector's login |
| Queue | `q.order.created` | Owner `sqlconn`. Subscription `acme/store/*/*/order/created` |
| Error queue | `q.order.error` | Subscription `RD/>`. Receives messages the sink could not write ([Step 7](#step-7-decide-what-happens-to-failed-messages)) |

Use Broker Manager, the CLI, or SEMP. With SEMP (`curl` asks for the password):

```bash
SEMP=http://localhost:8080/SEMP/v2/config/msgVpns/default

curl -u "$SEMP_USER" -H 'Content-Type: application/json' -X POST "$SEMP/queues" \
  -d '{"queueName":"q.order.created","owner":"sqlconn","permission":"no-access","ingressEnabled":true,"egressEnabled":true}'

curl -u "$SEMP_USER" -H 'Content-Type: application/json' -X POST "$SEMP/queues/q.order.created/subscriptions" \
  -d '{"subscriptionTopic":"acme/store/*/*/order/created"}'
```

Repeat both calls for `q.order.error` with subscription `RD/>`.

> [!NOTE]
> A publish to a topic that no queue subscribes to still succeeds. If rows never appear, check the queue's subscription first.

## Step 2. Prepare MySQL

1. Create the table: run [`sql/schema.sql`](sql/schema.sql) in your database.
2. Create a user that can only insert into it:

```sql
CREATE USER 'sqlconn'@'%' IDENTIFIED BY '<password>';
GRANT INSERT ON appdb.order_event TO 'sqlconn'@'%';
```

Table design tips:

- Keep a `payload` column (`LONGTEXT` or `JSON`) with the whole message, so nothing is lost if you map too few fields.
- Make a column `NULL`-able when its field is optional. A missing field is stored as `NULL`.
- A missing field for a `NOT NULL` column fails the message ([Step 7](#step-7-decide-what-happens-to-failed-messages)).
- Large messages: `max_allowed_packet` on the server must exceed the largest message.

## Step 3. Set the connections

In [`config/application-operator.yml`](config/application-operator.yml), set the broker and database details:

```yaml
solace:
  java:
    host: tcp://broker.example.com:55555   # tcps:// for TLS; comma-separate hosts for HA
    msg-vpn: default
    client-username: sqlconn               # from Step 1
    client-password: "${SOLACE_PASSWORD}"
    connect-retries: -1                    # keep trying at startup
    reconnect-retries: -1                  # keep trying after a disconnect

solace-persistence:
  datasource:
    driver-class-name: com.mysql.cj.jdbc.Driver
    url: jdbc:mysql://mysql.example.com:3306/appdb?rewriteBatchedStatements=true
    username: sqlconn                      # from Step 2
    password: "${MYSQL_PASSWORD}"
```

Keep `rewriteBatchedStatements=true` in the URL for fast batch inserts.

Passwords are not written in this file. At startup each `${NAME}` is replaced with the content of the file `/run/secrets/NAME`, which holds only the password. Step 8 shows how each platform puts the files there.

| File in `/run/secrets/` | Password for |
|---|---|
| `SOLACE_PASSWORD` | The client username from Step 1 |
| `MYSQL_PASSWORD` | The database user from Step 2 |
| `CONNECTOR_ADMIN_PASSWORD` | User `admin` of the connector's own HTTP endpoints |

The same file defines that `admin` login under `solace.connector.security.users`. Role `admin` allows changes; a user without roles is read-only.

> [!WARNING]
> Do not write passwords into the YAML files.

> [!NOTE]
> Inside a container `localhost` is the container itself. Use the real host names of the broker and MySQL.

## Step 4. Define the workflow

Still in `application-operator.yml`. A workflow is a pair of bindings with the same number, plus an `enabled` switch.

```yaml
spring:
  cloud:
    stream:
      bindings:
        input-0:
          destination: q.order.created      # the queue from Step 1
          binder: solace
          consumer:
            batch-mode: true
            concurrency: 1
        output-0:
          destination: order_event          # a label; the table is chosen in Step 5
          binder: solace-db-sql
      solace:
        bindings:
          input-0:
            consumer:
              batch-max-size: 50
              batch-timeout: 1000
              batch-wait-strategy: respect-timeout

solace:
  connector:
    workflows:
      0:
        enabled: true
        transform:
          expressions:
            - transform: "target['headers']['solace_destination'] = source['headers']['solace_destination']"
```

| Setting | What to know |
|---|---|
| `binder` | Always `solace` on the input and `solace-db-sql` on the output. There is no default |
| `batch-max-size`, `batch-timeout` | A batch is written when it reaches 50 messages or after 1000 ms, whichever comes first. Each batch is one database transaction |
| `concurrency` | Keep `1` to preserve message order |
| `transform` expression | **Required.** Message headers are not passed to the sink unless an expression copies them, and the sink reads the topic from `solace_destination` |

To use another header in a column (for example `solace_applicationMessageId`), add one more expression of the same form, then map it in Step 6.

## Step 5. Map topics to SQL

In [`config/application-db-processor.yml`](config/application-db-processor.yml):

```yaml
solace-db-sql:
  bindings:
    output-0:
      producer:
        reset-statistics: true
        entities:
          order_event:                          # entity name: you choose it
            topic-operations:
              insert:
                topics:
                  - acme/store/*/*/order/created
                sql: insert into order_event(topic,region,storeId,orderId,customerId,payload) values(:topic,SUBSTRING_INDEX(SUBSTRING_INDEX(:topic,'/',3),'/',-1),SUBSTRING_INDEX(SUBSTRING_INDEX(:topic,'/',4),'/',-1),:orderId,:customerId,:payload)
```

1. **Entity name** (`order_event`). Use the same name in the mapper file name and inside the mapper (Step 6).
2. **`topics`**: the same patterns as the queue subscription. `*` matches one level.
3. **`sql`**: an ordinary statement, on one line. Each `:name` is a parameter the mapper fills. Values are bound by the driver, never pasted into the SQL text.
4. **Topic levels as columns**: let MySQL cut them out of `:topic`. For level `N`:

```sql
SUBSTRING_INDEX(SUBSTRING_INDEX(:topic,'/',N),'/',-1)
```

| Level | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| `acme/store/emea/S001/order/created` | `acme` | `store` | `emea` | `S001` | `order` | `created` |
| Column | | | `region` | `storeId` | | |

`reset-statistics: true` is needed whenever no statistics queue (`lvq-name`) is configured.

## Step 6. Write the mapper file

Create `config/mapper/event_<entity>_mapper.yml`. For this example: [`config/mapper/event_order_event_mapper.yml`](config/mapper/event_order_event_mapper.yml).

```yaml
solace-connector-mapper:
  mapper-metadata:
    escape-special-characters: true
    schema-type:
    encrypted:
  payload-mapper:
    topic:
      source-xpath: $_header/solace_destination
      source-datatype:
      target-xpath: order_event/topic
      target-datatype:
    customer-id:
      source-xpath: customer/customerId
      source-datatype:
      target-xpath: order_event/customerId
      target-datatype:
    payload:
      source-xpath: $_payload
      source-datatype:
      target-xpath: order_event/payload
      target-datatype: json-string
```

Write one entry per `:name` in the SQL. The entry label (`topic`, `customer-id`) is free text.

| `source-xpath` | Takes the value from |
|---|---|
| `orderId` | Top-level JSON field `orderId` |
| `customer/customerId` | Nested field `customer.customerId` |
| `$_header/solace_destination` | A message header (must be copied in Step 4) |
| `$_payload` | The whole message body. Use with `target-datatype: json-string` |

`target-xpath` is always `<entity>/<name>`, where `<name>` is the SQL parameter without the colon.

> [!NOTE]
> The file name and location are fixed: `mapper/event_<entity>_mapper.yml` beside `application-operator.yml`. A wrong name or location fails with a mapper-file error in the log.

## Step 7. Decide what happens to failed messages

A message fails when its SQL fails: a `NOT NULL` column has no value, a value is too long, the table is missing. Set the behaviour under `solace-persistence.sink` in `application-operator.yml`:

```yaml
solace-persistence:
  sink:
    db-crud-mode: sql
    payload-format: json
    enable-downgrade-to-single-mode: true
    redirect-on-fail-enable: true
```

| Setting | Effect |
|---|---|
| `payload-format: json` | Required for JSON messages. The default is `xml` |
| `enable-downgrade-to-single-mode: true` | When a batch fails, its messages are retried one by one, so good messages are still stored |
| `redirect-on-fail-enable: true` | A failing message is republished to `RD/<original topic>` and removed from the queue |
| `redirect-on-fail-enable: false` | The failing message is not redirected and is delivered again; a message that can never succeed then blocks the queue **[unverified]** |

> [!WARNING]
> With redirect on, the error queue from Step 1 (subscription `RD/>`) must exist. Without it, redirected messages are discarded.

The connector delivers **at least once**: after a crash or failover a message can be inserted twice. If that matters, store a message ID in a column and add a unique key.

## Step 8. Run the connector

Pick one of the four ways below. All of them use the same three config files and the three password files from Step 3. The container samples set no environment variables: everything is delivered as files.

What the image expects:

| Path in the container | Content |
|---|---|
| `/config/Config/` | `application-operator.yml`, `application-db-processor.yml`, `mapper/` |
| `/config/dependencies/` | Optional extra jars. Not needed for MySQL |
| `/run/secrets/` | One file per password, named as in Step 3 |
| `/log/connector/` | Log files (`runtime.log`). The same lines also go to the console |
| Port `8090` | Health and management endpoints |

All three container samples run the connector as a non-root user, read-only, with no capabilities. None defines a health check: `/actuator/health` needs a login, and a check would have to carry the password.

### With Docker Compose

File: [`docker-compose.yml`](docker-compose.yml). Config files are mounted as Compose `configs`, passwords as Compose `secrets`.

1. Load the image:

```bash
docker load -i pubsubplus-connector-database-sqlv1.5.0.tar
```

2. Create `log/` and `secrets/` next to `docker-compose.yml`. In `secrets/`, create one file per password, containing only the password: `SOLACE_PASSWORD`, `MYSQL_PASSWORD`, `CONNECTOR_ADMIN_PASSWORD`.
3. In `docker-compose.yml`, set `user` to the owner of `log/`. That user must also be able to read `config/` and `secrets/`. With rootless `podman compose`, also add `userns_mode: keep-id` to the service.
4. Start it and watch the log:

```bash
docker compose up -d
docker compose logs -f
```

After a config or password change, execute `docker compose up -d --force-recreate`.

### With Podman Quadlet

File: [`Podman/solace-mysql-sink.container`](Podman/solace-mysql-sink.container). It runs the connector as a rootless systemd user service. Config files and passwords are all Podman secrets, each mounted as one file.

1. Load the image and create the log folder:

```bash
podman load -i pubsubplus-connector-database-sqlv1.5.0.tar
mkdir -p ~/solace-mysql-sink/log
```

2. Create the six secrets. Each password file contains only the password:

```bash
podman secret create solace-mysql-sink-operator             config/application-operator.yml
podman secret create solace-mysql-sink-db-processor         config/application-db-processor.yml
podman secret create solace-mysql-sink-mapper-order-event   config/mapper/event_order_event_mapper.yml
podman secret create solace-mysql-sink-solace-password      secrets/SOLACE_PASSWORD
podman secret create solace-mysql-sink-mysql-password       secrets/MYSQL_PASSWORD
podman secret create solace-mysql-sink-admin-password       secrets/CONNECTOR_ADMIN_PASSWORD
```

3. Install and start it:

```bash
mkdir -p ~/.config/containers/systemd
cp Podman/solace-mysql-sink.container ~/.config/containers/systemd/
systemctl --user daemon-reload
systemctl --user start solace-mysql-sink.service
journalctl --user -u solace-mysql-sink.service -f
```

After a config or password change, replace the secret and restart:

```bash
podman secret create --replace solace-mysql-sink-operator config/application-operator.yml
systemctl --user restart solace-mysql-sink.service
```

The service starts with the user's session. To start it at boot without a login, execute `loginctl enable-linger` once as that user.

### On Kubernetes

File: [`Kubernetes/deploy-sample.yaml`](Kubernetes/deploy-sample.yaml). One file with four objects:

| Object | Purpose |
|---|---|
| `Namespace` | `solace-mysql-sink`, enforcing the `restricted` Pod Security Standard |
| `Secret` | The three passwords **and** the three config files |
| `Deployment` | One connector pod, no `env`. Mounts the Secret twice: config files at `/config/Config`, passwords at `/run/secrets` |
| `Service` | Port `8090`, inside the cluster only |

1. Push the image to a registry the cluster can pull from:

```bash
docker load -i pubsubplus-connector-database-sqlv1.5.0.tar
docker tag pubsubplus-connector-database-sql:v1.5.0 <REGISTRY>/pubsubplus-connector-database-sql:v1.5.0
docker push <REGISTRY>/pubsubplus-connector-database-sql:v1.5.0
```

2. In `deploy-sample.yaml`: set `image`, replace every `<...>` placeholder, and edit the config files inside the Secret as in Steps 3 to 7.
3. Apply it and watch the log:

```bash
kubectl apply -f Kubernetes/deploy-sample.yaml
kubectl -n solace-mysql-sink logs -f deploy/solace-mysql-sink
```

4. For Step 9, reach port `8090` through a port-forward:

```bash
kubectl -n solace-mysql-sink port-forward svc/solace-mysql-sink 8090:8090
```

Good to know:

- **A second table** needs one more Secret key for its mapper file and one more `items` entry in the Deployment's `config` volume, with `path: mapper/event_<entity>_mapper.yml`. Secret keys cannot contain `/`.
- **A changed Secret** is not picked up by a running pod. Execute `kubectl -n solace-mysql-sink rollout restart deploy/solace-mysql-sink`.
- **To keep passwords out of the YAML file**, delete the Secret from `deploy-sample.yaml`, apply the file, then create the Secret from the files:

```bash
kubectl -n solace-mysql-sink create secret generic solace-mysql-sink \
  --from-file=config/application-operator.yml \
  --from-file=config/application-db-processor.yml \
  --from-file=config/mapper/event_order_event_mapper.yml \
  --from-file=secrets/SOLACE_PASSWORD \
  --from-file=secrets/MYSQL_PASSWORD \
  --from-file=secrets/CONNECTOR_ADMIN_PASSWORD
```

- **Keep `replicas: 1`.** For a standby instance see "Going further".

### As a jar

There is no `/run/secrets` here. Set the three passwords from Step 3 as environment variables of the same names, then:

```bash
java -cp solace-db-connector.jar \
  -Dloader.path=./config \
  org.springframework.boot.loader.launch.PropertiesLauncher \
  --spring.config.additional-location=./config/application-operator.yml
```

`--spring.config.additional-location` must point at `application-operator.yml` itself; the connector locates `mapper/` from it.

## Step 9. Test and verify

1. **Health.** `curl` asks for the admin password:

```bash
curl -u admin http://localhost:8090/actuator/health
```

Expect `{"status":"UP"}`.

2. **Publish a message** through the broker's REST port (default `9000`):

```bash
curl --fail-with-body -X POST -H 'Content-Type: application/json' \
  -d '{"orderId":"ORD-10001","status":"CREATED","customer":{"customerId":"CUST-42"}}' \
  http://localhost:9000/TOPIC/acme/store/emea/S001/order/created
```

3. **Check the row:**

```sql
SELECT id, createDt, region, storeId, orderId, customerId, JSON_VALID(payload) AS validJson, topic
  FROM order_event ORDER BY id DESC LIMIT 5;
```

| region | storeId | orderId | customerId | validJson |
|---|---|---|---|---|
| `emea` | `S001` | `ORD-10001` | `CUST-42` | `1` |

4. **Check the edge cases:**

| Publish | Expect |
|---|---|
| The same message without `customer` | A row with `customerId` = `NULL` |
| The same message without `orderId` | No row; one message in `q.order.error` on topic `RD/acme/store/emea/S001/order/created` |

5. **Check the stored payload** equals what you sent. If characters such as `<` or `&` were changed, set `escape-special-characters: false` in the mapper **[unverified]**.

---

## Adding another topic or table

Use the next free number `N` (1 to 19) and repeat:

1. Table (Step 2) and queue with its subscription (Step 1).
2. `spring.cloud.stream.bindings.input-N` and `output-N`, and `spring.cloud.stream.solace.bindings.input-N` (Step 4).
3. `solace.connector.workflows.N` with `enabled: true` and the `solace_destination` expression (Step 4).
4. `solace-db-sql.bindings.output-N.producer.entities.<entity>` (Step 5).
5. `mapper/event_<entity>_mapper.yml` (Step 6).
6. Mount the new mapper file (Step 8): a `configs` entry in Compose, a secret and a `Secret=` line in Quadlet, or a Secret key and an `items` entry in Kubernetes.

Restart the connector. Each workflow has its own queue, so one slow or failing table does not hold up the others.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Connector is up, no rows, queue is empty | The queue has no matching subscription, or the SQL failed and the message was redirected | Check the queue subscription (Step 1); look in the error queue and for `Consume message Error` in the log |
| Connector is up, no rows, messages stay on the queue | Workflow not enabled, or the connector is not bound to that queue | `workflows.N.enabled: true`; `input-N.destination` equals the queue name |
| Log shows `EntityConfig ... not found` or `Read from mapper file ERROR` | Mapper file name or location is wrong | `mapper/event_<entity>_mapper.yml` beside `application-operator.yml`; entity name identical in Steps 5 and 6 |
| Message fails with an unknown-topic error | Topic does not match any `topics` pattern, or the `solace_destination` expression is missing | Align `topics` with the subscription (Step 5); add the expression (Step 4) |
| A column is `NULL` unexpectedly | Wrong `source-xpath`, or a header that was not copied | Check the path against a real message (Step 6); add the header expression (Step 4) |
| `Communications link failure` or the broker connection keeps retrying | `localhost` used inside a container, or a firewall | Use real host names (Step 3) |
| `Could not resolve placeholder 'NAME'` at startup | The password file `/run/secrets/NAME` is missing or unreadable | Check the secret and its mount (Steps 3 and 8) |
| `401` from `/actuator/...` | No user defined, or wrong password | `solace.connector.security.users` (Step 3) |
| Stored payload differs from the message | Special-character escaping | Step 9, item 5 |

For more detail raise the log level in `application-operator.yml`:

```yaml
logging:
  level:
    com.solacecoe.spring.cloud.stream.binders.db: DEBUG
```

## Going further

| Topic | Where |
|---|---|
| Every key, type and default | [property-reference-1.5.0.md](property-reference-1.5.0.md) |
| High availability: `solace.connector.management.leader-election.mode: active_standby` plus a management session and queue | Reference, "Management session and leader election" |
| Update, delete and stored-procedure operations; statistics queue | Reference, sections 1.3 and 1.4 |
| YAML basics, environment-variable names, actuator endpoints, logging, TLS bundles | [../ibmmq/doc.md](../ibmmq/doc.md) (same connector framework) |
| Transform expression syntax | https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm |
| REST publishing headers | https://docs.solace.com/API/RESTMessagingPrtl/Solace-REST-Message-Encoding.htm |
