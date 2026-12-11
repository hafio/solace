# Solace PubSub+ Connector for IBM MQ 3.2.4 -- Property Reference

Generated from the connector jar `pubsubplus-connector-ibmmq-3.2.4.jar` (read-only; nothing from the jar was executed).
Types, defaults, descriptions and deprecations are copied from each bundled library's
`META-INF/spring-configuration-metadata.json`. The curated, explained guide is [doc.md](doc.md).

## How to read this file

- **Default** is the metadata `defaultValue`. `_(none)_` means the metadata records no default -- it does **not** prove the value is empty.
- **Notes** show deprecations and the **connector overrides**: values the connector forces in its own `application.yml` or in the framework's `default.yml`, which win over the library default shown.
- Keys inside **Map** properties (`api-properties`, `additional-properties`, `header-name-mapping`, `workflows`, `bindings`, ...) are open-ended and not listed here.
- Several `ibm.mq.*` names have unusual spellings (`ssl-f-i-p-s-required`, `outbound-s-n-i`, `use-i-b-m-cipher-mappings`, `trace.f-f-d-c-path`). They come from the metadata verbatim; copy them exactly.
- Metadata is generated from Java field initializers, so a few entries carry the literal default `none` (for example `spring.cloud.stream.default.group`). They are shown as read.
- The metadata does not list allowed values (enums) for most keys.

## Bundled libraries (3.2.4)

| Library | Version | Properties with metadata |
|---|---|---|
| `mq-jms-spring-boot-starter` | 4.1.0 | 67 |
| `pubsubplus-connector-framework` | 4.3.15 | 43 |
| `solace-java-spring-boot-autoconfigure` | 6.0.2 | 10 |
| `spring-cloud-stream` | 5.0.4 | 34 |
| `spring-cloud-stream-binder-jms` | 5.0.3 | 13 |
| `spring-cloud-stream-binder-solace-core` | 6.1.1 | 55 |

Other bundled libraries: JCSMP `sol-jcsmp-10.30.2`, Spring Boot `4.1.2`, Spring Cloud Stream `5.0.4`.

## Connector baked-in overrides

These files are inside the jar and apply before your `application.yml`. Values here win over library defaults.

### `BOOT-INF/classes/application.yml` (connector jar; the 100 repetitive `workflows.<N>` blocks are summarised)

```yaml
# ----------------------------------------------------
# INTERNAL CONNECTOR CONFIGURATION
# For Connector Developer use only
# ----------------------------------------------------

spring:
  cloud:
    stream:
      # Default Binding Configuration
      default:
        consumer:
          # [INTERNAL] Prevents issue where mutated nested objects were persisted between local msg retries
          batch-mode: true

solace:
  connector-id: IBMMQ
  java:
    api-properties:
      pub_ack_window_size: 255
  connector:
    default:
      workflow:
        transform:
          # [INTERNAL] For backwards compatibility with legacy transforms
          enabled: false

    workflows:
      # 0..99: input-bindings: [input-N], output-bindings: [output-N]  (summarised)

    security:
      endpoint-access:
        custom-filters:
          default-admin:
            matcher:
              mode: management_request
              method: POST
            access:
              roles:
                - admin

# Spring Management Configuration
management:
  health:
    jms:
      enabled: false # JMS Binder provides its own health check, disable the one from Spring Boot
```

### `com/solace/connector/core/properties/override/default.yml` (in `pubsubplus-connector-framework-4.3.15.jar`)

```yaml
# Configuration default overrides
spring:
  cloud:
    config:
      import-check:
        enabled: false

    function:
      # Disable Spring Cloud Function's single-function name fallback, which silently rewrites
      # any unresolved function name to the sole registered function when only one exists.
      # An unresolved name almost always signals a developer bug that the fallback would hide.
      single-function-fallback-enabled: false

    stream:
      function:

        # Disable Spring Cloud Function auto-discovery to prevent unexpected binding
        # of unrelated Function/Supplier/Consumer beans.
        # This framework uses explicit bindings, not Spring Cloud Function.
        autodetect: false

      # Default Binding Configuration
      default:
        consumer:
          # [INTERNAL] Auto-startup must always be disabled
          auto-startup: false
          retryable-exceptions.java.lang.InterruptedException: false
          # [INTERNAL] Skips Spring's payload conversion
          use-native-decoding: true
          # [INTERNAL] Prevents issue where mutated nested objects were persisted between local msg retries
          max-attempts: 1
        producer:
          # [INTERNAL] Auto-startup must always be disabled
          auto-startup: false
          # [INTERNAL] Producer error channels must always be enabled
          error-channel-enabled: true
          # [INTERNAL] Skips Spring's payload conversion
          use-native-encoding: true

      solace:
        default:
          consumer:
            add-destination-as-subscription-to-queue: false
            batch-wait-strategy: immediate
            provision-durable-queue: false
            provision-error-queue: false
            queue-name-expression: "destination"
          producer:
            header-exclusions:
              - id # Meaningless outside the app.
            provision-durable-queue: false

solace:
  java:
    api-properties:
      pub_ack_window_size: 255
  connector:
    management:
      session:
        reconnect-retries: -1

logging:
  level:
    root: warn

# Spring Management Configuration
management:
  defaults:
    metrics:
      export:
        enabled: false
  endpoints:
    web:
      exposure:
        include: "health,metrics,loggers,logfile,channels,env,workflows,leaderelection,bindings,info"

  endpoint:
    env:
      show-values: WHEN_AUTHORIZED
    health:
      status:
        # Change default order so that RECONNECTING takes precedence over UP and UNKNOWN
        order:
          - DOWN
          - OUT_OF_SERVICE
          - RECONNECTING
          - UP
          - UNKNOWN

server:
  port: 8090
```

The `solaceCloud` profile file (`application-solaceCloud.yml`) sets `solace.connector.default.workflow.transform.enabled: true`, with the comment
"To override the override in application.yml which disables transforms by default". The framework's `default-solaceCloud.yml` sets
`solace.connector.workflows.<N>.dead-message-queue.binding: dmq-output-<N>`. Whether either profile file is active in a plain deployment is [unverified].

### Baked-in keys without a metadata entry

| Key | Value | Source |
|---|---|---|
| `logging.level.root` | `warn` | framework default.yml |
| `solace.connector-id` | `IBMMQ` | connector application.yml |
| `solace.connector.security.endpoint-access.custom-filters.default-admin.access.roles` | `["admin"]` | connector application.yml |
| `solace.connector.security.endpoint-access.custom-filters.default-admin.matcher.method` | `POST` | connector application.yml |
| `solace.connector.security.endpoint-access.custom-filters.default-admin.matcher.mode` | `management_request` | connector application.yml |
| `solace.java.api-properties.pub_ack_window_size` | `255` | connector application.yml |
| `spring.cloud.config.import-check.enabled` | `false` | framework default.yml |
| `spring.cloud.stream.default.consumer.auto-startup` | `false` | framework default.yml |
| `spring.cloud.stream.default.consumer.batch-mode` | `true` | connector application.yml |
| `spring.cloud.stream.default.consumer.max-attempts` | `1` | framework default.yml |
| `spring.cloud.stream.default.consumer.use-native-decoding` | `true` | framework default.yml |
| `spring.cloud.stream.default.producer.auto-startup` | `false` | framework default.yml |
| `spring.cloud.stream.default.producer.error-channel-enabled` | `true` | framework default.yml |
| `spring.cloud.stream.default.producer.use-native-encoding` | `true` | framework default.yml |
| `spring.cloud.stream.default.consumer.retryable-exceptions.java.lang.InterruptedException` | `false` | framework default.yml |

## Properties

### Solace broker session (`solace.java.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `solace.java.client-name` | `String` | _(none)_ | The client name to use when connecting to Solace Message Router. This must be unique. If absent, the API will generate a reasonable client name. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.client-password` | `String` | _(none)_ | Solace Message Router Client Password. This field is always used in non cloud deployments. Under a cloud deployment this field is used when the cloud expected value was not provided (null). | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.client-username` | `String` | `spring-default-client-username` | Solace Message Router Client Username. This field is always used in non cloud deployments. Under a cloud deployment this field is used when the cloud expected value was not provided (null). | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.connect-retries` | `Integer` | `1` | The number of times to attempt and retry a connection to the host Solace Message Router (or list of routers) during initial connection setup. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.connect-retries-per-host` | `Integer` | `20` | When using a host list for the HOST property, this property defines how many times to try to connect or reconnect to a single host before moving to the next host in the list. NOTE: This property works in conjunction with the connect and reconnect retries settings; it does not replace them. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.host` | `String` | `localhost` | Solace Message Router Host address. Port is optional and intelligently defaulted by the Solace Java API. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.msg-vpn` | `String` | `default` | Solace Message Router Message-VPN. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.oauth2-client-registration-id` | `String` | _(none)_ | The Spring Security OAuth2 Client Registration Id spring.security.oauth2.client.registration.&lt;registration-id&gt; to use for OAuth2 token retrieval. This field is required when the Solace session is configured to use OAuth2 via solace.java.apiProperties.authentication_scheme=AUTHENTICATION_SCHEME_OAUTH2 | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.reconnect-retries` | `Integer` | `-1` | The number of times to attempt to reconnect to the host Solace Message Router (or list of routers) after an initial connected session goes down. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - | solace-java-spring-boot-autoconfigure 6.0.2 |
| `solace.java.reconnect-retry-wait-in-millis` | `Integer` | `3000` | How much time in (MS) to wait between each attempt to connect or reconnect to a host. If a connect or reconnect attempt to host is not successful, the API waits for the amount of time set for reconnectRetryWaitInMillis, and then makes another connect or reconnect attempt. This property is optional and defaults to the suggested value when using HA redundant router pairs as documented in the Solace PubSub+ API Developer Guide. | - | solace-java-spring-boot-autoconfigure 6.0.2 |

