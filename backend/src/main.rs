use axum::{
    body::Body,
    extract::{Query, State},
    http::{header, HeaderMap, HeaderValue, Method, StatusCode},
    response::{IntoResponse, Response},
    routing::get,
    Router,
};
use reqwest::Client;
use serde::Deserialize;
use tower_http::cors::{Any, CorsLayer};
use url::Url;

#[derive(Clone)]
struct AppState {
    client: Client,
}

#[derive(Deserialize)]
struct ProxyQuery {
    url: String,
}

#[tokio::main]
async fn main() {
    let state = AppState {
        client: Client::builder()
            .user_agent("Mozilla/5.0")
            .build()
            .unwrap(),
    };
    let cors = CorsLayer::new()
        .allow_origin(Any)
        .allow_methods(Any)
        .allow_headers(Any);
    let app = Router::new()
        .route("/m3u", get(m3u_handler))
        .route("/proxy", get(proxy_handler))
        .layer(cors)
        .with_state(state);
    let listener = tokio::net::TcpListener::bind("127.0.0.1:8787")
        .await
        .unwrap();
    println!("backend listening on http://127.0.0.1:8787");
    axum::serve(listener, app).await.unwrap();
}

async fn m3u_handler(State(state): State<AppState>) -> impl IntoResponse {
    let url = "https://iptv-org.github.io/iptv/countries/br.m3u";
    fetch_and_rewrite(&state, url, true).await
}

async fn proxy_handler(
    State(state): State<AppState>,
    Query(q): Query<ProxyQuery>,
) -> impl IntoResponse {
    fetch_and_rewrite(&state, &q.url, false).await
}

async fn fetch_and_rewrite(state: &AppState, url: &str, is_m3u: bool) -> Response {
    let resp = match state.client.get(url).send().await {
        Ok(r) => r,
        Err(e) => {
            return (StatusCode::BAD_GATEWAY, e.to_string()).into_response();
        }
    };
    let status = resp.status();
    let content_type = resp
        .headers()
        .get(header::CONTENT_TYPE)
        .and_then(|v| v.to_str().ok())
        .unwrap_or("")
        .to_string();
    let bytes = match resp.bytes().await {
        Ok(b) => b,
        Err(e) => {
            return (StatusCode::BAD_GATEWAY, e.to_string()).into_response();
        }
    };

    let is_playlist = content_type.contains("mpegurl")
        || content_type.contains("m3u")
        || url.ends_with(".m3u8")
        || url.ends_with(".m3u")
        || is_m3u;

    if is_playlist {
        let text = String::from_utf8_lossy(&bytes);
        let base = Url::parse(url).ok();
        let mut out = String::new();
        for line in text.lines() {
            let trimmed = line.trim();
            if trimmed.is_empty() || trimmed.starts_with('#') {
                if trimmed.contains("URI=\"") {
                    out.push_str(&rewrite_uri_attr(trimmed, &base));
                } else {
                    out.push_str(line);
                }
                out.push('\n');
                continue;
            }
            let abs = match &base {
                Some(b) => b.join(trimmed).map(|u| u.to_string()).unwrap_or_else(|_| trimmed.to_string()),
                None => trimmed.to_string(),
            };
            let proxied = format!("http://127.0.0.1:8787/proxy?url={}", urlencoding(&abs));
            out.push_str(&proxied);
            out.push('\n');
        }
        let mut headers = HeaderMap::new();
        headers.insert(header::CONTENT_TYPE, HeaderValue::from_static("application/vnd.apple.mpegurl"));
        headers.insert(header::ACCESS_CONTROL_ALLOW_ORIGIN, HeaderValue::from_static("*"));
        return (headers, out).into_response();
    }

    let mut headers = HeaderMap::new();
    let ct = if content_type.is_empty() {
        "video/mp2t"
    } else {
        &content_type
    };
    if let Ok(v) = HeaderValue::from_str(ct) {
        headers.insert(header::CONTENT_TYPE, v);
    }
    headers.insert(header::ACCESS_CONTROL_ALLOW_ORIGIN, HeaderValue::from_static("*"));
    (status, headers, bytes).into_response()
}

fn rewrite_uri_attr(line: &str, base: &Option<Url>) -> String {
    if let Some(start) = line.find("URI=\"") {
        let prefix = &line[..start + 5];
        let rest = &line[start + 5..];
        if let Some(end) = rest.find('"') {
            let uri = &rest[..end];
            let suffix = &rest[end..];
            let abs = match base {
                Some(b) => b.join(uri).map(|u| u.to_string()).unwrap_or_else(|_| uri.to_string()),
                None => uri.to_string(),
            };
            let proxied = format!("http://127.0.0.1:8787/proxy?url={}", urlencoding(&abs));
            return format!("{}{}{}", prefix, proxied, suffix);
        }
    }
    line.to_string()
}

fn urlencoding(s: &str) -> String {
    let mut out = String::new();
    for b in s.bytes() {
        match b {
            b'A'..=b'Z' | b'a'..=b'z' | b'0'..=b'9' | b'-' | b'_' | b'.' | b'~' => {
                out.push(b as char)
            }
            _ => {
                out.push_str(&format!("%{:02X}", b));
            }
        }
    }
    out
}
EOF
echo done