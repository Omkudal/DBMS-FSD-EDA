-- ============================================================================
-- Personal Expense Tracker - MySQL 8.0 Database Schema
-- ============================================================================
-- Normalized to BCNF based on personal_expense_tracker_messy_5000.csv
-- Includes:
--   1. Lookup tables: transaction_types, categories, payment_methods, account_types
--   2. Core fact table: transactions (4,730 cleaned valid records)
--   3. Audit table: quarantined_transactions (235 incomplete/invalid records)
-- ============================================================================

CREATE DATABASE IF NOT EXISTS personal_expense_tracker
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE personal_expense_tracker;

-- Drop tables in reverse dependency order for clean re-execution
DROP TABLE IF EXISTS quarantined_transactions;
DROP TABLE IF EXISTS transactions;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS transaction_types;
DROP TABLE IF EXISTS payment_methods;
DROP TABLE IF EXISTS account_types;

-- ----------------------------------------------------------------------------
-- 1. Lookup Table: transaction_types
--    Stores canonical transaction directions: Income, Expense
-- ----------------------------------------------------------------------------
CREATE TABLE transaction_types (
    transaction_type_id INT AUTO_INCREMENT,
    type_name           VARCHAR(20) NOT NULL,

    CONSTRAINT pk_transaction_types PRIMARY KEY (transaction_type_id),
    CONSTRAINT uq_transaction_types_name UNIQUE (type_name),
    CONSTRAINT chk_transaction_type_valid CHECK (type_name IN ('Income', 'Expense'))
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 2. Lookup Table: categories
--    Enforces Category -> Transaction_Type dependency in 3NF / BCNF
-- ----------------------------------------------------------------------------
CREATE TABLE categories (
    category_id         INT AUTO_INCREMENT,
    category_name       VARCHAR(50) NOT NULL,
    transaction_type_id INT NOT NULL,

    CONSTRAINT pk_categories PRIMARY KEY (category_id),
    CONSTRAINT uq_categories_name UNIQUE (category_name),
    CONSTRAINT chk_category_name_nonempty CHECK (CHAR_LENGTH(TRIM(category_name)) > 0),
    CONSTRAINT fk_categories_transaction_type
        FOREIGN KEY (transaction_type_id)
        REFERENCES transaction_types (transaction_type_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 3. Lookup Table: payment_methods
--    Stores canonical payment modes: Cash, Credit Card, Debit Card,
--    Net Banking, UPI, Wallet
-- ----------------------------------------------------------------------------
CREATE TABLE payment_methods (
    payment_method_id INT AUTO_INCREMENT,
    method_name       VARCHAR(30) NOT NULL,

    CONSTRAINT pk_payment_methods PRIMARY KEY (payment_method_id),
    CONSTRAINT uq_payment_methods_name UNIQUE (method_name),
    CONSTRAINT chk_payment_method_nonempty CHECK (CHAR_LENGTH(TRIM(method_name)) > 0)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 4. Lookup Table: account_types
--    Stores canonical account types: Credit Account, Current, Savings, Wallet
-- ----------------------------------------------------------------------------
CREATE TABLE account_types (
    account_type_id INT AUTO_INCREMENT,
    account_name    VARCHAR(30) NOT NULL,

    CONSTRAINT pk_account_types PRIMARY KEY (account_type_id),
    CONSTRAINT uq_account_types_name UNIQUE (account_name),
    CONSTRAINT chk_account_name_nonempty CHECK (CHAR_LENGTH(TRIM(account_name)) > 0)
) ENGINE=InnoDB;

-- ----------------------------------------------------------------------------
-- 5. Core Table: transactions
--    Stores all validated financial transactions with strict FK & CHECK rules
-- ----------------------------------------------------------------------------
CREATE TABLE transactions (
    transaction_id    VARCHAR(20)    NOT NULL,
    transaction_date  DATE           NOT NULL,
    category_id       INT            NOT NULL,
    payment_method_id INT            NOT NULL,
    account_type_id   INT            NOT NULL,
    description       VARCHAR(150)   NULL DEFAULT NULL,
    amount            DECIMAL(12, 2) NOT NULL,
    created_at        TIMESTAMP      NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_transactions PRIMARY KEY (transaction_id),
    CONSTRAINT chk_transaction_id_nonempty CHECK (CHAR_LENGTH(TRIM(transaction_id)) > 0),
    CONSTRAINT chk_transaction_amount_positive CHECK (amount > 0),

    CONSTRAINT fk_transactions_category
        FOREIGN KEY (category_id)
        REFERENCES categories (category_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_payment_method
        FOREIGN KEY (payment_method_id)
        REFERENCES payment_methods (payment_method_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT,

    CONSTRAINT fk_transactions_account_type
        FOREIGN KEY (account_type_id)
        REFERENCES account_types (account_type_id)
        ON UPDATE CASCADE
        ON DELETE RESTRICT
) ENGINE=InnoDB;

-- Indexes on frequently queried columns (date, foreign keys, amount)
CREATE INDEX idx_transactions_date ON transactions (transaction_date);
CREATE INDEX idx_transactions_category ON transactions (category_id);
CREATE INDEX idx_transactions_payment_method ON transactions (payment_method_id);
CREATE INDEX idx_transactions_account_type ON transactions (account_type_id);
CREATE INDEX idx_transactions_amount ON transactions (amount);

-- ----------------------------------------------------------------------------
-- 6. Audit / Quarantine Table: quarantined_transactions
--    Preserves the 235 invalid/incomplete unique-ID rows from the raw CSV
--    so no record is silently discarded and every row can be audited.
-- ----------------------------------------------------------------------------
CREATE TABLE quarantined_transactions (
    quarantine_id        INT AUTO_INCREMENT,
    source_row_number    INT          NOT NULL,
    transaction_id       VARCHAR(20)  NOT NULL,
    raw_date             VARCHAR(50)  NULL DEFAULT NULL,
    raw_transaction_type VARCHAR(50)  NULL DEFAULT NULL,
    raw_category         VARCHAR(50)  NULL DEFAULT NULL,
    raw_description      VARCHAR(150) NULL DEFAULT NULL,
    raw_amount           VARCHAR(50)  NULL DEFAULT NULL,
    raw_payment_method   VARCHAR(50)  NULL DEFAULT NULL,
    raw_account_type     VARCHAR(50)  NULL DEFAULT NULL,
    rejection_reason     VARCHAR(255) NOT NULL,
    quarantined_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_quarantined_transactions PRIMARY KEY (quarantine_id),
    CONSTRAINT uq_quarantined_transaction_id UNIQUE (transaction_id)
) ENGINE=InnoDB;