### Solace binder session health (`solace.health-check.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `solace.health-check.connection.reconnect-attempts-until-down` | `Long` | `0` | The number of session reconnect attempts until the health goes `DOWN`. This will happen regardless if the underlying session is actually still reconnecting. Setting this to `0` will disable this feature. This feature operates independently of the PubSub+ session reconnect feature. Meaning that if PubSub+ session reconnect is configured to retry less than the value given to this property, then this feature effectively does nothing. | - | spring-cloud-stream-binder-solace-core 6.1.1 |

### Workflows (`solace.connector.default.workflow.*`, `solace.connector.workflows.<N>.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `solace.connector.default.workflow.acknowledgment.back-pressure-threshold` | `Long` | `-1` | The number of outstanding messages with unresolved acknowledgments required to trigger the back-pressure strategy of blocking the message flow. Set to -1 to disable back-pressure. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.acknowledgment.publish-async` | `Boolean` | `true` | If true, publish acknowledgments are processed asynchronously if possible. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.acknowledgment.publish-timeout` | `Long` | `10` | Timeout in milliseconds to wait for a publish acknowledgment. Set to -1 to wait forever. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.dead-message-queue.binding` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.dead-message-queue.enabled` | `Boolean` | `false` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.enabled` | `Boolean` | `false` | If `true`, the workflow is enabled. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.input-bindings` | `List<String>` | _(none)_ | The input bindings from which this workflow will consume its messages. Currently, only supports one consumer binding. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.name` | `String` | _(none)_ | A human-readable name for this workflow. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.output-bindings` | `List<String>` | _(none)_ | The output bindings to which this workflow will deliver its messages. Currently, only supports one producer binding. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.retry.back-off-initial-interval` | `Long` | `1000` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.retry.back-off-max-interval` | `Long` | `30000` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.retry.back-off-multiplier` | `Double` | `1` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.retry.enabled` | `Boolean` | `false` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.retry.max-attempts` | `Integer` | `4` | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.transform-headers.expressions` | `Map<String,Expression>` | _(none)_ | A mapping of header names to header value SpEL expressions. The SpEL context contains the `headers` parameter which can be used to read the input message?s headers. | **Deprecated**; since 2.12.13; use `solace.connector.workflows.<workflowIdx>.transform.*`; Replaced by 'solace.connector.workflows. .transform.*' properties.; Map: entry keys are not enumerated | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.transform-payloads.expressions` | `List<PayloadTransformExpression>` | _(none)_ | A list of payload transformation SpEL expressions. | **Deprecated**; since 2.12.13; use `solace.connector.workflows.<workflowIdx>.transform.*`; Replaced by 'solace.connector.workflows. .transform.*' properties. | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.transform.enabled` | `Boolean` | _(none)_ | - | **Deprecated**; since 2.12.13; always true unless working with an old micro-integrations that still supports legacy header and payload transforms.; Connector override (connector application.yml): `false` | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.transform.source-payload.content-type` | `MimeType` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.default.workflow.transform.target-payload.content-type` | `MimeType` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.workflows` | `Map<String,WorkflowProperties>` | _(none)_ | - | Map: entry keys are not enumerated | pubsubplus-connector-framework 4.3.15 |

### Management session and leader election (`solace.connector.management.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `solace.connector.management.leader-election.fail-over.back-off-initial-interval` | `Long` | `1000` | The initial interval (milliseconds) to back-off when retrying a fail-over. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.leader-election.fail-over.back-off-max-interval` | `Long` | `10000` | The maximum interval (milliseconds) to back-off when retrying a fail-over. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.leader-election.fail-over.back-off-multiplier` | `Double` | `2` | The multiplier to apply to the back-off interval between each retry of a fail-over. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.leader-election.fail-over.max-attempts` | `Integer` | `3` | The maximum number of attempts to perform a fail-over. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.leader-election.mode` | `LeaderElectionMode` | `standalone` | The connector?s leader election mode. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.queue` | `String` | _(none)_ | The management queue name. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.client-name` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.client-password` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.client-username` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.connect-retries` | `Integer` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.connect-retries-per-host` | `Integer` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.host` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.msg-vpn` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.oauth2-client-registration-id` | `String` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.reconnect-retries` | `Integer` | _(none)_ | - | Connector override (framework default.yml): `-1` | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.management.session.reconnect-retry-wait-in-millis` | `Integer` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |

### Management security (`solace.connector.security.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `solace.connector.security.csrf-enabled` | `Boolean` | `false` | This option is currently unsupported. CSRF is always disabled. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.security.enabled` | `Boolean` | `true` | If `true`, security is enabled. Otherwise, anyone has access to the connector?s endpoints. | - | pubsubplus-connector-framework 4.3.15 |
| `solace.connector.security.users` | `List<User>` | _(none)_ | - | - | pubsubplus-connector-framework 4.3.15 |

### JMS binder (`jms-binder.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `jms-binder.health-check.interval` | `Long` | `10000` | - | - | spring-cloud-stream-binder-jms 5.0.3 |
| `jms-binder.health-check.reconnect-attempts-until-down` | `Long` | `10` | - | - | spring-cloud-stream-binder-jms 5.0.3 |
| `jms-binder.jndi.connection-factory.name` | `String` | _(none)_ | - | - | spring-cloud-stream-binder-jms 5.0.3 |
| `jms-binder.jndi.connection-factory.password` | `String` | _(none)_ | - | - | spring-cloud-stream-binder-jms 5.0.3 |
| `jms-binder.jndi.connection-factory.user` | `String` | _(none)_ | - | - | spring-cloud-stream-binder-jms 5.0.3 |
| `jms-binder.jndi.context` | `Properties` | _(none)_ | - | Map: entry keys are not enumerated | spring-cloud-stream-binder-jms 5.0.3 |

### JMS binding options (`spring.cloud.stream.jms.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `spring.cloud.stream.jms.bindings` | `Map<String,JmsBindingProperties>` | _(none)_ | - | Map: entry keys are not enumerated | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.consumer.batch-max-size` | `Integer` | `255` | The maximum number of messages that can be grouped together in a single batch. If a consumer polls for messages and none are available, a partial batch is created. | - | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.consumer.destination-type` | `DestinationType` | `unknown` | The type of destination where messages are consumed from. Valid value are [ queue \| topic \| unknown ]. If unspecified, defaults to 'unknown' | - | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.consumer.durable-subscription-name` | `String` | _(none)_ | The name of the shared durable subscription to consume from. The subscription is created on the broker if it doesn't already exist. Applies, and is mandatory, when destination-type=topic | - | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.consumer.transacted` | `Boolean` | `false` | When set to true, messages are received using local transactions. | - | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.producer.destination-type` | `DestinationType` | `unknown` | The type of destination where messages are published to. Valid value are [ queue \| topic \| unknown ]. If unspecified, defaults to 'unknown' | - | spring-cloud-stream-binder-jms 5.0.3 |
| `spring.cloud.stream.jms.default.producer.transacted` | `Boolean` | `true` | When set to true, messages are delivered using local transactions. | - | spring-cloud-stream-binder-jms 5.0.3 |

