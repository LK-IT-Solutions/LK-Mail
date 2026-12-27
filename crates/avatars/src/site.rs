//! A site's own icon, asked of the sender's site and of no other service: the icon its start page
//! names (`<link rel="icon">`, `<link rel="apple-touch-icon">`), else `/favicon.ico`.
//!
//! The sender chooses the domain, so every address is untrusted: only HTTPS, only host names that
//! resolve to public addresses (a mail must not make the app call a device on the local network),
//! no proxy, and a redirect only inside the site's registrable domain.
use crate::cache::now;
use reqwest::{
    Client, Response, StatusCode, Url,
    dns::{Addrs, Name, Resolve, Resolving},
    header::{LOCATION, USER_AGENT},
};
use sha2::{Digest, Sha256};
use std::{
    io,
    net::{IpAddr, Ipv4Addr, Ipv6Addr, SocketAddr},
    sync::{
        Arc,
        atomic::{AtomicI64, Ordering},
    },
    time::Duration,
};

/// The start page is read up to this size: its `<head>` holds the icon links.
const PAGE_BYTES: usize = 256 * 1024;
/// The icons of one page that are tried, best first, before `/favicon.ico`.
const NAMED_ICONS: usize = 2;
const REDIRECTS: usize = 3;
/// A site that did not answer is asked again after this time.
const RETRY_SECONDS: i64 = 600;
const AGENT: &str = concat!("LKMail/", env!("CARGO_PKG_VERSION"));

pub(super) struct SiteIcons {
    client: Client,
    // A test's local server takes the web's place: `<fixture>/<site>/` is the site's start page.
    fixture: Option<String>,
    // When a site that did not answer is asked again. A stripe per hash of the site, so that no
    // sender domain stays in memory.
    retry_at: [AtomicI64; 64],
}

impl SiteIcons {
    pub fn new() -> io::Result<Self> {
        let client = Client::builder()
            .timeout(Duration::from_secs(5))
            .redirect(reqwest::redirect::Policy::none())
            .no_proxy()
            .dns_resolver(Arc::new(PublicHosts))
            .build()
            .map_err(|_| io::Error::other("could not start avatar HTTP client"))?;
        Ok(Self {
            client,
            fixture: None,
            retry_at: std::array::from_fn(|_| AtomicI64::new(0)),
        })
    }

    #[cfg(test)]
    pub fn at(fixture: &str) -> Self {
        Self {
            fixture: Some(fixture.to_owned()),
            ..Self::new().expect("a client")
        }
    }

    /// The site's icon as a thumbnail. `Ok(None)`: the site has no icon that the app can show.
    /// `Err`: the site did not answer, which says nothing about its icon.
    pub async fn icon(
        &self,
        site: &str,
        permit: tokio::sync::OwnedSemaphorePermit,
    ) -> io::Result<Option<Vec<u8>>> {
        let unavailable = || io::Error::other("avatar source temporarily unavailable");
        let stripe = &self.retry_at[Sha256::digest(site)[0] as usize % self.retry_at.len()];
        if stripe.load(Ordering::Relaxed) > now() {
            return Err(unavailable());
        }
        // What `owner` gives for the site's own addresses.
        let owner = if self.fixture.is_some() { "" } else { site };
        // Many sites answer only under `www`.
        let mut start = None;
        for host in [site.to_owned(), format!("www.{site}")] {
            let Some(url) = self.start_url(&host) else {
                return Ok(None);
            };
            if let Ok(response) = self.get(url, owner).await {
                start = Some(response);
                break;
            }
        }
        let Some(start) = start else {
            stripe.fetch_max(now() + RETRY_SECONDS, Ordering::Relaxed);
            return Err(unavailable());
        };

        let mut icons = Vec::new();
        let mut root = None;
        if let Some(mut page) = start {
            let base = page.url().clone();
            if page.status() == StatusCode::OK {
                let html = read_start(&mut page).await;
                icons = named_icons(&String::from_utf8_lossy(&html), &base);
                icons.truncate(NAMED_ICONS);
            }
            root = self.root_icon(&base);
        }
        icons.extend(root);

        for icon in icons {
            let Some(owner) = self.owner(&icon) else {
                continue;
            };
            let Ok(Some(mut response)) = self.get(icon, &owner).await else {
                continue;
            };
            if response.status() != StatusCode::OK {
                continue;
            }
            let Ok(Some(bytes)) = crate::providers::read_bounded(&mut response).await else {
                continue;
            };
            let thumb = tokio::task::spawn_blocking(move || crate::thumbnail(&bytes)).await?;
            if thumb.is_some() {
                drop(permit);
                return Ok(thumb);
            }
        }
        Ok(None)
    }

