#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        type Cod4Querier = super::Cod4QuerierRust;

        #[qsignal]
        fn response(
            self: Pin<&mut Cod4Querier>,
            host: QString,
            port: i32,
            ok: bool,
            ping: i32,
            payload: QString,
        );

        #[qinvokable]
        fn query(&self, host: &QString, port: i32);
    }

    impl cxx_qt::Threading for Cod4Querier {}
}

use std::collections::HashMap;
use std::net::{SocketAddr, ToSocketAddrs, UdpSocket};
use std::sync::{Mutex, OnceLock};
use std::time::{Duration, Instant};

use async_executor::Executor;
use cxx_qt::Threading;
use cxx_qt_lib::QString;

#[derive(Default)]
pub struct Cod4QuerierRust;

static EXECUTOR: OnceLock<Executor<'static>> = OnceLock::new();
static DRIVER: std::sync::Once = std::sync::Once::new();

fn executor() -> &'static Executor<'static> {
    let executor = EXECUTOR.get_or_init(Executor::new);
    DRIVER.call_once(|| {
        std::thread::spawn(|| {
            smol::block_on(executor.run(futures_lite::future::pending::<()>()))
        });
    });
    executor
}

impl qobject::Cod4Querier {
    pub fn query(&self, host: &QString, port: i32) {
        let thread = self.qt_thread();
        let name = host.to_string();
        let target = format!("{name}:{port}");
        executor()
            .spawn(async move {
                let (ok, ping, payload) = probe(&target).await;
                thread
                    .queue(move |mut querier| {
                        querier.as_mut().response(
                            QString::from(name.as_str()),
                            port,
                            ok,
                            ping,
                            QString::from(payload.as_str()),
                        );
                    })
                    .unwrap();
            })
            .detach();
    }
}

static DNS_CACHE: OnceLock<Mutex<HashMap<String, SocketAddr>>> = OnceLock::new();

async fn resolve(target: &str) -> std::io::Result<SocketAddr> {
    let cache = DNS_CACHE.get_or_init(|| Mutex::new(HashMap::new()));
    if let Some(addr) = cache.lock().unwrap().get(target) {
        return Ok(*addr);
    }
    let owned = target.to_owned();
    let addr = smol::unblock(move || {
        owned.to_socket_addrs()?.next().ok_or_else(|| {
            std::io::Error::new(std::io::ErrorKind::NotFound, "no address for target")
        })
    })
    .await?;
    cache.lock().unwrap().insert(target.to_owned(), addr);
    Ok(addr)
}

async fn probe(target: &str) -> (bool, i32, String) {
    let start = Instant::now();
    let query = async {
        let addr = resolve(target).await?;
        let socket =
            smol::Async::<UdpSocket>::bind(SocketAddr::from(([0, 0, 0, 0], 0)))?;
        socket
            .send_to(b"\xff\xff\xff\xffgetstatus\x00", addr)
            .await?;
        let mut buf = vec![0u8; 65536];
        let (len, _) = socket.recv_from(&mut buf).await?;
        let ping = start.elapsed().as_millis().min(i64::MAX as u128) as i32;
        std::io::Result::Ok((ping, String::from_utf8_lossy(&buf[..len]).into_owned()))
    };
    let timeout = async {
        smol::Timer::after(Duration::from_secs(1)).await;
        std::io::Result::Err(std::io::Error::new(
            std::io::ErrorKind::TimedOut,
            "probe timeout",
        ))
    };
    match futures_lite::future::or(query, timeout).await {
        Ok((ping, payload)) => (true, ping, payload),
        Err(_) => (false, -1, String::new()),
    }
}
