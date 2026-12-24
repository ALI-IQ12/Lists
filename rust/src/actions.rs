use super::*;

pub fn coord(key: &str) -> (usize, usize) {
    let (k, v) = key.split_once('_').unwrap_or(("0", "0"));
    (k.parse().unwrap_or(0), v.parse().unwrap_or(0))
}
fn step(v: usize, max: usize, arg: &str) -> usize {
    if max == 0 {
        0
    } else {
        match arg {
            "next" => (v + 1) % max,
            "prev" => (v + max - 1) % max,
            _ => arg.parse::<usize>().unwrap_or(0).min(max - 1),
        }
    }
}
impl App {
    fn select(&mut self, id: usize) {
        self.s.active = id;
        self.u.page = 0;
        self.u.mode.clear();
        self.u.selection.clear();
        self.u.brush = None;
    }
    fn change_grade(&mut self, g: usize) {
        if g >= 6 {
            return;
        }
        let layout = self.s.current().layout;
        let pick = self
            .lists(g)
            .iter()
            .find(|l| self.t[l.layout].title == self.t[layout].title)
            .map(|l| l.id)
            .or_else(|| self.lists(g).first().map(|l| l.id));
        if let Some(id) = pick {
            self.select(id)
        } else {
            let t = self.t.iter().find(|t| t.grade == g).unwrap();
            self.s.uid += 1;
            self.s.lists.push(List::from(t, self.s.uid));
            self.select(self.s.uid)
        }
    }
    fn tab(&mut self, t: &str) {
        self.u.tab = t.into();
        self.u.modal.clear();
        self.u.query.clear();
        self.u.filter = 0;
        self.u.zoom = 100;
        self.u.mode.clear();
        self.u.selection.clear();
        self.u.brush = None;
        if t == "seats" && self.s.seating.ids.is_empty() {
            self.s.seating.ids = self.s.students[self.g()].iter().map(|p| p.id).collect()
        }
    }
    pub fn default_face(&self, key: &str) -> Face {
        let a = &self.s.current().style;
        let t = &self.themes[a.tint];
        let h = key.starts_with('h');
        Face {
            bold: h || a.bold,
            ink: if h { t.hink.clone() } else { t.ink.clone() },
            background: if h { t.head.clone() } else { "#ffffff".into() },
            size: if h { 12 } else { a.font },
            align: 0,
        }
    }
    pub fn dispatch(&mut self, e: Event) -> Output {
        let mut out = Output::default();
        let (op, arg) = e.a.split_once(':').unwrap_or((&e.a, ""));
        let j = arg.parse::<usize>().unwrap_or(0);
        let g = self.g();
        let idx = self.u.index;
        let old = self.s.active;
        let before = if matches!(
            op,
            "style"
                | "cell"
                | "grid"
                | "resize"
                | "move"
                | "theme"
                | "preset"
                | "split"
                | "resetmode"
        ) {
            Some(self.s.clone())
        } else {
            None
        };
        let mut changed = false;
        let mut close = false;
        if op != "menu" {
            self.u.menu.clear()
        }
        let locked = self.s.current().locked;
        let edit_op = e.a == "open:grid"
            || matches!(
                op,
                "grid"
                    | "style"
                    | "cell"
                    | "resize"
                    | "move"
                    | "theme"
                    | "preset"
                    | "split"
                    | "resetmode"
                    | "mode"
            );
        if locked && edit_op {
            out.toast = "القائمة مقفلة. افتح القفل من المحرّر أولًا.".into()
        } else {
            match op {
                "roster" => {
                    if let Some(rows) = files::native_roster(&e.data) {
                        self.u.transfer = rows;
                        self.u.modal = "transfer".into()
                    } else {
                        out.toast = "تعذّر قراءة سجل الصفوف في هذه النسخة".into()
                    }
                }
                "transfer" if self.u.modal == "transfer" => {
                    let mut s = State::new(&self.t, false);
                    for (g, v) in self.u.transfer.iter_mut().enumerate() {
                        for (n, c) in v.drain(..) {
                            s.add(g, n, c, String::new(), String::new())
                        }
                    }
                    self.s = s;
                    self.u.page = 0;
                    self.u.sector = 0;
                    self.tab("home");
                    out.reset = true;
                    changed = true;
                }
                "grid" => {
                    let l = self.s.current();
                    let t = &self.t[l.layout];
                    let mut updates = Vec::new();
                    for p in self.pupils(l) {
                        for c in t.name + 1..t.cols {
                            let k = format!("{}_{}", p.id, c);
                            if e.has(&k) {
                                let v = e.v(&k);
                                updates.push((k, v))
                            }
                        }
                    }
                    let l = self.s.current_mut();
                    for (k, v) in updates {
                        if v.is_empty() {
                            l.cells.remove(&k);
                        } else {
                            l.cells.insert(k, v);
                        }
                    }
                    changed = true;
                    if arg == "next" || arg == "prev" {
                        self.u.page = step(self.u.page, self.pages(self.s.current()), arg)
                    } else {
                        close = true
                    }
                }
                "back" => {
                    if !self.u.modal.is_empty() {
                        close = true
                    } else if !self.u.mode.is_empty() {
                        self.u.mode.clear()
                    } else if self.u.tab != "home" {
                        self.tab("home");
                        out.reset = true
                    } else {
                        out.task = "finish".into()
                    }
                }
                "init" | "restorefile" => {
                    if !e.data.is_empty() {
                        match serde_json::from_str::<State>(&e.data) {
                            Ok(s) if s.valid(&self.t) => {
                                self.s = s;
                                self.tab("home");
                                self.u.page = 0;
                                self.u.sector = 0;
                                changed = op == "restorefile";
                                if changed {
                                    out.toast = "تمت استعادة البيانات".into()
                                }
                            }
                            _ => out.toast = "تعذّر فتح النسخة. استخدم ملف نسخة Rust صالحًا.".into(),
                        }
                    }
                }
                "tab" => {
                    self.tab(arg);
                    out.reset = true;
                    changed = arg == "seats"
                }
                "menu" => {
                    if self.u.menu == arg {
                        self.u.menu.clear()
                    } else {
                        self.u.menu = arg.into()
                    }
                }
                "close" => close = true,
                "open" => {
                    self.u.modal = arg.into();
                    if arg == "grid" {
                        self.u.page = 0;
                    }
                    if arg == "search" {
                        self.u.query.clear()
                    }
                    if arg == "full" {
                        self.u.zoom = 100
                    }
                }
                "query" => self.u.query = e.v("q"),
                "dark" => {
                    self.s.dark = !self.s.dark;
                    changed = true
                }
                "zoom" => {
                    self.u.zoom = match self.u.zoom {
                        100 => 160,
                        160 => 230,
                        _ => 100,
                    }
                }
                "page" => self.u.page = step(self.u.page, self.pages(self.s.current()), arg),
                "next" => {
                    let ls = self.lists(g);
                    let id = ls[step(
                        ls.iter().position(|x| x.id == old).unwrap_or(0),
                        ls.len(),
                        arg,
                    )]
                    .id;
                    self.select(id);
                    changed = true
                }
                "grade" => {
                    self.change_grade(j);
                    self.u.query.clear();
                    changed = true
                }
                "list" | "visit" => {
                    if self.s.lists.iter().any(|l| l.id == j && l.accessible()) {
                        self.select(j);
                        changed = true;
                        if op == "visit" {
                            self.tab("home");
                            out.reset = true
                        }
                    }
                }
                "filter" => {
                    self.u.filter = j;
                    self.u.query.clear()
                }
                "group" => {
                    self.u.group = if arg == "all" {
                        String::new()
                    } else {
                        self.groups()[j].into()
                    }
                }
                "theme" => {
                    if j < self.themes.len() {
                        *self.s.current_mut() = self.s.current().painted(j);
                        changed = true;
                        out.toast = format!("طُبِّق تصميم {}", self.themes[j].name)
                    }
                }
                "exam" => {
                    if e.v("school").is_empty() {
                        out.toast = "أدخل اسم المدرسة".into()
                    } else {
                        let s = &mut self.s;
                        s.school = e.v("school");
                        s.district = e.v("district");
                        s.year = e.v("year");
                        s.exam = e.v("exam");
                        s.round = e.v("round");
                        s.principal = e.v("principal");
                        s.date = e.v("date");
                        changed = true;
                        close = true
                    }
                }
                "teachers" => {
                    self.s.mentors[g] = e.v("mentor");
                    for l in &mut self.s.lists {
                        let k = format!("t{}", l.id);
                        if e.has(&k) {
                            l.teacher = e.v(&k)
                        }
                    }
                    changed = true;
                    close = true
                }
                "manage" | "erase" | "purge" | "pick" | "room" => {
                    self.u.modal = op.into();
                    self.u.index = j
                }
                "find" => {
                    if let Some((g, _)) = self.s.lookup(j) {
                        self.change_grade(g);
                        self.tab("people");
                        self.u.index = j;
                        self.u.modal = "pupil".into();
                        changed = true
                    }
                }
                "pupil" if !arg.is_empty() => {
                    self.u.modal = "pupil".into();
                    self.u.index = j
                }
                "pupil" => {
                    if e.v("name").is_empty() {
                        out.toast = "أدخل اسم التلميذ".into()
                    } else {
                        if let Some(p) = self.s.students[g].iter_mut().find(|p| p.id == idx) {
                            p.name = e.v("name");
                            p.code = e.v("code");
                            p.english = e.v("en");
                            p.section = e.v("section")
                        } else {
                            self.s
                                .add(g, e.v("name"), e.v("code"), e.v("en"), e.v("section"))
                        }
                        changed = true;
                        close = true
                    }
                }
                "sort" => {
                    self.s.students[g].sort_by(|a, b| a.name.cmp(&b.name));
                    self.s.seating.swaps.clear();
                    changed = true
                }
                "bulk" | "importfile" => {
                    let result = if op == "bulk" {
                        Ok(files::parse(&e.v("names")))
                    } else {
                        files::read(&e.data)
                    };
                    match result {
                        Ok(rows)
                            if !rows.is_empty()
                                && rows.len() + self.s.students[g].len() <= 3000 =>
                        {
                            self.u.draft = rows;
                            self.u.modal = "import".into()
                        }
                        _ => {
                            out.toast =
                                "تعذّر قراءة الأسماء. اختر ملف XLSX أو CSV يضم الاسم ورقم القيد."
                                    .into()
                        }
                    }
                }
                "import" => {
                    for (n, c) in self.u.draft.drain(..) {
                        self.s.add(g, n, c, String::new(), String::new())
                    }
                    changed = true;
                    close = true
                }
                "new" => {
                    let layout = e.n("tpl", 0, self.t.len() - 1);
                    self.s.uid += 1;
                    let mut l = List::from(&self.t[layout], self.s.uid);
                    if !e.v("title").is_empty() {
                        l.title = e.v("title")
                    }
                    l.section = e.v("section");
                    self.s.lists.push(l);
                    self.select(self.s.uid);
                    self.tab("home");
                    changed = true;
                    out.reset = true
                }
                "rename" => {
                    if let Some(l) = self.s.lists.iter_mut().find(|l| l.id == idx) {
                        if !e.v("title").is_empty() {
                            l.title = e.v("title")
                        }
                        l.section = e.v("section");
                        changed = true;
                        close = true
                    }
                }
                "clone" => {
                    if let Some(mut copy) = self.s.lists.iter().find(|l| l.id == j).cloned() {
                        self.s.uid += 1;
                        copy.id = self.s.uid;
                        copy.title += " (نسخة)";
                        self.s.lists.push(copy);
                        self.select(self.s.uid);
                        changed = true;
                        close = true
                    }
                }
                "trash" | "hide" | "restore" => {
                    if op != "restore" && self.lists(g).len() == 1 {
                        out.toast = "أضف قائمة أخرى للصف قبل إخفاء أو حذف آخر قائمة.".into()
                    } else if let Some(l) = self.s.lists.iter_mut().find(|l| l.id == j) {
                        l.trash = op == "trash";
                        l.hidden = op == "hide";
                        if j == old {
                            self.change_grade(g)
                        }
                        changed = true;
                        close = true
                    }
                }
                "confirm" => {
                    match self.u.modal.as_str() {
                        "reset" => {
                            self.s = State::new(&self.t, false);
                            self.tab("home");
                            self.u.page = 0;
                            self.u.sector = 0;
                            out.reset = true
                        }
                        "purge" => self.s.lists.retain(|l| l.id != idx || !l.trash),
                        "erase" => {
                            self.s.students[g].retain(|p| p.id != idx);
                            self.s.seating.remove(idx);
                            let k = format!("{idx}_");
                            for l in &mut self.s.lists {
                                l.cells.retain(|x, _| !x.starts_with(&k));
                                l.formats.retain(|x, _| !x.starts_with(&k));
                                l.merges.retain(|x, _| !x.starts_with(&k))
                            }
                        }
                        _ => {}
                    }
                    changed = true;
                    close = true
                }
                "lock" => {
                    self.s.current_mut().locked = !locked;
                    self.u.mode.clear();
                    changed = true
                }
                "mode" => {
                    self.u.mode = if arg == self.u.mode {
                        String::new()
                    } else {
                        arg.into()
                    };
                    self.u.selection.clear();
                    self.u.brush = None
                }
                "style" => {
                    let mut a = self.s.current().style.clone();
                    a.top = e.n("top", 0, 44);
                    a.bottom = e.n("bottom", 0, 44);
                    a.tint = e.n("tint", 0, 44);
                    a.rows = e.n("rows", 1, 40);
                    a.font = e.n("font", 8, 22);
                    a.margin = e.n("margin", 0, 20);
                    a.stats = e.has("stats");
                    a.bold = e.has("bold");
                    a.sign = e.has("sign");
                    a.title = e.v("heading");
                    if !e.v("preset").is_empty() {
                        let mut preset = a.clone();
                        preset.title.clear();
                        self.s.custom.insert(e.v("preset"), preset);
                    }
                    self.s.current_mut().style = a;
                    changed = true;
                    close = true
                }
                "preset" => {
                    if let Some(a) = self.s.custom.values().nth(j).cloned() {
                        let l = self.s.current_mut();
                        let title = l.style.title.clone();
                        l.style = a;
                        l.style.title = title;
                        changed = true;
                        close = true
                    }
                }
                "resetmode" => {
                    let l = self.s.current_mut();
                    match self.u.mode.as_str() {
                        "size" => {
                            l.style.widths.clear();
                            l.style.heights.clear()
                        }
                        "move" => l.style.offsets.clear(),
                        "brush" => l.formats.clear(),
                        _ => l.merges.clear(),
                    }
                    changed = true
                }
                "move" => {
                    let a = &mut self.s.current_mut().style;
                    let d = a.offsets.entry(arg.into()).or_default();
                    d.0 = (d.0 + e.v("dx").parse::<i32>().unwrap_or(0)).clamp(-190, 190);
                    d.1 = (d.1 + e.v("dy").parse::<i32>().unwrap_or(0)).clamp(-190, 190);
                    changed = true
                }
                "resize" => {
                    let (_, _, mut w, mut h, _) = self.measures(self.s.current());
                    let axis = arg.starts_with('x');
                    let j = coord(arg).1;
                    let arr = if axis { &mut w } else { &mut h };
                    let d = e
                        .v(if axis { "dx" } else { "dy" })
                        .parse::<i32>()
                        .unwrap_or(0)
                        * if axis && !self.t[self.s.current().layout].en {
                            -1
                        } else {
                            1
                        };
                    let low = if axis { 15 } else { 10 };
                    if j > 0 && j < arr.len() && arr[j - 1] + arr[j] > 2 * low {
                        let val = d.clamp(low - arr[j - 1], arr[j] - low);
                        arr[j - 1] += val;
                        arr[j] -= val;
                        let a = &mut self.s.current_mut().style;
                        a.widths = w;
                        a.heights = h;
                        changed = true
                    }
                }
                "cell" if !arg.is_empty() => {
                    if self.u.mode == "brush" {
                        if let Some(f) = self.u.brush.clone() {
                            self.s.current_mut().formats.insert(arg.into(), f);
                            changed = true
                        } else {
                            self.u.brush = Some(
                                self.s
                                    .current()
                                    .formats
                                    .get(arg)
                                    .cloned()
                                    .unwrap_or_else(|| self.default_face(arg)),
                            );
                            self.u.selection = arg.into();
                            out.toast = "اختر الخلايا لتطبيق التنسيق".into()
                        }
                    } else if self.u.mode == "range" {
                        let (id, col) = coord(arg);
                        if id == 0 || col <= self.t[self.s.current().layout].name {
                            out.toast = "اختر خليتين من أعمدة الدرجات".into()
                        } else if self.u.selection.is_empty() {
                            self.u.selection = arg.into()
                        } else {
                            let (other, c) = coord(&self.u.selection);
                            if other == id && c != col {
                                let low = c.min(col);
                                let high = c.max(col);
                                let l = self.s.current_mut();
                                l.merges.retain(|k, v| {
                                    let (pid, start) = coord(k);
                                    pid != id || start > high || start + *v <= low
                                });
                                l.merges.insert(format!("{id}_{low}"), high - low + 1);
                                changed = true
                            } else {
                                out.toast = "اختر خليتين في صف واحد".into()
                            }
                            self.u.selection.clear()
                        }
                    } else {
                        self.u.modal = "cell".into();
                        self.u.cell = arg.into()
                    }
                }
                "cell" => {
                    let k = self.u.cell.clone();
                    let val = e.v("val");
                    let f = Face {
                        ink: e.v("ink"),
                        background: e.v("bg"),
                        size: e.n("size", 7, 26),
                        bold: e.has("bold"),
                        align: e.n("align", 0, 2),
                    };
                    if color(&f.ink) && color(&f.background) {
                        let t = &self.t[self.s.current().layout];
                        let (id, col) = coord(&k);
                        if k.starts_with('h') {
                            self.s.current_mut().headers.insert(k.clone(), val);
                        } else if col <= t.name {
                            if let Some(p) = self.s.students[g].iter_mut().find(|p| p.id == id) {
                                if col < t.name {
                                    p.code = val
                                } else if t.en {
                                    p.english = val
                                } else if !val.is_empty() {
                                    p.name = val
                                }
                            }
                        } else {
                            self.s.current_mut().cells.insert(k.clone(), val);
                        }
                        self.s.current_mut().formats.insert(k, f);
                        changed = true;
                        close = true
                    }
                }
                "split" => {
                    self.s.current_mut().merges.remove(&self.u.cell);
                    changed = true;
                    close = true
                }
                "undo" | "redo" => {
                    let (from, to) = if op == "undo" {
                        (&mut self.u.undo, &mut self.u.redo)
                    } else {
                        (&mut self.u.redo, &mut self.u.undo)
                    };
                    if let Some(state) = from.pop() {
                        to.push(std::mem::replace(&mut self.s, state));
                        changed = true
                    } else {
                        out.toast = "لا توجد تعديلات أخرى".into()
                    }
                }
                "image" => {
                    if e.data.starts_with("data:image/png;base64,")
                        && e.data.len() < 800000
                        && B64.decode(&e.data[22..]).is_ok()
                    {
                        self.s.images.insert(arg.into(), e.data.clone());
                        changed = true
                    } else {
                        out.toast = "الصورة كبيرة جدًا".into()
                    }
                }
                "removeimg" => {
                    self.s.images.remove(arg);
                    changed = true
                }
                "picks" | "mix" | "cols" | "pair" | "orient" | "gaps" | "capacity" | "unroom"
                | "roomSave" | "swap" | "sector" => {
                    self.seat_action(op, arg, j, &e, &mut out, &mut changed, &mut close)
                }
                "print" | "printer" | "printmap" | "backup" | "do" => {
                    self.export(&e, op, arg, &mut out)
                }
                _ => {}
            }
        }
        if close {
            if self.u.modal == "search" {
                self.u.query.clear()
            }
            self.u.modal.clear()
        }
        if changed {
            if let Some(prior) = before {
                self.u.undo.push(prior);
                if self.u.undo.len() > 12 {
                    self.u.undo.remove(0);
                }
                self.u.redo.clear()
            } else if !matches!(op, "undo" | "redo") {
                self.u.undo.clear();
                self.u.redo.clear()
            }
            out.save = serde_json::to_string(&self.s).unwrap();
        }
        self.u.page = self.u.page.min(self.pages(self.s.current()) - 1);
        out.dark = self.s.dark;
        out.images = self.s.images.clone();
        if out.task.is_empty() {
            self.display(&mut out)
        }
        out
    }
    fn seat_action(
        &mut self,
        op: &str,
        arg: &str,
        j: usize,
        e: &Event,
        out: &mut Output,
        changed: &mut bool,
        close: &mut bool,
    ) {
        if op == "sector" {
            self.u.sector = step(self.u.sector, self.sectors().len(), arg);
            *close = self.u.modal != "mapfull";
            return;
        }
        if op == "swap" {
            let (a, b) = coord(arg);
            if let Some(p) = self.sectors().get(self.u.sector) {
                if a < p.ids.len() && b < p.ids.len() && a != b {
                    self.s.seating.swaps.push((p.no, a, b));
                    *changed = true
                }
            }
            return;
        }
        let plan = &mut self.s.seating;
        let idx = self.u.index;
        match op {
            "mix" => plan.mix = j == 1,
            "cols" => plan.columns = j.clamp(1, 4),
            "pair" => plan.pair = j == 1,
            "orient" => plan.landscape = j == 1,
            "gaps" => plan.gaps = !plan.gaps,
            "capacity" => {
                plan.capacity = e.n("n", 1, 80);
                plan.start = e.n("start", 1, 9999);
                out.toast = "تم توزيع القاعات".into()
            }
            "picks" => {
                for p in &self.s.students[idx] {
                    if e.has(&format!("p{}", p.id)) {
                        plan.ids.insert(p.id);
                    } else {
                        plan.remove(p.id)
                    }
                }
                *close = true
            }
            "roomSave" => {
                let no = e.n("no", 1, 9999);
                let ids = plan
                    .ids
                    .iter()
                    .filter(|i| e.has(&format!("p{i}")))
                    .copied()
                    .collect::<Vec<_>>();
                if ids.is_empty() || ids.len() > e.n("max", 1, 80) {
                    out.toast = "اختر تلاميذ ضمن سعة القطاع".into();
                    out.task = "notice".into();
                    return;
                }
                if plan.rooms.iter().enumerate().any(|(i, r)| {
                    i != idx && (r.no == no || r.ids.iter().any(|id| ids.contains(id)))
                }) {
                    out.toast = "هذا الرقم أو أحد التلاميذ محجوز لقطاع آخر".into();
                    out.task = "notice".into();
                    return;
                }
                let r = seats::Room { no, ids };
                if idx < plan.rooms.len() {
                    plan.rooms[idx] = r
                } else {
                    plan.rooms.push(r)
                }
                self.u.modal = "rooms".into()
            }
            "unroom" => {
                if j < plan.rooms.len() {
                    plan.rooms.remove(j);
                }
            }
            _ => {}
        }
        if op != "orient" {
            plan.swaps.clear();
            self.u.sector = 0
        }
        *changed = true;
    }
}