### Solace binder and binding options (`spring.cloud.stream.solace.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `spring.cloud.stream.solace.binder.session-initialization-mode` | `SessionInitializationMode` | `eager` | - | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.bindings` | `Map<String,SolaceBindingProperties>` | _(none)_ | - | Map: entry keys are not enumerated | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.add-destination-as-subscription-to-queue` | `Boolean` | `true` | Whether to add the Destination as a subscription to queue during provisioning. | Connector override (framework default.yml): `false` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.auto-bind-error-queue` | `Boolean` | `false` | Whether to automatically create a durable error queue to which messages will be republished when message processing failures are encountered. Only applies once all internal retries have been exhausted. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.batch-max-size` | `Integer` | `255` | The maximum number of messages per batch. Only applicable when `batchMode` is `true`. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.batch-timeout` | `Integer` | `5000` | The maximum wait time in milliseconds to receive a batch of messages. If this timeout is reached, then the messages that have already been received will be used to create the batch. A value of `0` means wait forever. Only applicable when `batchMode` is `true`. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.batch-wait-strategy` | `BatchWaitStrategy` | `respect-timeout` | The waiting strategy for accumulating batches. | Connector override (framework default.yml): `immediate` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.endpoint-type` | `EndpointType` | `queue` | The type of endpoint messages are consumed from. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-msg-dmq-eligible` | `Boolean` | _(none)_ | The eligibility for republished messages to be moved to a Dead Message Queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-msg-ttl` | `Long` | _(none)_ | The number of milliseconds before republished messages are discarded or moved to a Dead Message Queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-access-type` | `Integer` | _(none)_ | Access type for the error queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the error queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-max-delivery-attempts` | `Long` | `3` | Maximum number of attempts to send a failed message to the error queue. When all delivery attempts have been exhausted, the failed message will be requeued. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on the error queue. (Zero means retry forever). | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the error queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-name-expression` | `String` | `'scst/error/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the error queue?s name. Modifying this can cause naming conflicts between the error queue names. While the default SpEL expression will consistently return a value adhering to &lt; &gt;, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-permission` | `Integer` | _(none)_ | Permissions for the error queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-quota` | `Integer` | _(none)_ | Message spool quota for the error queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.error-queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the error queue respects Message TTL. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.header-exclusions` | `List<String>` | _(none)_ | The list of headers to exclude when converting consumed Solace message to Spring message. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.header-name-mapping` | `Map<String,String>` | _(none)_ | Mapping from Solace message user property names to Spring message header names. Useful for retaining Solace message user properties that have the same names as reserved Spring message headers, such as timestamp, id, contentType, etc. | Map: entry keys are not enumerated | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.polled-consumer-wait-time-in-millis` | `Integer` | `100` | Maximum wait time for polled consumers to receive a message from their consumer group queue. Only applicable when `batchMode` is `false`. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.provision-durable-queue` | `Boolean` | `true` | Whether to provision durable queues for non-anonymous consumer groups. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector override (framework default.yml): `false` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.provision-error-queue` | `Boolean` | `true` | Whether to provision durable queues for error queues when autoBindErrorQueue is true. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector override (framework default.yml): `false` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-access-type` | `Integer` | _(none)_ | Access type for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-additional-subscriptions` | `String[]` | `[]` | An array of additional topic subscriptions to be applied on the consumer group queue. These subscriptions may also contain wildcards. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on consumer group queue. (Zero means retry forever). | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-name-expression` | `String` | `'scst/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the consumer group?s queue name. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to &lt; &gt;, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | Connector override (framework default.yml): `destination` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-permission` | `Integer` | _(none)_ | Permissions for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-quota` | `Integer` | _(none)_ | Message spool quota for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the consumer group queue respects Message TTL. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.selector` | `String` | _(none)_ | A SQL-92 selector expression to use for selection of messages for consumption. Max of 2000 characters. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.consumer.transacted` | `Boolean` | `false` | When set to true, messages will be received/sent using local transactions. The maximum transaction size is 256 messages. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.add-destination-as-subscription-to-queue` | `Boolean` | `true` | Whether to add the Destination as a subscription to queue during provisioning. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.destination-type` | `DestinationType` | `topic` | The type of destination messages are published to. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.header-exclusions` | `List<String>` | _(none)_ | The list of headers to exclude from the published message. Excluding Solace message headers is not supported. | Connector override (framework default.yml): `["id"]` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.header-name-mapping` | `Map<String,String>` | _(none)_ | Mapping from Spring message header names to Solace message user property names. | Map: entry keys are not enumerated | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.header-type-compatibility` | `SmfMessageHeaderWriteCompatibility` | `native-only` | The compatibility mode for message headers when they're being written to the SMF message. @deprecated since 6.0.0, scheduled for removal. Only headers which are natively supported by SMF are allowed to be written. Unsupported types will throw an exception. | **Deprecated** | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.nonserializable-header-convert-to-string` | `Boolean` | `false` | When set to true, irreversibly convert non-serializable headers to strings. An exception is thrown otherwise. Only applies when `#headerTypeCompatibility` is set to `SmfMessageHeaderWriteCompatibility#SERIALIZE_AND_ENCODE_NON_NATIVE_TYPES`. @deprecated since 6.0.0, scheduled for removal. | **Deprecated** | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.payload-type-compatibility` | `SmfMessagePayloadWriteCompatibility` | `native-only` | The compatibility mode for message payloads when they're being written to the SMF message. @deprecated since 6.0.0, scheduled for removal. Only payloads which are natively supported by SMF are allowed to be written. Unsupported types will throw an exception. | **Deprecated** | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.provision-durable-queue` | `Boolean` | `true` | Whether to provision durable queues for non-anonymous consumer groups. This should only be set to false if you have externally pre-provisioned the required queue on the message broker. | Connector override (framework default.yml): `false` | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-access-type` | `Integer` | _(none)_ | Access type for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-additional-subscriptions` | `Map<String,String[]>` | _(none)_ | A mapping of required consumer groups to arrays of additional topic subscriptions to be applied on each consumer group?s queue. These subscriptions may also contain wildcards. | Map: entry keys are not enumerated | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-discard-behaviour` | `Integer` | _(none)_ | If specified, whether to notify sender if a message fails to be enqueued to the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-max-msg-redelivery` | `Integer` | _(none)_ | Sets the maximum message redelivery count on consumer group queue. (Zero means retry forever). | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-max-msg-size` | `Integer` | _(none)_ | Maximum message size for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-name-expression` | `String` | `'scst/' + (isAnonymous ? 'an/' : 'wk/') + (group?.trim() + '/') + 'plain/' + destination.trim().replaceAll('[*>]', '_')` | A SpEL expression for creating the consumer group?s queue name. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to &lt; &gt;, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-name-expressions-for-required-groups` | `Map<String,String>` | _(none)_ | A mapping of required consumer groups to queue name SpEL expressions. By default, queueNameExpression will be used to generate a required group?s queue name if it isn?t specified within this configuration option. Modifying this can cause naming conflicts between the queue names of consumer groups. While the default SpEL expression will consistently return a value adhering to &lt; &gt;, directly using the SpEL expression string is not supported. The default value for this config option is subject to change without notice. | Map: entry keys are not enumerated | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-permission` | `Integer` | _(none)_ | Permissions for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-quota` | `Integer` | _(none)_ | Message spool quota for the consumer group queue. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.queue-respects-msg-ttl` | `Boolean` | _(none)_ | Whether the consumer group queue respects Message TTL. | - | spring-cloud-stream-binder-solace-core 6.1.1 |
| `spring.cloud.stream.solace.default.producer.transacted` | `Boolean` | `false` | When set to true, messages will be received/sent using local transactions. The maximum transaction size is 256 messages. | - | spring-cloud-stream-binder-solace-core 6.1.1 |

### Spring Cloud Stream core (`spring.cloud.stream.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `spring.cloud.stream.binders` | `Map<String,BinderProperties>` | _(none)_ | Additional per-binder properties (see `BinderProperties`) if more then one binder of the same type is used (i.e., connect to multiple instances of RabbitMq). Here you can specify multiple binder configurations, each with different environment settings. For example; spring.cloud.stream.binders.rabbit1.environment. . . , spring.cloud.stream.binders.rabbit2.environment. . . | Map: entry keys are not enumerated | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.binding-retry-interval` | `Integer` | `30` | Retry interval (in seconds) used to schedule binding attempts. Default: 30 sec. | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.bindings` | `Map<String,BindingProperties>` | _(none)_ | Additional binding properties (see `BinderProperties`) per binding name (e.g., 'input`). For example; This sets the content-type for the 'input' binding of a Sink application: 'spring.cloud.stream.bindings.input.contentType=text/plain' | Map: entry keys are not enumerated | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.default-binder` | `String` | _(none)_ | The name of the binder to use by all bindings in the event multiple binders available (e.g., 'rabbit'). | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.default.binder` | `String` | `none` | The name of the default binder to use when multiple binders are present | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.default.consumer.concurrency` | `String` | `none` | Default concurrency settings | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.default.content-type` | `String` | `none` | The name of the default content type to apply for Message conversion | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.default.group` | `String` | `none` | The name of the default consumer group | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.dynamic-destination-cache-size` | `Integer` | `10` | The maximum size of Least Recently Used (LRU) cache of dynamic destinations. Once this size is reached, new destinations will trigger the removal of old destinations. Default: 10 | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.function.autodetect` | `Boolean` | `true` | Auto-discovers and binds a single function. However, it is primarily used to disable function auto-discovery. | Connector override (framework default.yml): `false` | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.function.bindings` | `Map<String,String>` | _(none)_ | - | Map: entry keys are not enumerated | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.input-bindings` | `String` | _(none)_ | A semi-colon delimited string to explicitly define input bindings (specifically for cases when there is no implicit trigger to create such bindings such as Function, Supplier or Consumer). | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.instance-count` | `Integer` | `1` | The number of deployed instances of an application. Default: 1. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-count" where 'foo' is the name of the binding. | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.instance-index` | `Integer` | `0` | The instance id of the application: a number from 0 to instanceCount-1. Used for partitioning and with Kafka. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-index" where 'foo' is the name of the binding. | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.instance-index-list` | `List<Integer>` | _(none)_ | A list of instance id's from 0 to instanceCount-1. Used for partitioning and with Kafka. NOTE: Could also be managed per individual binding "spring.cloud.stream.bindings.foo.consumer.instance-index-list" where 'foo' is the name of the binding. This setting will override the one set in 'spring.cloud.stream.instance-index' | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.integration.message-handler-not-propagated-headers` | `String[]` | _(none)_ | Message header names that will NOT be copied from the inbound message. | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.output-bindings` | `String` | _(none)_ | A semi-colon delimited string to explicitly define output bindings (specifically for cases when there is no implicit trigger to create such bindings such as Function, Supplier or Consumer). | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.override-cloud-connectors` | `Boolean` | `false` | This property is only applicable when the cloud profile is active and Spring Cloud Connectors are provided with the application. If the property is false (the default), the binder detects a suitable bound service (for example, a RabbitMQ service bound in Cloud Foundry for the RabbitMQ binder) and uses it for creating connections (usually through Spring Cloud Connectors). When set to true, this property instructs binders to completely ignore the bound services and rely on Spring Boot properties (for example, relying on the spring.rabbitmq.* properties provided in the environment for the RabbitMQ binder). The typical usage of this property is to be nested in a customized environment when connecting to multiple systems. | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.pollable-source` | `String` | `none` | A semi-colon delimited list of binding names of pollable sources. Binding names follow the same naming convention as functions. For example, name '...pollable-source=foobar' will be accessible as 'foobar-iin-0'' binding | - | spring-cloud-stream 5.0.4 |
| `spring.cloud.stream.sendto.destination` | `String` | `none` | The name of the header used to determine the name of the output destination | - | spring-cloud-stream 5.0.4 |