    fn start_url(&self, host: &str) -> Option<Url> {
        match &self.fixture {
            Some(fixture) => Url::parse(&format!("{fixture}/{host}/")).ok(),
            None => Url::parse(&format!("https://{host}/")).ok(),
        }
    }

    /// `/favicon.ico` of the host that answered with the start page.
    fn root_icon(&self, page: &Url) -> Option<Url> {
        let path = if self.fixture.is_some() {
            "favicon.ico"
        } else {
            "/favicon.ico"
        };
        page.join(path).ok()
    }

    /// The registrable domain that a URL's redirects must stay in; None for a URL that the app
    /// does not ask: not HTTPS, an IP address, a port of its own, a name with no public suffix.
    pub(super) fn owner(&self, url: &Url) -> Option<String> {
        if let Some(fixture) = &self.fixture {
            return url.as_str().starts_with(fixture.as_str()).then(String::new);
        }
        // None for an IP address.
        let host = url.domain()?;
        if url.scheme() != "https" || url.port().is_some() || !url.username().is_empty() {
            return None;
        }
        psl::domain_str(host).map(str::to_owned)
    }

    /// Asks for `url` and follows its redirects inside `owner`. `Ok(None)`: the URL, or a
    /// redirect of it, is not one the app asks. `Err`: no answer.
    async fn get(&self, mut url: Url, owner: &str) -> io::Result<Option<Response>> {
        let unavailable = || io::Error::other("avatar source temporarily unavailable");
        for _ in 0..=REDIRECTS {
            if self.owner(&url).as_deref() != Some(owner) {
                return Ok(None);
            }
            let response = self
                .client
                .get(url.clone())
                .header(USER_AGENT, AGENT)
                .send()
                .await
                .map_err(|_| unavailable())?;
            if !response.status().is_redirection() {
                return Ok(Some(response));
            }
            let next = response
                .headers()
                .get(LOCATION)
                .and_then(|to| to.to_str().ok())
                .and_then(|to| url.join(to).ok());
            match next {
                Some(next) => url = next,
                None => return Ok(None),
            }
        }
        Ok(None)
    }
}

/// The first part of a start page, however long the page is.
async fn read_start(page: &mut Response) -> Vec<u8> {
    let mut body = Vec::new();
    while body.len() < PAGE_BYTES
        && let Ok(Some(chunk)) = page.chunk().await
    {
        let room = PAGE_BYTES - body.len();
        body.extend_from_slice(&chunk[..chunk.len().min(room)]);
    }
    body
}

/// The icons that a page's `<link>` elements name, as URLs, the best for a 96 px thumbnail
/// first. An SVG is left out: the thumbnail decoder reads raster images only.
pub(super) fn named_icons(html: &str, base: &Url) -> Vec<Url> {
    // ASCII lowercase keeps every byte offset, so a place found in `lower` is the same in `html`.
    let lower = html.to_ascii_lowercase();
    let head = lower.find("<body").unwrap_or(lower.len());
    let mut found: Vec<(u32, Url)> = Vec::new();
    let mut at = 0;
    while let Some(open) = lower[at..head].find("<link") {
        let from = at + open + "<link".len();
        let to = lower[from..]
            .find('>')
            .map_or(lower.len(), |end| from + end);
        at = to;
        let (mut rel, mut href, mut sizes, mut kind) = (None, None, None, None);
        for (name, value) in attributes(&html[from..to]) {
            match name.to_ascii_lowercase().as_str() {
                "rel" => rel = Some(value.to_ascii_lowercase()),
                "href" => href = Some(value.replace("&amp;", "&")),
                "sizes" => sizes = Some(value.to_ascii_lowercase()),
                "type" => kind = Some(value.to_ascii_lowercase()),
                _ => {}
            }
        }
        let (Some(rel), Some(href)) = (rel, href) else {
            continue;
        };
        let touch = rel
            .split_ascii_whitespace()
            .any(|word| word.starts_with("apple-touch-icon"));
        if !touch && !rel.split_ascii_whitespace().any(|word| word == "icon") {
            continue;
        }
        let Ok(url) = base.join(href.trim()) else {
            continue;
        };
        if kind.as_deref() == Some("image/svg+xml") || url.path().ends_with(".svg") {
            continue;
        }
        // A touch icon with no size is 180 px by convention; a plain icon with none is small.
        let size = sizes
            .as_deref()
            .and_then(largest)
            .unwrap_or(if touch { 180 } else { 32 });
        found.push((size, url));
    }
    // The smallest icon that fills the thumbnail, else the largest.
    found.sort_by_key(|(size, _)| {
        if *size >= crate::THUMB_SIZE {
            (0, *size)
        } else {
            (1, u32::MAX - *size)
        }
    });
    found.into_iter().map(|(_, url)| url).collect()
}

