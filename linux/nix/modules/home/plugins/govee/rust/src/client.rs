#[cxx_qt::bridge]
pub mod qobject {
    unsafe extern "C++" {
        include!("cxx-qt-lib/qstring.h");
        type QString = cxx_qt_lib::QString;
    }

    extern "RustQt" {
        #[qobject]
        #[qml_element]
        type GoveeClient = super::GoveeClientRust;

        #[qsignal]
        #[cxx_name = "deviceFound"]
        fn device_found(self: Pin<&mut GoveeClient>, ip: QString, sku: QString, device: QString);

        #[qsignal]
        #[cxx_name = "statusReceived"]
        fn status_received(
            self: Pin<&mut GoveeClient>,
            ip: QString,
            on: bool,
            brightness: i32,
            r: i32,
            g: i32,
            b: i32,
            kelvin: i32,
        );

        #[qsignal]
        fn failed(self: Pin<&mut GoveeClient>, message: QString);

        #[qinvokable]
        fn scan(self: Pin<&mut GoveeClient>, extra: &QString);

        #[qinvokable]
        fn status(self: Pin<&mut GoveeClient>, ip: &QString);

        #[qinvokable]
        fn turn(self: Pin<&mut GoveeClient>, ip: &QString, on: bool);

        #[qinvokable]
        #[cxx_name = "setBrightness"]
        fn set_brightness(self: Pin<&mut GoveeClient>, ip: &QString, value: i32);

        #[qinvokable]
        #[cxx_name = "setColor"]
        fn set_color(self: Pin<&mut GoveeClient>, ip: &QString, r: i32, g: i32, b: i32);

        #[qinvokable]
        #[cxx_name = "setColorTemp"]
        fn set_color_temp(self: Pin<&mut GoveeClient>, ip: &QString, kelvin: i32);
    }

    impl cxx_qt::Threading for GoveeClient {}
    impl cxx_qt::Initialize for GoveeClient {}
}

use std::net::{Ipv4Addr, SocketAddr, UdpSocket};
use std::pin::Pin;
use std::sync::{Mutex, OnceLock};

use cxx_qt::{CxxQtThread, Threading};
use cxx_qt_lib::QString;
use serde_json::{json, Value};

const SCAN_PORT: u16 = 4001;
const LISTEN_PORT: u16 = 4002;
const CONTROL_PORT: u16 = 4003;
const MULTICAST: Ipv4Addr = Ipv4Addr::new(239, 255, 255, 250);

#[derive(Default)]
pub struct GoveeClientRust;

static SOCKET: OnceLock<Result<UdpSocket, String>> = OnceLock::new();
static SUBSCRIBERS: Mutex<Vec<CxxQtThread<qobject::GoveeClient>>> = Mutex::new(Vec::new());

fn socket() -> Result<&'static UdpSocket, String> {
    SOCKET
        .get_or_init(|| {
            let sock = UdpSocket::bind(("0.0.0.0", LISTEN_PORT))
                .map_err(|e| format!("Cannot bind UDP {LISTEN_PORT}: {e}"))?;
            sock.set_multicast_ttl_v4(2).ok();
            let rx = sock.try_clone().map_err(|e| e.to_string())?;
            std::thread::spawn(move || listen(rx));
            Ok(sock)
        })
        .as_ref()
        .map_err(Clone::clone)
}

fn listen(sock: UdpSocket) {
    let mut buf = [0u8; 4096];
    while let Ok((len, from)) = sock.recv_from(&mut buf) {
        let Ok(msg) = serde_json::from_slice::<Value>(&buf[..len]) else {
            continue;
        };
        let ip = from.ip().to_string();
        let data = &msg["msg"]["data"];
        let num = |v: &Value| v.as_i64().unwrap_or(0) as i32;
        match msg["msg"]["cmd"].as_str() {
            Some("scan") => {
                let sku = data["sku"].as_str().unwrap_or("").to_owned();
                let device = data["device"].as_str().unwrap_or("").to_owned();
                broadcast(move |c| {
                    c.device_found(ip.as_str().into(), sku.as_str().into(), device.as_str().into())
                });
            }
            Some("devStatus") => {
                let on = num(&data["onOff"]) == 1;
                let brightness = num(&data["brightness"]);
                let color = &data["color"];
                let (r, g, b) = (num(&color["r"]), num(&color["g"]), num(&color["b"]));
                let kelvin = num(&data["colorTemInKelvin"]);
                broadcast(move |c| {
                    c.status_received(ip.as_str().into(), on, brightness, r, g, b, kelvin)
                });
            }
            _ => {}
        }
    }
}