### IBM MQ (`ibm.mq.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `ibm.mq.additional-properties` | `Map<String,String>` | _(none)_ | Additional CF properties that are not explicitly known can be provided with the format "ibm.mq.additionalProperties.SOME_PROPERTY=SOME_VALUE". Strings, integers and true/false values are recognised. The property is either the actual string for the MQ property, and will usually begin with "XMSC" Or it can be the name of the variable in the WMQConstants class. So for example, setting the name of a security exit would usually be done in code with setStringProperty(WMQConstants.WMQ_SECURITY_EXIT). The value of that constant is "XMSC_WMQ_SECURITY_EXIT" so the external property to set can be either "ibm.mq.additionalProperties.XMSC_WMQ_SECURITY_EXIT=com.example.SecExit" or "ibm.mq.additionalProperties.WMQ_SECURITY_EXIT=com.example.SecExit" | Map: entry keys are not enumerated | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.application-name` | `String` | _(none)_ | MQ Application Name | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.balancing-application-type` | `String` | `""` | Uniform cluster application balancing options Type can be "SIMPLE" or "REQREP" (or its alias of "REQUESTREPLY"). The "RA_MANAGED" value for JEE environments does not apply here so is not recognised | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.balancing-instance-mode` | `String` | `""` | Uniform cluster applications will normally use the application name as the way to detect whether rebalancing is needed. Setting this option to "JVM" will cause all connections from the same JRE process to be treated as equivalent. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.balancing-options` | `String` | `""` | Uniform cluster application balancing options, comma-separated. Currently recognised options: only IGNORE_TRANS for now, but can also supply an integer value directly. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.balancing-timeout` | `String` | `""` | Uniform cluster application balancing options Timeout can be set to "DEFAULT", "IMMEDIATE", "NEVER" or a integer number of seconds | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ccdt-https-cert-val-policy` | `String` | `""` | HTTPS Certificate Validation Policy for CCDT. It accepts "NONE" "HOSTNAMECN" "ANY". "NONE" - allows connection without checking if the server's cert is known/trusted "ANY" - checks if the server's cert is known/trusted, "HOSTNAMECN" - checks if the server's cert is known/trusted, and that the certificate distinguished name matches that of the HTTP server | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ccdt-ssl-bundle` | `String` | _(none)_ | The key to the SSL Bundle properties configured for CCDT url retrieval | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ccdt-url` | `String` | _(none)_ | Enter the uniform resource locator (URL) that identifies the name and location of the file that contains the client channel definition table and specifies how the file can be accessed. You must set a value for either the Channel property or for the Client Channel Definition Table URL property but not both. For example, "file:///home/admdata/ccdt1.tab" | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.channel` | `String` | `DEV.ADMIN.SVRCONN` | Channel - for example "SYSTEM.DEF.SVRCONN" | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.channel-sharing` | `String` | `""` | Set to GLOBAL or CONNECTION for strategies to share TCP/IP connections. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.client-id` | `String` | _(none)_ | MQ Client ID | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.conn-name` | `String` | `localhost(1414)` | Connection Name - hostname or address and port. Can be comma-separated list. Format like 'system.example.com(1414),system2.example.com(1414)' | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.default-reconnect` | `String` | _(none)_ | - | **Deprecated**; use `ibm.mq.reconnect` | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jks.additional-properties` | `Map<String,String>` | _(none)_ | - | Map: entry keys are not enumerated | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jks.key-store` | `String` | _(none)_ | - | **Deprecated**; use `spring.ssl.bundle` | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jks.key-store-password` | `String` | _(none)_ | - | **Deprecated**; use `spring.ssl.bundle` | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jks.trust-store` | `String` | _(none)_ | - | **Deprecated**; use `spring.ssl.bundle` | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jks.trust-store-password` | `String` | _(none)_ | - | **Deprecated**; use `spring.ssl.bundle` | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jndi.additional-properties` | `Map<String,String>` | _(none)_ | - | Map: entry keys are not enumerated | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jndi.provider-context-factory` | `String` | _(none)_ | The name of the class that implements the JNDI lookup. For example, com.sun.jndi.fscontext.RefFSContextFactory The implementation of that class must be available in your built application. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.jndi.provider-url` | `String` | _(none)_ | The URL for the JNDI context. For example, file:///home/username/mqjms/jndi | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.outbound-s-n-i` | `String` | `""` | Set to HOSTNAME for connection to OpenShift queue managers where SNI is important. CHANNEL can be used for environments where you want to have different certificates associated with different channels. The property does not get set unless explicitly configured as an external property so we would otherwise use whatever the default behaviour is in the JMS client. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.password` | `String` | `""` | MQ password | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.block-if-full` | `Boolean` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.block-if-full-timeout` | `Duration` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.enabled` | `Boolean` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.idle-timeout` | `Duration` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.max-connections` | `Integer` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.max-sessions-per-connection` | `Integer` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.time-between-expiration-check` | `Duration` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.pool.use-anonymous-producers` | `Boolean` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.queue-manager` | `String` | `QM1` | MQ Queue Manager name | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.reconnect` | `String` | `""` | Whether to automatically reconnect to the qmgr when in client mode. Values can be YES/NO/QMGR/DISABLED. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.reconnect-timeout` | `Integer` | _(none)_ | For automatic reconnection, this is the timeout in seconds before giving up. Defaults to 1800 - 30 minutes. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-bundle` | `String` | _(none)_ | The key to the SSL Bundle attributes available from Spring Boot 3.1 Would perhaps be better called sslBundleName | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-certificate-val-policy` | `String` | `""` | Certificate Validation Policy. When "NONE", this allows connection without checking if the server's cert is known/trusted. The mqclient.ini file is spelled this way: "CertificateValPolicy" in the SSL stanza. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-cipher-spec` | `String` | _(none)_ | For TLS connections, you can set either the sslCipherSuite or sslCipherSpec property. For example, "ECDHE_RSA_AES_256_GCM_SHA384" | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-cipher-suite` | `String` | _(none)_ | For TLS connections, you can set either the sslCipherSuite or sslCipherSpec property. For example, "SSL_ECDHE_RSA_WITH_AES_256_GCM_SHA384" | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-f-i-p-s-required` | `Boolean` | `false` | Indicates whether FIPS-certified algorithms must be used | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-key-reset-count` | `Integer` | `-1` | The reset count of the SSL key. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.ssl-peer-name` | `String` | _(none)_ | Type a distinguished name skeleton that must match that provided by the queue manager. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.temp-model` | `String` | _(none)_ | The name of a model queue for creating temporary destinations. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.temp-q-prefix` | `String` | _(none)_ | The prefix to be used to form the name of an MQ dynamic queue. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.temp-topic-prefix` | `String` | _(none)_ | The prefix to be used to form the name of an MQ dynamic topic. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token` | `String` | `""` | An OIDC/JWT token. The token can either be set in the password field, in which case the user needs to be overridden to be blank, or it can be set here explicitly. | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token-server.client-id` | `String` | _(none)_ | Identity of the client requesting the token | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token-server.client-secret` | `String` | _(none)_ | Client secret for authenticating with the token provider | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token-server.endpoint` | `String` | _(none)_ | URL endpoint of the token provider | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token-server.https-cert-val-policy` | `String` | _(none)_ | HTTPS Certificate Validation Policy. It accepts "NONE" "HOSTNAMECN" "ANY". "NONE" - allows connection without checking if the server's cert is known/trusted "ANY" - checks if the server's cert is known/trusted, "HOSTNAMECN" - checks if the server's cert is known/trusted, and that the certificate distinguished name matches that of the HTTP server | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.token-server.ssl-bundle` | `String` | _(none)_ | The key to the SSL Bundle properties configured for Token endpoint retrieval | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.f-f-d-c-path` | `String` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.f-f-s-t-path` | `String` | _(none)_ | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.ffdc-suppress` | `String` | `""` | Suppress: -1=Show only first occurrence for this probeId 0=Show all =Show only those where the number is a multiple of this Define properties with both ffst and ffdc prefixes as the real code seems to use a mixture of both | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.ffdc-suppress-probe-i-ds` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.ffst-suppress` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.ffst-suppress-probe-i-ds` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.log-file` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.max-trace-bytes` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.parameter-trace` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.status` | `String` | `""` | Set to ON or OFF | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.trace-file` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.trace-file-count` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.trace.trace-file-limit` | `String` | `""` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.use-authentication-m-q-c-s-p` | `Boolean` | `false` | - | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.use-i-b-m-cipher-mappings` | `Boolean` | `true` | Set to true for the IBM JRE CipherSuite name maps; set to false to use the Oracle JRE CipherSuite mapping | - | mq-jms-spring-boot-starter 4.1.0 |
| `ibm.mq.user` | `String` | `""` | MQ user name | - | mq-jms-spring-boot-starter 4.1.0 |