/// The largest width in a `sizes` value ("16x16 32x32").
fn largest(sizes: &str) -> Option<u32> {
    sizes
        .split_ascii_whitespace()
        .filter_map(|size| size.split_once('x')?.0.parse::<u32>().ok())
        .max()
}

/// The attributes of a tag's inside (`rel="icon" href=/a.png`), as (name, value).
fn attributes(tag: &str) -> Vec<(&str, &str)> {
    let mut list = Vec::new();
    let mut rest = tag.trim_start_matches(|c: char| c.is_whitespace() || c == '/');
    while !rest.is_empty() {
        let end = rest
            .find(|c: char| c.is_whitespace() || c == '=' || c == '/')
            .unwrap_or(rest.len());
        let name = &rest[..end];
        rest = rest[end..].trim_start();
        let mut value = "";
        if let Some(after) = rest.strip_prefix('=') {
            let after = after.trim_start();
            let quote = after.chars().next().filter(|c| matches!(c, '"' | '\''));
            match quote {
                Some(quote) => {
                    let inside = &after[1..];
                    let close = inside.find(quote).unwrap_or(inside.len());
                    value = &inside[..close];
                    rest = inside.get(close + 1..).unwrap_or("");
                }
                None => {
                    let close = after.find(char::is_whitespace).unwrap_or(after.len());
                    value = &after[..close];
                    rest = &after[close..];
                }
            }
        }
        if !name.is_empty() {
            list.push((name, value));
        }
        rest = rest.trim_start_matches(|c: char| c.is_whitespace() || c == '/');
    }
    list
}

/// Resolves a host name to its public addresses only.
struct PublicHosts;

impl Resolve for PublicHosts {
    fn resolve(&self, name: Name) -> Resolving {
        Box::pin(async move {
            let found = tokio::net::lookup_host((name.as_str(), 0)).await?;
            let public: Vec<SocketAddr> = found.filter(|to| is_public(to.ip())).collect();
            if public.is_empty() {
                return Err("the host has no public address".into());
            }
            Ok(Box::new(public.into_iter()) as Addrs)
        })
    }
}

/// False for an address of this machine, of a local network or of no host at all.
pub(super) fn is_public(ip: IpAddr) -> bool {
    match ip {
        IpAddr::V4(ip) => is_public_v4(ip),
        IpAddr::V6(ip) => match ip.to_ipv4_mapped() {
            Some(mapped) => is_public_v4(mapped),
            None => is_public_v6(ip),
        },
    }
}

fn is_public_v4(ip: Ipv4Addr) -> bool {
    let [a, b, ..] = ip.octets();
    !(ip.is_unspecified()
        || ip.is_loopback()
        || ip.is_private()
        || ip.is_link_local()
        || ip.is_broadcast()
        || ip.is_multicast()
        || ip.is_documentation()
        || a == 0
        // Carrier-grade NAT, protocol assignments, benchmarking, reserved.
        || (a == 100 && (64..128).contains(&b))
        || (a == 192 && b == 0 && ip.octets()[2] == 0)
        || (a == 198 && (18..20).contains(&b))
        || a >= 240)
}

fn is_public_v6(ip: Ipv6Addr) -> bool {
    let first = ip.segments()[0];
    !(ip.is_unspecified()
        || ip.is_loopback()
        || ip.is_multicast()
        // Unique local, link-local, documentation, NAT64 (an IPv4 address inside).
        || first & 0xfe00 == 0xfc00
        || first & 0xffc0 == 0xfe80
        || (first == 0x2001 && ip.segments()[1] == 0x0db8)
        || (first == 0x0064 && ip.segments()[1] == 0xff9b))
}
