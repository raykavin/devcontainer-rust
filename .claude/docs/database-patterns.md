# Persistence patterns

Reference for `.claude/rules/database.md`. Examples use `sqlx` with PostgreSQL.
Read the section you need.

## Choosing storage

- Process memory: data that can be rebuilt after a restart.
- A relational database: durable domain data. SQLite when one process owns it.

The template ships no database service. Add one to
`.devcontainer/docker-compose.yml` on the `devnet` network, or point
`DATABASE_URL` at an external host. `localhost` is the dev container itself.

## Row to domain

```rust
use sqlx::{FromRow, PgPool};

#[derive(Debug, PartialEq, Eq)]
pub enum Status {
    Open,
    Paid,
}

#[derive(Debug)]
pub struct Order {
    pub id: i64,
    pub status: Status,
}

#[derive(FromRow)]
struct OrderRow {
    id: i64,
    status: String,
}

impl TryFrom<OrderRow> for Order {
    type Error = StoreError;

    fn try_from(row: OrderRow) -> Result<Self, Self::Error> {
        let status = match row.status.as_str() {
            "open" => Status::Open,
            "paid" => Status::Paid,
            other => return Err(StoreError::Corrupt(format!("order {}: status {other}", row.id))),
        };
        Ok(Self { id: row.id, status })
    }
}
```

## Errors

```rust
#[derive(Debug)]
pub enum StoreError {
    Duplicate,
    Corrupt(String),
    Database(sqlx::Error),
}

impl From<sqlx::Error> for StoreError {
    fn from(error: sqlx::Error) -> Self {
        match &error {
            sqlx::Error::Database(cause) if cause.is_unique_violation() => Self::Duplicate,
            _ => Self::Database(error),
        }
    }
}
```

## Transactions

```rust
pub async fn place_order(pool: &PgPool, sku: &str, quantity: i32) -> Result<Option<i64>, StoreError> {
    let mut tx = pool.begin().await?;
    let reserved = sqlx::query("UPDATE stock SET quantity = quantity - $2 WHERE sku = $1 AND quantity >= $2")
        .bind(sku)
        .bind(quantity)
        .execute(&mut *tx)
        .await?;
    if reserved.rows_affected() == 0 {
        return Ok(None); // dropping the transaction rolls back
    }
    let id = sqlx::query_scalar("INSERT INTO orders (sku, quantity, status) VALUES ($1, $2, 'open') RETURNING id")
        .bind(sku)
        .bind(quantity)
        .fetch_one(&mut *tx)
        .await?;
    tx.commit().await?;
    Ok(Some(id))
}
```

Send messages and call external services after commit. When losing them is not
acceptable, store an outbox row in the same transaction.

## Write idempotency

| Need | Pattern |
| --- | --- |
| Ignore duplicates | `ON CONFLICT (key) DO NOTHING`; `RETURNING` yields no row on conflict |
| Upsert | `ON CONFLICT (key) DO UPDATE SET ...` |
| Concurrent updates of one row | A version column in `WHERE`, or `SELECT ... FOR UPDATE` in a transaction |

## Reads

- One query with a join, or a second one with `WHERE id = ANY($1)`, instead of a
  query per row.
- Keyset pagination: `WHERE (inserted_at, id) < ($1, $2) ORDER BY inserted_at
  DESC, id DESC LIMIT $3`.
- `fetch` returns a stream for exports; don't collect it.

## Compile-time checks and migrations

`sqlx::query!` checks SQL against the database in `DATABASE_URL`. Run `cargo sqlx
prepare --workspace` after changing a query and commit `.sqlx/`: `make build`
then compiles without a database. `sqlx::migrate!()` embeds the migrations in the
binary, so a `migrate` subcommand can run them as a separate deploy step:
`docker run --rm ... <image> migrate`.

## Tests

`#[sqlx::test]` creates a database per test and applies the migrations. It needs
a server in `DATABASE_URL`; keep those tests separate from the pure ones.