### Actuator endpoints and health (`management.endpoint*`, `management.server.*`, `management.health.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `management.defaults.metrics.export.enabled` | `Boolean` | `true` | Whether to enable default metrics exporters. | Connector override (framework default.yml): `false` | spring-boot-micrometer-metrics 4.1.2 |
| `management.endpoint.auditevents.access` | `Access` | `unrestricted` | Permitted level of access for the auditevents endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.auditevents.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.beans.access` | `Access` | `unrestricted` | Permitted level of access for the beans endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.beans.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.bindings.access` | `Access` | `unrestricted` | Permitted level of access for the bindings endpoint. | - | spring-cloud-stream 5.0.4 |
| `management.endpoint.bindings.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-cloud-stream 5.0.4 |
| `management.endpoint.channels.access` | `Access` | `unrestricted` | Permitted level of access for the channels endpoint. | - | spring-cloud-stream 5.0.4 |
| `management.endpoint.channels.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-cloud-stream 5.0.4 |
| `management.endpoint.conditions.access` | `Access` | `unrestricted` | Permitted level of access for the conditions endpoint. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.conditions.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.configprops.access` | `Access` | `unrestricted` | Permitted level of access for the configprops endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.configprops.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.configprops.roles` | `Set<String>` | _(none)_ | Roles used to determine whether a user is authorized to be shown unsanitized values. When empty, all authenticated users are authorized. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.configprops.show-values` | `Show` | `never` | When to show unsanitized values. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.env.access` | `Access` | `unrestricted` | Permitted level of access for the env endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.env.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.env.post.enabled` | `Boolean` | `false` | Enables writable environment endpoint. | - | spring-cloud-commons 5.0.4 |
| `management.endpoint.env.post.valid-keys-regex` | `String` | _(none)_ | Regex for matching property keys allowed to be changed through a POST to /env. | - | spring-cloud-context 5.0.4 |
| `management.endpoint.env.roles` | `Set<String>` | _(none)_ | Roles used to determine whether a user is authorized to be shown unsanitized values. When empty, all authenticated users are authorized. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.env.show-values` | `Show` | `never` | When to show unsanitized values. | Connector override (framework default.yml): `WHEN_AUTHORIZED` | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.features.access` | `Access` | `unrestricted` | Permitted level of access for the features endpoint. | - | spring-cloud-commons 5.0.4 |
| `management.endpoint.features.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-cloud-commons 5.0.4 |
| `management.endpoint.functions.access` | `Access` | `unrestricted` | Permitted level of access for the functions endpoint. | - | spring-cloud-function-context 5.0.5 |
| `management.endpoint.functions.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-cloud-function-context 5.0.5 |
| `management.endpoint.health.access` | `Access` | `unrestricted` | Permitted level of access for the health endpoint. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.group` | `Map<String,Group>` | _(none)_ | Health endpoint groups. | Map: entry keys are not enumerated | spring-boot-health 4.1.2 |
| `management.endpoint.health.logging.slow-indicator-threshold` | `Duration` | `10s` | Threshold after which a warning will be logged for slow health indicators. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.probes.add-additional-paths` | `Boolean` | `false` | Whether to make the liveness and readiness health groups available on the main server port. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.probes.enabled` | `Boolean` | `true` | Whether to enable liveness and readiness probes. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.roles` | `Set<String>` | _(none)_ | Roles used to determine whether a user is authorized to be shown details. When empty, all authenticated users are authorized. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.show-components` | `Show` | _(none)_ | When to show components. If not specified the 'show-details' setting will be used. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.show-details` | `Show` | `never` | When to show full health details. | - | spring-boot-health 4.1.2 |
| `management.endpoint.health.status.http-mapping` | `Map<String,Integer>` | _(none)_ | Mapping of health statuses to HTTP status codes. By default, registered health statuses map to sensible defaults (for example, UP maps to 200). | Map: entry keys are not enumerated | spring-boot-health 4.1.2 |
| `management.endpoint.health.status.order` | `List<String>` | `["DOWN", "OUT_OF_SERVICE", "UP", "UNKNOWN"]` | List of health statuses in order of severity. | Connector override (framework default.yml): `["DOWN", "OUT_OF_SERVICE", "RECONNECTING", "UP", "UNKNOWN"]` | spring-boot-health 4.1.2 |
| `management.endpoint.health.validate-group-membership` | `Boolean` | `true` | Whether to validate health group membership on startup. Validation fails if a group includes or excludes a health contributor that does not exist. | - | spring-boot-health 4.1.2 |
| `management.endpoint.heapdump.access` | `Access` | `none` | Permitted level of access for the heapdump endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.heapdump.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.httpexchanges.access` | `Access` | `unrestricted` | Permitted level of access for the httpexchanges endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.httpexchanges.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.info.access` | `Access` | `unrestricted` | Permitted level of access for the info endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.info.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.integrationgraph.access` | `Access` | `unrestricted` | Permitted level of access for the integrationgraph endpoint. | - | spring-boot-integration 4.1.2 |
| `management.endpoint.integrationgraph.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-integration 4.1.2 |
| `management.endpoint.leaderelection.access` | `Access` | `unrestricted` | Permitted level of access for the leaderelection endpoint. | - | pubsubplus-connector-framework 4.3.15 |
| `management.endpoint.leaderelection.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | pubsubplus-connector-framework 4.3.15 |
| `management.endpoint.logfile.access` | `Access` | `unrestricted` | Permitted level of access for the logfile endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.logfile.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.logfile.external-file` | `File` | _(none)_ | External Logfile to be accessed. Can be used if the logfile is written by output redirect and not by the logging system itself. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoint.loggers.access` | `Access` | `unrestricted` | Permitted level of access for the loggers endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.loggers.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.mappings.access` | `Access` | `unrestricted` | Permitted level of access for the mappings endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.mappings.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.metrics.access` | `Access` | `unrestricted` | Permitted level of access for the metrics endpoint. | - | spring-boot-micrometer-metrics 4.1.2 |
| `management.endpoint.metrics.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-micrometer-metrics 4.1.2 |
| `management.endpoint.pause.enabled` | `Boolean` | `true` | Enable the /pause endpoint (to send Lifecycle.stop()). | - | spring-cloud-context 5.0.4 |
| `management.endpoint.prometheus.access` | `Access` | `unrestricted` | Permitted level of access for the prometheus endpoint. | - | spring-boot-micrometer-metrics 4.1.2 |
| `management.endpoint.refresh.access` | `Access` | `unrestricted` | Permitted level of access for the refresh endpoint. | - | spring-cloud-context 5.0.4 |
| `management.endpoint.refresh.enabled` | `Boolean` | `true` | Enable the /refresh endpoint to refresh configuration and re-initialize refresh scoped beans. | - | spring-cloud-context 5.0.4 |
| `management.endpoint.restart.access` | `Access` | `none` | Permitted level of access for the restart endpoint. | - | spring-cloud-context 5.0.4 |
| `management.endpoint.restart.enabled` | `Boolean` | `true` | Enable the /restart endpoint to restart the application context. | - | spring-cloud-context 5.0.4 |
| `management.endpoint.resume.enabled` | `Boolean` | `true` | Enable the /resume endpoint (to send Lifecycle.start()). | - | spring-cloud-context 5.0.4 |
| `management.endpoint.sbom.access` | `Access` | `unrestricted` | Permitted level of access for the sbom endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.sbom.additional` | `Map<String,Sbom>` | _(none)_ | Additional SBOMs. | Map: entry keys are not enumerated | spring-boot-actuator 4.1.2 |
| `management.endpoint.sbom.application.location` | `String` | _(none)_ | Location to the SBOM. If null, the location will be auto-detected. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.sbom.application.media-type` | `MimeType` | _(none)_ | Media type of the SBOM. If null, the media type will be auto-detected. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.sbom.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.scheduledtasks.access` | `Access` | `unrestricted` | Permitted level of access for the scheduledtasks endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.scheduledtasks.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.serviceregistry.access` | `Access` | `unrestricted` | Permitted level of access for the serviceregistry endpoint. | - | spring-cloud-commons 5.0.4 |
| `management.endpoint.serviceregistry.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-cloud-commons 5.0.4 |
| `management.endpoint.shutdown.access` | `Access` | `none` | Permitted level of access for the shutdown endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.startup.access` | `Access` | `unrestricted` | Permitted level of access for the startup endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.startup.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.threaddump.access` | `Access` | `unrestricted` | Permitted level of access for the threaddump endpoint. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.threaddump.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | spring-boot-actuator 4.1.2 |
| `management.endpoint.workflows.access` | `Access` | `unrestricted` | Permitted level of access for the workflows endpoint. | - | pubsubplus-connector-framework 4.3.15 |
| `management.endpoint.workflows.cache.time-to-live` | `Duration` | `0ms` | Maximum time that a response can be cached. | - | pubsubplus-connector-framework 4.3.15 |
| `management.endpoints.access.default` | `Access` | _(none)_ | Default access level for all endpoints. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.access.max-permitted` |  | `unrestricted` | Maximum level of endpoint access that is permitted. Caps an endpoint's individual access level (management.endpoint. .access) and the default access (management.endpoints.access.default).' | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.enabled-by-default` | `Boolean` | _(none)_ | Whether to enable or disable all endpoints by default. | **Deprecated**; since 3.4.0; use `management.endpoints.access.default` | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jackson.isolated-json-mapper` | `Boolean` | `true` | Whether to use an isolated JsonMapper to serialize endpoint JSON. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jackson2.isolated-object-mapper` | `Boolean` | `true` | Whether to use an isolated object mapper to serialize endpoint JSON. | **Deprecated**; since 4.0.0; Jackson 3 is preferred. | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jmx.domain` | `String` | `org.springframework.boot` | Endpoints JMX domain name. Fallback to 'spring.jmx.default-domain' if set. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jmx.exposure.exclude` | `Set<String>` | _(none)_ | Endpoint IDs that should be excluded or '*' for all. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jmx.exposure.include` | `Set<String>` | `health` | Endpoint IDs that should be included or '*' for all. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jmx.static-names` | `Properties` | _(none)_ | Additional static properties to append to all ObjectNames of MBeans representing Endpoints. | Map: entry keys are not enumerated | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.jmx.unique-names` | `Boolean` | _(none)_ | Whether unique runtime object names should be ensured. | **Deprecated**; since 2.1.0; use `spring.jmx.unique-names` | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.migrate-legacy-ids` | `Boolean` | `false` | Whether to transparently migrate legacy endpoint IDs. | - | spring-boot-actuator 4.1.2 |
| `management.endpoints.web.base-path` | `String` | `/actuator` | Base path for Web endpoints. Relative to the servlet context path (server.servlet.context-path) or WebFlux base path (spring.webflux.base-path) when the management server is sharing the main server port. Relative to the management server base path (management.server.base-path) when a separate management server port (management.server.port) is configured. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.allow-credentials` | `Boolean` | _(none)_ | Whether credentials are supported. When not set, credentials are not supported. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.allowed-headers` | `List<String>` | _(none)_ | List of headers to allow in a request. '*' allows all headers. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.allowed-methods` | `List<String>` | _(none)_ | List of methods to allow. '*' allows all methods. When not set, defaults to GET. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.allowed-origin-patterns` | `List<String>` | _(none)_ | List of origin patterns to allow. Unlike allowed origins which only supports '*', origin patterns are more flexible (for example 'https://*.example.com') and can be used when credentials are allowed. When no allowed origin patterns or allowed origins are set, CORS support is disabled. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.allowed-origins` | `List<String>` | _(none)_ | List of origins to allow. '*' allows all origins. When credentials are allowed, '*' cannot be used and origin patterns should be configured instead. When no allowed origins or allowed origin patterns are set, CORS support is disabled. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.exposed-headers` | `List<String>` | _(none)_ | List of headers to include in a response. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.cors.max-age` | `Duration` | `1800s` | How long the response from a pre-flight request can be cached by clients. If a duration suffix is not specified, seconds will be used. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.discovery.enabled` | `Boolean` | `true` | Whether the discovery page is enabled. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.exposure.exclude` | `Set<String>` | _(none)_ | Endpoint IDs that should be excluded or '*' for all. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.exposure.include` | `Set<String>` | `["health"]` | Endpoint IDs that should be included or '*' for all. | Connector override (framework default.yml): `health,metrics,loggers,logfile,channels,env,workflows,leaderelection,bindings,info` | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.endpoints.web.path-mapping` | `Map<String,String>` | _(none)_ | Mapping between endpoint IDs and the path that should expose them. | Map: entry keys are not enumerated | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.health.binders.enabled` | `Boolean` | `true` | Allows to enable/disable binder's' health indicators. If you want to disable health indicator completely, then set it to `false`. | - | spring-cloud-stream 5.0.4 |
| `management.health.defaults.enabled` | `Boolean` | `true` | Whether to enable default health indicators. | - | spring-boot-health 4.1.2 |
| `management.health.diskspace.enabled` | `Boolean` | `true` | Whether to enable disk space health check. | - | spring-boot-health 4.1.2 |
| `management.health.diskspace.path` | `File` | _(none)_ | Path used to compute the available disk space. | - | spring-boot-health 4.1.2 |
| `management.health.diskspace.threshold` | `DataSize` | `10MB` | Minimum disk space that should be available. | - | spring-boot-health 4.1.2 |
| `management.health.influxdb.enabled` | `Boolean` | _(none)_ | - | **Deprecated**; since 3.2.0; InfluxDB support has been removed. | spring-boot-health 4.1.2 |
| `management.health.jms.enabled` | `Boolean` | `true` | Whether to enable JMS health check. | Connector override (connector application.yml): `false` | spring-boot-jms 4.1.2 |
| `management.health.livenessstate.enabled` | `Boolean` | `false` | Whether to enable liveness state health check. | - | spring-boot-health 4.1.2 |
| `management.health.ping.enabled` | `Boolean` | `true` | Whether to enable ping health check. | - | spring-boot-health 4.1.2 |
| `management.health.probes.enabled` | `Boolean` | `false` | Whether to enable liveness and readiness probes. | **Deprecated**; since 2.3.2; use `management.endpoint.health.probes.enabled` | spring-boot-health 4.1.2 |
| `management.health.readinessstate.enabled` | `Boolean` | `false` | Whether to enable readiness state health check. | - | spring-boot-health 4.1.2 |
| `management.health.refresh.enabled` | `Boolean` | `true` | Enable the health endpoint for the refresh scope. | - | spring-cloud-context 5.0.4 |
| `management.health.ssl.certificate-validity-warning-threshold` | `Duration` | `14d` | If an SSL Certificate will be invalid within the time span defined by this threshold, it should trigger a warning. | - | spring-boot-health 4.1.2 |
| `management.health.ssl.enabled` | `Boolean` | `true` | Whether to enable SSL certificate health check. | - | spring-boot-health 4.1.2 |
| `management.info.build.enabled` | `Boolean` | `true` | Whether to enable build info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.defaults.enabled` | `Boolean` | `true` | Whether to enable default info contributors. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.env.enabled` | `Boolean` | `false` | Whether to enable environment info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.git.enabled` | `Boolean` | `true` | Whether to enable git info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.git.mode` | `Mode` | `simple` | Mode to use to expose git information. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.java.enabled` | `Boolean` | `false` | Whether to enable Java info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.os.enabled` | `Boolean` | `false` | Whether to enable Operating System info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.process.enabled` | `Boolean` | `false` | Whether to enable process info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.info.ssl.enabled` | `Boolean` | `false` | Whether to enable SSL certificate info. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.add-application-context-header` | `Boolean` | `false` | Add the "X-Application-Context" HTTP header in each response. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.address` | `InetAddress` | _(none)_ | Network address to which the management endpoints should bind. Requires a custom management.server.port. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.base-path` | `String` | `""` | Management endpoint base path (for instance, '/management'). Requires a custom management.server.port. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.port` | `Integer` | _(none)_ | Management endpoint HTTP port (uses the same port as the application by default). Configure a different port to use management-specific SSL. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.servlet.context-path` | `String` | _(none)_ | - | **Deprecated**; since 3.0.0; use `management.server.base-path` | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.bundle` | `String` | _(none)_ | Name of a configured SSL bundle. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.certificate` | `String` | _(none)_ | Path to a PEM-encoded SSL certificate file. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.certificate-private-key` | `String` | _(none)_ | Path to a PEM-encoded private key file for the SSL certificate. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.ciphers` | `String[]` | _(none)_ | Supported SSL ciphers. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.client-auth` | `ClientAuth` | _(none)_ | Client authentication mode. Requires a trust store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.enabled` | `Boolean` | `true` | Whether to enable SSL support. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.enabled-protocols` | `String[]` | _(none)_ | Enabled SSL protocols. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-alias` | `String` | _(none)_ | Alias that identifies the key in the key store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-password` | `String` | _(none)_ | Password used to access the key in the key store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-store` | `String` | _(none)_ | Path to the key store that holds the SSL certificate (typically a jks file). | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-store-password` | `String` | _(none)_ | Password used to access the key store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-store-provider` | `String` | _(none)_ | Provider for the key store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.key-store-type` | `String` | _(none)_ | Type of the key store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.protocol` | `String` | `TLS` | SSL protocol to use. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.server-name-bundles` | `List<ServerNameSslBundle>` | _(none)_ | Mapping of host names to SSL bundles for SNI configuration. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-certificate` | `String` | _(none)_ | Path to a PEM-encoded SSL certificate authority file. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-certificate-private-key` | `String` | _(none)_ | Path to a PEM-encoded private key file for the SSL certificate authority. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-store` | `String` | _(none)_ | Trust store that holds SSL certificates. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-store-password` | `String` | _(none)_ | Password used to access the trust store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-store-provider` | `String` | _(none)_ | Provider for the trust store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.ssl.trust-store-type` | `String` | _(none)_ | Type of the trust store. | - | spring-boot-actuator-autoconfigure 4.1.2 |
| `management.server.tomcat.accesslog.prefix` | `String` | `management_` | Management log file name prefix. | - | spring-boot-tomcat 4.1.2 |
| `management.simple.metrics.export.enabled` | `Boolean` | `true` | Whether exporting of metrics to this backend is enabled. | - | spring-boot-micrometer-metrics 4.1.2 |
| `management.simple.metrics.export.mode` | `CountingMode` | `cumulative` | Counting mode. | - | spring-boot-micrometer-metrics 4.1.2 |
| `management.simple.metrics.export.step` | `Duration` | `1m` | Step size (i.e. reporting frequency) to use. | - | spring-boot-micrometer-metrics 4.1.2 |

