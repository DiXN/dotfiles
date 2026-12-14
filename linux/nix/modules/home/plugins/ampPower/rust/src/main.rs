use std::collections::HashMap;
use std::io::Read;
use std::os::unix::process::CommandExt;
use std::process::{Child, Command, Stdio};
use std::sync::mpsc;
use std::thread;
use std::time::{Duration, Instant};

fn sinks(markers: &[String]) -> Vec<String> {
    let out = Command::new("pactl").args(["list", "short", "sinks"]).output();
    let out = out.map(|o| String::from_utf8_lossy(&o.stdout).into_owned()).unwrap_or_default();
    out.lines()
        .filter_map(|l| l.split('\t').nth(1))
        .filter(|n| markers.iter().any(|m| n.contains(m.as_str())))
        .map(String::from)
        .collect()
}

fn spawn(sink: &str) -> std::io::Result<Child> {
    let mut cmd = Command::new("pw-record");
    cmd.args(["--target", sink, "-P", "{ stream.capture.sink = true, node.passive = true, node.dont-move = true, node.dont-reconnect = true, node.dont-fallback = true }"])
        .args(["--format", "f32", "--rate", "8000", "--channels", "1", "-"])
        .stdout(Stdio::piped())
        .stderr(Stdio::null());
    unsafe {
        cmd.pre_exec(|| {
            libc::prctl(libc::PR_SET_PDEATHSIG, libc::SIGTERM);
            Ok(())
        });
    }
    cmd.spawn()
}

fn main() {
    let args: Vec<String> = std::env::args().skip(1).collect();
    let threshold = match args.first().and_then(|a| a.parse::<f32>().ok()) {
        Some(db) if args.len() > 1 => 10f32.powf(db / 20.0),
        _ => {
            eprintln!("usage: ampwatch THRESHOLD_DB SINK_MATCH...");
            std::process::exit(2);
        }
    };
    loop {
        let (tx, rx) = mpsc::channel();
        let mut children = Vec::new();
        for sink in sinks(&args[1..]) {
            let Ok(mut child) = spawn(&sink) else { continue };
            let mut stdout = child.stdout.take().unwrap();
            let tx = tx.clone();
            thread::spawn(move || {
                let mut buf = [0u8; 3200];
                while stdout.read_exact(&mut buf).is_ok() {
                    let peak = buf
                        .chunks_exact(4)
                        .map(|c| f32::from_le_bytes([c[0], c[1], c[2], c[3]]).abs())
                        .fold(0.0, f32::max);
                    if peak >= threshold {
                        let _ = tx.send(Some(sink.clone()));
                    }
                }
                let _ = tx.send(None);
            });
            children.push(child);
        }
        drop(tx);
        let mut last: HashMap<String, Instant> = HashMap::new();
        while let Ok(Some(sink)) = rx.recv() {
            if last.get(&sink).map_or(true, |t| t.elapsed() >= Duration::from_millis(100)) {
                println!("{sink}");
                last.insert(sink, Instant::now());
            }
        }
        for mut child in children {
            let _ = child.kill();
            let _ = child.wait();
        }
        thread::sleep(Duration::from_secs(1));
    }
}
