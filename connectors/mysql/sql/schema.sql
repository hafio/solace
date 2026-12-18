-- Target table for the example in doc.md (MySQL 8.0+).
-- Safe to re-run: nothing is dropped.

CREATE TABLE IF NOT EXISTS order_event (
    id          BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    createDt    DATETIME(3)     NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    topic       VARCHAR(255)    NOT NULL COMMENT 'full published topic',
    region      VARCHAR(64)     NULL     COMMENT 'topic level 3',
    storeId     VARCHAR(64)     NULL     COMMENT 'topic level 4',
    orderId     VARCHAR(64)     NOT NULL COMMENT '.orderId',
    customerId  VARCHAR(64)     NULL     COMMENT '.customer.customerId',
    payload     LONGTEXT        NOT NULL COMMENT 'full JSON body',
    PRIMARY KEY (id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

-- Least-privilege account for the connector. Replace the database name, host and password.
-- CREATE USER 'sqlconn'@'%' IDENTIFIED BY '<password>';
-- GRANT INSERT ON appdb.order_event TO 'sqlconn'@'%';