### HTTP server (`server.*`, limited)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `server.address` | `InetAddress` | _(none)_ | Network address to which the server should bind. | - | spring-boot-web-server 4.1.2 |
| `server.port` | `Integer` | `8080` | Server HTTP port. | Connector override (framework default.yml): `8090` | spring-boot-web-server 4.1.2 |
| `server.servlet.context-path` | `String` | _(none)_ | Context path of the application. | - | spring-boot-web-server 4.1.2 |
| `server.shutdown` | `Shutdown` | `graceful` | Type of shutdown that the server will support. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.bundle` | `String` | _(none)_ | Name of a configured SSL bundle. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.certificate` | `String` | _(none)_ | Path to a PEM-encoded SSL certificate file. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.certificate-private-key` | `String` | _(none)_ | Path to a PEM-encoded private key file for the SSL certificate. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.ciphers` | `String[]` | _(none)_ | Supported SSL ciphers. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.client-auth` | `ClientAuth` | _(none)_ | Client authentication mode. Requires a trust store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.enabled` | `Boolean` | `true` | Whether to enable SSL support. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.enabled-protocols` | `String[]` | _(none)_ | Enabled SSL protocols. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-alias` | `String` | _(none)_ | Alias that identifies the key in the key store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-password` | `String` | _(none)_ | Password used to access the key in the key store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-store` | `String` | _(none)_ | Path to the key store that holds the SSL certificate (typically a jks file). | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-store-password` | `String` | _(none)_ | Password used to access the key store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-store-provider` | `String` | _(none)_ | Provider for the key store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.key-store-type` | `String` | _(none)_ | Type of the key store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.protocol` | `String` | `TLS` | SSL protocol to use. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.server-name-bundles` | `List<ServerNameSslBundle>` | _(none)_ | Mapping of host names to SSL bundles for SNI configuration. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-certificate` | `String` | _(none)_ | Path to a PEM-encoded SSL certificate authority file. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-certificate-private-key` | `String` | _(none)_ | Path to a PEM-encoded private key file for the SSL certificate authority. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-store` | `String` | _(none)_ | Trust store that holds SSL certificates. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-store-password` | `String` | _(none)_ | Password used to access the trust store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-store-provider` | `String` | _(none)_ | Provider for the trust store. | - | spring-boot-web-server 4.1.2 |
| `server.ssl.trust-store-type` | `String` | _(none)_ | Type of the trust store. | - | spring-boot-web-server 4.1.2 |

