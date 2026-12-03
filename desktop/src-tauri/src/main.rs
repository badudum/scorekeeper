// Scorekeeper desktop app (Windows / macOS / Linux).
// A native window around Scorekeeper.html. Every change is also written to
// <Documents>/Scorekeeper/autosave.json; backups and Excel exports are saved
// in Backups/ and Excel/ next to it.
#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

use base64::Engine;
use std::{fs, path::{Path, PathBuf}, sync::Mutex, time::Duration};
use tauri::{Manager, WebviewUrl, WebviewWindowBuilder};

struct DataDir(PathBuf);
struct SelfTest { on: bool, log: Mutex<Vec<String>> }

fn data_dir(app: &tauri::AppHandle) -> PathBuf {
    if let Ok(d) = std::env::var("SCOREKEEPER_DATA_DIR") { return PathBuf::from(d); }
    let base = app.path().document_dir()
        .or_else(|_| app.path().home_dir())
        .unwrap_or_else(|_| std::env::temp_dir());
    base.join("Scorekeeper")
}

#[tauri::command]
fn autosave(dir: tauri::State<DataDir>, data: String) -> Result<(), String> {
    let tmp = dir.0.join("autosave.json.tmp");
    fs::write(&tmp, data).map_err(|e| e.to_string())?;
    fs::rename(&tmp, dir.0.join("autosave.json")).map_err(|e| e.to_string())
}

#[tauri::command]
fn save_file(dir: tauri::State<DataDir>, st: tauri::State<SelfTest>, name: String, b64: String) -> Result<String, String> {
    let bytes = base64::engine::general_purpose::STANDARD.decode(b64).map_err(|e| e.to_string())?;
    let clean: String = name.chars().map(|c| if "\\/:*?\"<>|".contains(c) || c.is_control() { '_' } else { c }).collect();
    let is_xlsx = clean.to_lowercase().ends_with(".xlsx");
    let folder = dir.0.join(if is_xlsx { "Excel" } else { "Backups" });
    fs::create_dir_all(&folder).map_err(|e| e.to_string())?;
    let mut path = folder.join(&clean);
    if path.exists() {
        let p = Path::new(&clean);
        let stem = p.file_stem().and_then(|s| s.to_str()).unwrap_or("file").to_string();
        let ext = p.extension().and_then(|s| s.to_str()).unwrap_or("").to_string();
        let mut i = 2;
        while path.exists() { path = folder.join(format!("{stem} ({i}).{ext}")); i += 1; }
    }
    fs::write(&path, bytes).map_err(|e| e.to_string())?;
    if st.on { st.log.lock().unwrap().push(format!("file {}", path.display())); }
    else if is_xlsx { reveal(&path); }
    Ok(path.display().to_string())
}

fn reveal(p: &Path) {
    use std::process::Command;
    #[cfg(target_os = "windows")]
    let _ = Command::new("explorer").arg(format!("/select,{}", p.display())).spawn();
    #[cfg(target_os = "macos")]
    let _ = Command::new("open").arg("-R").arg(p).spawn();
    #[cfg(all(unix, not(target_os = "macos")))]
    if let Some(d) = p.parent() { let _ = Command::new("xdg-open").arg(d).spawn(); }
}

// Self-test (run with --selftest): the page drives its own UI and reports here.
#[tauri::command]
fn selftest_log(app: tauri::AppHandle, dir: tauri::State<DataDir>, st: tauri::State<SelfTest>, msg: String) {
    eprintln!("js: {msg}");
    let mut log = st.log.lock().unwrap();
    log.push(msg.clone());
    if msg == "SELFTEST_DONE" || msg.starts_with("SELFTEST_ERROR") {
        let autosave = fs::metadata(dir.0.join("autosave.json")).map(|m| m.len()).unwrap_or(0);
        log.push(format!("autosave.json bytes: {autosave}"));
        let _ = fs::write(dir.0.join("selftest.txt"), log.join("\n"));
        app.exit(if msg == "SELFTEST_DONE" && autosave > 0 { 0 } else { 1 });
    }
}

const SELFTEST_JS: &str = r#"
window.addEventListener('load', () => setTimeout(async () => {
  const say = m => window.__TAURI__.core.invoke('selftest_log', { msg: String(m) });
  try {
    const T = window.__test, H = T.H;
    await say('native bridge: ' + T.NATIVE + ', events before: ' + T.db.events.length);
    H.newEvent({ k: 'xmas' }); const e = T.ev(); const g = e.games[0];
    H.play({ id: g.id });
    for (let r = 0; r < 4; r++) { T.ui.round = r; H.pts({ t: e.teams[r % 7].id, d: 2 }); H.pts({ t: e.teams[6].id, d: 1 }); }
    T.doFinish(g); H.exportX(); H.results();
    await new Promise(r => setTimeout(r, 2500));
    await say('events now: ' + T.db.events.length + ', actions: ' + T.ev().actions.length + ', view: ' + T.ui.view);
    await say('SELFTEST_DONE');
  } catch (err) { await say('SELFTEST_ERROR ' + err + ' ' + (err && err.stack)); }
}, 800));
"#;

fn main() {
    let selftest = std::env::args().any(|a| a == "--selftest");
    tauri::Builder::default()
        .invoke_handler(tauri::generate_handler![autosave, save_file, selftest_log])
        .setup(move |app| {
            let dir = data_dir(app.handle());
            fs::create_dir_all(&dir)?;
            let auto = dir.join("autosave.json");
            let mut init = String::new();
            if let Ok(s) = fs::read_to_string(&auto) {
                if serde_json::from_str::<serde_json::Value>(&s).is_ok() {
                    let _ = fs::copy(&auto, dir.join("autosave-previous-session.json"));
                    init.push_str(&format!("window.__nativeDB = {s};\n"));
                }
            }
            if selftest {
                init.push_str(SELFTEST_JS);
                let d = dir.clone();
                std::thread::spawn(move || {
                    std::thread::sleep(Duration::from_secs(45));
                    let _ = fs::write(d.join("selftest.txt"), "SELFTEST_TIMEOUT");
                    std::process::exit(2);
                });
            }
            app.manage(DataDir(dir));
            app.manage(SelfTest { on: selftest, log: Mutex::new(Vec::new()) });
            WebviewWindowBuilder::new(app, "main", WebviewUrl::App("index.html".into()))
                .title("Scorekeeper · 점수판")
                .inner_size(1280.0, 860.0)
                .min_inner_size(760.0, 560.0)
                .initialization_script(&init)
                .build()?;
            Ok(())
        })
        .run(tauri::generate_context!())
        .expect("error while running Scorekeeper");
}
