# Solace PubSub+ Connector for IBM MQ — Configuration Guide

> **Complete reference** for every key and value available in the connector's `application.yml`.
>
> **Docker image:** `solace/solace-pubsub-connector-ibmmq:2.13.0`

> [!IMPORTANT]
> **Verification status.** Rows and sections marked **🟡 [unverified]** have not been confirmed against the JAR bundled in connector `2.13.0` — they were sourced from `master`-branch code or web docs and may drift. Before relying on an unverified entry, run the checks in the [Verification Checklist](#verification-checklist).
>
> **Vendor sample.** Entries tagged **[3.2.4 sample]** come from the sample `application.yml` Solace distributes with connector `3.2.4` (saved as [`config/sample-application-3.2.4.yml`](config/sample-application-3.2.4.yml)) -- a newer release than the `2.13.0` this guide targets. Key names are verbatim; unconfirmed defaults are shown as _(unknown)_, with the sample's commented-out value beside them as "sample `x`" where one exists -- usually but not provably the default. Availability of a **[3.2.4 sample]** key in `2.13.0` is unverified.

---

## Table of Contents

- [YAML & Spring Boot Essentials (For Non-Spring Users)](#yaml--spring-boot-essentials-for-non-spring-users)
- [Configuration Overview (Tree Map)](#configuration-overview-tree-map)
- [1. Solace Event Broker Connection](#1-solace-event-broker-connection)
- [2. IBM MQ Connection](#2-ibm-mq-connection)
- [3. Spring Cloud Stream — Binders](#3-spring-cloud-stream--binders)
- [4. Spring Cloud Stream — Bindings (Workflows)](#4-spring-cloud-stream--bindings-workflows)
- [5. JMS Binder Options](#5-jms-binder-options)
- [6. JMS Binding-Level Options (Consumer & Producer)](#6-jms-binding-level-options-consumer--producer)
- [7. Solace Binding-Level Options (Consumer & Producer)](#7-solace-binding-level-options-consumer--producer)
- [8. Solace Connector — Workflow Configuration](#8-solace-connector--workflow-configuration)
- [9. Solace Connector — Security](#9-solace-connector--security)
- [10. Solace Connector — Management & Leader Election](#10-solace-connector--management--leader-election)
- [11. Spring SSL Bundles](#11-spring-ssl-bundles)
- [12. Spring Actuator / Management Endpoint](#12-spring-actuator--management-endpoint)
- [13. Logging](#13-logging)
- [14. JVM System Properties](#14-jvm-system-properties)
- [15. Environment Variable Overrides](#15-environment-variable-overrides)
- [16. Spring Profiles & Config Locations](#16-spring-profiles--config-locations)
- [Solace Message Headers Reference](#solace-message-headers-reference)
- [Verification Checklist](#verification-checklist)

---

## YAML & Spring Boot Essentials (For Non-Spring Users)

If you're not familiar with Spring Boot, read this section carefully before editing `application.yml`.

### Relaxed Binding (kebab-case vs camelCase)

Spring Boot uses **relaxed binding**, meaning these are all **equivalent**:

| Format | Example |
|---|---|
| **kebab-case** (recommended) | `client-username` |
| camelCase | `clientUsername` |
| snake_case | `client_username` |
| UPPER_SNAKE_CASE | `CLIENT_USERNAME` |

```yaml
# All four lines below are equivalent:
solace.java.client-username: myuser     # ✅ recommended
solace.java.clientUsername: myuser       # ✅ works
solace.java.client_username: myuser     # ✅ works
```

> [!IMPORTANT]
> **Exception:** Keys inside `api-properties` and `additional-properties` are **NOT** relaxed-bound. They are passed verbatim to the underlying Solace/IBM MQ APIs.
> For example, you **must** write `SSL_VALIDATE_CERTIFICATE`, not `ssl-validate-certificate`.

### YAML Indentation

YAML uses **spaces only** (never tabs). Indentation defines the hierarchy:

```yaml
spring:
  cloud:           # 2 spaces = child of "spring"
    stream:        # 4 spaces = child of "cloud"
      binders:     # 6 spaces = child of "stream"
```

### Property Placeholders (`${}`)

Spring Boot resolves `${VAR_NAME}` from environment variables at startup:

```yaml
client-password: ${SOLACE1_PASSWORD:changeme}
#                  ^^^^^^^^^^^^^^^^^ ^^^^^^^^^
#                  env variable name  default if env variable is not set
```

The `:changeme` part is the **default value** used when the environment variable is absent.

### Property Precedence (Highest → Lowest)

When the same property is set in multiple places, Spring Boot uses this priority:

1. **Command-line arguments** (`--property=value`)
2. **Environment variables** (`SPRING_CLOUD_STREAM_...`)
3. **`application.yml` in external config dir** (`/app/external/spring/config/`)
4. **`application.yml` in classpath** (inside the JAR)

### Converting YAML Keys to Environment Variables

Spring Boot converts nested YAML keys to environment variables using these rules:

| Rule | Example |
|---|---|
| Replace `.` with `_` | `spring.cloud.stream` → `SPRING_CLOUD_STREAM` |
| Replace `-` with `_` | `client-username` → `CLIENT_USERNAME` |
| Uppercase everything | `solace.java.host` → `SOLACE_JAVA_HOST` |
| List indices use `_N_` | `users[0].name` → `USERS_0_NAME` |

```bash
# YAML:  solace.connector.security.users[0].name: healthcheck
# Env:
SOLACE_CONNECTOR_SECURITY_USERS_0_NAME=healthcheck
```

### The `undefined` Binder

Every configuration that declares `spring.cloud.stream.binders` (multi-binder syntax) **must** include an `undefined` binder:

```yaml
spring.cloud.stream.binders:
  undefined:
    type: undefined
```

This is required for internal use by the connector framework. **Do not remove it.**

The single-binder vendor sample declares no `binders` block at all, so this does not apply there. **[3.2.4 sample]**

### Single Binder vs Multi-Binder Syntax

When connecting to **one** Solace broker + **one** IBM MQ QM, use single-binder syntax:

```yaml
solace:
  java:
    host: tcp://localhost:55555
ibm:
  mq:
    queue-manager: QM1
```

In single-binder mode there is no `binders` block; bindings reference the binder by its type name -- `binder: solace` or `binder: jms`. **[3.2.4 sample]**

When connecting to **multiple** systems, **all** binder config must move under `spring.cloud.stream.binders.<name>.environment`:

```yaml
spring:
  cloud:
    stream:
      binders:
        solace1:
          type: solace
          environment:
            solace:
              java:
                host: tcp://broker-1:55555
        jms1:
          type: jms
          environment:
            ibm:
              mq:
                queue-manager: QM1
```

> [!CAUTION]
> **Do NOT** mix single-binder (`solace.java.*` at root) and multi-binder (`spring.cloud.stream.binders.*`) syntax. Use one or the other.

---

## Configuration Overview (Tree Map)

```
application.yml
├── spring
│   ├── ssl.bundle.jks.*                      # Trust store definitions (Section 10)
│   └── cloud.stream
│       ├── binders.<name>                    # Binder definitions (Section 3)
│       │   ├── type: (solace | jms)
│       │   └── environment
│       │       ├── solace.java.*              # Solace connection (Section 1)
│       │       ├── ibm.mq.*                   # IBM MQ connection (Section 2)
│       │       └── jms-binder.*               # JMS binder options (Section 5)
│       ├── bindings.<input|output>-<N>        # Workflow data paths (Section 4)
│       ├── binding-retry-interval            # Binding creation retry (Section 4)
│       ├── jms.bindings.<name>.consumer|producer  # JMS binding options (Section 6)
│       ├── jms.default.consumer|producer     # Defaults for all JMS bindings (Section 6)
│       └── solace.bindings.<name>.consumer|producer  # Solace binding options (Section 7)
│
├── solace.connector
│   ├── workflows.<N>.*                        # Workflow config (Section 8)
│   ├── default.workflow.*                     # Default workflow config (Section 8)
│   ├── security.*                             # Auth/users (Section 9)
│   └── management.*                           # Leader election (Section 10)
│
├── solace.java.*                              # Solace connection, single-binder mode (Section 1)
├── ibm.mq.*                                   # IBM MQ connection, single-binder mode (Section 2)
├── jms-binder.*                               # JMS binder options, single-binder mode (Section 5)
├── server.port                                # HTTP / actuator port (Section 12)
├── management.*                               # Spring Actuator (Section 12)
└── logging.*                                  # Log levels (Section 13)
```

---

## 1. Solace Event Broker Connection

**Prefix:** `solace.java.*`
(Under `spring.cloud.stream.binders.<name>.environment.solace.java.*` in multi-binder mode)

### Core Connection Properties

| Key | Type | Default | Description |
|---|---|---|---|
| `host` | String | _(unknown)_; sample `tcp://localhost:55555` | Broker URL. Use `tcps://` for TLS. Comma-separated for HA: `tcps://host1:55443,tcps://host2:55443` |
| `msg-vpn` | String | _(unknown)_; sample `default` | Message VPN name |
| `client-username` | String | _(unknown)_; sample `default` | Client username for authentication |
| `client-password` | String | _(unknown)_; sample `default` | Client password |
| `client-name` | String | _(auto)_ | Client name identifier. Auto-generated if omitted |
| `connect-retries` | int | _(unknown)_; sample sets `-1` | Number of times to retry connecting. `-1` = retry forever |
| `reconnect-retries` | int | _(unknown)_; sample sets `-1` | Number of times to retry reconnecting after disconnect. `-1` = retry forever |
| `connect-retries-per-host` 🟡 [unverified] | int | _(unknown)_ | Number of connection retries per host before moving to the next host in the list |
| `reconnect-retry-wait-in-millis` 🟡 [unverified] | int | _(unknown)_ | Wait time (ms) between reconnection attempts |

> [!NOTE]
> Defaults of the Solace Java starter version bundled in the connector are unconfirmed, so they are shown as _(unknown)_. The vendor sample sets `connect-retries: -1` and `reconnect-retries: -1` explicitly and carries the other sample values commented out. **[3.2.4 sample]** Upstream values (`master`, not version-pinned): [SolaceJavaProperties.java](https://github.com/SolaceProducts/solace-spring-boot/blob/master/solace-spring-boot-autoconfigure/solace-java-spring-boot-autoconfigure/src/main/java/com/solace/spring/boot/autoconfigure/SolaceJavaProperties.java).

### Solace API Properties (`api-properties`)

**Prefix:** `solace.java.api-properties.*`

These are passed **verbatim** to the Solace JCSMP API. Keys must match [JCSMPProperties constants](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html) exactly (UPPER_SNAKE_CASE).

> [!NOTE]
> **🟡 Defaults are JCSMP-version-dependent.** Defaults are shown as _(unknown)_ because they have **not** been cross-checked against the exact JCSMP library bundled in connector `2.13.0`. For authoritative defaults, consult the [JCSMPProperties constants page](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html) for the library version your connector ships (or introspect the JAR). The *key names* listed are stable API constants; the *defaults* are the risk.

| Key | Type | Default | Description |
|---|---|---|---|
| `SSL_VALIDATE_CERTIFICATE` | boolean | _(unknown)_ | Validate the broker's server certificate |
| `SSL_VALIDATE_CERTIFICATE_DATE` | boolean | _(unknown)_ | Validate the certificate's expiry date |
| `SSL_TRUST_STORE` | String | _(none)_ | Absolute path to JKS trust store file |
| `SSL_TRUST_STORE_PASSWORD` | String | _(none)_ | Password for the trust store |
| `SSL_CIPHER_SUITES` | String | _(all)_ | Comma-separated list of allowed TLS cipher suites |
| `SSL_KEY_STORE` | String | _(none)_ | Path to client key store (for mutual TLS) |
| `SSL_KEY_STORE_PASSWORD` | String | _(none)_ | Password for the client key store |
| `SSL_KEY_STORE_FORMAT` | String | _(unknown)_ | Key store format (`JKS`, `PKCS12`) |
| `SSL_TRUST_STORE_FORMAT` | String | _(unknown)_ | Trust store format |
| `SSL_EXCLUDED_PROTOCOLS` | String | _(none)_ | Comma-separated list of TLS protocols to exclude |
| `REAPPLY_SUBSCRIPTIONS` | boolean | _(unknown)_ | Re-apply topic subscriptions after reconnect |
| `GENERATE_SEND_TIMESTAMPS` | boolean | _(unknown)_ | Include send timestamps in published messages |
| `GENERATE_RCV_TIMESTAMPS` | boolean | _(unknown)_ | Include receive timestamps |
| `GENERATE_SEQUENCE_NUMBERS` | boolean | _(unknown)_ | Include sequence numbers in published messages |
| `PUB_ACK_WINDOW_SIZE` | int | _(unknown)_ | Number of messages that can be published without acknowledgment |
| `SUB_ACK_WINDOW_SIZE` | int | _(unknown)_ | Flow control: number of messages the broker can send before waiting for ack |
| `CLIENT_CHANNEL_PROPERTIES.keepAliveIntervalInMillis` | int | _(unknown)_ | Keep-alive interval (ms) |
| `CLIENT_CHANNEL_PROPERTIES.connectTimeoutInMillis` | int | _(unknown)_ | Connection timeout (ms) |
| `CLIENT_CHANNEL_PROPERTIES.compressionLevel` | int | _(unknown)_ | Compression level (0–9, 0 = off) |

> [!NOTE]
> `api-properties` keys take the form `PROPERTY_NAME` (the JCSMP constant name). Sub-properties use dot notation, e.g. `CLIENT_CHANNEL_PROPERTIES.keepAliveIntervalInMillis`.
> Direct `solace.java.*` properties (like `host`) **take precedence** over equivalent `api-properties`.

**Example:**

```yaml
solace:
  java:
    host: tcps://broker.example.com:55443
    msg-vpn: production
    client-username: connector-user
    client-password: ${SOLACE_PASSWORD}
    connect-retries: -1
    reconnect-retries: -1
    api-properties:
      SSL_VALIDATE_CERTIFICATE: true
      SSL_TRUST_STORE: /app/external/classpath/truststores/solace-truststore.jks
      SSL_TRUST_STORE_PASSWORD: ${SOLACE_TRUSTSTORE_PASSWORD}
      REAPPLY_SUBSCRIPTIONS: true
      CLIENT_CHANNEL_PROPERTIES.keepAliveIntervalInMillis: 3000
```

---

## 2. IBM MQ Connection

**Prefix:** `ibm.mq.*`
(Under `spring.cloud.stream.binders.<name>.environment.ibm.mq.*` in multi-binder mode)

### Core Connection Properties

| Key | Type | Default | Description |
|---|---|---|---|
| `queue-manager` | String | _(required)_ | Queue Manager name |
| `channel` | String | _(required)_ | Server-connection channel name |
| `conn-name` | String | _(required)_ | Connection name in format `hostname(port)`. Multiple: `host1(1414),host2(1414)` |
| `user` | String | _(none)_ | Username to authenticate with MQ |
| `password` | String | _(none)_ | Password to authenticate with MQ |
| `ssl-bundle` | String | _(none)_ | Name of a Spring SSL Bundle for TLS (see [Section 10](#10-spring-ssl-bundles)) |

Vendor sample values (IBM MQ developer defaults): `user: admin`, `password: passw0rd`, `channel: DEV.ADMIN.SVRCONN`, `queue-manager: QM1`, `conn-name: localhost(1414)`. **[3.2.4 sample]**

### Additional Properties (`additional-properties`)

**Prefix:** `ibm.mq.additional-properties.*`

Key-value pairs passed to the IBM MQ JMS connection. Keys can be the real string (often starting with `XMSC`) or the constant name from [WMQConstants](https://www.ibm.com/docs/en/ibm-mq/9.2?topic=jms-wmqconstants).

| Key | Type | Description |
|---|---|---|
| `WMQ_SSL_CIPHER_SUITE` | String | The TLS cipher suite for the connection (JCE naming, e.g. `TLS_RSA_WITH_AES_256_CBC_SHA256`) |
| `WMQ_SSL_PEER_NAME` | String | Distinguished Name (DN) filter to verify the QM certificate. Empty string `""` = skip verification |
| `WMQ_CLIENT_RECONNECT_OPTIONS` | String | Client reconnect behavior (`MQCNO_RECONNECT`, `MQCNO_RECONNECT_Q_MGR`, etc.) |
| `WMQ_CLIENT_RECONNECT_TIMEOUT_DEFAULT` **[3.2.4 sample]** | int | Client reconnect timeout; the sample sets `1000`. Unit is not stated in the sample -- IBM documents `WMQ_CLIENT_RECONNECT_TIMEOUT` in seconds [unverified] |

> [!WARNING]
> IBM MQ uses **IBM cipher spec names** by default, but the connector's JVM uses JCE names. You **must** set the JVM property `-Dcom.ibm.mq.cfg.useIBMCipherMappings=false` to use standard JCE cipher names (like `TLS_RSA_WITH_AES_256_CBC_SHA256`). See [Section 13](#13-jvm-system-properties).

**Example (Manual):**

```yaml
ibm:
  mq:
    queue-manager: QM1
    channel: DEV.APP.SVRCONN
    conn-name: ibmmq-host.example.com(1414)
    user: ${IBMMQ_USER}
    password: ${IBMMQ_PASSWORD}
    ssl-bundle: ibmmq-bundle              # References Section 10
    additional-properties:
      WMQ_SSL_CIPHER_SUITE: TLS_RSA_WITH_AES_256_CBC_SHA256
      WMQ_SSL_PEER_NAME: "CN=ibmmq-host.example.com, O=MyOrg, C=US"
```

### JNDI Configuration (Alternative to Manual)

Instead of specifying connection properties directly, you can use JNDI to look up connection factories.

**Prefix:** `jms-binder.jndi.*`
(Under `spring.cloud.stream.binders.<name>.environment.jms-binder.jndi.*` in multi-binder mode)

| Key | Type | Description |
|---|---|---|
| `context.<property>` | String | Standard JNDI context properties (e.g. `java.naming.factory.initial`, `java.naming.provider.url`) |
| `connection-factory.name` | String | JNDI name of the connection factory to look up |
| `connection-factory.user` | String | Username to authenticate with the QM via the looked-up factory |
| `connection-factory.password` | String | Password for the QM authentication |

`context` is required for any JNDI lookup; `connection-factory.*` only takes effect once `jms-binder.jndi.context` is configured. **[3.2.4 sample]**

> [!IMPORTANT]
> JNDI connection factories **must not** specify a `clientID`, as this prevents producer bindings from connecting.

**Example (JNDI):**

```yaml
jms-binder:
  jndi:
    context:
      java.naming.factory.initial: com.sun.jndi.fscontext.RefFSContextFactory
      java.naming.provider.url: file:/path/to/bindings/file
    connection-factory:
      name: myConnectionFactory
      user: app
      password: passw0rd
```

---

## 3. Spring Cloud Stream — Binders

**Prefix:** `spring.cloud.stream.binders.*`

Binders define connections to external systems. Each binder has a unique name.

```yaml
spring:
  cloud:
    stream:
      binders:
        <binder-name>:
          type: (solace | jms | undefined)
          environment:
            # ... connection properties go here
```

| Key | Type | Values | Description |
|---|---|---|---|
| `<name>.type` | String | `solace`, `jms`, `undefined` | Type of binder. `undefined` is required for internal use |
| `<name>.environment.*` | Map | _(varies)_ | Binder-specific configuration. All properties from [Section 1](#1-solace-event-broker-connection) (for `solace`) or [Section 2](#2-ibm-mq-connection) (for `jms`) go here |

**Solace binder-level options** (set under `spring.cloud.stream.solace.binder.*`):

> [!NOTE]
> **🟡 Unverified.** The `session-initialization-strategy` row below could not be independently confirmed in public Solace docs or search. The key name, values, and default are plausible but may not exist or may differ in connector `2.13.0`. Confirm via the bundled JAR's `spring-configuration-metadata.json` before relying on it.

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `session-initialization-strategy` 🟡 [unverified] | String | `eager` / `lazy` | _(unknown)_ | When to create the Solace session. `eager` = immediately on startup. `lazy` = on first binding activation |

> [!NOTE]
> Whenever you declare `binders`, include the `undefined` binder:
> ```yaml
> undefined:
>   type: undefined
> ```

---

## 4. Spring Cloud Stream — Bindings (Workflows)

**Prefix:** `spring.cloud.stream.bindings.*`

Bindings define the **data flow paths** between source and target systems. Each workflow is defined by a pair of `input-<N>` and `output-<N>` bindings.

| Key | Type | Description |
|---|---|---|
| `input-<N>.destination` | String | Source destination name (queue name, topic string, table name, etc.) |
| `input-<N>.binder` | String | Name of the binder to use for the source (must match a name in `binders`) |
| `output-<N>.destination` | String | Target destination name |
| `output-<N>.binder` | String | Name of the binder to use for the target |

- `<N>` is a **workflow ID** from `0` to `19` (maximum 20 workflows)
- The connector **does not** auto-provision queues. They must exist on the broker before starting
- In single-binder mode `binder` is the binder type name: `solace` or `jms`. **[3.2.4 sample]**
- A workflow's dead-message-queue target is an extra binding declared here (the sample names it `dmq-output-1`) and referenced from `solace.connector.workflows.<N>.dead-message-queue.binding` -- see [Section 8](#8-solace-connector--workflow-configuration). **[3.2.4 sample]**

**Stream-level option** (prefix `spring.cloud.stream.*`):

| Key | Type | Sample value | Description |
|---|---|---|---|
| `binding-retry-interval` **[3.2.4 sample]** | int (seconds) | `30` | Interval between retries of binding creation. `0` treats the failure as fatal and prevents the connector from starting |

**Example:**

```yaml
spring:
  cloud:
    stream:
      bindings:
        # Workflow 0: IBM MQ → Solace
        input-0:
          destination: MQ.SOURCE.QUEUE
          binder: jms1
        output-0:
          destination: solace/events/from-mq
          binder: solace1

        # Workflow 1: Solace → IBM MQ
        input-1:
          destination: solace/queue/to-mq
          binder: solace1
        output-1:
          destination: MQ.TARGET.QUEUE
          binder: jms1
```

---

## 5. JMS Binder Options

**Prefix:** `jms-binder.*`
(Under `spring.cloud.stream.binders.<name>.environment.jms-binder.*` in multi-binder mode)

These are binder-level settings that apply to the entire IBM MQ JMS connection.

| Key | Type | Default | Description |
|---|---|---|---|
| `health-check.interval` | long | `10000` | Interval (ms) between reconnection attempts while health status is `RECONNECTING` |
| `health-check.reconnect-attempts-until-down` | long | `10` | Number of unsuccessful reconnect attempts before the binder transitions from `RECONNECTING` to `DOWN`. `0` = unlimited (never transitions to `DOWN`) |

(`healthcheck.reconnectattempts-until-down` is an equivalent relaxed-binding spelling of the same property.)

**Example:**

```yaml
jms-binder:
  health-check:
    interval: 15000
    reconnect-attempts-until-down: 20
```

---

## 6. JMS Binding-Level Options (Consumer & Producer)

### Consumer Options

**Prefix:** `spring.cloud.stream.jms.bindings.<bindingName>.consumer.*`
**Default prefix (applies to all JMS consumers):** `spring.cloud.stream.jms.default.consumer.*`

> [!NOTE]
> **🟡 Defaults below are unverified against 2.13.0.** The [IBM MQ JMS Destination Types](https://docs.solace.com/Micro-Integrations/Self-Managed/IBM-MQ/IBMMQ-JMS-Destination-Types.htm) page documents `destination-type` but does not publish concrete defaults for `batch-max-size`, `transacted`, or the `durable-subscription-name` auto-create behavior. Confirm via `spring-configuration-metadata.json` from the bundled JAR. The 3.2.4 vendor sample lists `batch-max-size: 255` and `transacted: false` as commented-out consumer values.

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `batch-max-size` | int | `>= 1` | _(unknown)_; sample `255` **[3.2.4 sample]** | Max messages per batch. Set to `1` to disable batching. If any message in a batch fails, **all messages in the batch are rejected** |
| `transacted` | boolean | `true` / `false` | _(unknown)_; sample `false` **[3.2.4 sample]** | Receive messages within a local JMS transaction. Set to `false` to improve performance, especially when `batch-max-size=1` |
| `destination-type` | String | `queue` / `topic` / `unknown` | `unknown` | Type of JMS destination. `queue` = physical queue (no JNDI lookup). `topic` = physical topic (requires `durable-subscription-name`). `unknown` = JNDI name lookup |
| `durable-subscription-name` 🟡 [auto-create unverified] | String | any | _(none)_ | Name of a shared durable subscription. **Required** when `destination-type` is `topic`. The subscription is auto-created if it doesn't exist |

**Standard Spring Cloud Stream consumer prefix:** `spring.cloud.stream.bindings.<bindingName>.consumer.*`

| Key | Type | Default | Description |
|---|---|---|---|
| `concurrency` | int | `1` | Number of concurrent consumers to create |

> [!TIP]
> For non-durable topic subscriptions (messages received only while connected), set `destination-type: topic` and do **not** provide a `durable-subscription-name`.

**Example:**

```yaml
spring:
  cloud:
    stream:
      jms:
        bindings:
          input-0:
            consumer:
              destination-type: queue
              batch-max-size: 100
              transacted: false
          input-4:
            consumer:
              destination-type: topic
              # Omit durable-subscription-name for non-durable
      bindings:
        input-0:
          consumer:
            concurrency: 3
```

### Producer Options

**Prefix:** `spring.cloud.stream.jms.bindings.<bindingName>.producer.*`
**Default prefix (applies to all JMS producers):** `spring.cloud.stream.jms.default.producer.*`

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `destination-type` | String | `queue` / `topic` / `unknown` | `unknown` | Type of JMS destination for publishing. `queue` = physical queue. `topic` = physical topic. `unknown` = JNDI lookup |
| `transacted` | boolean | `true` / `false` | `true` | Publish messages within a JMS local transaction. Provides duplicate protection on producer failures |

**Example:**

```yaml
spring:
  cloud:
    stream:
      jms:
        bindings:
          output-0:
            producer:
              destination-type: queue
              transacted: true
```

**Defaults for all JMS bindings** (from the vendor sample **[3.2.4 sample]**):

```yaml
spring:
  cloud:
    stream:
      jms:
        default:
          consumer:
            destination-type: queue    # queue | topic | unknown
          producer:
            destination-type: topic    # queue | topic | unknown
```

---

## 7. Solace Binding-Level Options (Consumer & Producer)

These properties configure the **Solace binder** side of a binding. Use them when you need the Solace binder to send to a **queue** instead of a topic, or to control queue provisioning.

> [!IMPORTANT]
> **Micro-Integration framework overrides.** The Solace MI framework overrides several Solace binder defaults so that queues must be pre-provisioned on the broker. The table below shows the **MI-effective defaults**, not the raw binder defaults:
>
> | Property | Stock binder default | MI default |
> |---|---|---|
> | `provision-durable-queue` (consumer & producer) | `true` | `false` |
> | `provision-error-queue` (consumer) | `true` | `false` |
> | `add-destination-as-subscription-to-queue` (consumer) | `true` | `false` |

### Producer Options

**Prefix:** `spring.cloud.stream.solace.bindings.<bindingName>.producer.*`

> [!NOTE]
> **⚠ Partially verified.** Entries marked **🟡 [unverified]** were sourced from the `master` branch of [solace-spring-cloud](https://github.com/SolaceProducts/solace-spring-cloud) and may not match exactly what's shipped in connector `2.13.0`. The deprecation notes (removal in `6.0.0`) come from the same source — confirm against the bundled JAR's `@Deprecated` annotations before relying on them. See [Verification Checklist](#verification-checklist).

| Key | Type | Default | Description |
|---|---|---|---|
| `destination-type` | String (`topic`/`queue`) | `topic` | Type of Solace destination. `topic` = publish to a topic. `queue` = send directly to a queue matching the `destination` name |
| `provision-durable-queue` | boolean | `false` (MI override) | Auto-provision the queue when `destination-type` is `queue`. MI framework defaults this to `false` — pre-provision on the broker, or explicitly set `true` |
| `add-destination-as-subscription-to-queue` | boolean | `true` | Add the destination as a subscription to the provisioned queue |
| `queue-name-expression` | SpEL String | `"'scst/...'..."` | SpEL expression for generating the producer queue name. Only applies when `destination-type: queue` |
| `queue-name-expressions-for-required-groups` 🟡 [unverified] | Map<String,String> | _(unknown)_ | Per-group SpEL expressions that override `queue-name-expression` for specific required groups |
| `queue-access-type` | int | `0` | Access type for provisioned queues: `0` = non-exclusive, `1` = exclusive |
| `queue-permission` | int | `2` | Permissions for provisioned queues. See [PERMISSION_ constants](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html) |
| `queue-discard-behaviour` | String | `null` | Whether to notify sender if message fails to enqueue. `null` = use broker default |
| `queue-max-msg-redelivery` | int | `null` | Max redelivery count for the queue. `0` = retry forever |
| `queue-max-msg-size` | long | `null` | Maximum message size for the provisioned queue |
| `queue-quota` | long | `null` | Message spool quota (MB) for the provisioned queue |
| `queue-respect-msg-ttl` | boolean | `null` | Whether the provisioned queue respects Message TTL |
| `queue-additional-subscriptions` | Map<String,String[]> | `{}` | Map of consumer groups to additional topic subscriptions applied on each group's queue |
| `header-exclusion` | List\<String\> | `[]` | Headers to exclude from published messages |
| `header-type-compatibility` 🟡 [unverified] | String | _(unknown)_ | **Deprecated — scheduled for removal in 6.0.0.** Header serialization mode: `native_only` (throw on unsupported types) or `serialize_and_encode_non_native_types` |
| `non-serializable-header-convert-to-string` 🟡 [unverified] | boolean | _(unknown)_ | **Deprecated — scheduled for removal in 6.0.0.** Convert non-serializable headers to strings instead of throwing an error |
| `payload-type-compatibility` 🟡 [unverified] | String | _(unknown)_ | **Deprecated — scheduled for removal in 6.0.0.** Payload serialization mode: `native_only` or `serialize_non_native_types` |
| `transacted` | boolean | `false` | Deliver messages using local transactions |
| `header-name-mapping` | Map<String,String> | `{}` | Map Spring header names → Solace user property names. Use to avoid clobbering reserved Spring headers like `id`, `timestamp`, `contentType`, etc. |

> [!IMPORTANT]
> By default, the Solace binder publishes to a **topic**. The `destination` in your binding is treated as a topic name. To send directly to a Solace **queue**, you **must** set `destination-type: queue`.

> [!TIP]
> When `destination-type` is `queue`, the `destination` value is used as the **exact queue name** — no naming prefix or generation logic is applied. This is different from consumer bindings where `queueNameExpression` controls the generated name.

**Example — Sending to a Solace queue:**

```yaml
spring:
  cloud:
    stream:
      bindings:
        output-4:
          destination: MY.TARGET.QUEUE    # Queue name on the Solace broker
          binder: solace1
      solace:
        bindings:
          output-4:
            producer:
              destination-type: queue          # Send directly to the queue
              provision-durable-queue: true     # Auto-create if it doesn't exist
```

### Consumer Options

**Prefix:** `spring.cloud.stream.solace.bindings.<bindingName>.consumer.*`

> [!WARNING]
> **⚠ Unverified against connector 2.13.0.** This entire subsection was derived from [solace-spring-cloud `master`](https://github.com/SolaceProducts/solace-spring-cloud) and has **not** been confirmed against the JAR actually bundled in the `2.13.0` Docker image. Expect some drift on:
> - Exact **kebab-case key names** Spring's relaxed binding will accept (e.g. `batch-max-size` vs `batchMaxSize`)
> - **Defaults** that may differ between the `master` snapshot and the version pinned by connector `2.13.0`
> - **Applicability** to MI workflows — e.g. `polled-consumer-wait-time-in-millis` applies only to polled consumers, which MI workflows do not use
> - Whether **error-queue properties** are honored by the MI framework at all (MI may not expose binder-level error-queue support)
>
> Before relying on this table, confirm each row against the bundled JAR's `spring-configuration-metadata.json` or a running instance. See [Verification Checklist](#verification-checklist).

| Key | Type | Default | Description |
|---|---|---|---|
| `endpoint-type` 🟡 [unverified] | String (`queue`/`topic`) | _(unknown)_ | Type of Solace endpoint the consumer binds to |
| `queue-name-expression` 🟡 [unverified] | SpEL String | _(unknown)_ | SpEL expression for generating the consumer queue name |
| `queue-additional-subscriptions` 🟡 [unverified] | String[] | _(unknown)_ | Extra topic subscriptions applied to the consumer queue |
| `provision-durable-queue` | boolean | `false` (MI override) | Auto-provision the consumer queue. MI framework defaults this to `false` — pre-provision on the broker |
| `add-destination-as-subscription-to-queue` | boolean | `false` (MI override) | Add the binding's `destination` as a subscription on the queue. MI framework defaults this to `false` |
| `queue-access-type` 🟡 [unverified] | int | _(unknown)_ | `0` = non-exclusive, `1` = exclusive |
| `selector` 🟡 [unverified] | String | _(unknown)_ | JMS-style message selector expression to filter received messages |
| `batch-max-size` 🟡 [unverified] | int | _(unknown)_ | Max messages per batch when consuming in batch mode. `1` disables batching |
| `batch-timeout` 🟡 [unverified] | int (ms) | _(unknown)_ | Max time to wait for a batch to fill before delivery |
| `batch-wait-strategy` 🟡 [unverified] | String | _(unknown)_ | How the binder waits for a batch: `RESPECT_TIMEOUT` or `IMMEDIATE` |
| `polled-consumer-wait-time-in-millis` 🟡 [unverified] | int | _(unknown)_ | Poll wait time (ms) for polled consumers — **likely not applicable to MI workflows** |
| `header-exclusions` 🟡 [unverified] | List\<String\> | _(unknown)_ | Headers to strip from incoming messages before delivery |
| `header-name-mapping` 🟡 [unverified] | Map<String,String> | _(unknown)_ | Map Solace user property names → Spring header names |

**Error queue options** 🟡 [unverified — entire group] (consumer-side, applied when `auto-bind-error-queue: true`):

| Key | Type | Default | Description |
|---|---|---|---|
| `auto-bind-error-queue` | boolean | _(unknown)_ | Bind a companion error queue for failed/rejected messages |
| `provision-error-queue` | boolean | `false` (MI override) | Auto-provision the error queue. MI framework defaults this to `false` |
| `error-queue-name-expression` | SpEL String | _(unknown)_ | SpEL expression for generating the error queue name |
| `error-queue-max-delivery-attempts` | long | _(unknown)_ | Number of delivery attempts before a message is routed to the error queue |
| `error-queue-access-type` | int | _(unknown)_ | Access type for the provisioned error queue |
| `error-queue-permission` | int | _(unknown)_ | Permissions for the provisioned error queue |
| `error-queue-discard-behaviour` | Integer | _(unknown)_ | Discard behavior for the error queue |
| `error-queue-max-msg-redelivery` | Integer | _(unknown)_ | Max redelivery count for the error queue |
| `error-queue-max-msg-size` | Integer | _(unknown)_ | Maximum message size for the error queue |
| `error-queue-quota` | Integer | _(unknown)_ | Message spool quota (MB) for the error queue |
| `error-queue-respects-msg-ttl` | Boolean | _(unknown)_ | Whether the error queue respects Message TTL |
| `error-msg-dmq-eligible` | Boolean | _(unknown)_ | Whether messages routed to the error queue are DMQ-eligible |
| `error-msg-ttl` | Long | _(unknown)_ | TTL (ms) applied to messages routed to the error queue |

---

## 8. Solace Connector — Workflow Configuration

**Per-workflow prefix:** `solace.connector.workflows.<N>.*`
**Default prefix (applies to all workflows):** `solace.connector.default.workflow.*`

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `enabled` | boolean | `true` / `false` | `false` | Enable or disable this workflow |
| `transform.enabled` **[3.2.4 sample]** | boolean | `true` / `false` | _(unknown)_; sample `true` | Enable message transformation. The sample sets it under `default.workflow`. Setting `false` is deprecated |
| `dead-message-queue.enabled` **[3.2.4 sample]** | boolean | `true` / `false` | _(unknown)_; sample `false` | Republish failed messages to a dead message queue |
| `dead-message-queue.binding` **[3.2.4 sample]** | String | binding name | _(unknown)_; sample `dmq-output-1` | Binding failed messages are sent to. Must be defined in `spring.cloud.stream.bindings` |
| `retry.enabled` **[3.2.4 sample]** | boolean | `true` / `false` | _(unknown)_; sample `false` | Retry message publishing |
| `retry.max-attempts` **[3.2.4 sample]** | int | | _(unknown)_; sample `4` | Maximum number of retry attempts |
| `retry.back-off-initial-interval` **[3.2.4 sample]** | long | ms | _(unknown)_; sample `1000` | Initial back-off interval between attempts |
| `retry.back-off-max-interval` **[3.2.4 sample]** | long | ms | _(unknown)_; sample `30000` | Maximum back-off interval between attempts |
| `retry.back-off-multiplier` **[3.2.4 sample]** | double | | _(unknown)_; sample `1.0` | Multiplier applied to the back-off interval between attempts |
| `transform.source-payload.content-type` | String | See below | `application/vnd.solace.micro-integration.unspecified` | How to interpret the source message payload |
| `transform.target-payload.content-type` | String | See below | `application/vnd.solace.micro-integration.unspecified` | How to format the target message payload |
| `transform.expressions[<index>].transform` | String | expression | _(none)_ | Ordered list of transform expressions to apply to messages. See [Mapping Message Headers and Payloads](https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm) |
| `acknowledgment.publish-async` | boolean | `true` / `false` | `false` | Process publisher acknowledgments asynchronously. Both consumer and producer bindings must support this mode |
| `acknowledgment.back-pressure-threshold` | int | `-1` or `>= 1` | `-1` | Max outstanding unacknowledged messages. `-1` = disabled. Consumption pauses when threshold is reached |
| `acknowledgment.publish-timeout` | int | `>= 1` | `600000` | Max time (ms) to wait for async publisher acks. `-1` = wait indefinitely |

**Content type values:**

| Value | Description |
|---|---|
| `application/vnd.solace.micro-integration.unspecified` | Pass-through, no interpretation |
| `application/json` | Interpret payload as JSON (enables JSON-based transforms) |
| `application/xml` | Interpret payload as XML (enables XML-based transforms, including attribute and element-text access) |

### Transform Expression Syntax

> [!WARNING]
> **⚠ Partially verified.** The overall shape (context variables, accessor patterns, function names) is taken from [Mapping Message Headers and Payloads](https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm), but:
> - **Function signatures** (`#splitString`, `#convertStringToNumber`) -- parameter names and ordering below are an interpretation; confirm against the official docs or a test workflow before relying on them. `#joinString(delimiter, ...values)` matches its usage in the 3.2.4 vendor sample.
> - The **composed example expressions** below were not executed end-to-end.
> - `application/xml` is documented but its exact capabilities (schema support, namespaces) are not covered here.
>
> Treat this section as a quick-start sketch. Validate any expression you actually ship by running it in a test workflow and watching the `/actuator/health` workflow indicator.

Transform expressions are evaluated in a SpEL-like engine with the following context variables:

| Variable | Access | Description |
|---|---|---|
| `source['headers']` | read-only | Headers of the incoming message |
| `source['payload']` | read-only | Payload of the incoming message (structured per `source-payload.content-type`) |
| `target['headers']` | write-only | Headers of the outgoing message |
| `target['payload']` | write-only | Payload of the outgoing message |
| `var` | read/write | Intermediate scratch storage shared across expressions in the same workflow |

**Accessor patterns:**

| Pattern | Example |
|---|---|
| Nested element | `source['payload']['book']['title']` |
| Indexed array | `source['payload']['orderItem'][2]['color']` |
| XML attribute | `source['payload']['item']['@id']` |
| XML element text (when the element also has attributes) | `source['payload']['item']['#text']` |

**Built-in functions** (called with `#functionName(...)`):

| Function | Purpose |
|---|---|
| `#splitString(delimiter, value)` | Split a string into an array by delimiter |
| `#joinString(delimiter, ...values)` | Join values into a single string with a delimiter |
| `#convertStringToNumber(value)` | Convert a string to a numeric value |

**Expression examples:**

```
# Copy a single header from source to target
target['headers']['my-header'] = source['headers']['my-header']

# Set a static payload value
target['payload']['city'] = 'Toronto'

# Copy payload, then modify a field
target['payload'] = source['payload']
target['payload']['office'] = 'HQ'

# Build a routing header from multiple payload fields
target['headers']['routing'] = #joinString('/', source['payload']['airline'], source['payload']['destination'])
```

> [!IMPORTANT]
> **Key behaviors:**
> - Headers do **not** propagate from source to target unless an explicit expression copies them.
> - If no `target['payload']` expression is present, the source payload is auto-copied to the target.
> - Element ordering is **not preserved** when applying payload transformations to XML payloads.

> [!NOTE]
> **Legacy transform keys.** The older sample in this repo (`config/sample-application.yml`) uses `transform-headers.expressions` (map of header name -> SpEL) and `transform-payloads.expressions` (single-item list) with a different expression syntax (`headers.id`, `payload`). The 3.2.4 sample replaces these with `transform.*` and marks `transform.enabled: false` as deprecated. Whether `false` re-enables the legacy keys is [unverified].

**Example:**

```yaml
solace:
  connector:
    workflows:
      0:
        enabled: true
        transform:
          source-payload:
            content-type: application/json
          target-payload:
            content-type: application/json
          expressions:
            - transform: "target['headers']['route'] = #joinString('/', source['headers']['region'], source['headers']['status'])"
        acknowledgment:
          publish-async: true
          back-pressure-threshold: 1000
          publish-timeout: 30000
      1:
        enabled: true
        dead-message-queue:
          enabled: true
          binding: dmq-output-1
        retry:
          enabled: true
          max-attempts: 4
          back-off-initial-interval: 1000
          back-off-max-interval: 30000
          back-off-multiplier: 1.0
    default:
      workflow:
        transform:
          enabled: true
        acknowledgment:
          publish-async: false
```

`dmq-output-1` must also exist under `spring.cloud.stream.bindings` with its own `destination` and `binder` (binding shape inferred from the sample comment). [unverified]

---

## 9. Solace Connector — Security

**Prefix:** `solace.connector.security.*`

| Key | Type | Default | Description |
|---|---|---|---|
| `enabled` | boolean | `true` | Enable HTTP Basic auth on management endpoints. Set to `false` to allow unauthenticated access |
| `users[<index>].name` | String | _(none)_ | Username for management endpoint access |
| `users[<index>].password` | String | _(none)_ | Password for the user |
| `users[<index>].roles` | List\<String\> | `[]` (read-only) | Roles: omit for read-only (GET only), add `admin` for read/write (GET + POST) |

With security enabled, at least one user must be defined to reach the endpoints. `admin` is the only role value. **[3.2.4 sample]**

> [!IMPORTANT]
> `solace.connector.security.users` is a **list**. When defined in multiple sources (YAML files, env vars), the entire list is **replaced**, not merged. Define all users in one place.

**Example (YAML):**

```yaml
solace:
  connector:
    security:
      enabled: true
      users:
        - name: healthcheck
          password: ${HEALTHCHECK_PASSWORD}
        - name: admin
          password: ${ADMIN_PASSWORD}
          roles:
            - admin
```

**Example (Environment Variables):**

```bash
SOLACE_CONNECTOR_SECURITY_USERS_0_NAME=healthcheck
SOLACE_CONNECTOR_SECURITY_USERS_0_PASSWORD=secret
SOLACE_CONNECTOR_SECURITY_USERS_1_NAME=admin
SOLACE_CONNECTOR_SECURITY_USERS_1_PASSWORD=admin-secret
SOLACE_CONNECTOR_SECURITY_USERS_1_ROLES_0=admin
```

---

## 10. Solace Connector — Management & Leader Election

**Prefix:** `solace.connector.management.*`

### Leader Election Mode

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `leader-election.mode` | enum | `standalone` / `active_active` / `active_standby` | `standalone` | Redundancy mode |

| Mode | Behavior |
|---|---|
| `standalone` | Single instance, no leader election |
| `active_active` | All instances in the cluster are active simultaneously |
| `active_standby` | One leader is active; others are standby. Requires a management session and queue |

### Active-Standby Configuration

Required when `leader-election.mode` is `active_standby`:

| Key | Type | Default | Description |
|---|---|---|---|
| `queue` | String | _(none)_ | Management queue name (must be **exclusive** access type) |
| `session.host` | String | _(none)_ | Solace management broker host |
| `session.msg-vpn` | String | _(none)_ | Management VPN name |
| `session.client-username` | String | _(none)_ | Management session username |
| `session.client-password` | String | _(none)_ | Management session password |
| `session.*` | _(any)_ | | Same interface as `solace.java.*` — all properties from [Section 1](#1-solace-event-broker-connection) are available |

### Failover Configuration

| Key | Type | Default | Description |
|---|---|---|---|
| `leader-election.fail-over.max-attempts` | int | `3` | Max retry attempts during failover |
| `leader-election.fail-over.back-off-initial-interval` | long | `1000` | Initial retry interval (ms) |
| `leader-election.fail-over.back-off-max-interval` | long | `10000` | Max retry interval (ms) |
| `leader-election.fail-over.back-off-multiplier` | double | `2.0` | Multiplier applied to retry interval between attempts |

**Example:**

```yaml
solace:
  connector:
    management:
      leader-election:
        mode: active_standby
        fail-over:
          max-attempts: 5
          back-off-initial-interval: 2000
      queue: connector-mgmt-queue
      session:
        host: tcps://mgmt-broker.example.com:55443
        msg-vpn: management-vpn
        client-username: mgmt-user
        client-password: ${MGMT_PASSWORD}
```

---

## 11. Spring SSL Bundles

**Prefix:** `spring.ssl.bundle.jks.*`

SSL Bundles define trust stores (and optionally key stores) that can be referenced by IBM MQ binders via the `ssl-bundle` property.

| Key | Type | Description |
|---|---|---|
| `<bundle-name>.truststore.location` | String | Absolute path to the JKS trust store file |
| `<bundle-name>.truststore.password` | String | Password for the trust store |
| `<bundle-name>.truststore.type` | String | Trust store type: `JKS`, `PKCS12` |
| `<bundle-name>.keystore.location` | String | Path to the client key store (for mTLS) |
| `<bundle-name>.keystore.password` | String | Password for the key store |
| `<bundle-name>.keystore.type` | String | Key store type: `JKS`, `PKCS12` |

**Example:**

```yaml
spring:
  ssl:
    bundle:
      jks:
        ibmmq1-bundle:
          truststore:
            location: /app/external/classpath/truststores/ibmmq1-truststore.jks
            password: ${IBMMQ1_TRUSTSTORE_PASSWORD}
            type: JKS
```

Then reference in the IBM MQ binder config:

```yaml
ibm:
  mq:
    ssl-bundle: ibmmq1-bundle
```

> [!NOTE]
> SSL Bundles are a **Spring Boot 3.1+** feature. Solace connectors version 2.3.0+ support this.

---

## 12. Spring Actuator / Management Endpoint

**Prefix:** `management.*`

The connector's HTTP server -- which also serves `/actuator/*` -- listens on root-level `server.port` (sample value `8090`). **[3.2.4 sample]** Set `management.server.port` only to move the actuator endpoints to a separate port (standard Spring Boot).

| Key | Type | Default | Description |
|---|---|---|---|
| `endpoints.web.exposure.include` | String | `health` | Comma-separated list of actuator endpoints to expose. Common: `health,info,metrics,leaderelection`. Vendor sample list: `health,metrics,loggers,logfile,channels,env,workflows,leaderelection,bindings,info` |
| `endpoint.health.show-details` | String | `never` | Show health details: `never`, `when-authorized`, `always` |
| `endpoint.health.show-components` **[3.2.4 sample]** | String | _(unknown)_; sample `never` | Show per-component health: `never`, `when-authorized`, `always` |
| `endpoint.env.show-values` **[3.2.4 sample]** | String | _(unknown)_; sample `WHEN_AUTHORIZED` | Required for Connector-Manager integration. Must be `ALWAYS` when `solace.connector.security.enabled` is `false` |
| `simple.metrics.export.enabled` **[3.2.4 sample]** | boolean | _(unknown)_; sample sets `true` | Enable the in-memory `simple` metrics registry |
| `<system>.metrics.export.enabled` **[3.2.4 sample]** | boolean | _(unknown)_; sample `false` | Enable export to a named monitoring system. See [Spring Boot metrics](https://docs.spring.io/spring-boot/docs/current/reference/html/actuator.html#actuator.metrics) |
| `defaults.metrics.export.enabled` **[3.2.4 sample]** | boolean | _(unknown)_; sample `false` | Default for every metrics exporter not set explicitly |
| `info.build.enabled` | boolean | `true` | Include build info in the `/actuator/info` endpoint |

**Available actuator endpoints:**

| Endpoint | Path | Description |
|---|---|---|
| `health` | `/actuator/health` | Application health status |
| `info` | `/actuator/info` | Build version and metadata |
| `metrics` | `/actuator/metrics` | Micrometer metrics |
| `leaderelection` | `/actuator/leaderelection` | Leader election status (custom Solace endpoint) |
| `workflows` | `/actuator/workflows` | List, inspect, and control workflow state — start / stop / pause / resume (custom Solace endpoint) |
| `loggers` | `/actuator/loggers` | View and change log levels at runtime (Spring Boot) **[3.2.4 sample]** |
| `logfile` | `/actuator/logfile` | Returns the log file; needs `logging.file.name` (Spring Boot) **[3.2.4 sample]** |
| `env` | `/actuator/env` | Resolved configuration; masking controlled by `management.endpoint.env.show-values` **[3.2.4 sample]** |
| `bindings` | `/actuator/bindings` | Spring Cloud Stream binding states **[3.2.4 sample]** |
| `channels` | `/actuator/channels` | Spring Cloud Stream message channels **[3.2.4 sample]** |

### Solace Binder Health Statuses

The Solace binder reports the following health statuses at `/actuator/health`:

| Status | HTTP Code | Meaning |
|---|---|---|
| `UP` | 200 | Binder is connected and functioning normally |
| `RECONNECTING` | 200 | Binder is actively trying to reconnect to the broker. Custom status — returns 200 by default |
| `DOWN` | 503 | Binder has exhausted reconnection attempts. User intervention is likely required |

| Key | Type | Default | Description |
|---|---|---|---|
| `management.health.binders.enabled` | boolean | `true` | Enable or disable binder health reporting in the health endpoint |

> [!TIP]
> To expose detailed health status (not just `UP`/`DOWN`), set `management.endpoint.health.show-details: always` and include `health` in `endpoints.web.exposure.include`.

### Solace Binder Metrics

When the `metrics` actuator endpoint is enabled, the Solace binder exposes these metrics (requires Micrometer on classpath):

> [!NOTE]
> **🟡 Metric names unverified.** These metric identifiers have not been confirmed against a running `2.13.0` instance. Capture `curl -s http://localhost:8090/actuator/metrics | jq` to get the authoritative list, then look up each metric with `curl -s http://localhost:8090/actuator/metrics/<metric.name>` for its tags and type.

| Metric | Type | Tags | Description |
|---|---|---|---|
| `solace.message.size.payload` 🟡 | DistributionSummary (bytes) | `name=<bindingName>` | Payload size of messages received (consumer) or published (producer) |
| `solace.message.size.total` 🟡 | DistributionSummary (bytes) | `name=<bindingName>` | Total message size of messages received or published |

**Example:**

```yaml
server:
  port: 8090
management:
  simple:
    metrics:
      export:
        enabled: true
  endpoints:
    web:
      exposure:
        include: health,info,metrics,leaderelection,workflows
  endpoint:
    health:
      show-details: always
      show-components: always
```

### Sample Responses

**`/actuator/leaderelection`** — response varies by leader-election mode:

Standalone:
```json
{ "mode": { "type": "standalone", "state": "active" } }
```

Active-Active:
```json
{ "mode": { "type": "active_active", "state": "active" } }
```

Active-Standby (active instance) — the `source` object only appears when `type` is `active_standby`:
```json
{
  "mode": {
    "type": "active_standby",
    "state": "active",
    "source": {
      "queue": "management-queue-1",
      "host": "solace-broker.example.com",
      "msgVpn": "default"
    }
  }
}
```

Active-Standby (standby instance) — same shape, with `"state": "standby"`.

**`/actuator/info`** — by default reports only build metadata:
```json
{
  "build": {
    "version": "<connector version>",
    "artifact": "<connector artifact>",
    "name": "<connector name>",
    "time": "<connector build time>",
    "group": "<connector group>",
    "description": "<connector description>",
    "support": "<support information>"
  }
}
```

**`/actuator/health`** — with `show-components: always` and `show-details: always`, the workflow health indicator is included in the payload with this shape:
```json
{
  "status": "(UP | DOWN)",
  "components": {
    "<workflow-id>": {
      "status": "(UP | DOWN)",
      "details": {
        "error": "<error message>"
      }
    }
  }
}
```

> [!NOTE]
> **🟡 Partially verified.** The workflow-component template above is from the [Self-Managed Micro-Integration Health](https://docs.solace.com/Micro-Integrations/Self-Managed/Connector-Health.htm) page. How binder components (Solace / JMS) nest alongside workflows in the same payload — and a concrete `DOWN`/`RECONNECTING` example — are **not** published in the docs. Capture a real payload with `curl` before relying on the exact JSON structure.

Binder components (Solace / JMS) report their status alongside workflows. Possible binder statuses: `UP`, `RECONNECTING` (transient — still returns HTTP 200), `DOWN` (returns HTTP 503), or `UNKNOWN` for third-party binders.

**`/actuator/metrics`** — follows the standard Spring Boot Actuator format. Solace-specific metrics exposed: `solace.message.size.payload` and `solace.message.size.total` (both `DistributionSummary`, tagged `name=<bindingName>`).

**`/actuator/workflows`** — custom Solace endpoint for listing and controlling workflows. Must be included in `management.endpoints.web.exposure.include`.

| Operation | Method | Path | Description |
|---|---|---|---|
| List all workflows | `GET` | `/actuator/workflows` | Returns an array of workflow objects (same shape as the single-workflow response below) |
| Get workflow status | `GET` | `/actuator/workflows/{workflowId}` | Returns the status of a single workflow |
| Change workflow state | `POST` | `/actuator/workflows/{workflowId}` | Starts, stops, pauses, or resumes a workflow. Empty response body on success |

Single-workflow response:
```json
{
  "id": "<workflowId>",
  "enabled": true,
  "state": "running",
  "inputBindings": ["<input-binding>"],
  "outputBindings": ["<output-binding>"]
}
```

POST request payload for state changes:
```json
{ "state": "STARTED | STOPPED | PAUSED | RESUMED" }
```

Aggregate `state` values returned in responses:

| State | Meaning |
|---|---|
| `running` | All bindings report `state="running"` |
| `stopped` | All bindings report `state="stopped"` |
| `paused` | All consumer bindings and all pausable producer bindings report `state="paused"` |
| `unknown` | Bindings are in an inconsistent aggregate state |

> [!NOTE]
> Pause/resume is only supported for workflows whose consumer side is a Solace binding. In `active_standby` mode, state changes via this endpoint may not persist — the MI's leader-election logic drives workflow lifecycle and can override manual state changes on failover.

---

## 13. Logging

**Prefix:** `logging.*`

Spring Boot uses [Logback](https://logback.qos.ch/) by default.

| Key | Type | Description |
|---|---|---|
| `level.root` | String | Root log level: `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR`, `OFF` |
| `level.<logger>` | String | Log level for specific packages/classes |
| `file.name` **[3.2.4 sample]** | String | Base log file name, e.g. `myapp.log`. Needed by the `logfile` actuator endpoint |
| `logback.rollingpolicy.file-name-pattern` **[3.2.4 sample]** | String | Pattern for rolled-over archives. Sample: `${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz` (daily roll; `%i` resets each day) |
| `logback.rollingpolicy.max-file-size` **[3.2.4 sample]** | Size | Size at which the current log is archived and `%i` increments. Sample: `100MB` |
| `logback.rollingpolicy.max-history` **[3.2.4 sample]** | int | Rotation periods of archives to keep. Sample: `7` (7 days with a daily pattern) |
| `logback.rollingpolicy.total-size-cap` **[3.2.4 sample]** | Size | Total size cap for log archives. Sample: `1GB` |

**Common loggers for this connector:**

| Logger | What It Logs |
|---|---|
| `com.solace` | Solace connector & binder internals |
| `com.solace.connector` | Connector-specific logic (workflows, transforms) |
| `com.solace.connector.jms` **[3.2.4 sample]** | Connector logs |
| `com.solace.connector.core` **[3.2.4 sample]** | Connector framework logs |
| `com.solace.spring.cloud.stream.binder` | Solace and JMS binders |
| `com.ibm.mq` | IBM MQ client library |
| `org.springframework.cloud.stream` | Spring Cloud Stream framework |
| `org.springframework.jms` | Spring JMS |
| `org.springframework.boot.actuate` | Actuator endpoints |

**Example:**

```yaml
logging:
  level:
    root: INFO
    com.solace: DEBUG
    com.ibm.mq: WARN
    org.springframework.cloud.stream: INFO
```

**Example (file logging with rotation, from the vendor sample **[3.2.4 sample]**):**

```yaml
logging:
  level:
    root: WARN
    com.solace.connector.jms: WARN
    com.solace.connector.core: WARN
    com.solace.spring.cloud.stream.binder: WARN
  file:
    name: myapp.log
  logback:
    rollingpolicy:
      file-name-pattern: "${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz"
      max-file-size: 100MB
      max-history: 7
      total-size-cap: 1GB
```

---

## 14. JVM System Properties

Set via the `JDK_JAVA_OPTIONS` environment variable (or `JAVA_TOOL_OPTIONS`).

| Property | Value | Description |
|---|---|---|
| `-Dcom.ibm.mq.cfg.useIBMCipherMappings=false` | `false` | **Required** when using JCE cipher names (e.g. `TLS_RSA_WITH_AES_256_CBC_SHA256`) instead of IBM cipher spec names |
| `-Dcom.sun.net.ssl.checkRevocation=false` | `false` | Disable CRL/OCSP certificate revocation checking (dev only) |
| `-Djavax.net.ssl.trustStore=/path/to/truststore.jks` | path | JVM-level trust store (fallback for all SSL connections) |
| `-Djavax.net.ssl.trustStorePassword=changeit` | password | Password for the JVM-level trust store |
| `-Djavax.net.ssl.trustStoreType=JKS` | `JKS`/`PKCS12` | Trust store type |
| `-XX:ActiveProcessorCount=<N>` | int | Override detected CPU count (useful in containers) |
| `-Xmx<size>` | e.g. `2048m` | Max JVM heap size |
| `-Xms<size>` | e.g. `512m` | Initial JVM heap size |

**Example (Kubernetes env var):**

```yaml
env:
  - name: JDK_JAVA_OPTIONS
    value: >-
      -XX:ActiveProcessorCount=2
      -Xmx2048m
      -Dcom.ibm.mq.cfg.useIBMCipherMappings=false
```

---

## 15. Environment Variable Overrides

Any YAML property can be overridden via environment variables. This is the recommended approach for sensitive values.

**Conversion rules:**

```
spring.cloud.stream.binders.solace1.environment.solace.java.host
                          ↓
SPRING_CLOUD_STREAM_BINDERS_SOLACE1_ENVIRONMENT_SOLACE_JAVA_HOST
```

**Common environment variable overrides:**

| Env Variable | Overrides |
|---|---|
| `SOLACE_JAVA_HOST` | `solace.java.host` (single-binder only) |
| `SOLACE_JAVA_CLIENT_PASSWORD` | `solace.java.client-password` (single-binder only) |
| `IBM_MQ_USER` | `ibm.mq.user` (single-binder only) |
| `IBM_MQ_PASSWORD` | `ibm.mq.password` (single-binder only) |
| `SERVER_PORT` | `server.port` |
| `LOGGING_LEVEL_ROOT` | `logging.level.root` |

> [!WARNING]
> In multi-binder mode, overriding deeply nested binder properties via env vars produces very long variable names. Use `${PLACEHOLDER}` references inside YAML instead:
> ```yaml
> client-password: ${SOLACE1_PASSWORD}
> ```

---

## 16. Spring Profiles & Config Locations

### Spring Profiles

Profiles let you maintain **environment-specific** configurations (dev, staging, production) in separate files.

| File | Active When |
|---|---|
| `application.yml` | Always loaded (base config) |
| `application-dev.yml` | Profile `dev` is active |
| `application-prod.yml` | Profile `prod` is active |

Activate a profile:

```bash
# Via environment variable
SPRING_PROFILES_ACTIVE=prod

# Via command line
--spring.profiles.active=prod
```

Properties in profile-specific files **override** the base `application.yml`.

### Config File Locations

The connector searches for config files in [Spring Boot's default locations](https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.external-config.files):

1. `classpath:/` and `classpath:/config/` (inside the JAR)
2. `./` and `./config/` (current working directory)

**To add an external config directory:**

```bash
--spring.config.additional-location=file:/app/external/spring/config/
```

**To exclusively use custom locations:**

```bash
--spring.config.location=optional:classpath:/,optional:classpath:/config/,file:/app/external/spring/config/
```

> [!TIP]
> Use Spring profiles rather than sub-directories to organize config files per environment:
> - ✅ `config/application-prod.yml`
> - ✅ `config/application-dev.yml`
> - ❌ `config/prod/application.yml`
> - ❌ `config/dev/application.yml`

---

## Quick Reference — Full Minimal Example

```yaml
# ---- Spring Cloud Stream ----
spring:
  cloud:
    stream:
      binders:
        solace1:
          type: solace
          environment:
            solace:
              java:
                host: tcps://broker.example.com:55443
                msg-vpn: default
                client-username: user
                client-password: ${SOLACE_PASSWORD}
                api-properties:
                  SSL_VALIDATE_CERTIFICATE: false

        jms1:
          type: jms
          environment:
            ibm:
              mq:
                queue-manager: QM1
                channel: DEV.APP.SVRCONN
                conn-name: mq-host.example.com(1414)
                user: ${MQ_USER}
                password: ${MQ_PASSWORD}

        undefined:
          type: undefined

      bindings:
        input-0:
          destination: MQ.SOURCE.QUEUE
          binder: jms1
        output-0:
          destination: solace/events/from-mq
          binder: solace1

# ---- Connector Workflows ----
solace:
  connector:
    workflows:
      0:
        enabled: true
    security:
      users:
        - name: healthcheck
          password: ${HEALTHCHECK_PASSWORD}

# ---- HTTP / Management ----
server:
  port: 8090
management:
  endpoints:
    web:
      exposure:
        include: health,info

# ---- Logging ----
logging:
  level:
    root: INFO
```

---

## Solace Message Headers Reference

The Solace binder exposes Solace message properties as Spring message headers. These are useful when writing SpEL transform expressions in workflow configs.

**Prefix:** `solace_` (e.g. `solace_priority`)

### Solace Message Headers (`solace_*`)

| Header | Type | R/W | Description |
|---|---|---|---|
| `solace_applicationMessageId` | String | R/W | Application-specific message ID (maps to `JMSMessageID`) |
| `solace_applicationMessageType` | String | R/W | Application message type (maps to `JMSType`) |
| `solace_correlationId` | String | R/W | Correlation ID for request/reply messaging |
| `solace_deliveryCount` | Integer | R | Number of times this message has been delivered |
| `solace_destination` | Destination | R | The topic/queue this message was published to |
| `solace_discardIndication` | Boolean | R | Whether messages were discarded prior to this one |
| `solace_dmqEligible` | Boolean | R/W | Whether the message is eligible to be moved to a Dead Message Queue |
| `solace_expiration` | Long | R/W | UTC expiry time of the message (milliseconds since epoch) |
| `solace_httpContentEncoding` | String | R/W | HTTP content encoding (from HTTP client interaction) |
| `solace_httpContentType` | String | R/W | HTTP content type (from HTTP client interaction) |
| `solace_isReply` | Boolean | R/W | Whether this message is a reply |
| `solace_priority` | Integer | R/W | Message priority (0–255, or -1 if not set) |
| `solace_receiveTimestamp` | Long | R | Time the message was received (ms since epoch) |
| `solace_redelivered` | Boolean | R | Indicates if this message has been delivered before |
| `solace_replyTo` | Destination | R/W | Reply-to destination |
| `solace_senderId` | String | R/W | Sender identifier |
| `solace_senderTimestamp` | Long | R/W | Send timestamp (ms since epoch) |
| `solace_sequenceNumber` | Long | R/W | Message sequence number |
| `solace_timeToLive` | Long | R/W | Milliseconds before message is discarded or moved to DMQ |
| `solace_userData` | byte[] | R/W | Application-specific user data attached to the message |
| `solace_replicationGroupMessageId` | ReplicationGroupMessageId | R | Replication group message ID (used as replay start location) |

### Solace Binder Headers (`solace_scst_*`)

These are internal binder headers for controlling binder behavior:

| Header | Type | R/W | Description |
|---|---|---|---|
| `solace_scst_partitionKey` | String | W | Partition key for PubSub+ partitioned queues |
| `solace_scst_targetDestinationType` | String (`topic`/`queue`) | W | Override producer `destination-type` for a single message. Only applies when `scst_targetDestination` is set |
| `solace_scst_confirmCorrelation` | CorrelationData | W | Publisher confirmation correlation data. Use `.getFuture().get()` to wait for broker ack |
| `solace_scst_messageVersion` | Integer | R | Binder message version (currently `1`) |
| `solace_scst_nullPayload` | Boolean | R | Present and `true` when the PubSub+ message payload was null |

> [!NOTE]
> `R` = readable by consumer handlers, `W` = writable by producer handlers. The `scst_targetDestination` (standard Spring Cloud Stream header) can be set to redirect messages to a different destination at runtime.

---

## Verification Checklist

Rows and sections marked **🟡 [unverified]** in this document have not been confirmed against the JAR bundled inside connector `2.13.0`. Most of this content was derived from the `master` branch of [solace-spring-cloud](https://github.com/SolaceProducts/solace-spring-cloud) and the Solace docs website, so drift is possible.

Before relying on any unverified row, run one or more of the checks below.

### 1. Mechanical diff against the bundled property catalog (recommended)

Spring Boot ships a canonical list of every configuration property the application accepts. Diff this against the tables in [Section 7](#7-solace-binding-level-options-consumer--producer) and [Section 8](#8-solace-connector--workflow-configuration):

```bash
docker pull solace/solace-pubsub-connector-ibmmq:2.13.0
CID=$(docker create solace/solace-pubsub-connector-ibmmq:2.13.0)
docker cp "$CID:/app" ./connector-unpacked
docker rm "$CID"

# Find the main JAR and dump its metadata
JAR=$(find ./connector-unpacked -name '*.jar' | head -1)
unzip -p "$JAR" 'META-INF/spring-configuration-metadata.json' \
  | jq '.properties[] | {name, type, defaultValue, deprecation}'
```

The `defaultValue` field in each entry is authoritative. `deprecation` is populated for `@Deprecated` fields.

> [!TIP]
> `generate-env-reference.ps1` (this folder) automates this check across **all** jars in the image -- the one-liner above inspects only the first jar found -- and renders the full catalog to `env-reference-<tag>.md`.

### 2. Live actuator introspection (verifies the JSON samples in [Section 12](#12-spring-actuator--management-endpoint))

```bash
# Minimal run against a reachable Solace broker + IBM MQ (or stubs)
docker run --rm -p 8090:8090 \
  -v "$PWD/application.yml:/app/external/spring/config/application.yml" \
  solace/solace-pubsub-connector-ibmmq:2.13.0

# In another terminal:
curl -s http://localhost:8090/actuator | jq
curl -s http://localhost:8090/actuator/health | jq
curl -s http://localhost:8090/actuator/info | jq
curl -s http://localhost:8090/actuator/leaderelection | jq
curl -s http://localhost:8090/actuator/workflows | jq
```

### 3. GitHub source spot-check

For any unverified row, open the corresponding `SolaceConsumerProperties.java` / `SolaceProducerProperties.java` / `SolaceCommonProperties.java` in the repo on the tag that matches the Solace Spring Cloud version bundled by `2.13.0` (not `master`) and confirm the field exists with the stated default and annotations.

### 4. Transform-expression smoke test (for [Section 8](#8-solace-connector--workflow-configuration))

Configure one workflow with one expression of each kind (static payload, XML attribute access, `#splitString`, `#joinString`, `var`) against known input and watch:

```yaml
logging:
  level:
    com.solace.connector: DEBUG
```

If an expression is silently dropped or errors, the workflow component in `/actuator/health` will report `DOWN` with an `error` detail.

### What to update after verifying

If a row checks out, drop the **🟡 [unverified]** tag on that row.
If a row is wrong, fix it — and if you find related fields that *should* have been listed, add them.
If an entire subsection is verified, remove the `> [!WARNING]` / `> [!NOTE]` verification callout at its top.
Once a default is confirmed, replace its `_(unknown)_` placeholder with the confirmed value.

---

## Official Documentation Links

| Topic | URL |
|---|---|
| Connector Docker Hub | https://hub.docker.com/r/solace/solace-pubsub-connector-ibmmq |
| IBM MQ Connection Config | https://docs.solace.com/Micro-Integrations/Self-Managed/IBM-MQ/IBMMQ-Configuring-Connection-Details.htm |
| JMS Destination Types | https://docs.solace.com/Micro-Integrations/Self-Managed/IBM-MQ/IBMMQ-JMS-Destination-Types.htm |
| Solace Broker Connection | https://docs.solace.com/Micro-Integrations/Self-Managed/Event-Broker-Connection-Details.htm |
| Enabling Workflows | https://docs.solace.com/Micro-Integrations/Self-Managed/Enabling-Workflows.htm |
| Message Transforms | https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm |
| Security | https://docs.solace.com/Micro-Integrations/Self-Managed/Security.htm |
| Leader Election | https://docs.solace.com/Micro-Integrations/Self-Managed/Leader-Election.htm |
| Connector Configuration | https://docs.solace.com/Micro-Integrations/Self-Managed/Connector-Configuration.htm |
| Solace Java API Properties | https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html |
| Spring Cloud Stream Docs | https://docs.spring.io/spring-cloud-stream/docs/current/reference/html/ |
| Spring Boot Externalized Config | https://docs.spring.io/spring-boot/docs/current/reference/html/features.html#features.external-config |
| IBM MQ WMQConstants | https://www.ibm.com/docs/en/ibm-mq/9.2?topic=jms-wmqconstants |
| Solace Spring Cloud Stream Binder | https://github.com/SolaceProducts/solace-spring-cloud/tree/master/solace-spring-cloud-starters/solace-spring-cloud-stream-starter |
| Solace Spring Cloud Stream Properties | https://github.com/SolaceProducts/solace-spring-cloud/blob/master/solace-spring-cloud-stream-binder/solace-spring-cloud-stream-binder-core/src/main/java/com/solace/spring/cloud/stream/binder/properties/ |
| Solace Message Headers (SolaceHeaders) | https://github.com/SolaceProducts/solace-spring-cloud/blob/master/solace-spring-cloud-stream-binder/solace-spring-cloud-stream-binder-core/src/main/java/com/solace/spring/cloud/stream/binder/messaging/SolaceHeaders.java |
