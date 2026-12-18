# Solace PubSub+ Connector for Database (SQL) 1.5.0 -- Property Reference

Every configuration key that matters when the connector runs as a MySQL sink, plus the keys of the bundled libraries.
The step-by-step guide is [doc.md](doc.md).

Read from image `pubsubplus-connector-database-sql:v1.5.0` (jar `pubsubplus-connector-database-sql-1.5.0-SNAPSHOT`, built 2026-12-16). Nothing from the jar was executed.

## How to read this file

- **Key spelling.** Keys are shown in kebab-case. camelCase is equivalent (`batch-max-size` = `batchMaxSize`); vendor samples mostly use camelCase. Mapper-file keys ([1.5](#15-mapper-file)) are the exception: copy them exactly.
- **Default** is the default recorded in the jar. `_(none)_` means the jar records no default; it does not prove the value is empty.
- **Sections 1.x** are curated. The jar carries no descriptions for the database binder, so these were written from its class and log-message text and from a working sink configuration. A row tagged **[unverified]** was deduced from the jar only and has not been run.
- **Section 2** is generated from each library's `META-INF/spring-configuration-metadata.json`; descriptions are the library's own.
- Keys inside maps (`entities`, `api-properties`, `workflows`, `bindings`) are open-ended.

## Bundled libraries

| Library | Version |
|---|---|
| `spring-cloud-stream-binder-db-sql` (database binder) | 1.5.0-SNAPSHOT |
| `solace-transformation-engine` (mapper files) | 1.4.4 |
| `pubsubplus-connector-framework` | 4.4.2 |
| `spring-cloud-stream-binder-solace` | 6.2.0 |
| `solace-java-spring-boot-autoconfigure` | 6.0.2 |
| `sol-jcsmp` | 10.30.2 |
| Spring Boot / Spring Cloud Stream | 4.2.0 / 5.1.0 |
| HikariCP | 7.1.0 |
| JDBC drivers | MySQL Connector/J 8.4.0, PostgreSQL 42.7.12, SQL Server 12.8.2, Oracle ojdbc8 19.3 |

---

## 1. Sink properties (Solace -> MySQL)

### 1.1 Data source

**Prefix:** `solace-persistence.datasource.*`

| Key | Type | Default | Description |
|---|---|---|---|
| `url` | String | _(none)_ | JDBC URL: `jdbc:mysql://<host>:<port>/<database>`. Add `?rewriteBatchedStatements=true` so the driver sends each batch as one multi-row insert |
| `username` | String | _(none)_ | Database user |
| `password` | String | _(none)_ | Database password |
| `driver-class-name` | String | _(none)_ | `com.mysql.cj.jdbc.Driver` for MySQL (driver is bundled) |
| `max-db-retry` | Integer | `10` | Attempts to reach the database before giving up |
| `db-retry-wait-milliseconds` | Long | `3000` | Wait between attempts (ms) |
| `incremental-retry-cycle` | Integer | `3` | Retry back-off growth setting **[unverified]** |
| `incremental-time` | Long | `3000` | Retry back-off growth setting (ms) **[unverified]** |
| `number-of-incremental-time` | Integer | `5` | Retry back-off growth setting **[unverified]** |
| `hikari.*` | - | HikariCP defaults | Any HikariCP pool setting: `maximum-pool-size`, `minimum-idle`, `connection-timeout`, `idle-timeout`, `max-lifetime`, ... |
| `region` | String | _(none)_ | When set, an AWS RDS IAM data source is used instead of password login **[unverified]** |
| `name`, `generate-unique-name`, `unique-name`, `jndi-name`, `type`, `embedded-database-connection`, `xa.*` | - | _(none)_ | Standard Spring Boot data-source keys; not needed for MySQL |

### 1.2 Sink behaviour

**Prefix:** `solace-persistence.sink.*`

| Key | Type | Default | Description |
|---|---|---|---|
| `db-crud-mode` | String | `SQL` | How rows are written. Use `sql`. An unsupported value stops startup with `invalid dbCrudMode value` |
| `payload-format` | String | `xml` | Format of the incoming payload: `json` or `xml`. Set `json` for JSON messages |
| `ignore-missing-source-field` | Boolean | `true` | A mapper `source-xpath` that is absent from the message binds `ignored-source-field-default` instead of failing the message |
| `ignored-source-field-default` | String | `null` | Value bound for an absent field. `null` stores SQL `NULL` |
| `enable-downgrade-to-single-mode` | Boolean | `false` | When a batch fails, retry its messages one by one so only the bad ones fail |
| `redirect-on-fail-enable` | Boolean | `false` | Republish a message whose SQL fails to the redirect topic, then acknowledge the original |
| `redirect-topic-pattern` | String | `RD/${TOPIC}` | Redirect topic; `${TOPIC}` is the original topic. Leave unset to use the default. Spring resolves `${...}` in YAML, so a custom value must escape it (`\${TOPIC}`) **[unverified]** |
| `redirect-on-unknown-topic` | Boolean | `false` | Also redirect a message whose topic matches no `topics` entry **[unverified]** |
| `enable-d-m-q-retry` | Boolean | `false` | camelCase `enableDMQRetry`. Leave failed DMQ-eligible messages to the broker's redelivery and dead message queue. Needs a transform that copies the `solace_dmqEligible` header **[unverified]** |
| `ignore-missing-json-node-prefix` | Boolean | `false` | Tolerate a missing `json-node-prefix` node instead of failing with `Specified jsonNodePrefix node [...] is missing!` **[unverified]** |
| `enable-illegal-backslash-escaping` | Boolean | `false` | Repair invalid backslash escapes in the JSON payload before parsing **[unverified]** |
| `payload-as-raw` | Boolean | `false` | _(no description in the jar)_ **[unverified]** |
| `special-console-log` | Boolean | `false` | _(no description in the jar)_ **[unverified]** |

### 1.3 Sink binding

**Prefix:** `solace-db-sql.bindings.<output-N>.producer.*` for one binding, or `solace-db-sql.default.producer.*` for all.

| Key | Type | Default | Description |
|---|---|---|---|
| `entities.<entity>` | Map | _(none)_ | One entry per target table. See [1.4](#14-entities-and-topic-operations) |
| `reset-statistics` | Boolean | `false` | Start the consumed / inserted / redirected counters at zero and skip reading the statistics queue at startup. Set `true` when `lvq-name` is not used |
| `lvq-name` | String | _(none)_ | Last-value queue holding the sink statistics. Read at startup to restore the counters **[unverified]** |
| `lvq-topic` | String | _(none)_ | Topic the statistics are published to after each batch. If publishing keeps failing the connector shuts down **[unverified]** |
| `enable-transform-engine-parse` | Boolean | `true` | Use the mapper file to turn the message into SQL parameters |
| `db-connector-timestamp-format` | String | `yyyy/dd/MM HH:mm:ss.SSS` | Format used to parse date values from the payload. Note the default is day before month **[unverified]** |
| `db-msg-header-timestamp-format` | String | `yyyy/dd/MM HH:mm:ss.SSS` | Format used for date values taken from message headers **[unverified]** |
| `db-connector-blob-encoding` | String | `BASE64` | Encoding of binary column values in the payload (`BASE64` or `HEX`) **[unverified]** |
| `ignore-escape-columns[]` | List | _(none)_ | Columns exempt from special-character escaping. Each item: `json-path`, `column-name` **[unverified]** |
| `special-parse-columns[]` | List | _(none)_ | Columns with special parsing. Each item: `json-path`, `column-name`, `parse-type` (`DATE_START_WITH_ZERO`) **[unverified]** |
| `skip-sql-execution` | Boolean | `false` | Map messages but do not execute the SQL **[unverified]** |
| `topic-sql-map` | Map | _(none)_ | Older topic-to-SQL shorthand; use `entities` **[unverified]** |
| `enable-mss`, `enable-transform-engine-id`, `message-header-track-id`, `test` | - | `false` / _(none)_ | _(no description in the jar)_ **[unverified]** |

### 1.4 Entities and topic operations

**Prefix:** `solace-db-sql.bindings.<output-N>.producer.entities.<entity>.*`

`<entity>` is a name you choose. It must match the mapper file name (`event_<entity>_mapper.yml`) and the first segment of every mapper `target-xpath`.

| Key | Type | Description |
|---|---|---|
| `topic-operations.<label>.topics[]` | List\<String\> | Topic patterns this operation handles. `*` matches one level; `>` matches all remaining levels (**[unverified]** for `>`) |
| `topic-operations.<label>.sql` | String | SQL statement with `:name` parameters. Each `:name` is filled from the mapper entry whose `target-xpath` is `<entity>/<name>` |
| `topic-operations.<label>.operation` | enum | `insert`, `update`, `delete` or `query`. Samples use the kind as `<label>` and leave this unset |
| `topic-operations.<label>.procedure-name` | String | Stored procedure to call instead of `sql` **[unverified]** |
| `topic-operations.<label>.json-node-prefix` | String | Payload node used as the root for this operation **[unverified]** |
| `columns[]` | List | Per-column type hints. Each item: `column`, `data-type`, `date-format` **[unverified]** |
| `custom-params-from-json-node[]` | List | Extra SQL parameters read from a payload node. Each item: `column-key`, `json-node`, `data-type` (default `string`) **[unverified]** |
| `entity-key` | String | _(no description in the jar)_ **[unverified]** |

### 1.5 Mapper file

**File:** `mapper/event_<entity>_mapper.yml`, in the same directory as `application-operator.yml`. These keys are read literally; do not change their spelling.

| Key | Values | Description |
|---|---|---|
| `solace-connector-mapper.mapper-metadata.escape-special-characters` | `true` / `false` | Escape special characters in mapped values |
| `solace-connector-mapper.mapper-metadata.schema-type` | blank | Leave blank |
| `solace-connector-mapper.mapper-metadata.encrypted` | blank | Leave blank |
| `solace-connector-mapper.payload-mapper.<label>` | - | One entry per SQL parameter. `<label>` is free text (vendor samples use `mapper-name0`, `mapper-name1`, ...) |
| `...<label>.source-xpath` | path | Where the value comes from. `a/b/c` = JSON field `a.b.c`; `$_header/<header>` = a message header; `$_payload` = the whole body |
| `...<label>.source-datatype` | blank | Leave blank |
| `...<label>.target-xpath` | `<entity>/<name>` | The SQL parameter `:name` this value fills |
| `...<label>.target-datatype` | blank, `json-string` | `json-string` stores a JSON object as text (use with `$_payload`). `string-array` also exists in the engine **[unverified]** |
| `...<label>.default-value`, `ignore-if-key-not-present`, `ignore-if-value-is-null` | - | Optional keys found in the engine **[unverified]** |

### 1.6 Bindings

**Prefix:** `spring.cloud.stream.bindings.<input-N|output-N>.*`. `<N>` is 0 to 19 and ties `input-<N>` and `output-<N>` to workflow `<N>`.

| Key | Type | Default | Description |
|---|---|---|---|
| `destination` | String | _(none)_ | `input-<N>`: name of an existing queue. `output-<N>`: a label for the sink binding; tables are chosen by `topics`, not by this value |
| `binder` | String | _(none)_ | `solace` for `input-<N>`, `solace-db-sql` for `output-<N>`. Required: there is no default binder |
| `group` | String | `group-<N>` (connector `application.yml`) | Not part of the queue name in this connector; leave unset |
| `consumer.batch-mode` | Boolean | `false` | `true` delivers messages in batches, so each batch is one JDBC batch |
| `consumer.concurrency` | Integer | `1` | Consumer threads on the queue. More than 1 loses message order |
| `consumer.max-attempts` | Integer | `1` (framework `default.yml`; Spring default 3) | In-process delivery attempts |

---

## 2. Library properties (generated from the jar metadata)

### Workflows

Prefix `solace.connector.workflows.<N>.` for one workflow, or `solace.connector.default.workflow.` for all. `<N>` is 0 to 19.

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `acknowledgment.back-pressure-threshold` | `Long` | `-1` | The number of outstanding messages with unresolved acknowledgments required to trigger the back-pressure strategy of blocking the message flow. Set to -1 to disable back-pressure. | - |
| `acknowledgment.publish-async` | `Boolean` | `true` | If true, publish acknowledgments are processed asynchronously if possible. | - |
| `acknowledgment.publish-timeout` | `Long` | `10` | Timeout in milliseconds to wait for a publish acknowledgment. Set to -1 to wait forever. | - |
| `dead-message-queue.binding` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `dead-message-queue.enabled` | `Boolean` | `false` | _(no description in metadata)_ | - |
| `enabled` | `Boolean` | `false` | If true, the workflow is enabled. | - |
| `input-bindings` | `List<String>` | _(none)_ | The input bindings from which this workflow will consume its messages. Currently, only supports one consumer binding. | - |
| `name` | `String` | _(none)_ | A human-readable name for this workflow. | - |
| `output-bindings` | `List<String>` | _(none)_ | The output bindings to which this workflow will deliver its messages. Currently, only supports one producer binding. | - |
| `retry.back-off-initial-interval` | `Long` | `1000` | _(no description in metadata)_ | - |
| `retry.back-off-max-interval` | `Long` | `30000` | _(no description in metadata)_ | - |
| `retry.back-off-multiplier` | `Double` | `1` | _(no description in metadata)_ | - |
| `retry.enabled` | `Boolean` | `false` | _(no description in metadata)_ | - |
| `retry.max-attempts` | `Integer` | `4` | _(no description in metadata)_ | - |
| `transform-headers.expressions` | `Map<String,Expression>` | _(none)_ | <p>A mapping of header names to header value SpEL expressions.</p> The SpEL context contains the headers parameter which can be used to read the input message's headers. | Deprecated; replacement `solace.connector.workflows.<workflowIdx>.transform.*` (Replaced by 'solace.connector.workflows.<workflowIdx>.transform.*' properties.) |
| `transform-payloads.expressions` | `List<TransformPayloadsProperties.PayloadTransformExpression>` | _(none)_ | A list of payload transformation SpEL expressions. | Deprecated; replacement `solace.connector.workflows.<workflowIdx>.transform.*` (Replaced by 'solace.connector.workflows.<workflowIdx>.transform.*' properties.) |
| `transform.enabled` | `Boolean` | _(none)_ | _(no description in metadata)_ | Deprecated (always true unless working with an old micro-integrations that still supports legacy header and payload transforms.) |
| `transform.source-payload.content-type` | `MimeType` | _(none)_ | _(no description in metadata)_ | - |
| `transform.target-payload.content-type` | `MimeType` | _(none)_ | _(no description in metadata)_ | - |

### Management session and leader election

Prefix `solace.connector.management.`. Only needed when `leader-election.mode` is not `standalone`.

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `leader-election.fail-over.back-off-initial-interval` | `Long` | `1000` | The initial interval (milliseconds) to back-off when retrying a fail-over. | - |
| `leader-election.fail-over.back-off-max-interval` | `Long` | `10000` | The maximum interval (milliseconds) to back-off when retrying a fail-over. | - |
| `leader-election.fail-over.back-off-multiplier` | `Double` | `2` | The multiplier to apply to the back-off interval between each retry of a fail-over. | - |
| `leader-election.fail-over.max-attempts` | `Integer` | `3` | The maximum number of attempts to perform a fail-over. | - |
| `leader-election.mode` | `LeaderElectionProperties.LeaderElectionMode` | `standalone` | The connector's leader election mode. | - |
| `queue` | `String` | _(none)_ | The management queue name. | - |
| `session.client-name` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.client-password` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.client-username` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.connect-retries` | `Integer` | _(none)_ | _(no description in metadata)_ | - |
| `session.connect-retries-per-host` | `Integer` | _(none)_ | _(no description in metadata)_ | - |
| `session.host` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.msg-vpn` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.oauth2-client-registration-id` | `String` | _(none)_ | _(no description in metadata)_ | - |
| `session.reconnect-retries` | `Integer` | _(none)_ | _(no description in metadata)_ | Connector sets `-1` (framework `default.yml`) |
| `session.reconnect-retry-wait-in-millis` | `Integer` | _(none)_ | _(no description in metadata)_ | - |

### Management endpoint security

Prefix `solace.connector.security.`. Each `users[<i>]` entry has `name`, `password` and optional `roles` (`admin` = read/write; none = read-only).

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `csrf-enabled` | `Boolean` | `false` | This option is currently unsupported. CSRF is always disabled. | - |
| `enabled` | `Boolean` | `true` | If true, security is enabled. Otherwise, anyone has access to the connector's endpoints. | - |
| `users` | `List<ConnectorSecurityProperties.User>` | _(none)_ | _(no description in metadata)_ | - |

### Solace broker session

Prefix `solace.java.`. Any JCSMP session property can also be set under `solace.java.api-properties.<name>` (connector `application.yml` sets `pub_ack_window_size: 150`).

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `client-name` | `String` | _(none)_ | The client name to use when connecting to Solace Message Router. This must be unique. If absent, the API will generate a reasonable client name. | - |
| `client-password` | `String` | _(none)_ | Solace Message Router Client Password. This field is always used in non cloud deployments. Under a cloud deployment this field is used when the cloud expected value was not provided (null). | - |
| `client-username` | `String` | `spring-default-client-username` | Solace Message Router Client Username. This field is always used in non cloud deployments. Under a cloud deployment this field is used when the cloud expected value was not provided (null). | - |
| `connect-retries` | `Integer` | `1` | The number of times to attempt and retry a connection to the host Solace Message Router (or list of routers) during initial connection setup. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - |
| `connect-retries-per-host` | `Integer` | `20` | When using a host list for the HOST property, this property defines how many times to try to connect or reconnect to a single host before moving to the next host in the list. NOTE: This property works in conjunction with the connect and reconnect retries settings; it does not replace them. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - |
| `host` | `String` | `localhost` | Solace Message Router Host address. Port is optional and intelligently defaulted by the Solace Java API. | - |
| `msg-vpn` | `String` | `default` | Solace Message Router Message-VPN. | - |
| `oauth2-client-registration-id` | `String` | _(none)_ | The Spring Security OAuth2 Client Registration Id <code>spring.security.oauth2.client.registration.&lt;registration-id&gt;</code> to use for OAuth2 token retrieval. This field is required when the Solace session is configured to use OAuth2 via <code>solace.java.apiProperties.authentication_scheme=AUTHENTICATION_SCHEME_OAUTH2</code> | - |
| `reconnect-retries` | `Integer` | `-1` | The number of times to attempt to reconnect to the host Solace Message Router (or list of routers) after an initial connected session goes down. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - |
| `reconnect-retry-wait-in-millis` | `Integer` | `3000` | How much time in (MS) to wait between each attempt to connect or reconnect to a host. If a connect or reconnect attempt to host is not successful, the API waits for the amount of time set for reconnectRetryWaitInMillis, and then makes another connect or reconnect attempt. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - |

### Solace binder: consumer (queue side of a sink workflow)

Prefix `spring.cloud.stream.solace.bindings.<input-N>.consumer.` for one binding, or `spring.cloud.stream.solace.default.consumer.` for all.

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `add-destination-as-subscription-to-queue` | `Boolean` | `true` | Whether to add the Destination as a subscription to queue during provisioning. | Connector sets `false` (framework `default.yml`) |
| `auto-bind-error-queue` | `Boolean` | `false` | Whether to automatically create a durable error queue to which messages will be republished when message processing failures are encountered. Only applies once all internal retries have been exhausted. | - |
| `batch-max-size` | `Integer` | `255` | <p>The maximum number of messages per batch.</p> <p>Only applicable when batchMode is true.</p> | - |
| `batch-timeout` | `Integer` | `5000` | <p>The maximum wait time in milliseconds to receive a batch of messages. If this timeout is reached, then the messages that have already been received will be used to create the batch. A value of 0 means wait forever.</p> <p>Only applicable when batchMode is true.</p> | - |
| `batch-wait-strategy` | `BatchWaitStrategy` | `respect-timeout` | The waiting strategy for accumulating batches. | Connector sets `immediate` (framework `default.yml`) |
| `endpoint-type` | `EndpointType` | `queue` | The type of endpoint messages are consumed from. | - |
| `error-msg-dmq-eligible` | `Boolean` | _(none)_ | The eligibility for republished messages to be moved to a Dead Message Queue. | - |
| `error-msg-ttl` | `Long` | _(none)_ | The number of milliseconds before republished messages are discarded or moved to a Dead Message Queue. | - |
| `error-queue-access-type` | `Integer` | _(none)_ | Access type for the error queue. | - |
| `error-queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the error queue. | - |
| `error-queue-max-delivery-attempts` | `Long` | `3` | Maximum number of attempts to send a failed message to the error queue. When all delivery attempts have been exhausted, the failed message will be requeued. | - |
| `error-queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on the error queue. (Zero means retry forever). | - |
| `error-queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the error queue. | - |
| `error-queue-name-expression` | `String` | `'scst/error/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the error queue's name. Modifying this can cause naming conflicts between the error queue names. While the default SpEL expression will consistently return a value adhering to <<Generated Queue Name Syntax>>, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | - |
| `error-queue-permission` | `Integer` | _(none)_ | Permissions for the error queue. | - |
| `error-queue-quota` | `Integer` | _(none)_ | Message spool quota for the error queue. | - |
| `error-queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the error queue respects Message TTL. | - |
| `header-exclusions` | `List<String>` | _(none)_ | The list of headers to exclude when converting consumed Solace message to Spring message. | - |
| `header-name-mapping` | `Map<String,String>` | _(none)_ | Mapping from Solace message user property names to Spring message header names. Useful for retaining Solace message user properties that have the same names as reserved Spring message headers, such as timestamp, id, contentType, etc. | - |
| `polled-consumer-wait-time-in-millis` | `Integer` | `100` | Maximum wait time for polled consumers to receive a message from their consumer group queue. <p>Only applicable when batchMode is false.</p> | - |
| `provision-durable-queue` | `Boolean` | `true` | Whether to provision durable queues for non-anonymous consumer groups. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector sets `false` (framework `default.yml`) |
| `provision-error-queue` | `Boolean` | `true` | Whether to provision durable queues for error queues when autoBindErrorQueue is true. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector sets `false` (framework `default.yml`) |
| `queue-access-type` | `Integer` | _(none)_ | Access type for the consumer group queue. | - |
| `queue-additional-subscriptions` | `String[]` | `[]` | An array of additional topic subscriptions to be applied on the consumer group queue. These subscriptions may also contain wildcards. | - |
| `queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the consumer group queue. | - |
| `queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on consumer group queue. (Zero means retry forever). | - |
| `queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the consumer group queue. | - |
| `queue-name-expression` | `String` | `'scst/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the consumer group's queue name. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to <<Generated Queue Name Syntax>>, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | Connector sets `"destination"` (framework `default.yml`): the binding `destination` is the queue name |
| `queue-permission` | `Integer` | _(none)_ | Permissions for the consumer group queue. | - |
| `queue-quota` | `Integer` | _(none)_ | Message spool quota for the consumer group queue. | - |
| `queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the consumer group queue respects Message TTL. | - |
| `selector` | `String` | _(none)_ | A SQL-92 selector expression to use for selection of messages for consumption. Max of 2000 characters. | - |
| `trace-context-propagation` | `Boolean` | `false` | Whether to map the SMF message's native trace context to and from the W3C traceparent, tracestate and baggage message headers. When disabled, those headers are handled like any other header (as SMF user properties). | Connector sets `${management.tracing.export.enabled:false}` (framework `default.yml`) |
| `transacted` | `Boolean` | `false` | When set to true, messages will be received/sent using local transactions. The maximum transaction size is 256 messages. | - |

### Solace binder: producer (source mode only)

Prefix `spring.cloud.stream.solace.bindings.<output-N>.producer.`. Used only when the Solace broker is the target (database -> Solace).

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `add-destination-as-subscription-to-queue` | `Boolean` | `true` | Whether to add the Destination as a subscription to queue during provisioning. | - |
| `destination-type` | `DestinationType` | `topic` | The type of destination messages are published to. | - |
| `header-exclusions` | `List<String>` | _(none)_ | The list of headers to exclude from the published message. Excluding Solace message headers is not supported. | Connector sets `[id]` (framework `default.yml`) |
| `header-name-mapping` | `Map<String,String>` | _(none)_ | Mapping from Spring message header names to Solace message user property names. | - |
| `header-type-compatibility` | `SmfMessageHeaderWriteCompatibility` | `native-only` | The compatibility mode for message headers when they're being written to the SMF message. @deprecated since 6.0.0, scheduled for removal. Only headers which are natively supported by SMF are allowed to be written. Unsupported types will throw an exception. | Deprecated |
| `nonserializable-header-convert-to-string` | `Boolean` | `false` | When set to true, irreversibly convert non-serializable headers to strings. An exception is thrown otherwise. Only applies when #headerTypeCompatibility is set to SmfMessageHeaderWriteCompatibility#SERIALIZE_AND_ENCODE_NON_NATIVE_TYPES. @deprecated since 6.0.0, scheduled for removal. | Deprecated |
| `payload-type-compatibility` | `SmfMessagePayloadWriteCompatibility` | `native-only` | The compatibility mode for message payloads when they're being written to the SMF message. @deprecated since 6.0.0, scheduled for removal. Only payloads which are natively supported by SMF are allowed to be written. Unsupported types will throw an exception. | Deprecated |
| `provision-durable-queue` | `Boolean` | `true` | Whether to provision durable queues for non-anonymous consumer groups. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector sets `false` (framework `default.yml`) |
| `queue-access-type` | `Integer` | _(none)_ | Access type for the consumer group queue. | - |
| `queue-additional-subscriptions` | `Map<String,String[]>` | _(none)_ | A mapping of required consumer groups to arrays of additional topic subscriptions to be applied on each consumer group's queue. These subscriptions may also contain wildcards. | - |
| `queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the consumer group queue. | - |
| `queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on consumer group queue. (Zero means retry forever). | - |
| `queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the consumer group queue. | - |
| `queue-name-expression` | `String` | `'scst/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the consumer group's queue name. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to <<Generated Queue Name Syntax>>, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | - |
| `queue-name-expressions-for-required-groups` | `Map<String,String>` | _(none)_ | A mapping of required consumer groups to queue name SpEL expressions. By default, queueNameExpression will be used to generate a required group's queue name if it isn't specified within this configuration option. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to <<Generated Queue Name Syntax>>, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | - |
| `queue-permission` | `Integer` | _(none)_ | Permissions for the consumer group queue. | - |
| `queue-quota` | `Integer` | _(none)_ | Message spool quota for the consumer group queue. | - |
| `queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the consumer group queue respects Message TTL. | - |
| `trace-context-propagation` | `Boolean` | `false` | Whether to map the SMF message's native trace context to and from the W3C traceparent, tracestate and baggage message headers. When disabled, those headers are handled like any other header (as SMF user properties). | Connector sets `${management.tracing.export.enabled:false}` (framework `default.yml`) |
| `transacted` | `Boolean` | `false` | When set to true, messages will be received/sent using local transactions. The maximum transaction size is 256 messages. | - |

### Solace binder: session

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|

### Solace binder: health

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `solace.health-check.connection.reconnect-attempts-until-down` | `Long` | `0` | <p>The number of session reconnect attempts until the health goes DOWN. This will happen regardless if the underlying session is actually still reconnecting. Setting this to 0 will disable this feature.</p> <p>This feature operates independently of the PubSub+ session reconnect feature. Meaning that if PubSub+ session reconnect is configured to retry less than the value given to this property, then this feature effectively does nothing.</p> | - |

### Spring Cloud Stream core (non-Solace keys)

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `spring.cloud.stream.binders` | `Map<String,BinderProperties>` | _(none)_ | Additional per-binder properties (see BinderProperties) if more than one binder of the same type is used (i.e., connect to multiple instances of RabbitMq). Here you can specify multiple binder configurations, each with different environment settings. For example; spring.cloud.stream.binders.rabbit1.environment. . . , spring.cloud.stream.binders.rabbit2.environment. . . | - |
| `spring.cloud.stream.binding-retry-interval` | `Integer` | `30` | Retry interval (in seconds) used to schedule binding attempts. Default: 30 sec. | - |
| `spring.cloud.stream.bindings` | `Map<String,BindingProperties>` | _(none)_ | Additional binding properties (see BinderProperties) per binding name (e.g., 'input`). For example; This sets the content-type for the 'input' binding of a Sink application: 'spring.cloud.stream.bindings.input.contentType=text/plain' | - |
| `spring.cloud.stream.default-binder` | `String` | _(none)_ | The name of the binder to use by all bindings in the event multiple binders available (e.g., 'rabbit'). | Connector sets `undefined` (connector `application.yml`): every binding must name its `binder` |
| `spring.cloud.stream.default.binder` | `String` | `none` | The name of the default binder to use when multiple binders are present | - |
| `spring.cloud.stream.default.consumer.concurrency` | `String` | `none` | Default concurrency settings | - |
| `spring.cloud.stream.default.content-type` | `String` | `none` | The name of the default content type to apply for Message conversion | - |
| `spring.cloud.stream.default.group` | `String` | `none` | The name of the default consumer group | - |
| `spring.cloud.stream.dynamic-destination-cache-size` | `Integer` | `10` | The maximum size of Least Recently Used (LRU) cache of dynamic destinations. Once this size is reached, new destinations will trigger the removal of old destinations. Default: 10 | - |
| `spring.cloud.stream.function.autodetect` | `Boolean` | `true` | Auto-discovers and binds a single function. However, it is primarily used to disable function auto-discovery. | Connector sets `false` (connector `application.yml`) |
| `spring.cloud.stream.function.bindings` | `Map<String,String>` | _(none)_ | _(no description in metadata)_ | - |
| `spring.cloud.stream.input-bindings` | `String` | _(none)_ | A semi-colon delimited string to explicitly define input bindings (specifically for cases when there is no implicit trigger to create such bindings such as Function, Supplier or Consumer). | Connector sets `input-0` .. `input-19` (connector `application.yml`) |
| `spring.cloud.stream.instance-count` | `Integer` | `1` | The number of deployed instances of an application. Default: 1. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-count" where 'foo' is the name of the binding. | - |
| `spring.cloud.stream.instance-index` | `Integer` | `0` | The instance id of the application: a number from 0 to instanceCount-1. Used for partitioning and with Kafka. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-index" where 'foo' is the name of the binding. | - |
| `spring.cloud.stream.instance-index-list` | `List<Integer>` | _(none)_ | A list of instance id's from 0 to instanceCount-1. Used for partitioning and with Kafka. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-index-list" where 'foo' is the name of the binding. This setting will override the one set in 'spring.cloud.stream.instance-index' | - |
| `spring.cloud.stream.integration.message-handler-not-propagated-headers` | `String[]` | _(none)_ | Message header names that will NOT be copied from the inbound message. | - |
| `spring.cloud.stream.output-bindings` | `String` | _(none)_ | A semi-colon delimited string to explicitly define output bindings (specifically for cases when there is no implicit trigger to create such bindings such as Function, Supplier or Consumer). | Connector sets `output-0` .. `output-19` (connector `application.yml`) |
| `spring.cloud.stream.override-cloud-connectors` | `Boolean` | `false` | This property is only applicable when the cloud profile is active and Spring Cloud Connectors are provided with the application. If the property is false (the default), the binder detects a suitable bound service (for example, a RabbitMQ service bound in Cloud Foundry for the RabbitMQ binder) and uses it for creating connections (usually through Spring Cloud Connectors). When set to true, this property instructs binders to completely ignore the bound services and rely on Spring Boot properties (for example, relying on the spring.rabbitmq.* properties provided in the environment for the RabbitMQ binder). The typical usage of this property is to be nested in a customized environment when connecting to multiple systems. | - |
| `spring.cloud.stream.pollable-source` | `String` | `none` | A semi-colon delimited list of binding names of pollable sources. Binding names follow the same naming convention as functions. For example, name '...pollable-source=foobar' will be accessible as 'foobar-iin-0'' binding | - |
| `spring.cloud.stream.sendto.destination` | `String` | `none` | The name of the header used to determine the name of the output destination | - |

### Custom actuator endpoints

| Key | Type | Default | Description | Notes |
|---|---|---|---|---|
| `management.endpoint.bindings.access` | `Access` | `unrestricted` | Permitted level of access for the bindings endpoint. | - |
| `management.endpoint.bindings.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - |
| `management.endpoint.channels.access` | `Access` | `unrestricted` | Permitted level of access for the channels endpoint. | - |
| `management.endpoint.channels.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - |
| `management.endpoint.leaderelection.access` | `Access` | `unrestricted` | Permitted level of access for the leaderelection endpoint. | - |
| `management.endpoint.leaderelection.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - |
| `management.endpoint.workflows.access` | `Access` | `unrestricted` | Permitted level of access for the workflows endpoint. | - |
| `management.endpoint.workflows.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - |

### Database binder: health

| Key | Type | Default | Notes |
|---|---|---|---|
| `solace-db-binder.health-check.interval` | `Long` | `10000` | - |
| `solace-db-binder.health-check.reconnect-attempts-until-down` | `Long` | `10` | - |

### Source mode: database polling (`solace-persistence.source.*`)

Prefix `solace-persistence.source.`. The metadata carries no descriptions for these keys.

| Key | Type | Default | Notes |
|---|---|---|---|
| `buffer-wait-seconds` | `Integer` | `5` | - |
| `db-query-mode` | `PullConfig.QueryMode` | `sql` | - |
| `enable-benchmark-info` | `Boolean` | `false` | - |
| `enable-buffered-jpa-batch` | `Boolean` | `true` | - |
| `enable-connector-timestamp` | `Boolean` | `true` | - |
| `enable-database-timestamp` | `Boolean` | `true` | - |
| `enable-retry` | `Boolean` | `true` | - |
| `query-max` | `Integer` | `1000` | - |
| `retry-count` | `Integer` | `3` | - |
| `retry-interval` | `Integer` | `5` | - |
| `send-batch-size` | `Integer` | `1` | - |
| `send-pool-size` | `Integer` | `100` | - |
| `skip-mismatch-error` | `Boolean` | `false` | - |
| `strategy` | `PullConfig.PullingStrategy` | `readingindicator` | - |
| `test` | `Boolean` | `false` | - |
| `time-window` | `Duration` | _(none)_ | - |
| `timestamp-polling` | `Duration` | _(none)_ | - |
| `trigger-interval` | `Duration` | _(none)_ | - |

### Source mode: consumer binding (`solace-db-sql.default.consumer.*`)

Prefix `solace-db-sql.bindings.<input-N>.consumer.` or `solace-db-sql.default.consumer.`. The metadata carries no descriptions for these keys.

| Key | Type | Default | Notes |
|---|---|---|---|
| `child-table-key` | `String` | _(none)_ | - |
| `custom-message-headers` | `Map<String,String>` | _(none)_ | - |
| `db-connector-timestamp-format` | `String` | _(none)_ | - |
| `db-msg-header-timestamp-format` | `String` | _(none)_ | - |
| `db-parent-collection` | `String` | _(none)_ | - |
| `db-read-indicator-bridge-failed-value` | `Boolean` | `false` | - |
| `db-read-indicator-bridge-in-progress-value` | `Boolean` | `false` | - |
| `db-read-indicator-column` | `String` | _(none)_ | - |
| `db-read-indicator-column-update-default-value` | `String` | _(none)_ | - |
| `db-read-indicator-column-update-failed-value` | `String` | _(none)_ | - |
| `db-read-indicator-column-update-value-in-progress` | `String` | _(none)_ | - |
| `db-read-indicator-column-update-value-processed` | `String` | _(none)_ | - |
| `db-read-record-sequential-indicator` | `String` | _(none)_ | - |
| `db-read-record-sequential-order` | `SolaceDBConsumerProperties.SequentialOrder` | `asc` | - |
| `db-read-record-timestamp-indicator` | `String` | _(none)_ | - |
| `db-read-time` | `String` | _(none)_ | - |
| `db-tracking-id` | `String` | _(none)_ | - |
| `enable-message-header-track-id` | `String` | _(none)_ | - |
| `enable-mss` | `Boolean` | `false` | - |
| `enable-transform-engine-id` | `Boolean` | `false` | - |
| `entities` | `Map<String,SourceEntityConfig>` | _(none)_ | - |
| `format` | `String` | `xml` | - |
| `lvq-topic` | `String` | _(none)_ | - |
| `message-header-track-id` | `String` | _(none)_ | - |
| `parent-child-mode` | `SolaceDBConsumerProperties.ParentChildMode` | `one2many` | - |
| `parent-child-relation-key` | `String` | _(none)_ | - |
| `properties-enabled` | `Map<String,Boolean>` | _(none)_ | - |
| `sql` | `String` | _(none)_ | - |
| `table-key` | `String` | _(none)_ | - |
| `test` | `Boolean` | `false` | - |
| `topic` | `String` | _(none)_ | - |

---

## 3. Connector baked-in defaults

Values the connector sets before your configuration is read. Your files override them.

| Key | Value | Set by |
|---|---|---|
| `spring.cloud.stream.input-bindings` / `output-bindings` | `input-0` .. `input-19` / `output-0` .. `output-19` | connector `application.yml` |
| `solace.connector.workflows.<N>.input-bindings` / `output-bindings` | `input-<N>` / `output-<N>` for N = 0..19 | connector `application.yml` |
| `spring.cloud.stream.bindings.input-<N>.group` | `group-<N>` | connector `application.yml` |
| `spring.cloud.stream.default-binder` | `undefined` | connector `application.yml` |
| `spring.cloud.stream.function.autodetect` | `false` | connector `application.yml` |
| `solace.java.api-properties.pub_ack_window_size` | `150` (framework `default.yml`: `255`) | connector `application.yml` |
| `management.endpoint.prometheus.enabled` | `false` | connector `application.yml` |
| `spring.cloud.stream.default.consumer.max-attempts` | `1` | framework `default.yml` |
| `spring.cloud.stream.default.consumer.use-native-decoding` / `producer.use-native-encoding` | `true` | framework `default.yml` |
| `spring.cloud.stream.default.consumer.auto-startup` / `producer.auto-startup` | `false` (the workflow starts the bindings) | framework `default.yml` |
| `spring.cloud.stream.solace.default.consumer.queue-name-expression` | `"destination"` | framework `default.yml` |
| `spring.cloud.stream.solace.default.consumer.provision-durable-queue` | `false` | framework `default.yml` |
| `spring.cloud.stream.solace.default.consumer.add-destination-as-subscription-to-queue` | `false` | framework `default.yml` |
| `spring.cloud.stream.solace.default.consumer.provision-error-queue` | `false` | framework `default.yml` |
| `spring.cloud.stream.solace.default.consumer.batch-wait-strategy` | `immediate` | framework `default.yml` |
| `solace.connector.management.session.reconnect-retries` | `-1` | framework `default.yml` |
| `server.port` | `8090` | framework `default.yml` |
| `logging.level.root` | `warn` | framework `default.yml` |
| `management.endpoints.web.exposure.include` | `health,metrics,loggers,logfile,channels,env,workflows,leaderelection,bindings,info` | framework `default.yml` |
| `management.endpoint.env.show-values` | `WHEN_AUTHORIZED` | framework `default.yml` |
| `management.defaults.metrics.export.enabled` | `false` | framework `default.yml` |
| `management.tracing.export.enabled` | `false` | framework `default.yml` |

The bundled `logback.xml` writes to the console and to `log/connector/runtime.log` (relative to the working directory, rolled at 10 MB, 30 days kept). It also declares syslog and Splunk HEC appenders that point at `localhost`. Supply your own file with `logging.config` to change this.

Keys that older binder versions accepted and this build ignores: `queueNamePrefix`, `useGroupNameInQueueName`, `useFamiliarityInQueueName`, `useDestinationEncodingInQueueName`, `provisionSubscriptionsToDurableQueue`. The queue name is the binding `destination`.

## 4. Message headers a transform can read

Read with `source['headers']['<name>']` in `solace.connector.workflows.<N>.transform.expressions`. A header reaches the sink only if an expression copies it to `target['headers']['<name>']`.

| Header | Type | Description |
|---|---|---|
| `solace_destination` | String | Topic the message was published to. The sink needs this one |
| `solace_applicationMessageId` | String | Application message ID |
| `solace_applicationMessageType` | String | Application message type |
| `solace_correlationId` | String | Correlation ID |
| `solace_senderId` | String | Sender ID |
| `solace_senderTimestamp` | Long | Send timestamp (ms since epoch) |
| `solace_receiveTimestamp` | Long | Receive timestamp (ms since epoch) |
| `solace_sequenceNumber` | Long | Sequence number |
| `solace_deliveryCount` | Integer | Times the message has been delivered |
| `solace_redelivered` | Boolean | Whether the broker delivered the message before |
| `solace_dmqEligible` | Boolean | Whether the message may go to a dead message queue |
| `solace_expiration` | Long | Expiry time (ms since epoch) |
| `solace_timeToLive` | Long | Time to live (ms) |
| `solace_priority` | Integer | Priority 0-255, or -1 if unset |
| `solace_isReply` | Boolean | Whether the message is a reply |
| `solace_discardIndication` | Boolean | Whether messages were discarded before this one |
| `solace_httpContentEncoding` | String | HTTP content encoding of a REST-published message |

Message user properties are headers too and are copied the same way.

## 5. Not listed here

Generic Spring Boot keys work as usual and are not repeated: `server.*`, `management.*`, `logging.*`, `spring.ssl.*`.
For YAML basics, environment-variable names, actuator endpoints, logging and TLS bundles see the IBM MQ connector guide, which shares the same connector framework: [../ibmmq/doc.md](../ibmmq/doc.md).
