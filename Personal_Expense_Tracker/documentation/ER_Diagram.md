# Part 2: Entity Relationship (ER) Diagram

This ER design models the cleaned **Personal Expense Tracker** dataset (`4,730` valid records across `2025-01-01` to `2025-12-31`) and matches the exact final MySQL schema in `database/schema.sql`.

---

## 1. Mermaid ER Diagram

```mermaid
erDiagram
    TRANSACTION_TYPES ||--|{ CATEGORIES : "classifies (1:M)"
    CATEGORIES ||--o{ TRANSACTIONS : "categorizes (1:M)"
    PAYMENT_METHODS ||--o{ TRANSACTIONS : "paid_via (1:M)"
    ACCOUNT_TYPES ||--o{ TRANSACTIONS : "recorded_in (1:M)"

    TRANSACTION_TYPES {
        INT transaction_type_id PK
        VARCHAR type_name UK "Income or Expense"
    }

    CATEGORIES {
        INT category_id PK
        VARCHAR category_name UK
        INT transaction_type_id FK
    }

    PAYMENT_METHODS {
        INT payment_method_id PK
        VARCHAR method_name UK
    }

    ACCOUNT_TYPES {
        INT account_type_id PK
        VARCHAR account_name UK
    }

    TRANSACTIONS {
        VARCHAR transaction_id PK
        DATE transaction_date
        INT category_id FK
        INT payment_method_id FK
        INT account_type_id FK
        VARCHAR description "Nullable"
        DECIMAL amount "Positive (12,2)"
        TIMESTAMP created_at
    }
```

> **Note on Audit Table:** `database/schema.sql` also includes a standalone staging/audit table `quarantined_transactions` (no foreign keys) to preserve the `235` invalid/incomplete records from the raw CSV without polluting the normalized relational tables.

---

## 2. Entities, Attributes, and Keys

All five core entities are **Strong Entities** because each has its own independent primary key (`PK`) that uniquely identifies every row without depending on another entity's key. (None are weak entities.)

| Entity | Table Name | Entity Type | Primary Key (PK) | Foreign Keys (FK) | Other Attributes |
|---|---|---|---|---|---|
| **Transaction Type** | `transaction_types` | Strong | `transaction_type_id` | None | `type_name` (`UNIQUE`, `NOT NULL`) |
| **Category** | `categories` | Strong | `category_id` | `transaction_type_id` -> `transaction_types` | `category_name` (`UNIQUE`, `NOT NULL`) |
| **Payment Method** | `payment_methods` | Strong | `payment_method_id` | None | `method_name` (`UNIQUE`, `NOT NULL`) |
| **Account Type** | `account_types` | Strong | `account_type_id` | None | `account_name` (`UNIQUE`, `NOT NULL`) |
| **Transaction** | `transactions` | Strong | `transaction_id` | `category_id` -> `categories`<br>`payment_method_id` -> `payment_methods`<br>`account_type_id` -> `account_types` | `transaction_date` (`NOT NULL`), `description` (`NULL`), `amount` (`NOT NULL`, `> 0`), `created_at` (`DEFAULT CURRENT_TIMESTAMP`) |

---

## 3. Relationships, Cardinality, and Participation

1. **`TRANSACTION_TYPES` classifies `CATEGORIES` (`1:M`)**
   - **Cardinality:** One-to-Many (`1:M`). One transaction type (`Income` or `Expense`) classifies many categories (6 Income categories, 10 Expense categories), while each category belongs to exactly one transaction type.
   - **Participation:**
     - `CATEGORIES` has **Total Participation** (every category *must* belong to a valid `transaction_type_id` — enforced via `NOT NULL` FK).
     - `TRANSACTION_TYPES` has **Partial Participation** in general schema design (a type could exist before categories are added), though in our seeded dataset both `Income` and `Expense` have categories.
   - **Why `Transaction_Type` connects to `Categories` instead of directly to `Transactions`:** In the actual dataset, every category uniquely determines its transaction type (`Category -> Transaction_Type`). Linking `transaction_type_id` to `categories` enforces this rule structurally and prevents contradictory rows (such as an `Income` transaction tagged under `Rent`).

2. **`CATEGORIES` categorizes `TRANSACTIONS` (`1:M`)**
   - **Cardinality:** One-to-Many (`1:M`). One category appears in many transactions; each transaction belongs to one category.
   - **Participation:** `TRANSACTIONS` has **Total Participation** (`category_id NOT NULL`); `CATEGORIES` has **Partial Participation** (a category can exist in the lookup table even if zero transactions currently reference it).

3. **`PAYMENT_METHODS` paid_via `TRANSACTIONS` (`1:M`)**
   - **Cardinality:** One-to-Many (`1:M`). One payment method (`UPI`, `Cash`, `Debit Card`, `Credit Card`, `Net Banking`, `Wallet`) is used by many transactions; each transaction uses one payment method.
   - **Participation:** `TRANSACTIONS` has **Total Participation** (`payment_method_id NOT NULL`); `PAYMENT_METHODS` has **Partial Participation**.

4. **`ACCOUNT_TYPES` recorded_in `TRANSACTIONS` (`1:M`)**
   - **Cardinality:** One-to-Many (`1:M`). One account type (`Savings`, `Current`, `Wallet`, `Credit Account`) holds many transactions; each transaction is recorded against one account type.
   - **Participation:** `TRANSACTIONS` has **Total Participation** (`account_type_id NOT NULL`); `ACCOUNT_TYPES` has **Partial Participation**.

*(No `1:1` or `M:N` relationships exist in this dataset because each transaction record has exactly one category, one payment method, and one account type.)*
