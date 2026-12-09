use std::{env, io::{self, IsTerminal, Write}, process::{Command, ExitCode, Stdio}, thread, time::{Duration, Instant}};

// Timing adapted from OpenAI Codex, codex-rs/tui/src/motion.rs.
// Apache-2.0; see LICENSE-CODEX and UPSTREAM.md.
const INTERVAL: Duration = Duration::from_millis(80);
const FRAMES: [&str; 10] = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"];
fn frame(elapsed: Duration) -> &'static str {
    FRAMES[(elapsed.as_millis() / INTERVAL.as_millis()) as usize % FRAMES.len()]
}
fn color_enabled() -> bool {
    env::var_os("NO_COLOR").is_none() && env::var("TERM").unwrap_or_default() != "dumb"
        && match env::var("ECHO_COLOR").as_deref() {
            Ok("1") => true, Ok("0") => false, _ => io::stdout().is_terminal()
        }
}
fn paint(s: &str, rgb: (u8,u8,u8), enabled: bool) -> String {
    if enabled { format!("\x1b[38;2;{};{};{}m{}\x1b[0m",rgb.0,rgb.1,rgb.2,s) } else { s.into() }
}
fn run(a: &[String]) -> Result<u8,String> {
    let cmd = a.first().map(String::as_str).unwrap_or("");
    let color = color_enabled();
    match cmd {
        "info"|"success"|"warn"|"error"|"detail" => {
            let (symbol,rgb) = match cmd {
                "info"=>("●",(138,180,232)), "success"=>("✓",(141,198,155)),
                "warn"=>("!",(228,189,114)), "error"=>("✗",(229,128,128)),
                _=>("·",(136,136,136))
            };
            println!("{} {}",paint(symbol,rgb,color),a[1..].join(" "));
        }
        "color" => {
            let hex = a.get(1).ok_or("missing RGB")?.trim_start_matches('#');
            if hex.len()!=6 || !hex.bytes().all(|b| b.is_ascii_hexdigit()) { return Err("expected #RRGGBB".into()); }
            let n=u32::from_str_radix(hex,16).map_err(|e|e.to_string())?;
            println!("{}",paint(&a[2..].join(" "),((n>>16) as u8,(n>>8) as u8,n as u8),color));
        }
        "load" => {
            let current=a.get(1).ok_or("missing current")?.parse::<u64>().map_err(|e|e.to_string())?;
            let total=a.get(2).ok_or("missing total")?.parse::<u64>().map_err(|e|e.to_string())?;
            if total==0 || current>total { return Err("invalid progress".into()); }
            let pct=(current as u128*100/total as u128) as usize;
            let bar=format!("{}{}","━".repeat(pct/5),"─".repeat(20-pct/5));
            println!("{} {:3}% {}",paint(&bar,(181,162,237),color),pct,a[3..].join(" "));
        }
        "spin" => {
            let label=a.get(1).ok_or("missing label")?;
            if a.get(2).map(String::as_str)!=Some("--") || a.len()<4 { return Err("spin LABEL -- COMMAND [ARGS]".into()); }
            let tty=io::stderr().is_terminal() && env::var("TERM").unwrap_or_default()!="dumb" && env::var_os("ECHO_NO_MOTION").is_none();
            let start=Instant::now();
            // Preserve command output; animation is opt-in for quiet commands.
            let mut child=Command::new(&a[3]).args(&a[4..]).stdout(Stdio::inherit()).stderr(Stdio::inherit()).spawn().map_err(|e|e.to_string())?;
            // Only animate when explicitly requested for quiet commands.
            let animate=tty && env::var_os("ECHO_QUIET_TASK").is_some();
            if !animate { println!("● {}",label); }
            let status=loop {
                if let Some(status)=child.try_wait().map_err(|e|e.to_string())? { break status; }
                if animate { eprint!("\r\x1b[2K{} {}",paint(frame(start.elapsed()),(181,162,237),color),label); let _=io::stderr().flush(); }
                thread::sleep(INTERVAL);
            };
            if animate { eprint!("\r\x1b[2K"); let _=io::stderr().flush(); }
            println!("{} {} ({:.2} s)",if status.success() {"✓"} else {"✗"},label,start.elapsed().as_secs_f64());
            return Ok(status.code().and_then(|n|u8::try_from(n).ok()).unwrap_or(1));
        }
        _ => return Err("usage: echo-cli info|success|warn|error|detail|color|load|spin".into())
    }
    Ok(0)
}
fn main()->ExitCode {
    match run(&env::args().skip(1).collect::<Vec<_>>()) {
        Ok(code)=>ExitCode::from(code), Err(e)=>{eprintln!("ECHO: {e}");ExitCode::from(2)}
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test] fn spinner_cycles(){assert_eq!(frame(Duration::ZERO),"⠋");assert_eq!(frame(Duration::from_millis(80)),"⠙");assert_eq!(frame(Duration::from_millis(800)),"⠋");}
    #[test] fn plain_color(){assert_eq!(paint("test",(1,2,3),false),"test");}
}