fn broadcast<F>(f: F)
where
    F: Fn(Pin<&mut qobject::GoveeClient>) + Clone + Send + 'static,
{
    SUBSCRIBERS
        .lock()
        .unwrap()
        .retain(|t| t.queue({
            let f = f.clone();
            move |c| f(c)
        })
        .is_ok());
}

fn local_ipv4() -> Option<Ipv4Addr> {
    let probe = UdpSocket::bind("0.0.0.0:0").ok()?;
    probe.connect("10.255.255.255:1").ok()?;
    match probe.local_addr().ok()? {
        SocketAddr::V4(a) if !a.ip().is_loopback() => Some(*a.ip()),
        _ => None,
    }
}

impl cxx_qt::Initialize for qobject::GoveeClient {
    fn initialize(self: Pin<&mut Self>) {
        SUBSCRIBERS.lock().unwrap().push(self.qt_thread());
    }
}

impl qobject::GoveeClient {
    fn send(mut self: Pin<&mut Self>, addr: SocketAddr, payload: &Value) {
        let result = socket().and_then(|s| {
            s.send_to(payload.to_string().as_bytes(), addr)
                .map(|_| ())
                .map_err(|e| format!("Send to {addr} failed: {e}"))
        });
        if let Err(e) = result {
            self.as_mut().failed(e.as_str().into());
        }
    }

    fn command(self: Pin<&mut Self>, ip: &QString, cmd: &str, data: Value) {
        let ip = ip.to_string();
        match ip.parse::<Ipv4Addr>() {
            Ok(addr) => self.send(
                SocketAddr::from((addr, CONTROL_PORT)),
                &json!({ "msg": { "cmd": cmd, "data": data } }),
            ),
            Err(_) => self.failed(QString::from(format!("Invalid IP: {ip}").as_str())),
        }
    }

    pub fn scan(mut self: Pin<&mut Self>, extra: &QString) {
        let payload = json!({ "msg": { "cmd": "scan", "data": { "account_topic": "reserve" } } });
        let mut targets: Vec<Ipv4Addr> = vec![MULTICAST];
        if let Some([a, b, c, _]) = local_ipv4().map(|ip| ip.octets()) {
            targets.extend((1..=254).map(|d| Ipv4Addr::new(a, b, c, d)));
        }
        targets.extend(
            extra
                .to_string()
                .split(|ch: char| ch == ',' || ch.is_whitespace())
                .filter_map(|s| s.parse::<Ipv4Addr>().ok()),
        );
        if let Err(e) = socket() {
            self.as_mut().failed(e.as_str().into());
            return;
        }
        std::thread::spawn(move || {
            let Ok(sock) = UdpSocket::bind("0.0.0.0:0") else {
                return;
            };
            sock.set_multicast_ttl_v4(2).ok();
            let bytes = payload.to_string();
            for ip in targets {
                sock.send_to(bytes.as_bytes(), (ip, SCAN_PORT)).ok();
            }
        });
    }

    pub fn status(self: Pin<&mut Self>, ip: &QString) {
        self.command(ip, "devStatus", json!({}));
    }

    pub fn turn(self: Pin<&mut Self>, ip: &QString, on: bool) {
        self.command(ip, "turn", json!({ "value": on as i32 }));
    }

    pub fn set_brightness(self: Pin<&mut Self>, ip: &QString, value: i32) {
        self.command(ip, "brightness", json!({ "value": value.clamp(1, 100) }));
    }

    pub fn set_color(self: Pin<&mut Self>, ip: &QString, r: i32, g: i32, b: i32) {
        let c = |v: i32| v.clamp(0, 255);
        self.command(
            ip,
            "colorwc",
            json!({ "color": { "r": c(r), "g": c(g), "b": c(b) }, "colorTemInKelvin": 0 }),
        );
    }

    pub fn set_color_temp(self: Pin<&mut Self>, ip: &QString, kelvin: i32) {
        self.command(
            ip,
            "colorwc",
            json!({ "color": { "r": 0, "g": 0, "b": 0 }, "colorTemInKelvin": kelvin.clamp(2000, 9000) }),
        );
    }
}
