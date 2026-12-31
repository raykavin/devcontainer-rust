# Web patterns

Reference for `.claude/rules/web.md`. Examples use `axum` with `serde`. Read the
section you need, and prefer the conventions already in the project.

## Domain error to HTTP status

The domain knows nothing about HTTP; one `IntoResponse` owns the mapping:

```rust
use axum::{Json, Router, extract::{Path, State}, http::StatusCode, response::{IntoResponse, Response}, routing::get};
use serde::Serialize;

#[derive(Debug)]
pub enum BillingError {
    NotFound,
    Forbidden,
    Storage(std::io::Error),
}

pub struct ApiError(BillingError);

impl From<BillingError> for ApiError {
    fn from(error: BillingError) -> Self {
        Self(error)
    }
}

impl IntoResponse for ApiError {
    fn into_response(self) -> Response {
        let (status, code) = match self.0 {
            BillingError::NotFound => (StatusCode::NOT_FOUND, "not_found"),
            BillingError::Forbidden => (StatusCode::FORBIDDEN, "forbidden"),
            BillingError::Storage(cause) => {
                // The cause goes to the log, never to the client
                eprintln!("storage error: {cause}");
                (StatusCode::INTERNAL_SERVER_ERROR, "internal")
            }
        };
        (status, Json(serde_json::json!({ "error": code }))).into_response()
    }
}

#[derive(Serialize)]
struct InvoiceResponse {
    id: u64,
    total_cents: i64,
}

async fn show(State(billing): State<Billing>, user: CurrentUser, Path(id): Path<u64>) -> Result<Json<InvoiceResponse>, ApiError> {
    // The domain authorizes: the identity is an argument, not a global
    let invoice = billing.invoice(user.id, id).await?;
    Ok(Json(InvoiceResponse { id: invoice.id, total_cents: invoice.total_cents }))
}

pub fn router(billing: Billing) -> Router {
    Router::new()
        .route("/api/v1/invoices/{id}", get(show))
        .route("/health", get(|| async { StatusCode::OK }))
        .with_state(billing)
}
```

Without a `_` arm, a new error variant does not compile until it has a status.
Use the project's logger instead of `eprintln!`.

## Authentication as an extractor

```rust
use axum::{extract::FromRequestParts, http::request::Parts};

pub struct CurrentUser {
    pub id: u64,
}

impl<S: Send + Sync> FromRequestParts<S> for CurrentUser {
    type Rejection = StatusCode;

    async fn from_request_parts(parts: &mut Parts, _state: &S) -> Result<Self, Self::Rejection> {
        // An authentication layer verified the token and inserted the identity
        let id = parts.extensions.get::<u64>().copied().ok_or(StatusCode::UNAUTHORIZED)?;
        Ok(Self { id })
    }
}
```

A handler that takes `CurrentUser` cannot run without an identity.

## Server

```rust
pub async fn serve(billing: Billing, port: u16) -> std::io::Result<()> {
    let listener = tokio::net::TcpListener::bind(("0.0.0.0", port)).await?;
    axum::serve(listener, router(billing))
        .with_graceful_shutdown(async { drop(shutdown_signal().await) })
        .await
}
```

`shutdown_signal` is in `concurrency-patterns.md`. Add `tower-http` layers for
timeouts, body limits, tracing and CORS. The dev container publishes port 8080,
and the production image checks `HEALTHCHECK_URL`
(`http://localhost:8080/health`).

## Tests without a network

`tower::ServiceExt::oneshot` calls the router directly:

```rust
#[cfg(test)]
mod tests {
    use super::*;
    use axum::{body::Body, http::Request};
    use tower::ServiceExt;

    #[tokio::test]
    async fn rejects_requests_without_identity() {
        let request = Request::get("/api/v1/invoices/1").body(Body::empty()).unwrap();
        let response = router(Billing::default()).oneshot(request).await.unwrap();
        assert_eq!(response.status(), StatusCode::UNAUTHORIZED);
    }
}
```

## Interface scope

| Concern | Owner |
| --- | --- |
| Domain, persistence, async tasks, handlers, JSON types | Sirius |
| `frontend/`, templates, static assets, interface text | Vega |
| Router, `Cargo.toml`, `package.json`, build configuration | Coordinator, or the one writer named in the plan |

Agree on routes, request and response types (or the template context) first.
Vega can then build against that contract while Sirius implements it.

## Accessibility checklist

- Buttons act, links navigate; no click handlers on plain `div`s.
- Every input has a label; errors are associated with their input.
- Focus is visible and moves sensibly after a dialog opens or closes.
- Color is not the only signal, and contrast is sufficient in every theme.
- Layout works at 320 px width and with keyboard only.
