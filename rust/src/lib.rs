#![cfg_attr(not(target_os = "android"), allow(dead_code))]
use base64::{engine::general_purpose::STANDARD as B64, Engine};
use serde::{Deserialize, Serialize};
use std::{
    cell::RefCell,
    collections::{BTreeMap as Map, BTreeSet as Set},
    fmt::Write as _,
};

mod actions;
mod dialogs;
mod draw;
mod files;
mod paper;
mod seats;
mod views;
use draw::*;
use serde_json::{json, Value};

const GR: [&str; 6] = ["الأول", "الثاني", "الثالث", "الرابع", "الخامس", "السادس"];
type Fields = Map<String, String>;
#[derive(Deserialize, Clone)]
struct Template {
    id: usize,
    grade: usize,
    title: String,
    en: bool,
    name: usize,
    cols: usize,
    h: usize,
    count: usize,
    cells: Vec<(usize, usize, usize, usize, String, usize)>,
}
#[derive(Deserialize)]
struct Theme {
    name: String,
    group: String,
    accent: String,
    grid: String,
    ink: String,
    bism: String,
    head: String,
    hink: String,
    dot: bool,
}
#[derive(Clone, Serialize, Deserialize, Default)]
struct Pupil {
    id: usize,
    name: String,
    code: String,
    english: String,
    section: String,
}
#[derive(Clone, Serialize, Deserialize, Default)]
struct Face {
    bold: bool,
    ink: String,
    background: String,
    size: usize,
    align: usize,
}
fn default_bold() -> bool {
    true
}
#[derive(Clone, Serialize, Deserialize)]
struct Style {
    #[serde(default = "default_bold")]
    bold: bool,
    top: usize,
    bottom: usize,
    tint: usize,
    rows: usize,
    margin: usize,
    font: usize,
    stats: bool,
    sign: bool,
    widths: Vec<i32>,
    heights: Vec<i32>,
    offsets: Map<String, (i32, i32)>,
    title: String,
}
impl Default for Style {
    fn default() -> Self {
        Self {
            bold: default_bold(),
            top: 0,
            bottom: 0,
            tint: 0,
            rows: 26,
            margin: 0,
            font: 13,
            stats: true,
            sign: true,
            widths: vec![],
            heights: vec![],
            offsets: Map::new(),
            title: String::new(),
        }
    }
}
#[derive(Clone, Serialize, Deserialize, Default)]
struct List {
    id: usize,
    layout: usize,
    title: String,
    teacher: String,
    style: Style,
    section: String,
    cells: Fields,
    formats: Map<String, Face>,
    merges: Map<String, usize>,
    headers: Fields,
    locked: bool,
    trash: bool,
    hidden: bool,
}
impl List {
    fn from(t: &Template, id: usize) -> Self {
        let top = if t.id == 36 {
            24
        } else {
            [36, 33, 23, 24, 38, 34, 20, 37, 30][t.id % 9]
        };
        Self {
            layout: t.id,
            id,
            title: t.title.clone(),
            style: Style {
                top,
                bottom: top,
                tint: top,
                rows: t.count.min(26),
                ..Default::default()
            },
            ..Default::default()
        }
    }
    fn accessible(&self) -> bool {
        !self.trash && !self.hidden
    }
    fn painted(&self, index: usize) -> Self {
        let mut l = self.clone();
        l.style.top = index;
        l.style.bottom = index;
        l.style.tint = index;
        l
    }
}
#[derive(Default, Serialize, Deserialize, Clone)]
struct State {
    schema: usize,
    school: String,
    year: String,
    exam: String,
    round: String,
    district: String,
    principal: String,
    date: String,
    mentors: [String; 6],
    images: Fields,
    students: [Vec<Pupil>; 6],
    lists: Vec<List>,
    active: usize,
    uid: usize,
    seating: seats::Plan,
    custom: Map<String, Style>,
    dark: bool,
}
impl State {
    fn new(templates: &[Template], demo: bool) -> Self {
        let mut s = Self {
            schema: 1,
            school: "النخيل الابتدائية".into(),
            year: "٢٠٢٦ / ٢٠٢٧".into(),
            exam: "نصف السنة".into(),
            round: "الدور الأول".into(),
            district: "الكرخ الأولى".into(),
            active: 36,
            uid: 100,
            date: "  /  /  ٢٠٢٧".into(),
            ..Default::default()
        };
        s.lists = templates.iter().map(|t| List::from(t, t.id)).collect();
        if demo {
            s.principal = "علي عبد الرحمن".into();
            s.lists[36].teacher = "سارة عبد الله".into();
            let first="أحمد حسين مريم زينب علي عباس نور محمد فاطمة مصطفى حسن سارة كرار يوسف حيدر رقية زيد جنى عمر سجى كاظم تبارك ياسين زهراء مسلم نبأ".split_whitespace().collect::<Vec<_>>();
            let last="علي سالم,محمد سعد,كاظم جاسم,إبراهيم ناصر,أحمد كريم,سعد صالح,حسن علي,حيدر قاسم,جاسم وليد,خالد نزار,عبد الله محمد,فاضل حسين,صباح مؤيد,سامي طه,مالك عمر,حازم عباس,كريم رحيم,محمد عامر,مصطفى زيد,زيد شهاب,علي كريم,صفاء عادل,ثامر رشيد,قاسم محمود,حسين صلاح,حازم جواد".split(',').collect::<Vec<_>>();
            for (g, n) in [16, 18, 20, 22, 24, 19].into_iter().enumerate() {
                for j in 0..n {
                    s.add(
                        g,
                        format!(
                            "{} {}",
                            first[(j + (g + 22) * 5) % 26],
                            last[(j + (g + 22) * 9) % 26]
                        ),
                        format!("{}", 100 * (g + 1) + 1 + j),
                        "".into(),
                        "".into(),
                    );
                }
            }
        }
        s
    }
    fn add(&mut self, g: usize, name: String, code: String, english: String, section: String) {
        self.uid += 1;
        self.students[g].push(Pupil {
            id: self.uid,
            name,
            code,
            english,
            section,
        });
    }
    fn current(&self) -> &List {
        self.lists.iter().find(|l| l.id == self.active).unwrap()
    }
    fn current_mut(&mut self) -> &mut List {
        self.lists.iter_mut().find(|l| l.id == self.active).unwrap()
    }
    fn lookup(&self, id: usize) -> Option<(usize, &Pupil)> {
        self.students
            .iter()
            .enumerate()
            .find_map(|(g, v)| v.iter().find(|p| p.id == id).map(|p| (g, p)))
    }
    fn valid(&self, ts: &[Template]) -> bool {
        let mut ids = Set::new();
        self.schema == 1
            && self.uid < 100000000
            && self.lists.len() <= 1000
            && self
                .lists
                .iter()
                .any(|l| l.id == self.active && l.accessible())
            && self.lists.iter().all(|l| {
                l.id <= self.uid
                    && ids.insert(l.id)
                    && l.layout < ts.len()
                    && valid_style(&l.style)
                    && l.formats.values().all(|f| {
                        color(&f.ink) && color(&f.background) && f.align < 3 && f.size <= 32
                    })
                    && l.merges.values().all(|&m| m > 0 && m <= ts[l.layout].cols)
            })
            && self
                .students
                .iter()
                .flatten()
                .all(|p| p.id > 0 && p.id <= self.uid && ids.insert(p.id))
            && self.students.iter().all(|v| v.len() <= 3000)
            && self.custom.values().all(valid_style)
            && self.seating.valid()
            && self.images.values().all(|s| {
                s.starts_with("data:image/png;base64,")
                    && s.len() < 800000
                    && B64.decode(&s[22..]).is_ok()
            })
    }
}
fn valid_style(s: &Style) -> bool {
    s.top < 45
        && s.bottom < 45
        && s.tint < 45
        && (1..=40).contains(&s.rows)
        && (8..=22).contains(&s.font)
        && s.margin <= 20
        && s.widths
            .iter()
            .chain(&s.heights)
            .all(|n| (1..=1000).contains(n))
        && s.offsets
            .values()
            .all(|(x, y)| x.unsigned_abs() <= 200 && y.unsigned_abs() <= 200)
}
fn color(s: &str) -> bool {
    s.len() == 7 && s.starts_with('#') && s[1..].bytes().all(|c| c.is_ascii_hexdigit())
}
#[derive(Default)]
struct Ui {
    transfer: [Vec<(String, String)>; 6],
    tab: String,
    modal: String,
    menu: String,
    query: String,
    group: String,
    filter: usize,
    page: usize,
    index: usize,
    sector: usize,
    mode: String,
    zoom: usize,
    cell: String,
    selection: String,
    brush: Option<Face>,
    draft: Vec<(String, String)>,
    undo: Vec<State>,
    redo: Vec<State>,
}
struct App {
    s: State,
    u: Ui,
    t: Vec<Template>,
    themes: Vec<Theme>,
}
impl Default for App {
    fn default() -> Self {
        let t =
            serde_json::from_str::<Vec<Template>>(include_str!("../assets/schools.json")).unwrap();
        Self {
            s: State::new(&t, true),
            t,
            u: Ui {
                tab: "home".into(),
                zoom: 100,
                ..Default::default()
            },
            themes: serde_json::from_str(include_str!("../assets/themes.json")).unwrap(),
        }
    }
}
impl App {
    fn grade(&self, l: &List) -> usize {
        self.t[l.layout].grade
    }
    fn g(&self) -> usize {
        self.grade(self.s.current())
    }
    fn lists(&self, g: usize) -> Vec<&List> {
        self.s
            .lists
            .iter()
            .filter(|l| self.grade(l) == g && l.accessible())
            .collect()
    }
    fn pupils(&self, l: &List) -> Vec<&Pupil> {
        self.s.students[self.grade(l)]
            .iter()
            .filter(|p| l.section.is_empty() || p.section == l.section)
            .collect()
    }
    fn pages(&self, l: &List) -> usize {
        self.pupils(l).len().div_ceil(l.style.rows).max(1)
    }
    fn groups(&self) -> Vec<&str> {
        let mut a = self
            .themes
            .iter()
            .map(|t| t.group.as_str())
            .collect::<Vec<_>>();
        a.dedup();
        a
    }
}
fn esc(s: &str) -> String {
    s.replace('&', "&amp;")
        .replace('<', "&lt;")
        .replace('>', "&gt;")
        .replace('"', "&quot;")
        .replace('\'', "&#39;")
}
fn ar(s: impl ToString) -> String {
    s.to_string()
        .chars()
        .map(|c| {
            if c.is_ascii_digit() {
                char::from_u32(0x660 + (c as u32 - 48)).unwrap()
            } else {
                c
            }
        })
        .collect()
}
#[derive(Serialize, Default)]
struct Output {
    screen: Frame,
    dock: Frame,
    dialog: Frame,
    title: String,
    view: String,
    form: String,
    pages: Vec<Frame>,
    images: Fields,
    toast: String,
    save: String,
    dark: bool,
    reset: bool,
    task: String,
    data: String,
    filename: String,
}
#[derive(Deserialize, Default)]
#[serde(default)]
struct Event {
    a: String,
    f: Fields,
    data: String,
}
impl Event {
    fn v(&self, k: &str) -> String {
        self.f
            .get(k)
            .map(|s| s.trim().to_owned())
            .unwrap_or_default()
    }
    fn n(&self, k: &str, lo: usize, hi: usize) -> usize {
        self.v(k).parse::<usize>().unwrap_or(lo).clamp(lo, hi)
    }
    fn has(&self, k: &str) -> bool {
        self.f.contains_key(k)
    }
}
thread_local! {
 static APP:RefCell<App>=RefCell::new(App::default());
}
#[cfg(target_os = "android")]
mod android {
    use super::*;
    use jni_sys::{jbyteArray, jobject, JNIEnv};
    /// Android provides UTF-8 encoded input events and executes the resulting native drawing list.
    #[no_mangle]
    pub unsafe extern "system" fn Java_org_qawaemi_nativeui_MainActivity_dispatch(
        env: *mut JNIEnv,
        _: jobject,
        bytes: jbyteArray,
    ) -> jbyteArray {
        let j = &**env;
        let n = (j.GetArrayLength.unwrap())(env, bytes);
        let mut buf = vec![0u8; n as usize];
        (j.GetByteArrayRegion.unwrap())(env, bytes, 0, n, buf.as_mut_ptr().cast());
        let e = serde_json::from_slice(&buf).unwrap_or_default();
        let result = APP.with_borrow_mut(|app| app.dispatch(e));
        let response = serde_json::to_vec(&result).unwrap();
        let array = (j.NewByteArray.unwrap())(env, response.len() as i32);
        if !array.is_null() {
            (j.SetByteArrayRegion.unwrap())(
                env,
                array,
                0,
                response.len() as i32,
                response.as_ptr().cast(),
            );
        }
        array
    }
}
#[cfg(test)]
mod tests;