### Logging (`logging.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `logging.charset.console` | `Charset` | _(none)_ | Charset to use for console output. | - | spring-boot 4.1.2 |
| `logging.charset.file` | `Charset` | _(none)_ | Charset to use for file output. | - | spring-boot 4.1.2 |
| `logging.config` | `String` | _(none)_ | Location of the logging configuration file. For instance, `classpath:logback.xml` for Logback. | - | spring-boot 4.1.2 |
| `logging.console.enabled` | `Boolean` | _(none)_ | Whether to enable console-based logging. | - | spring-boot 4.1.2 |
| `logging.exception-conversion-word` | `String` | `%wEx` | Conversion word used when logging exceptions. | - | spring-boot 4.1.2 |
| `logging.file` | `String` | _(none)_ | Log file name (for instance, `myapp.log`). Names can be an exact location or relative to the current directory. | **Deprecated**; since 2.2.0; use `logging.file.name` | spring-boot 4.1.2 |
| `logging.file.clean-history-on-start` | `Boolean` | _(none)_ | - | **Deprecated**; since 2.4.0; use `logging.logback.rollingpolicy.clean-history-on-start` | spring-boot 4.1.2 |
| `logging.file.max-history` | `Integer` | _(none)_ | - | **Deprecated**; since 2.4.0; use `logging.logback.rollingpolicy.max-history` | spring-boot 4.1.2 |
| `logging.file.max-size` | `DataSize` | _(none)_ | - | **Deprecated**; since 2.4.0; use `logging.logback.rollingpolicy.max-file-size` | spring-boot 4.1.2 |
| `logging.file.name` | `String` | _(none)_ | Log file name (for instance, `myapp.log`). Names can be an exact location or relative to the current directory. | - | spring-boot 4.1.2 |
| `logging.file.path` | `String` | _(none)_ | Location of the log file. For instance, `/var/log`. | - | spring-boot 4.1.2 |
| `logging.file.total-size-cap` | `DataSize` | _(none)_ | - | **Deprecated**; since 2.4.0; use `logging.logback.rollingpolicy.total-size-cap` | spring-boot 4.1.2 |
| `logging.group` | `Map<String,List<String>>` | _(none)_ | Log groups to quickly change multiple loggers at the same time. For instance, `logging.group.db=org.hibernate,org.springframework.jdbc`. | Map: entry keys are not enumerated | spring-boot 4.1.2 |
| `logging.include-application-group` | `Boolean` | `true` | Whether to include the application group in the logs. | - | spring-boot 4.1.2 |
| `logging.include-application-name` | `Boolean` | `true` | Whether to include the application name in the logs. | - | spring-boot 4.1.2 |
| `logging.level` | `Map<String,String>` | _(none)_ | Log levels severity mapping. For instance, `logging.level.org.springframework=DEBUG`. | Map: entry keys are not enumerated | spring-boot 4.1.2 |
| `logging.log4j2.config.override` | `List<String>` | _(none)_ | Overriding configuration files used to create a composite configuration. Can be prefixed with 'optional:' to only load the override if it exists. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.cron` | `String` | `0 0 0 * * ?` | Cron expression used when the strategy is 'cron'. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.file-name-pattern` | `String` | `${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz` | Pattern for rolled-over log file names. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.max-file-size` | `DataSize` | `10MB` | Maximum log file size. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.max-history` | `Integer` | `7` | Maximum number of archive log files to keep. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.strategy` | `RollingPolicyStrategy` | `size` | Rolling policy strategy. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.time-interval` | `Integer` | `1` | Time based triggering interval when the strategy is 'time' or 'size-and-time'. | - | spring-boot 4.1.2 |
| `logging.log4j2.rollingpolicy.time-modulate` | `Boolean` | `false` | Whether to align the next rollover time to occur at the top of the interval when the strategy is time based. | - | spring-boot 4.1.2 |
| `logging.logback.rollingpolicy.clean-history-on-start` | `Boolean` | `false` | Whether to clean the archive log files on startup. | - | spring-boot 4.1.2 |
| `logging.logback.rollingpolicy.file-name-pattern` | `String` | `${LOG_FILE}.%d{yyyy-MM-dd}.%i.gz` | Pattern for rolled-over log file names. | - | spring-boot 4.1.2 |
| `logging.logback.rollingpolicy.max-file-size` | `DataSize` | `10MB` | Maximum log file size. | - | spring-boot 4.1.2 |
| `logging.logback.rollingpolicy.max-history` | `Integer` | `7` | Maximum number of archive log files to keep. | - | spring-boot 4.1.2 |
| `logging.logback.rollingpolicy.total-size-cap` | `DataSize` | `0B` | Total size of log backups to be kept. | - | spring-boot 4.1.2 |
| `logging.path` | `String` | _(none)_ | Location of the log file. For instance, `/var/log`. | **Deprecated**; since 2.2.0; use `logging.file.path` | spring-boot 4.1.2 |
| `logging.pattern.console` | `String` | _(none)_ | Appender pattern for output to the console. Its default value varies according to the logging system. | - | spring-boot 4.1.2 |
| `logging.pattern.correlation` | `String` | _(none)_ | Appender pattern for log correlation. Its default value varies according to the logging system. | - | spring-boot 4.1.2 |
| `logging.pattern.dateformat` | `String` | `yyyy-MM-dd'T'HH:mm:ss.SSSXXX` | Appender pattern for log date format. | - | spring-boot 4.1.2 |
| `logging.pattern.file` | `String` | _(none)_ | Appender pattern for output to a file. Its default value varies according to the logging system. | - | spring-boot 4.1.2 |
| `logging.pattern.level` | `String` | `%5p` | Appender pattern for log level. | - | spring-boot 4.1.2 |
| `logging.pattern.rolling-file-name` | `String` | _(none)_ | - | **Deprecated**; since 2.4.0; use `logging.logback.rollingpolicy.file-name-pattern` | spring-boot 4.1.2 |
| `logging.register-shutdown-hook` | `Boolean` | `true` | Register a shutdown hook for the logging system when it is initialized. Disabled automatically when deployed as a war file. | - | spring-boot 4.1.2 |
| `logging.structured.ecs.service.environment` | `String` | _(none)_ | Structured ECS service environment. | - | spring-boot 4.1.2 |
| `logging.structured.ecs.service.name` | `String` | _(none)_ | Structured ECS service name (defaults to 'spring.application.name'). | - | spring-boot 4.1.2 |
| `logging.structured.ecs.service.node-name` | `String` | _(none)_ | Structured ECS service node name. | - | spring-boot 4.1.2 |
| `logging.structured.ecs.service.version` | `String` | _(none)_ | Structured ECS service version (defaults to 'spring.application.version'). | - | spring-boot 4.1.2 |
| `logging.structured.format.console` | `String` | _(none)_ | Structured logging format for output to the console. Must be either a format id or a fully qualified class name. | - | spring-boot 4.1.2 |
| `logging.structured.format.file` | `String` | _(none)_ | Structured logging format for output to a file. Must be either a format id or a fully qualified class name. | - | spring-boot 4.1.2 |
| `logging.structured.gelf.host` | `String` | _(none)_ | Structured GELF host (defaults to 'spring.application.name'). | - | spring-boot 4.1.2 |
| `logging.structured.gelf.service.version` | `String` | _(none)_ | Structured GELF service version (defaults to 'spring.application.version'). | - | spring-boot 4.1.2 |
| `logging.structured.json.add` | `Map<String,String>` | _(none)_ | Additional members that should be added to structured logging JSON | Map: entry keys are not enumerated | spring-boot 4.1.2 |
| `logging.structured.json.context.include` | `Boolean` | _(none)_ | Whether context data should be included in the JSON. | - | spring-boot 4.1.2 |
| `logging.structured.json.context.prefix` | `String` | _(none)_ | The prefix to use when inserting context data. | - | spring-boot 4.1.2 |
| `logging.structured.json.customizer` | `Set<Class<? extends StructuredLoggingJsonMembersCustomizer<?>>>` | _(none)_ | Fully qualified class names of StructuredLoggingJsonMembersCustomizer implementations | - | spring-boot 4.1.2 |
| `logging.structured.json.exclude` | `Set<String>` | _(none)_ | Member paths that should be excluded from structured logging JSON | - | spring-boot 4.1.2 |
| `logging.structured.json.include` | `Set<String>` | _(none)_ | Member paths that should be included in structured logging JSON | - | spring-boot 4.1.2 |
| `logging.structured.json.rename` | `Map<String,String>` | _(none)_ | Mapping between member paths and an alternative name that should be used in structured logging JSON | Map: entry keys are not enumerated | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.include-common-frames` | `Boolean` | _(none)_ | Whether common frames should be included. | - | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.include-hashes` | `Boolean` | _(none)_ | Whether stack trace hashes should be included. | - | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.max-length` | `Integer` | _(none)_ | Maximum length to print. | - | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.max-throwable-depth` | `Integer` | _(none)_ | Maximum throwable depth to print. | - | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.printer` | `String` | _(none)_ | Name of the printer to use. Can be 'standard', 'logging-system', or the fully-qualified class name of a StackTracePrinter. When not specified 'logging-system' or 'standard' will be used depending if other properties are set. | - | spring-boot 4.1.2 |
| `logging.structured.json.stacktrace.root` | `SSRoot` | _(none)_ | Root ordering (root first or root last). | - | spring-boot 4.1.2 |
| `logging.threshold.console` | `String` | `TRACE` | Log level threshold for console output. | - | spring-boot 4.1.2 |
| `logging.threshold.file` | `String` | `TRACE` | Log level threshold for file output. | - | spring-boot 4.1.2 |

### Spring SSL bundles and JMS (`spring.ssl.*`, `spring.jms.*`)

| Property | Type | Default | Description | Notes | Source |
|---|---|---|---|---|---|
| `spring.jms.cache.consumers` | `Boolean` | `false` | Whether to cache message consumers. | - | spring-boot-jms 4.1.2 |
| `spring.jms.cache.enabled` | `Boolean` | `true` | Whether to cache sessions. | - | spring-boot-jms 4.1.2 |
| `spring.jms.cache.producers` | `Boolean` | `true` | Whether to cache message producers. | - | spring-boot-jms 4.1.2 |
| `spring.jms.cache.session-cache-size` | `Integer` | `1` | Size of the session cache (per JMS Session type). | - | spring-boot-jms 4.1.2 |
| `spring.jms.client-id` | `String` | _(none)_ | Client id of the connection. | - | spring-boot-jms 4.1.2 |
| `spring.jms.jndi-name` | `String` | _(none)_ | Connection factory JNDI name. When set, takes precedence to others connection factory auto-configurations. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.acknowledge-mode` |  | _(none)_ | - | **Deprecated**; since 3.2.0; use `spring.jms.listener.session.acknowledge-mode` | spring-boot-jms 4.1.2 |
| `spring.jms.listener.auto-startup` | `Boolean` | `true` | Start the container automatically on startup. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.concurrency` | `Integer` | _(none)_ | - | **Deprecated**; since 3.2.0; use `spring.jms.listener.min-concurrency` | spring-boot-jms 4.1.2 |
| `spring.jms.listener.max-concurrency` | `Integer` | _(none)_ | Maximum number of concurrent consumers. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.max-messages-per-task` | `Integer` | _(none)_ | Maximum number of messages to process in one task. By default, unlimited unless a SchedulingTaskExecutor is configured on the listener (10 messages), as it indicates a preference for short-lived tasks. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.min-concurrency` | `Integer` | _(none)_ | Minimum number of concurrent consumers. When max-concurrency is not specified the minimum will also be used as the maximum. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.receive-timeout` | `Duration` | `1s` (metadata); effective `30000` ms | Timeout to use for receive calls. Use -1 for a no-wait receive or 0 for no timeout at all. The latter is only feasible if not running within a transaction manager and is generally discouraged since it prevents clean shutdown. | Effective default is 30000 ms: the MQ starter's `MQConfigurationListenerDefault` sets it unless a receive timeout is set under `spring.jms.listener.` (inferred from bytecode, not run-tested) | spring-boot-jms 4.1.2 |
| `spring.jms.listener.session.acknowledge-mode` | `AcknowledgeMode` | `auto` | Acknowledge mode of the listener container. | - | spring-boot-jms 4.1.2 |
| `spring.jms.listener.session.transacted` | `Boolean` | _(none)_ | Whether the listener container should use transacted JMS sessions. Defaults to false in the presence of a JtaTransactionManager and true otherwise. | - | spring-boot-jms 4.1.2 |
| `spring.jms.pub-sub-domain` | `Boolean` | `false` | Whether the default destination type is topic. | - | spring-boot-jms 4.1.2 |
| `spring.jms.subscription-durable` | `Boolean` | `false` | Whether the subscription is durable. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.default-destination` | `String` | _(none)_ | Default destination to use on send and receive operations that do not have a destination parameter. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.delivery-delay` | `Duration` | _(none)_ | Delivery delay to use for send calls. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.delivery-mode` | `DeliveryMode` | _(none)_ | Delivery mode. Enables QoS (Quality of Service) when set. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.priority` | `Integer` | _(none)_ | Priority of a message when sending. Enables QoS (Quality of Service) when set. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.qos-enabled` | `Boolean` | _(none)_ | Whether to enable explicit QoS (Quality of Service) when sending a message. When enabled, the delivery mode, priority and time-to-live properties will be used when sending a message. QoS is automatically enabled when at least one of those settings is customized. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.receive-timeout` | `Duration` | _(none)_ | Timeout to use for receive calls. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.session.acknowledge-mode` | `AcknowledgeMode` | `auto` | Acknowledge mode used when creating sessions. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.session.transacted` | `Boolean` | `false` | Whether to use transacted sessions. | - | spring-boot-jms 4.1.2 |
| `spring.jms.template.time-to-live` | `Duration` | _(none)_ | Time-to-live of a message when sending. Enables QoS (Quality of Service) when set. | - | spring-boot-jms 4.1.2 |
| `spring.ssl.bundle.jks` | `Map<String,JksSslBundleProperties>` | _(none)_ | Java keystore SSL trust material. | Map: entry keys are not enumerated | spring-boot-autoconfigure 4.1.2 |
| `spring.ssl.bundle.pem` | `Map<String,PemSslBundleProperties>` | _(none)_ | PEM-encoded SSL trust material. | Map: entry keys are not enumerated | spring-boot-autoconfigure 4.1.2 |
| `spring.ssl.bundle.watch.file.quiet-period` | `Duration` | `10s` | Quiet period, after which changes are detected. | - | spring-boot-autoconfigure 4.1.2 |

