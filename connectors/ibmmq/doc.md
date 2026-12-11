# Solace PubSub+ Connector for IBM MQ — Configuration Guide

> **Complete reference** for every key and value available in the connector's `application.yml`.
>
> **Verified against:** connector `3.2.4` (`pubsubplus-connector-ibmmq-3.2.4.jar`: Solace Java starter `6.0.2`, JCSMP `10.30.2`, Solace binder `6.1.1`, JMS binder `5.0.3`, connector framework `4.3.15`, Spring Boot `4.1.2`).
>
> **Full property list:** [property-reference-3.2.4.md](property-reference-3.2.4.md) -- every connector-relevant key with type, default, description and deprecation, plus the connector's baked-in overrides, generated from the jar.
>
> **Coverage.** The jar metadata holds 1,464 properties; 473 are listed in the reference file (all 473 exist in the metadata, none stale). The omitted 991 are generic Spring Boot / Spring Cloud / Micrometer / actuator prefixes (see the "Not listed here" table in the reference). Properties that have no metadata but are used by the connector (found in bytecode, YAML and logback config) are listed in [Section 17](#17-framework-overrides-and-other-settings-outside-the-metadata) of this guide.

> [!IMPORTANT]
> **Verification status.** Names, types and defaults in the tables were checked against the `3.2.4` jar where it has an entry: the connector's own `application.yml`, the framework's `default.yml` overrides, and the `spring-configuration-metadata.json` of each bundled library. A default shown as _(none)_ means the metadata records no default -- it does not prove the value is empty. _(unknown)_ means it could not be determined. Rows tagged **[unverified]** are not covered by the jar metadata (behaviour claims, runtime JSON, metric names, transform syntax). JCSMP API-property keys and defaults were checked against the bundled `sol-jcsmp-10.30.2` constants and constructor bytecode. Earlier revisions of this guide targeted `2.13.0`; that release was not re-checked, so values may differ there.
>
> **Audit update (3.2.4 re-check).** Now verified against the jar (metadata, enum constants or class constants; nothing was run): transform function names and signatures (all 62, see [transform-functions-3.2.4.md](transform-functions-3.2.4.md)) and which `solace_*` headers transforms can read or write; consumer `endpoint-type` values; `header-type-compatibility` / `payload-type-compatibility` allowed values; the IBM MQ reconnect timeout unit (seconds) and the reconnect constant names; JCSMP `api-properties` keys and defaults; the framework `default.yml` overrides; the `spring.jms.listener.receive-timeout` effective default; the shape of the single-workflow response. Marked "inferred from bytecode, not run-tested": health JSON nesting, connector metric names and tags, workflow endpoint behaviour for disabled/standby workflows, `ibm.mq.use-i-b-m-cipher-mappings` setting the JVM property, security (form login, duplicate users). Still unverified: whether the error-queue properties are honoured at runtime by the connector, `application/xml` transform capabilities, the dead-message-queue binding shape, `session.api-properties` under `solace.connector.management`, `jms-binder.health-check.reconnect-attempts-until-down: 0` meaning unlimited, the exact health JSON nesting, the exact metric names/tags, and the environment-variable dash-removal rule (documented Spring Boot behaviour, not tested against the connector).
>
> **Vendor sample.** Entries tagged **[3.2.4 sample]** are keys that appear in the sample `application.yml` Solace distributes with connector `3.2.4` (saved as [`config/sample-application-3.2.4.yml`](config/sample-application-3.2.4.yml)). Key names are verbatim from the sample; defaults come from the jar, and a differing sample value is shown as "sample `x`".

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
- [17. Framework Overrides and Other Settings Outside the Metadata](#17-framework-overrides-and-other-settings-outside-the-metadata)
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
| UPPER_CASE (environment variables only; dashes removed, see [Section 15](#15-environment-variable-overrides)) | `CLIENTUSERNAME` |

```yaml
# All three lines below are equivalent (UPPER_CASE is an environment-variable form, see below):
solace.java.client-username: myuser     # ✅ recommended
solace.java.clientUsername: myuser       # ✅ works
solace.java.client_username: myuser     # ✅ works
```

> [!IMPORTANT]
> **Exception:** Keys inside `api-properties` and `additional-properties` are **NOT** relaxed-bound. They are passed verbatim to the underlying Solace/IBM MQ APIs.
> For example, write `SSL_VALIDATE_CERTIFICATE` (the JCSMP constant spelling), not `ssl-validate-certificate`. The connector's own `application.yml` uses `pub_ack_window_size`; the SSL and authentication keys are upper case (`SSL_TRUST_STORE`, `AUTHENTICATION_SCHEME`). The bundled JCSMP matches the key text case-insensitively (see [Solace API Properties](#solace-api-properties-api-properties)), but the spellings shown here are the canonical ones.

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
| Remove `-` (do not replace it) | `client-username` -> `CLIENTUSERNAME`, `conn-name` -> `CONNNAME` |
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
│   ├── ssl.bundle.jks.*                      # Trust store definitions (Section 11)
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
| `host` | String | `localhost`; sample `tcp://localhost:55555` | Broker URL. Use `tcps://` for TLS. Comma-separated for HA: `tcps://host1:55443,tcps://host2:55443` |
| `msg-vpn` | String | `default` | Message VPN name |
| `client-username` | String | `spring-default-client-username` | Client username for authentication |
| `client-password` | String | _(none)_ | Client password |
| `client-name` | String | _(none)_ | Client name identifier. Auto-generated if omitted |
| `connect-retries` | int | `1`; sample sets `-1` | Number of times to retry connecting. `-1` = retry forever |
| `reconnect-retries` | int | `-1` | Number of times to retry reconnecting after disconnect. `-1` = retry forever |
| `connect-retries-per-host` | int | `20` | Connection attempts per host before moving to the next host in the list. Works together with the connect and reconnect retries; it does not replace them |
| `reconnect-retry-wait-in-millis` | int | `3000` | Wait time (ms) between each connect or reconnect attempt to a host |
| `oauth2-client-registration-id` | String | _(none)_ | Spring Security OAuth2 client registration id (`spring.security.oauth2.client.registration.<id>`) used for OAuth2 token retrieval. Required when `api-properties.AUTHENTICATION_SCHEME` is `AUTHENTICATION_SCHEME_OAUTH2` |

> [!NOTE]
> Defaults above are read from the Solace Java starter bundled in 3.2.4 (`solace-java-spring-boot-autoconfigure-6.0.2`). Neither the connector's `application.yml` nor the framework's `default.yml` overrides them (they only set `api-properties.pub_ack_window_size`). The vendor sample sets `connect-retries: -1` and `reconnect-retries: -1` explicitly. **[3.2.4 sample]**
>
> The Solace docs page "Connecting to Your Event Broker" says the binder does not retry the initial connection or reconnect by default; that does not match the starter defaults in this jar. Set both explicitly if you depend on retry behaviour.

### Solace API Properties (`api-properties`)

**Prefix:** `solace.java.api-properties.*`

The starter prefixes each key with `jcsmp.` and hands the map to `JCSMPProperties.fromProperties`, which looks the key up case-insensitively against the JCSMP constant **name** and stores the value under the constant's **value**. The spellings below are the `JCSMPProperties` constant values from `sol-jcsmp-10.30.2`: the SSL and authentication keys are **upper case** (`SSL_TRUST_STORE`, `AUTHENTICATION_SCHEME`), most others are lower case (`pub_ack_window_size`, `reapply_subscriptions`). Keys that JCSMP does not recognise are skipped with an INFO log line, not rejected. Bundled JCSMP: `10.30.2` (keys and defaults checked against its constants and constructor bytecode; the case-insensitive lookup is read from the bytecode, not tested at runtime).

> [!NOTE]
> **Defaults.** The connector itself sets `pub_ack_window_size: 255` (its `application.yml`). Every other default is the built-in `JCSMPProperties` default of the bundled JCSMP `10.30.2`, read from its constructor bytecode, or _(unknown)_ where it could not be read -- see the [JCSMP Javadoc](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html). The nested channel keys are written `client_channel_properties.<Name>` (the text key matches the constant name `CLIENT_CHANNEL_PROPERTIES`, which is stored as `client_channel`); `<Name>` is a `JCSMPChannelProperties` name such as `KeepAliveIntervalInMillis`. Neither `client_channel.<Name>` nor the Java constant spelling `ClientChannelProperties_<Name>` is accepted through `api-properties`. A channel key with no `.<Name>` part raises an error.

| Key | Type | Default | Description |
|---|---|---|---|
| `SSL_VALIDATE_CERTIFICATE` | boolean | `true` | Validate the broker's server certificate |
| `SSL_VALIDATE_CERTIFICATE_DATE` | boolean | `true` | Validate the certificate's expiry date |
| `SSL_TRUST_STORE` | String | _(none)_ | Absolute path to JKS trust store file |
| `SSL_TRUST_STORE_PASSWORD` | String | _(none)_ | Password for the trust store |
| `SSL_CIPHER_SUITES` | String | _(all)_ | Comma-separated list of allowed TLS cipher suites |
| `SSL_KEY_STORE` | String | _(none)_ | Path to client key store (for mutual TLS) |
| `SSL_KEY_STORE_PASSWORD` | String | _(none)_ | Password for the client key store |
| `SSL_KEY_STORE_FORMAT` | String | JVM `KeyStore.getDefaultType()` | Key store format (`JKS`, `PKCS12`) |
| `SSL_TRUST_STORE_FORMAT` | String | JVM `KeyStore.getDefaultType()` | Trust store format |
| `SSL_EXCLUDED_PROTOCOLS` | String | _(none)_ | Comma-separated list of TLS protocols to exclude |
| `reapply_subscriptions` | boolean | `false` | Re-apply topic subscriptions after reconnect |
| `generate_send_timestamps` | boolean | `false` | Include send timestamps in published messages |
| `generate_rcv_timestamps` | boolean | `false` | Include receive timestamps |
| `generate_sequence_numbers` | boolean | `false` | Include sequence numbers in published messages |
| `pub_ack_window_size` | int | `255` (connector `application.yml`) | Number of messages that can be published without acknowledgment |
| `sub_ack_window_size` | int | `255` | Flow control: number of messages the broker can send before waiting for ack |
| `client_channel_properties.KeepAliveIntervalInMillis` | int | `3000` | Keep-alive interval (ms) |
| `client_channel_properties.ConnectTimeoutInMillis` | int | `30000` | Connection timeout (ms) |
| `client_channel_properties.CompressionLevel` | int | `0` | Compression level (`0` = off; the 0-9 range is [unverified]) |
| `AUTHENTICATION_SCHEME` | String | `AUTHENTICATION_SCHEME_BASIC` | One of `AUTHENTICATION_SCHEME_BASIC`, `AUTHENTICATION_SCHEME_CLIENT_CERTIFICATE`, `AUTHENTICATION_SCHEME_GSS_KRB`, `AUTHENTICATION_SCHEME_OAUTH2` |
| `SSL_VALIDATE_CERTIFICATE_HOST` | boolean | `true` | Validate the certificate's host name against the broker host |
| `SSL_PROTOCOL` | String | `SSLv3,TLSv1,TLSv1.1,TLSv1.2` | Comma-separated TLS protocols (JCSMP built-in default) |
| `SSL_TRUSTED_COMMON_NAME_LIST` | String | _(unknown)_ | Trusted common names for the broker certificate |
| `SSL_PRIVATE_KEY_ALIAS` | String | _(unknown)_ | Alias of the client private key in the key store |
| `SSL_PRIVATE_KEY_PASSWORD` | String | _(unknown)_ | Password of the client private key |
| `KRB_SERVICE_NAME` | String | _(unknown)_; JCSMP constant `KRB_SERVICE_DEFAULT` = `solace` | Kerberos service name (`AUTHENTICATION_SCHEME_GSS_KRB`) |
| `OAUTH2_ACCESS_TOKEN` | String | _(unknown)_ | OAuth2 access token (`AUTHENTICATION_SCHEME_OAUTH2`) |
| `OAUTH2_ISSUER_IDENTIFIER` | String | _(unknown)_ | OAuth2 issuer identifier |
| `OIDC_ID_TOKEN` | String | _(unknown)_ | OIDC ID token |
| `sub_ack_time` | int | `1000` | Subscriber acknowledgement timer (unit not confirmed) |
| `pub_ack_time` | int | `2000` | Publisher acknowledgement timer (unit not confirmed) |
| `sub_ack_window_threshold` | int | `60` | Subscriber ack window threshold (unit not confirmed) |
| `generate_sender_id` | boolean | `false` | Include the sender ID in published messages |
| `application_description` | String | _(unknown)_ | Application description sent to the broker |
| `pub_multi_thread` | _(unknown)_ | _(unknown)_ | Publisher multi-thread option |
| `PAYLOAD_COMPRESSION_LEVEL` | _(unknown)_ | _(unknown)_ | Payload compression level |
| `client_channel_properties.ReadTimeoutInMillis` | int | `10000` | Read timeout (ms) |
| `client_channel_properties.ReconnectRetries` | int | `3` | Channel-level reconnect retries |
| `client_channel_properties.ReconnectRetryWaitInMillis` | int | `3000` | Channel-level wait between reconnect attempts (ms) |
| `client_channel_properties.ConnectRetries` | int | `0` | Channel-level connect retries |
| `client_channel_properties.ConnectRetriesPerHost` | int | `0` | Channel-level connect retries per host |
| `client_channel_properties.KeepAliveLimit` | int | `10` | Unanswered keep-alives tolerated before the connection is considered lost |
| `client_channel_properties.TcpNoDelay` | boolean | `true` | TCP no-delay |
| `client_channel_properties.SendBuffer` | int | `65536` | Socket send buffer size |
| `client_channel_properties.ReceiveBuffer` | int | `65536` | Socket receive buffer size |
| `client_channel_properties.SmfPort` | int | `0` | SMF port override |
| `client_channel_properties.Stack` | String | `csmp.smf.tcp` | Protocol stack (`csmp.smf.tcp` or `csmp.smfs.tcp`) |

> [!NOTE]
> Rows from `AUTHENTICATION_SCHEME` down were added from the JCSMP `10.30.2` constants and default table (read from bytecode, not run-tested). `_(unknown)_` = no default found. Further `JCSMPProperties` constants exist (see the [JCSMP Javadoc](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html)); only `client_channel_properties.<Name>` accepts a nested channel key through `api-properties`. The OAuth2 client registration sub-keys used with `AUTHENTICATION_SCHEME_OAUTH2` are in [Section 17](#17-framework-overrides-and-other-settings-outside-the-metadata).

> [!NOTE]
> `api-properties` keys use the JCSMP constant spellings shown above (SSL and authentication keys upper case, most others lower case). Nested channel properties use dot notation, e.g. `client_channel_properties.KeepAliveIntervalInMillis`.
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
      reapply_subscriptions: true
      client_channel_properties.KeepAliveIntervalInMillis: 3000
```

---

## 2. IBM MQ Connection

**Prefix:** `ibm.mq.*`
(Under `spring.cloud.stream.binders.<name>.environment.ibm.mq.*` in multi-binder mode)

### Core Connection Properties

| Key | Type | Default | Description |
|---|---|---|---|
| `queue-manager` | String | `QM1` | Queue Manager name |
| `channel` | String | `DEV.ADMIN.SVRCONN` | Server-connection channel name |
| `conn-name` | String | `localhost(1414)` | Connection name in format `hostname(port)`. Multiple: `host1(1414),host2(1414)` |
| `user` | String | `""` (empty) | Username to authenticate with MQ |
| `password` | String | `""` (empty) | Password to authenticate with MQ |
| `ssl-bundle` | String | _(none)_ | Name of a Spring SSL Bundle for TLS (see [Section 11](#11-spring-ssl-bundles)) |
| `ssl-cipher-suite` | String | _(none)_ | For TLS connections, you can set either the sslCipherSuite or sslCipherSpec property. For example, "SSL_ECDHE_RSA_WITH_AES_256_GCM_SHA384". First-class equivalent of `additional-properties.WMQ_SSL_CIPHER_SUITE` |
| `ssl-cipher-spec` | String | _(none)_ | For TLS connections, you can set either the sslCipherSuite or sslCipherSpec property. For example, "ECDHE_RSA_AES_256_GCM_SHA384" |
| `ssl-peer-name` | String | _(none)_ | Type a distinguished name skeleton that must match that provided by the queue manager. First-class equivalent of `additional-properties.WMQ_SSL_PEER_NAME` |
| `ssl-key-reset-count` | Integer | `-1` | The reset count of the SSL key. |
| `ssl-f-i-p-s-required` | Boolean | `false` | Indicates whether FIPS-certified algorithms must be used |
| `use-i-b-m-cipher-mappings` | Boolean | `true` | Set to true for the IBM JRE CipherSuite name maps; set to false to use the Oracle JRE CipherSuite mapping |
| `reconnect` | String | `""` (empty) | Whether to automatically reconnect to the qmgr when in client mode. Values can be YES/NO/QMGR/DISABLED. |
| `reconnect-timeout` | Integer | _(none)_ | For automatic reconnection, this is the timeout in seconds before giving up. Defaults to 1800 - 30 minutes. |
| `application-name` | String | _(none)_ | MQ Application Name |
| `client-id` | String | _(none)_ | MQ Client ID |
| `token` | String | `""` (empty) | An OIDC/JWT token. The token can either be set in the password field, in which case the user needs to be overridden to be blank, or it can be set here explicitly. |
| `channel-sharing` | String | _(none)_ | Set to `GLOBAL` or `CONNECTION` for strategies to share TCP/IP connections |
| `outbound-s-n-i` | String | _(none)_ | Set to `HOSTNAME` for connections to OpenShift queue managers where SNI is important; `CHANNEL` for different certificates per channel. Not set unless configured explicitly |
| `ssl-certificate-val-policy` | String | _(none)_ | Certificate validation policy. `NONE` allows connection without checking that the server certificate is known/trusted |
| `use-authentication-m-q-c-s-p` | Boolean | `false` | _(no description in metadata)_ |
| `default-reconnect` | String | _(none)_ | **Deprecated**; replacement `ibm.mq.reconnect` |

The remaining `ibm.mq.*` keys (`pool.*`, `ccdt-url`, `ccdt-ssl-bundle`, `ccdt-https-cert-val-policy`, `token-server.*`, `trace.*`, `balancing-*`, `jndi.provider-url`, `jndi.provider-context-factory`, `jndi.additional-properties`, `temp-*`, and the deprecated `jks.*` -> `spring.ssl.bundle`) are in [property-reference-3.2.4.md](property-reference-3.2.4.md). Several names have unusual spellings (`ssl-f-i-p-s-required`, `use-i-b-m-cipher-mappings`, `trace.f-f-d-c-path`); copy them exactly.

Vendor sample values (IBM MQ developer defaults): `user: admin`, `password: passw0rd`, `channel: DEV.ADMIN.SVRCONN`, `queue-manager: QM1`, `conn-name: localhost(1414)`. **[3.2.4 sample]**

### Additional Properties (`additional-properties`)

**Prefix:** `ibm.mq.additional-properties.*`

Key-value pairs passed to the IBM MQ JMS connection. Keys can be the real string (often starting with `XMSC`) or the constant name from [WMQConstants](https://www.ibm.com/docs/en/ibm-mq/9.4?topic=jms-wmqconstants).

| Key | Type | Description |
|---|---|---|
| `WMQ_SSL_CIPHER_SUITE` | String | The TLS cipher suite for the connection (JCE naming, e.g. `TLS_RSA_WITH_AES_256_CBC_SHA256`) |
| `WMQ_SSL_PEER_NAME` | String | Distinguished Name (DN) filter to verify the QM certificate. Empty string `""` = skip verification |
| `WMQ_CLIENT_RECONNECT_OPTIONS` | String | Client reconnect behavior. The IBM JMS constant values are `WMQ_CLIENT_RECONNECT` (16777216), `WMQ_CLIENT_RECONNECT_Q_MGR` (67108864), `WMQ_CLIENT_RECONNECT_DISABLED` (33554432) and `WMQ_CLIENT_RECONNECT_AS_DEF` (0); the `MQCNO_RECONNECT*` names are MQ core constants, not JMS ones. Prefer the first-class `ibm.mq.reconnect` (`YES`/`NO`/`QMGR`/`DISABLED`) |
| `WMQ_CLIENT_RECONNECT_TIMEOUT` | int | Reconnect timeout in seconds (IBM default `1800`). The vendor sample **[3.2.4 sample]** writes `WMQ_CLIENT_RECONNECT_TIMEOUT_DEFAULT: 1000`, but in the IBM client that name is an `int` constant (value `1800`), not a property key, so the sample key is likely ineffective (inferred from bytecode, not run-tested). Prefer `ibm.mq.reconnect-timeout` |

> [!WARNING]
> IBM MQ uses **IBM cipher spec names** by default, but the connector's JVM uses JCE names. Set the JVM property `-Dcom.ibm.mq.cfg.useIBMCipherMappings=false` (or `ibm.mq.use-i-b-m-cipher-mappings: false`, below) to use standard JCE cipher names (like `TLS_RSA_WITH_AES_256_CBC_SHA256`). See [Section 14](#14-jvm-system-properties).
>
> The starter also exposes `ibm.mq.use-i-b-m-cipher-mappings` (default `true`). The starter's bytecode sets the JVM property `com.ibm.mq.cfg.useIBMCipherMappings` from that key (inferred from bytecode, not run-tested; whether it happens before the first MQ class loads is unproven), so either form should work. Use the JVM property if in doubt.

**Example (Manual):**

```yaml
ibm:
  mq:
    queue-manager: QM1
    channel: DEV.APP.SVRCONN
    conn-name: ibmmq-host.example.com(1414)
    user: ${IBMMQ_USER}
    password: ${IBMMQ_PASSWORD}
    ssl-bundle: ibmmq-bundle              # References Section 11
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
> The key is `session-initialization-mode` (an earlier revision of this guide listed it as `session-initialization-strategy`, which does not exist in 3.2.4). The metadata records the default `eager` but no list of allowed values. The enum in binder `6.1.1` has two constants, `EAGER` and `LAZY` (read from bytecode); the `lazy` behaviour below is inferred from the constant name, not run-tested.

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `session-initialization-mode` | String | `eager` / `lazy` | `eager` | When to create the Solace session. `eager` = immediately on startup. `lazy` = on first binding activation (inferred, not run-tested) |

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

- `<N>` is a **workflow ID** from `0` to `99` (maximum 100 workflows). The connector's own `application.yml` links `input-<N>` / `output-<N>` to workflow `<N>` for every N in 0..99
- The connector **does not** auto-provision queues. They must exist on the broker before starting
- In single-binder mode `binder` is the binder type name: `solace` or `jms`. **[3.2.4 sample]**
- A workflow's dead-message-queue target is an extra binding declared here (the sample names it `dmq-output-1`) and referenced from `solace.connector.workflows.<N>.dead-message-queue.binding` -- see [Section 8](#8-solace-connector--workflow-configuration). **[3.2.4 sample]**

**Stream-level option** (prefix `spring.cloud.stream.*`):

| Key | Type | Default | Description |
|---|---|---|---|
| `binding-retry-interval` | int (seconds) | `30` | Interval between retries of binding creation. `0` treats the failure as fatal and prevents the connector from starting |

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
| `health-check.reconnect-attempts-until-down` | long | `10` | Number of unsuccessful reconnect attempts before the binder transitions from `RECONNECTING` to `DOWN`. `0` = unlimited (never transitions to `DOWN`) [unverified: the metadata has no description for this key] |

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
> Defaults below are read from the JMS binder (`spring-cloud-stream-binder-jms-5.0.3`) metadata in 3.2.4. Consumer `transacted` is `false` and producer `transacted` is `true`. The connector also sets `spring.cloud.stream.default.consumer.batch-mode: true` internally.

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `batch-max-size` | int | `>= 1` | `255` | Max messages per batch. Set to `1` to disable batching. If any message in a batch fails, **all messages in the batch are rejected** |
| `transacted` | boolean | `true` / `false` | `false` | Receive messages within a local JMS transaction |
| `destination-type` | String | `queue` / `topic` / `unknown` | `unknown` | Type of JMS destination. `queue` = physical queue (no JNDI lookup). `topic` = physical topic (requires `durable-subscription-name`). `unknown` = JNDI name lookup |
| `durable-subscription-name` | String | any | _(none)_ | Name of a shared durable subscription. **Required** when `destination-type` is `topic`. The subscription is created on the broker if it does not already exist (binder metadata) |

**Standard Spring Cloud Stream consumer prefix:** `spring.cloud.stream.bindings.<bindingName>.consumer.*`

| Key | Type | Default | Description |
|---|---|---|---|
| `concurrency` | int | `1` | Number of concurrent consumers to create. Whether `> 1` is honoured by connector workflows is [unverified] |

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
> | `batch-wait-strategy` (consumer) | `respect-timeout` | `immediate` |
> | `queue-name-expression` (consumer) | `'scst/...'` | `"destination"` |
> | `header-exclusions` (producer) | _(none)_ | `[id]` |
>
> Source: `com/solace/connector/core/properties/override/default.yml` in `pubsubplus-connector-framework-4.3.15.jar`.

### Producer Options

**Prefix:** `spring.cloud.stream.solace.bindings.<bindingName>.producer.*`

> [!NOTE]
> Names, types and defaults in this table come from the Solace binder core (`spring-cloud-stream-binder-solace-core-6.1.1`) metadata (`spring.cloud.stream.solace.default.producer.*`) with the connector overrides above applied. _(none)_ means the metadata records no default.

| Key | Type | Default | Description |
|---|---|---|---|
| `destination-type` | String (`topic`/`queue`) | `topic` | Type of Solace destination. `topic` = publish to a topic. `queue` = send directly to a queue matching the `destination` name |
| `provision-durable-queue` | boolean | `false` (MI override) | Auto-provision the queue when `destination-type` is `queue`. MI framework defaults this to `false` — pre-provision on the broker, or explicitly set `true` |
| `add-destination-as-subscription-to-queue` | boolean | `true` | Add the destination as a subscription to the provisioned queue |
| `queue-name-expression` | SpEL String | `"'scst/...'..."` | SpEL expression for generating the producer queue name. Only applies when `destination-type: queue` |
| `queue-name-expressions-for-required-groups` | Map<String,String> | _(none)_ | Per-group SpEL expressions that override `queue-name-expression` for specific required groups |
| `queue-access-type` | int | _(none)_ | Access type for provisioned queues: `0` = non-exclusive, `1` = exclusive |
| `queue-permission` | int | _(none)_ | Permissions for provisioned queues. See [PERMISSION_ constants](https://docs.solace.com/API-Developer-Online-Ref-Documentation/java/constant-values.html) |
| `queue-discard-behaviour` | Integer | `null` | Whether to notify sender if message fails to enqueue. `null` = use broker default |
| `queue-max-msg-redelivery` | Integer | `null` | Max redelivery count for the queue. `0` = retry forever |
| `queue-max-msg-size` | Integer | `null` | Maximum message size for the provisioned queue |
| `queue-quota` | Integer | `null` | Message spool quota (MB) for the provisioned queue |
| `queue-respects-msg-ttl` | Boolean | `null` | Whether the provisioned queue respects Message TTL |
| `queue-additional-subscriptions` | Map<String,String[]> | _(none)_ | Map of consumer groups to additional topic subscriptions applied on each group's queue |
| `header-exclusions` | List\<String\> | `[id]` (MI override) | Headers to exclude from published messages |
| `header-type-compatibility` | String | `native-only` | **Deprecated** since 6.0.0, scheduled for removal. Header serialization mode: `native-only` (only SMF-native header types; others throw) or `serialize-and-encode-non-native-types` |
| `nonserializable-header-convert-to-string` | boolean | `false` | **Deprecated** since 6.0.0, scheduled for removal. Convert non-serializable headers to strings instead of throwing an error. Only applies when `header-type-compatibility` is `serialize-and-encode-non-native-types` |
| `payload-type-compatibility` | String | `native-only` | **Deprecated** since 6.0.0, scheduled for removal. Payload serialization mode: `native-only` (only SMF-native payload types; others throw) or `serialize-non-native-types` |
| `transacted` | boolean | `false` | Deliver messages using local transactions. The maximum transaction size is 256 messages |
| `header-name-mapping` | Map<String,String> | _(none)_ | Map Spring header names -> Solace user property names. Use to avoid clobbering reserved Spring headers like `id`, `timestamp`, `contentType`, etc. |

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

> [!NOTE]
> Names, types and defaults below come from the Solace binder core 6.1.1 metadata (`spring.cloud.stream.solace.default.consumer.*`) with the connector overrides applied. `polled-consumer-wait-time-in-millis` applies only to polled consumers, which MI workflows do not use. Whether the MI framework honors the error-queue properties at runtime is [unverified].

| Key | Type | Default | Description |
|---|---|---|---|
| `endpoint-type` | String (`queue` / `topic-endpoint`) | `queue` | Type of Solace endpoint the consumer binds to |
| `queue-name-expression` | SpEL String | `"destination"` (MI override; binder default `'scst/...'`) | SpEL expression for generating the consumer queue name |
| `queue-additional-subscriptions` | String[] | `[]` | Extra topic subscriptions applied to the consumer queue |
| `provision-durable-queue` | boolean | `false` (MI override) | Auto-provision the consumer queue. MI framework defaults this to `false` — pre-provision on the broker |
| `add-destination-as-subscription-to-queue` | boolean | `false` (MI override) | Add the binding's `destination` as a subscription on the queue. MI framework defaults this to `false` |
| `queue-access-type` | int | _(none)_ | `0` = non-exclusive, `1` = exclusive |
| `selector` | String | _(none)_ | SQL-92 selector expression to filter received messages (max 2000 characters) |
| `batch-max-size` | int | `255` | Max messages per batch when consuming in batch mode. `1` disables batching |
| `batch-timeout` | int (ms) | `5000` | Max time to wait for a batch to fill before delivery. `0` = wait forever |
| `batch-wait-strategy` | String | `immediate` (MI override; binder default `respect-timeout`) | How the binder waits for a batch: `respect-timeout` or `immediate` |
| `polled-consumer-wait-time-in-millis` | int | `100` | Poll wait time (ms) for polled consumers -- **likely not applicable to MI workflows** |
| `header-exclusions` | List\<String\> | _(none)_ | Headers to strip from incoming messages before delivery |
| `header-name-mapping` | Map<String,String> | _(none)_ | Map Solace user property names -> Spring header names |
| `transacted` | boolean | `false` | Receive messages within a local transaction. The maximum transaction size is 256 messages |
| `queue-permission` | int | _(none)_ | Permissions for the provisioned queue |
| `queue-discard-behaviour` | Integer | _(none)_ | Discard behavior of the provisioned queue |
| `queue-max-msg-redelivery` | Integer | _(none)_ | Max redelivery count for the provisioned queue |
| `queue-max-msg-size` | Integer | _(none)_ | Maximum message size for the provisioned queue |
| `queue-quota` | Integer | _(none)_ | Message spool quota (MB) for the provisioned queue |
| `queue-respects-msg-ttl` | Boolean | _(none)_ | Whether the provisioned queue respects Message TTL |

**Error queue options** (consumer-side, applied when `auto-bind-error-queue: true`):

| Key | Type | Default | Description |
|---|---|---|---|
| `auto-bind-error-queue` | boolean | `false` | Bind a companion error queue for failed/rejected messages |
| `provision-error-queue` | boolean | `false` (MI override) | Auto-provision the error queue. MI framework defaults this to `false` |
| `error-queue-name-expression` | SpEL String | `"'scst/error/...'..."` | SpEL expression for generating the error queue name |
| `error-queue-max-delivery-attempts` | long | `3` | Maximum attempts to send a failed message to the error queue. When exhausted, the failed message is requeued |
| `error-queue-access-type` | int | _(none)_ | Access type for the provisioned error queue |
| `error-queue-permission` | int | _(none)_ | Permissions for the provisioned error queue |
| `error-queue-discard-behaviour` | Integer | _(none)_ | Discard behavior for the error queue |
| `error-queue-max-msg-redelivery` | Integer | _(none)_ | Max redelivery count for the error queue |
| `error-queue-max-msg-size` | Integer | _(none)_ | Maximum message size for the error queue |
| `error-queue-quota` | Integer | _(none)_ | Message spool quota (MB) for the error queue |
| `error-queue-respects-msg-ttl` | Boolean | _(none)_ | Whether the error queue respects Message TTL |
| `error-msg-dmq-eligible` | Boolean | _(none)_ | Whether messages routed to the error queue are DMQ-eligible |
| `error-msg-ttl` | Long | _(none)_ | TTL (ms) applied to messages routed to the error queue |

---

## 8. Solace Connector — Workflow Configuration

**Per-workflow prefix:** `solace.connector.workflows.<N>.*`
**Default prefix (applies to all workflows):** `solace.connector.default.workflow.*`

| Key | Type | Values | Default | Description |
|---|---|---|---|---|
| `enabled` | boolean | `true` / `false` | `false` | Enable or disable this workflow |
| `name` | String | | _(none)_ | Human-readable name of the workflow |
| `input-bindings` | List\<String\> | | _(none)_ | Input (consumer) binding of the workflow; only one is supported. Pre-set to `[input-<N>]` for workflow N (0..99) by the connector's `application.yml` |
| `output-bindings` | List\<String\> | | _(none)_ | Output (producer) binding of the workflow; only one is supported. Pre-set to `[output-<N>]` for workflow N (0..99) by the connector's `application.yml` |
| `transform.enabled` | boolean | `true` / `false` | `false` (connector `application.yml`); sample `true` | Enables the `transform.*` expressions. **Deprecated** (since 2.12.13): meant to be always `true` except for old micro-integrations with legacy header/payload transforms. The connector's own `application.yml` sets `false` (comment: backwards compatibility with legacy transforms); the vendor sample and the `solaceCloud` profile set `true`. Set `true` to use `transform.*` |
| `dead-message-queue.enabled` | boolean | `true` / `false` | `false` | Republish failed messages to a dead message queue |
| `dead-message-queue.binding` | String | binding name | _(none)_; sample `dmq-output-1` | Binding failed messages are sent to. Must be defined in `spring.cloud.stream.bindings` |
| `retry.enabled` | boolean | `true` / `false` | `false` | Retry message publishing |
| `retry.max-attempts` | int | | `4` | Maximum number of retry attempts |
| `retry.back-off-initial-interval` | long | ms | `1000` | Initial back-off interval between attempts |
| `retry.back-off-max-interval` | long | ms | `30000` | Maximum back-off interval between attempts |
| `retry.back-off-multiplier` | double | | `1` | Multiplier applied to the back-off interval between attempts |
| `transform.source-payload.content-type` | String | See below | `application/vnd.solace.micro-integration.unspecified` (a constant in the transform classes; the metadata records no default; inferred from bytecode, not run-tested) | How to interpret the source message payload |
| `transform.target-payload.content-type` | String | See below | `application/vnd.solace.micro-integration.unspecified` (same note as source) | How to format the target message payload |
| `transform.expressions[<index>].transform` | String | expression | _(none)_ | Ordered list of transform expressions to apply to messages. See [Mapping Message Headers and Payloads](https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm) |
| `transform-headers.expressions` | Map | SpEL | _(none)_ | **Deprecated** (since 2.12.13; replaced by `transform.*`). Header name -> SpEL expression. Legacy transforms |
| `transform-payloads.expressions` | List | SpEL | _(none)_ | **Deprecated** (since 2.12.13; replaced by `transform.*`). Legacy payload transform |
| `acknowledgment.publish-async` | boolean | `true` / `false` | `true` | Process publisher acknowledgments asynchronously. Both consumer and producer bindings must support this mode |
| `acknowledgment.back-pressure-threshold` | long | `-1` or `>= 1` | `-1` | Max outstanding unacknowledged messages. `-1` = disabled. Consumption pauses when threshold is reached |
| `acknowledgment.publish-timeout` | long | `-1` or `>= 1` | `10` | Timeout (ms) to wait for a publish acknowledgment. `-1` = wait indefinitely |

**Content type values:**

| Value | Description |
|---|---|
| `application/vnd.solace.micro-integration.unspecified` | Pass-through, no interpretation |
| `application/json` | Interpret payload as JSON (enables JSON-based transforms) |
| `application/xml` | Interpret payload as XML (enables XML-based transforms, including attribute and element-text access) |

### Transform Expression Syntax

> [!WARNING]
> **⚠ Partially verified.** The overall shape (context variables, accessor patterns, function names) is taken from [Mapping Message Headers and Payloads](https://docs.solace.com/Micro-Integrations/Self-Managed/Message-transforms.htm), but:
> - **Function signatures** are taken from the connector's transform-functions metadata (3.2.4); the full list is in [transform-functions-3.2.4.md](transform-functions-3.2.4.md). `#joinString(delimiter, ...values)` matches its usage in the 3.2.4 vendor sample.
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

**Built-in functions** (called with `#functionName(...)`). Three commonly used ones:

| Function | Purpose |
|---|---|
| `#splitString(input, delimiter, numSplits)` | Split a string into a fixed-size array of `numSplits` elements (missing parts are empty strings; remaining text stays in the last element) |
| `#joinString(delimiter, ...values)` | Join values into a single string with a delimiter (null elements are rendered as `null`) |
| `#convertStringToNumber(input)` | Convert a string to a numeric value (an invalid string is an error; `NaN`, `Infinity`, `-Infinity` and `-0` are accepted) |

The connector ships 62 built-in functions in five categories: String (21), Array (14), DateTime (13), Conversion (9) and Numeric (5). Five are `experimental` (`addArrayElementAt`, `appendArrayElements`, `createArray`, `fillArray`, `splitStringToArray`), `maskNumber` is `deprecated`, and four string predicates (`isStringContainsSubstring`, `isStringEndsWithSuffix`, `isStringNullOrEmpty`, `isStringStartsWithPrefix`) are self-managed only. The full table with signatures and descriptions is in [transform-functions-3.2.4.md](transform-functions-3.2.4.md).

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
> **Legacy transform keys.** `transform-headers.expressions` and `transform-payloads.expressions` (as in the older `config/sample-application.yml`) are deprecated since 2.12.13 in favour of `transform.*`. The connector ships with `transform.enabled: false` (its `application.yml` comment: backwards compatibility with legacy transforms), so set `transform.enabled: true` to use `transform.*` expressions -- the vendor sample does. That `false` activates the legacy keys is inferred from those comments and is [unverified].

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
| `csrf-enabled` | boolean | `false` | Unsupported: the metadata states CSRF is always disabled |
| `users[<index>].name` | String | _(none)_ | Username for management endpoint access |
| `users[<index>].password` | String | _(none)_ | Password for the user |
| `users[<index>].roles` | List\<String\> | _(none)_ (no roles = read-only) | Roles: omit for read-only (GET only), add `admin` for read/write (GET + POST) |

With security enabled, at least one user must be defined to reach the endpoints. `admin` is the only role value **[3.2.4 sample]**. The connector's own `application.yml` additionally requires role `admin` for `POST` management requests (filter `default-admin`; the `endpoint-access.custom-filters` keys are described in [Section 17](#17-framework-overrides-and-other-settings-outside-the-metadata)).

From the framework bytecode (inferred, not run-tested): both HTTP Basic and a form login are configured; user passwords are encoded with Spring's `DelegatingPasswordEncoder` at startup (plain text is accepted; handling of `{id}` prefixes is unverified); duplicate user names fail startup with `User <name> already exists`.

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
| `session.connect-retries` | int | _(none)_ | Same meaning as `solace.java.connect-retries`; the metadata records no default for the management session |
| `session.connect-retries-per-host` | int | _(none)_ | Same meaning as `solace.java.connect-retries-per-host`; no default recorded |
| `session.reconnect-retries` | int | `-1` (framework override) | Same meaning as `solace.java.reconnect-retries` |
| `session.reconnect-retry-wait-in-millis` | int | _(none)_ | Same meaning as `solace.java.reconnect-retry-wait-in-millis`; no default recorded |
| `session.client-name` | String | _(none)_ | Management session client name |
| `session.oauth2-client-registration-id` | String | _(none)_ | OAuth2 client registration for the management session |
| `session.*` | _(any)_ | | Same interface as `solace.java.*` ([Section 1](#1-solace-event-broker-connection)). The metadata lists exactly the ten scalar keys shown above (`host`, `msg-vpn`, `client-name`, `client-username`, `client-password`, `oauth2-client-registration-id` and the four retry keys); `session.api-properties` is [unverified] |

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
> SSL bundles are standard Spring Boot (a 3.1+ feature); connector `3.2.4` bundles Spring Boot `4.1.2`. Spring Boot also has `spring.ssl.bundle.pem.<name>.*` in its metadata; only the `jks` form is documented here, and whether `ibm.mq.ssl-bundle` accepts a `pem` bundle was not tested.

---

## 12. Spring Actuator / Management Endpoint

**Prefix:** `management.*`

The connector's HTTP server -- which also serves `/actuator/*` -- listens on root-level `server.port`, default `8090` (set by the framework override; Spring Boot's own default is `8080`). Set `management.server.port` only to move the actuator endpoints to a separate port (standard Spring Boot).

| Key | Type | Default | Description |
|---|---|---|---|
| `endpoints.web.exposure.include` | String | `health,metrics,loggers,logfile,channels,env,workflows,leaderelection,bindings,info` (framework override; Spring default `health`) | Comma-separated list of actuator endpoints to expose |
| `endpoint.health.show-details` | String | `never` | Show health details: `never`, `when-authorized`, `always` |
| `endpoint.health.show-components` **[3.2.4 sample]** | String | _(none)_; sample `never` | Show per-component health: `never`, `when-authorized`, `always` |
| `endpoint.env.show-values` **[3.2.4 sample]** | String | `WHEN_AUTHORIZED` (framework override; Spring default `never`) | Required for Connector-Manager integration. Must be `ALWAYS` when `solace.connector.security.enabled` is `false` |
| `endpoint.health.status.order` | List | `DOWN, OUT_OF_SERVICE, RECONNECTING, UP, UNKNOWN` (framework override) | Aggregate health ordering; `RECONNECTING` takes precedence over `UP` and `UNKNOWN` |
| `health.jms.enabled` | boolean | `false` (connector `application.yml`) | The Spring Boot JMS health indicator is disabled; the JMS binder provides its own |
| `endpoint.leaderelection.access` / `endpoint.workflows.access` | enum | `unrestricted` | Access level of the two custom Solace endpoints |
| `simple.metrics.export.enabled` | boolean | `true` | Enable the in-memory `simple` metrics registry |
| `<system>.metrics.export.enabled` **[3.2.4 sample]** | boolean | `true` in the Spring Boot metadata for each system key, but effectively `false` unless set, because the framework sets `defaults.metrics.export.enabled=false`; sample `false` | Enable export to a named monitoring system. See [Spring Boot metrics](https://docs.spring.io/spring-boot/docs/current/reference/html/actuator.html#actuator.metrics) |
| `defaults.metrics.export.enabled` | boolean | `false` (framework override) | Default for every metrics exporter not set explicitly |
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
| `solace.health-check.connection.reconnect-attempts-until-down` | long | `0` | Session reconnect attempts before the Solace binder health goes `DOWN`, regardless of whether the session is still reconnecting. `0` disables this behaviour |

> [!TIP]
> To expose detailed health status (not just `UP`/`DOWN`), set `management.endpoint.health.show-details: always` and include `health` in `endpoints.web.exposure.include`.

### Solace Binder Metrics

When the `metrics` actuator endpoint is enabled, the Solace binder exposes these metrics (requires Micrometer on classpath):

> [!NOTE]
> **Metric names unverified.** These metric identifiers have not been confirmed against a running connector instance. The connector also installs a meter filter (`SolaceConnectorMessageSizeMeterFilter`) that appears to re-expose the binder's `solace.message.size.payload|total` as `solace.connector.message.size.payload|total` with a `workflow.name` tag (inferred from bytecode, not run-tested), so the names actually served may differ from the table below. Capture `curl -s http://localhost:8090/actuator/metrics | jq` to get the authoritative list, then look up each metric with `curl -s http://localhost:8090/actuator/metrics/<metric.name>` for its tags and type.

| Metric | Type | Tags | Description |
|---|---|---|---|
| `solace.message.size.payload` 🟡 | DistributionSummary (bytes) | `name=<bindingName>` | Payload size of messages received (consumer) or published (producer) |
| `solace.message.size.total` 🟡 | DistributionSummary (bytes) | `name=<bindingName>` | Total message size of messages received or published |

### Connector Metrics

Meter names found in the connector framework classes (inferred from bytecode, not run-tested; types, units and any tags not listed were not determined):

| Metric | Tags | Note |
|---|---|---|
| `solace.connector.process` | _(unknown)_ | Name only |
| `solace.connector.error.process` | _(unknown)_ | Name only |
| `solace.connector.publish.ack` | _(unknown)_ | Name only |
| `solace.connector.transform.time` | `workflow.id`, `workflow.name` | Name and tags only |
| `solace.connector.transform.expressions.count` | `workflow.id`, `workflow.name` | Name and tags only |
| `solace.connector.health` | _(unknown)_ | Name only |
| `solace.connector.message.size.payload` / `.total` | `workflow.name` | Re-exposed binder size meters (see the note above) |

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

> [!NOTE]
> **Inferred from bytecode, not run-tested.** The framework registers its workflow indicators as one composite contributor named `workflowsHealthContributor`, so the workflow entries are probably nested one level deeper than shown above: `components.workflows.components.<workflow-id>`. A workflow indicator treats the binding states `UP`, `RECONNECTING` and `UNKNOWN` as healthy, so a workflow status is not only `UP`/`DOWN`. Confirm with `curl` before relying on either.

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
  "name": "<workflow name>",
  "state": "running",
  "inputBindings": ["<input-binding>"],
  "outputBindings": ["<output-binding>"]
}
```

> [!NOTE]
> Inferred from bytecode, not run-tested: only enabled workflows are served (a disabled workflow is not listed and cannot be changed), and a `STARTED` request is refused on an `active_standby` instance whose leader-election state is `STANDBY`.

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
| `level.root` | String | Root log level: `TRACE`, `DEBUG`, `INFO`, `WARN`, `ERROR`, `FATAL`, `OFF` |
| `level.<logger>` | String | Log level for specific packages/classes |
| `file.name` **[3.2.4 sample]** | String | Base log file name, e.g. `myapp.log`. Needed by the `logfile` actuator endpoint |
| `logback.rollingpolicy.file-name-pattern` **[3.2.4 sample]** | String | Pattern for rolled-over archives. Sample: `${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz` (daily roll; `%i` resets each day) |
| `logback.rollingpolicy.max-file-size` **[3.2.4 sample]** | Size | Size at which the current log is archived and `%i` increments. Sample: `100MB` |
| `logback.rollingpolicy.max-history` **[3.2.4 sample]** | int | Rotation periods of archives to keep. Sample: `7` (7 days with a daily pattern) |
| `logback.rollingpolicy.total-size-cap` **[3.2.4 sample]** | Size | Total size cap for log archives. Sample: `1GB` |

The connector sets `logging.level.root: warn` by default (framework override). Spring Boot defaults for the rolling policy are `max-file-size` `10MB`, `max-history` `7`, `total-size-cap` `0B` and `file-name-pattern` `${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz`; the vendor sample's `100MB` / `1GB` are example values.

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
| `-Dcom.ibm.mq.cfg.useIBMCipherMappings=false` | `false` | **Required** (or set `ibm.mq.use-i-b-m-cipher-mappings: false`) when using JCE cipher names (e.g. `TLS_RSA_WITH_AES_256_CBC_SHA256`) instead of IBM cipher spec names |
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
| `SOLACE_JAVA_CLIENTPASSWORD` | `solace.java.client-password` (single-binder only) |
| `IBM_MQ_USER` | `ibm.mq.user` (single-binder only) |
| `IBM_MQ_PASSWORD` | `ibm.mq.password` (single-binder only) |
| `IBM_MQ_CONNNAME` | `ibm.mq.conn-name` (single-binder only; the form used by this repo's `docker-compose.yml`) |
| `IBM_MQ_QUEUEMANAGER` | `ibm.mq.queue-manager` (single-binder only) |
| `IBM_MQ_CHANNEL` | `ibm.mq.channel` (single-binder only) |
| `SERVER_PORT` | `server.port` |
| `LOGGING_LEVEL_ROOT` | `logging.level.root` |

> [!NOTE]
> Dashes are **removed** (not replaced) when a property name becomes an environment variable. This is Spring Boot's documented rule and matches `IBM_MQ_CONNNAME` in this repo's `docker-compose.yml`; it was not tested against the connector.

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

## 17. Framework Overrides and Other Settings Outside the Metadata

Settings the connector uses but that have no entry in the library metadata. Found in the connector's `application.yml`, the framework's `default.yml`, logback configuration and class constants of the `3.2.4` jar (read-only; not run-tested).

### 17.1 Framework default overrides

Set by the framework's `default.yml` (and `batch-mode` by the connector's `application.yml`). The framework marks the first five as `[INTERNAL]` ("must always be ..."), so overriding them is not meaningful.

| Key | Value | Note |
|---|---|---|
| `spring.cloud.stream.default.consumer.auto-startup` | `false` | [INTERNAL] |
| `spring.cloud.stream.default.consumer.use-native-decoding` | `true` | [INTERNAL] skips Spring payload conversion |
| `spring.cloud.stream.default.consumer.max-attempts` | `1` | [INTERNAL] avoids mutated nested objects persisting between local retries |
| `spring.cloud.stream.default.consumer.batch-mode` | `true` | [INTERNAL] set in the connector `application.yml` |
| `spring.cloud.stream.default.consumer.retryable-exceptions.java.lang.InterruptedException` | `false` | |
| `spring.cloud.stream.default.producer.auto-startup` | `false` | [INTERNAL] |
| `spring.cloud.stream.default.producer.use-native-encoding` | `true` | [INTERNAL] skips Spring payload conversion |
| `spring.cloud.stream.default.producer.error-channel-enabled` | `true` | [INTERNAL] producer error channels must stay enabled |
| `spring.cloud.function.single-function-fallback-enabled` | `false` | An unresolved function name is not silently rewritten |
| `spring.cloud.stream.function.autodetect` | `false` | The framework uses explicit bindings, not Spring Cloud Function discovery |
| `spring.cloud.config.import-check.enabled` | `false` | |

### 17.2 Connector id and log rate limiting

| Key | Default | Description |
|---|---|---|
| `solace.connector-id` | `IBMMQ` | Set in the connector `application.yml`; the JMS binder configuration is conditional on it |
| `solace.connector.logging.rate-limit.enabled` | `true` | Read by the connector's logback configuration (no metadata) |
| `solace.connector.logging.rate-limit.level` | `WARN` | As above |
| `solace.connector.logging.rate-limit.count-threshold` | `0` | As above |
| `solace.connector.logging.rate-limit.interval-ms` | `300000` | As above |

The semantics of the rate-limit keys beyond their names are not documented by the metadata.

### 17.3 JMS listener receive timeout

`spring.jms.listener.receive-timeout` has a Spring Boot metadata default of `1s`, but the effective default is `30000` ms: the IBM MQ starter's `MQConfigurationListenerDefault` (registered as an `ApplicationListener`) adds `30000` as a property source unless a receive timeout is set under `spring.jms.listener.` (or `SPRING_JMS_LISTENER_`). Inferred from bytecode, not run-tested.

### 17.4 Launcher settings (`loader.*`)

The jar's `Main-Class` is Spring Boot's `PropertiesLauncher`, so the launcher keys below are honoured as system properties or environment variables (for example `LOADER_PATH`). They come from the Spring Boot launcher, not from the connector; see the Spring Boot documentation for semantics.

| Key | Purpose (per Spring Boot launcher docs) |
|---|---|
| `loader.path` | Extra classpath entries (directories or jars), for example external libraries |
| `loader.home` | Base directory for relative `loader.path` and config locations |
| `loader.main` | Main class to launch |
| `loader.args` | Default program arguments |
| `loader.config.name` | Name of the launcher properties file |
| `loader.config.location` | Location of the launcher properties file |
| `loader.system` | Whether the launcher properties are copied to system properties |

### 17.5 Profiles and logback variables

- Profile `solaceCloud` is documented in [Section 8](#8-solace-connector--workflow-configuration) (it sets `transform.enabled: true`). A second profile name, `selfManagedInsights`, exists in the connector constants; with `solaceCloud` or `selfManagedInsights` active the logback file appender switches to a JSON (Logstash) encoder. Whether `selfManagedInsights` changes anything else was not determined.
- The connector's logback XML reads these variables, fed by the Spring logging properties in [Section 13](#13-logging): `LOGBACK_ROLLINGPOLICY_FILE_NAME_PATTERN`, `LOGBACK_ROLLINGPOLICY_CLEAN_HISTORY_ON_START`, `LOGBACK_ROLLINGPOLICY_MAX_FILE_SIZE`, `LOGBACK_ROLLINGPOLICY_TOTAL_SIZE_CAP`, `LOGBACK_ROLLINGPOLICY_MAX_HISTORY`, `LOG_FILE`, `LOG_PATH`.

### 17.6 `endpoint-access.custom-filters`

The connector `application.yml` sets `solace.connector.security.endpoint-access.custom-filters.default-admin.matcher.mode: management_request`, `...matcher.method: POST` and `...access.roles: [admin]` (POST management requests need role `admin`). No class reading these keys was found in the jar, so their semantics (and whether further filters can be added) are unverified.

### 17.7 Keys not enumerated here

- `spring.security.oauth2.client.registration.<id>.*` and `spring.security.oauth2.client.provider.<id>.*` (needed by `oauth2-client-registration-id`) are Map-typed, so their sub-keys have no metadata. See the Spring Security OAuth2 client documentation.
- Generic Spring Cloud Stream binding keys under `spring.cloud.stream.bindings.<name>.*` that have no metadata (partitioning, `error-handler-definition`, `header-mode`, and similar) are not enumerated; see the Spring Cloud Stream documentation. Their relevance to this connector was not determined.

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
| `solace_destination` | Destination (String in transform expressions) | R | The topic/queue this message was published to |
| `solace_discardIndication` | Boolean | R | Whether messages were discarded prior to this one |
| `solace_dmqEligible` | Boolean | R/W | Whether the message is eligible to be moved to a Dead Message Queue |
| `solace_expiration` | Long | R/W | UTC expiry time of the message (milliseconds since epoch) |
| `solace_httpContentEncoding` | String | R/W | HTTP content encoding (from HTTP client interaction) |
| `solace_httpContentType` | String | R/W | HTTP content type (from HTTP client interaction). Not available to transform expressions |
| `solace_isReply` | Boolean | R/W | Whether this message is a reply |
| `solace_priority` | Integer | R/W | Message priority (0–255, or -1 if not set) |
| `solace_receiveTimestamp` | Long | R | Time the message was received (ms since epoch) |
| `solace_redelivered` | Boolean | R | Indicates if this message has been delivered before |
| `solace_replyTo` | Destination | R/W | Reply-to destination. Not available to transform expressions |
| `solace_senderId` | String | R/W | Sender identifier |
| `solace_senderTimestamp` | Long | R/W | Send timestamp (ms since epoch) |
| `solace_sequenceNumber` | Long | R/W | Message sequence number |
| `solace_timeToLive` | Long | R/W | Milliseconds before message is discarded or moved to DMQ |
| `solace_userData` | byte[] | R/W | Application-specific user data attached to the message. Not available to transform expressions |
| `solace_replicationGroupMessageId` | ReplicationGroupMessageId | R | Replication group message ID (used as replay start location). Not available to transform expressions |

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

### Header availability in transform expressions

From the connector's header metadata (`solace_header_metadata.json`, `common_header_metadata.json`; read from the jar, not run-tested). The R/W column above describes the binder; transform expressions are narrower:

- **Readable** (`source['headers']`): `solace_applicationMessageId`, `solace_applicationMessageType`, `solace_correlationId`, `solace_deliveryCount`, `solace_destination` (String), `solace_discardIndication`, `solace_dmqEligible`, `solace_expiration`, `solace_httpContentEncoding`, `solace_isReply`, `solace_priority`, `solace_receiveTimestamp`, `solace_redelivered`, `solace_senderId`, `solace_senderTimestamp`, `solace_sequenceNumber`, `solace_timeToLive`.
- **Writable** (`target['headers']`): `scst_targetDestination` (String, dynamic destination; alias "Smart Topic"), `solace_applicationMessageId`, `solace_applicationMessageType`, `solace_correlationId`, `solace_dmqEligible`, `solace_expiration`, `solace_httpContentEncoding`, `solace_isReply`, `solace_priority`, `solace_senderId`, `solace_senderTimestamp`, `solace_sequenceNumber`, `solace_timeToLive`. Not writable: `solace_deliveryCount`, `solace_destination`, `solace_discardIndication`, `solace_receiveTimestamp`, `solace_redelivered`.
- **Not available at all**: `solace_httpContentType`, `solace_replyTo`, `solace_userData`, `solace_replicationGroupMessageId`, and the binder headers `solace_scst_*` (binder-level only).
- **Reserved** (cannot be read or written): `acknowledgmentCallback`, `id`, `timestamp`, `contentType`, `replyChannel`, `errorChannel`, `sourceData`, `reactorContext`, `scst_partition`, `scst_partitionOverride`, `scst_nativeHeadersPresent`, `scst_version`.
- **Limits**: at most 100000 target headers; custom (non-listed) source and target headers are allowed (the disable flags are `false`).

---

## Verification Checklist

Rows and sections marked **[unverified]** are not covered by the metadata in the `3.2.4` jar (behaviour claims, runtime JSON, metric names, transform syntax). Property names, types and defaults in the tables were checked against that jar where it has an entry; prose descriptions of behaviour were not independently tested. Use the checks below to verify another release.

Before relying on any unverified row, run one or more of the checks below.

### 1. Mechanical diff against the bundled property catalog (recommended)

Every bundled library ships `META-INF/spring-configuration-metadata.json`. The connector is a Spring Boot fat jar, so the files sit in the nested jars under `BOOT-INF/lib/`:

```bash
J=pubsubplus-connector-ibmmq-3.2.4.jar
mkdir -p x && unzip -qo "$J" 'BOOT-INF/lib/*.jar' -d x
for j in x/BOOT-INF/lib/*.jar; do
  unzip -p "$j" META-INF/spring-configuration-metadata.json 2>/dev/null \
    | jq -c --arg j "$(basename "$j")" '.properties[] | {jar:$j,name,type,defaultValue,deprecation}'
done > catalog.jsonl

# the connector's own baked-in defaults
unzip -p "$J" BOOT-INF/classes/application.yml
unzip -p x/BOOT-INF/lib/pubsubplus-connector-framework-*.jar com/solace/connector/core/properties/override/default.yml
```

For a Docker image, `docker create` and `docker cp "$CID:/app" .` first, then run the same loop over the copied jar.

A `defaultValue` of null means the metadata records no default. `default.yml` and the connector's `application.yml` override the metadata for the keys listed in [Section 7](#7-solace-binding-level-options-consumer--producer) and [property-reference-3.2.4.md](property-reference-3.2.4.md).

> [!TIP]
> `generate-env-reference.ps1` (this folder) automates a similar check across **all** jars in an image and renders the full catalog to `env-reference-<tag>.md`.

### 2. Live actuator introspection (verifies the JSON samples in [Section 12](#12-spring-actuator--management-endpoint))

```bash
# Minimal run against a reachable Solace broker + IBM MQ (or stubs)
docker run --rm -p 8090:8090 \
  -v "$PWD/application.yml:/app/external/spring/config/application.yml" \
  solace/solace-pubsub-connector-ibmmq:<tag>

# In another terminal:
curl -s http://localhost:8090/actuator | jq
curl -s http://localhost:8090/actuator/health | jq
curl -s http://localhost:8090/actuator/info | jq
curl -s http://localhost:8090/actuator/leaderelection | jq
curl -s http://localhost:8090/actuator/workflows | jq
```

### 3. GitHub source spot-check

For any unverified row, open the corresponding `SolaceConsumerProperties.java` / `SolaceProducerProperties.java` / `SolaceCommonProperties.java` in the repo on the tag that matches the Solace Spring Cloud version bundled by your connector release (3.2.4: binder `6.1.1`; not `master`) and confirm the field exists with the stated default and annotations.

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
| IBM MQ WMQConstants | https://www.ibm.com/docs/en/ibm-mq/9.4?topic=jms-wmqconstants |
| Solace Spring Cloud Stream Binder | https://github.com/SolaceProducts/solace-spring-cloud/tree/master/solace-spring-cloud-starters/solace-spring-cloud-stream-starter |
| Solace Spring Cloud Stream Properties | https://github.com/SolaceProducts/solace-spring-cloud/blob/master/solace-spring-cloud-stream-binder/solace-spring-cloud-stream-binder-core/src/main/java/com/solace/spring/cloud/stream/binder/properties/ |
| Solace Message Headers (SolaceHeaders) | https://github.com/SolaceProducts/solace-spring-cloud/blob/master/solace-spring-cloud-stream-binder/solace-spring-cloud-stream-binder-core/src/main/java/com/solace/spring/cloud/stream/binder/messaging/SolaceHeaders.java |
