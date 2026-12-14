use std::fs::{self, OpenOptions};
use std::os::fd::AsRawFd;
use std::process::exit;
use std::thread::sleep;
use std::time::Duration;

const LEN: usize = 185;
const REPORT: u8 = 0x52;
const SAVE: usize = 184;

fn device() -> Option<String> {
    fs::read_dir("/sys/class/hidraw").ok()?.flatten().find_map(|e| {
        let uevent = fs::read_to_string(e.path().join("device/uevent")).ok()?;
        uevent
            .contains("00001462:00007D75")
            .then(|| format!("/dev/{}", e.file_name().to_string_lossy()))
    })
}

fn feature(fd: i32, nr: u64, buf: &mut [u8; LEN]) -> Result<(), String> {
    let req = (3u64 << 30) | ((LEN as u64) << 16) | ((b'H' as u64) << 8) | nr;
    if unsafe { libc::ioctl(fd, req as _, buf.as_mut_ptr()) } < 0 {
        return Err(std::io::Error::last_os_error().to_string());
    }
    Ok(())
}

fn read(fd: i32) -> Result<[u8; LEN], String> {
    let mut buf = [0u8; LEN];
    buf[0] = REPORT;
    feature(fd, 0x07, &mut buf)?;
    Ok(buf)
}

fn run(hex: &str, percent: u8) -> Result<(), String> {
    let rgb = u32::from_str_radix(hex.trim_start_matches('#'), 16).map_err(|_| format!("bad color {hex}"))?;
    let [_, r, g, b] = rgb.to_be_bytes();
    let level = ((percent.min(100) as u32 + 5) / 10) as u8;
    let sb = (level << 2) & 0x7C;

    let path = device().ok_or("MSI Mystic Light controller (1462:7D75) not found")?;
    let file = OpenOptions::new().read(true).write(true).open(&path).map_err(|e| format!("{path}: {e}"))?;
    let fd = file.as_raw_fd();

    let mut current = read(fd)?;
    if current[0] != REPORT || current[SAVE] != 0 {
        return Err("unexpected report layout".into());
    }

    let mut target = current;
    for o in [1, 31, 42, 134] {
        target[o..o + 8].copy_from_slice(&[1, r, g, b, sb, r, g, b]);
        if o == 1 || o == 134 {
            target[o + 8] |= 0x80;
            target[o + 9] = 0;
        }
    }
    let o = 74;
    target[o..o + 4].copy_from_slice(&[1, r, g, b]);
    target[o + 4] &= 0x7F;
    target[o + 5..o + 8].copy_from_slice(&[r, g, b]);
    target[o + 8] = (target[o + 8] | 0x01) & 0xCF;
    target[o + 9] = 0;

    feature(fd, 0x06, &mut current)?;
    sleep(Duration::from_millis(50));
    feature(fd, 0x06, &mut target)?;
    sleep(Duration::from_millis(200));

    if read(fd)?[..SAVE] != target[..SAVE] {
        return Err("controller did not accept the new state".into());
    }
    Ok(())
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    if args.len() != 3 {
        eprintln!("usage: msilight RRGGBB BRIGHTNESS(0-100)");
        exit(2);
    }
    let percent = args[2].parse().unwrap_or(50);
    if let Err(e) = run(&args[1], percent) {
        eprintln!("msilight: {e}");
        exit(1);
    }
}