## Not listed here

The jar's metadata holds 1464 properties in total; 473 are listed above. The rest belong to generic Spring Boot / Spring Cloud / Micrometer
modules and are accepted by the connector but are not specific to it. Omitted groups (first two key segments, count):

| Prefix | Count |
|---|---|
| `management.metrics.*` | 215 |
| `spring.cloud.*` | 112 |
| `server.tomcat.*` | 54 |
| `spring.mvc.*` | 39 |
| `spring.jackson.*` | 34 |
| `spring.web.*` | 32 |
| `spring.http.*` | 27 |
| `server.servlet.*` | 26 |
| `spring.integration.*` | 25 |
| `spring.resources.*` | 25 |
| `management.wavefront.*` | 24 |
| `spring.boot.*` | 21 |
| `management.influx.*` | 20 |
| `spring.task.*` | 19 |
| `management.elastic.*` | 16 |
| `management.otlp.*` | 16 |
| `management.prometheus.*` | 16 |
| `management.atlas.*` | 15 |
| `management.dynatrace.*` | 15 |
| `spring.main.*` | 12 |
| `spring.servlet.*` | 12 |
| `management.newrelic.*` | 11 |
| `management.stackdriver.*` | 11 |
| `management.datadog.*` | 10 |
| `management.statsd.*` | 10 |
| `server.reactive.*` | 10 |
| `management.appoptics.*` | 9 |
| `management.graphite.*` | 9 |
| `spring.banner.*` | 9 |
| `management.humio.*` | 8 |
| `management.kairos.*` | 8 |
| `management.ganglia.*` | 7 |
| `server.error.*` | 7 |
| `spring.messages.*` | 7 |
| `spring.security.*` | 7 |
| `spring.application.*` | 6 |
| `spring.config.*` | 6 |
| `encrypt.key-store.*` | 5 |
| `management.observations.*` | 5 |
| `server.compression.*` | 5 |
| `spring.jmx.*` | 5 |
| `spring.profiles.*` | 5 |
| `spring.info.*` | 4 |
| `encrypt.rsa.*` | 3 |
| `management.jmx.*` | 3 |
| `management.trace.*` | 3 |
| `vcap.application.*` | 3 |
| `management.cloudfoundry.*` | 2 |
| `management.httpexchanges.*` | 2 |
| `spring.aop.*` | 2 |
| `spring.pid.*` | 2 |
| `spring.transaction.*` | 2 |
| `debug.*` | 1 |
| `encrypt.fail-on-error.*` | 1 |
| `encrypt.key.*` | 1 |
| `encrypt.salt.*` | 1 |
| `health.config.*` | 1 |
| `info.*` | 1 |
| `management.auditevents.*` | 1 |
| `management.logging.*` | 1 |
| `server.connection-timeout.*` | 1 |
| `server.forward-headers-strategy.*` | 1 |
| `server.http2.*` | 1 |
| `server.max-http-header-size.*` | 1 |
| `server.max-http-post-size.*` | 1 |
| `server.max-http-request-header-size.*` | 1 |
| `server.server-header.*` | 1 |
| `server.use-forward-headers.*` | 1 |
| `spring.autoconfigure.*` | 1 |
| `spring.beaninfo.*` | 1 |
| `spring.dao.*` | 1 |
| `spring.git.*` | 1 |
| `spring.jpa.*` | 1 |
| `spring.jta.*` | 1 |
| `spring.lifecycle.*` | 1 |
| `spring.mandatory-file-encoding.*` | 1 |
| `spring.output.*` | 1 |
| `spring.persistence.*` | 1 |
| `spring.reactor.*` | 1 |
| `spring.threads.*` | 1 |
| `spring.validation.*` | 1 |
| `trace.*` | 1 |

To get every property for another release, run `generate-env-reference.ps1` against its image (see [README.md](README.md)).
