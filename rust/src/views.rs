use super::*;
pub const TABS: [(&str, &str, &str); 5] = [
    ("home", "House", "الرئيسية"),
    ("lists", "LibraryBig", "القوائم"),
    ("edit", "PencilRuler", "المحرّر"),
    ("themes", "Palette", "التصاميم"),
    ("people", "UsersRound", "التلاميذ"),
];
impl App {
    pub fn display(&self, out: &mut Output) {
        out.view = self.u.tab.clone();
        out.form = self.u.modal.clone();
        let mut f = Frame::new(390, self.s.dark);
        match self.u.tab.as_str() {
            "people" => self.people(&mut f),
            "lists" => self.library(&mut f),
            "edit" => self.editor(&mut f),
            "themes" => self.gallery(&mut f),
            "seats" => self.seating_view(&mut f),
            _ => self.home(&mut f),
        }
        f.rect(0, 0, 390, 61, 0, BRAND, "");
        f.rect(341, 14, 34, 34, 10, PEACH, "");
        f.ic(347, 20, 22, "Grid3X3", BRAND);
        f.text(247, 2, 86, 57, "قوائمي", 23, 900, WHITE, 1);
        f.hit(249, 2, 128, 55, "tab:home", "قوائمي");
        f.ib(210, 13, 34, "open:search", "Search", "بحث", "#f0faf9");
        f.ib(
            174,
            13,
            34,
            "dark",
            if self.s.dark { "Sun" } else { "Moon" },
            "تبديل المظهر",
            "#f0faf9",
        );
        f.ib(
            138,
            13,
            34,
            "open:settings",
            "Settings",
            "الإعدادات",
            "#f0faf9",
        );
        f.btn(11, 13, 114, 35, "open:new", "Plus", "إضافة قائمة", PRIMARY);
        out.screen = f;
        let mut nav = Frame::new(390, self.s.dark);
        nav.h = 83;
        nav.rect(12, 6, 366, 65, 25, BRAND, "");
        for (i, (k, ic, label)) in TABS.iter().enumerate() {
            let x = 301 - i as i32 * 71;
            let active = self.u.tab == *k;
            let ink = if active { PEACH } else { "#dbeaea" };
            if active {
                nav.rect(x, 12, 70, 53, 18, "#17ffffff", "")
            }
            nav.ic(x + 24, 17, 21, ic, ink);
            nav.text(x, 40, 70, 21, label, 11, 700, ink, 0);
            nav.hit(x, 12, 70, 53, &format!("tab:{k}"), label)
        }
        out.dock = nav;
        if !self.u.modal.is_empty() {
            let mut dialog = Frame::new(366, self.s.dark);
            out.title = self.dialog(&mut dialog);
            out.dialog = dialog;
        }
    }
    pub fn icon_for(&self, l: &List) -> &'static str {
        let s = &self.t[l.layout].title;
        if s.contains("رياضيات") {
            "Calculator"
        } else if s.contains("علوم") {
            "Microscope"
        } else if s.contains("عامة") {
            "TableProperties"
        } else if s.contains("فنية") {
            "Palette"
        } else if s.contains("إنجلي") {
            "Languages"
        } else if s.contains("اجتماع") {
            "Globe2"
        } else if s.contains("رياضية") {
            "Volleyball"
        } else {
            "BookOpen"
        }
    }
    pub fn grade_drop(&self, f: &mut Frame, x: i32, y: i32, w: i32, h: i32) {
        f.drop(
            x,
            y,
            w,
            h,
            "",
            &format!("grade:{}", self.g()),
            GR.iter()
                .enumerate()
                .map(|(i, g)| {
                    (
                        format!("grade:{i}"),
                        format!("الصف {g}"),
                        "GraduationCap".into(),
                    )
                })
                .collect(),
        )
    }
    fn pickers(&self, f: &mut Frame, x: i32, y: i32, w: i32) {
        let gw = (w - 9) * 435 / 1000;
        self.grade_drop(f, x + w - gw, y, gw, 54);
        f.drop(
            x,
            y,
            w - gw - 9,
            54,
            "",
            &format!("list:{}", self.s.active),
            self.lists(self.g())
                .iter()
                .map(|l| {
                    (
                        format!("list:{}", l.id),
                        l.title.clone(),
                        self.icon_for(l).into(),
                    )
                })
                .collect(),
        )
    }
    pub fn pager(&self, f: &mut Frame, x: i32, y: i32, w: i32) -> i32 {
        let n = self.pages(self.s.current());
        if n < 2 {
            return y;
        }
        f.ib(
            x + w - 38,
            y,
            38,
            "page:prev",
            "ChevronRight",
            "الورقة السابقة",
            f.p.hot,
        );
        f.ib(
            x,
            y,
            38,
            "page:next",
            "ChevronLeft",
            "الورقة التالية",
            f.p.hot,
        );
        f.text(
            x + 38,
            y,
            w - 76,
            38,
            &format!("الورقة {} من {}", ar(self.u.page + 1), ar(n)),
            14,
            800,
            f.p.text,
            0,
        );
        y + 44
    }
    fn quick(&self, f: &mut Frame, y: i32, opts: [(&str, &str, &str); 3]) {
        for (i, (a, ico, t)) in opts.iter().enumerate() {
            let x = 262 - 124 * i as i32;
            f.rect(x, y, 114, 72, 14, f.p.paper, f.p.line);
            f.ic(x + 45, y + 10, 23, ico, f.p.hot);
            f.text(x + 4, y + 36, 106, 27, t, 12, 800, f.p.text, 0);
            f.hit(x, y, 114, 72, a, t)
        }
    }
    fn home(&self, f: &mut Frame) {
        let l = self.s.current();
        let p = f.p;
        f.ops.push(json!(["hero", 0, 61, 390, 133]));
        f.img(17, 74, 127, 102, "book", "");
        f.ic(354, 86, 15, "CalendarDays", PEACH);
        f.text(149, 79, 198, 29, &self.s.year, 13, 800, PEACH, 1);
        f.text(137, 106, 232, 38, &self.s.school, 20, 800, WHITE, 1);
        f.text(
            137,
            140,
            232,
            27,
            &format!("{} · {}", self.s.exam, self.s.round),
            12,
            600,
            "#d5e7e9",
            1,
        );
        self.pickers(f, 14, 206, 362);
        f.rect(14, 272, 362, 49, 21, p.paper, p.line);
        let count = self.pupils(l).len();
        for (i, (n, title)) in [
            (count, "التلاميذ"),
            (self.lists(self.g()).len(), "القوائم"),
            (self.pages(l), "أوراق القائمة"),
        ]
        .iter()
        .enumerate()
        {
            let x = 255 - 120 * i as i32;
            if i < 2 {
                f.rect(x, 281, 1, 31, 0, p.line, "")
            }
            f.ops
                .push(json!(["stat", x, 272, 120, 49, ar(n), title, p.hot, p.sub]))
        }
        f.row(
            14,
            333,
            362,
            &[
                ("tab:edit", "PenLine", "تحرير", PRIMARY),
                ("open:print", "Printer", "طباعة", SOLID),
                ("open:share", "FileText", "مشاركة", FLAT),
            ],
        );
        let card = f.ops.len();
        f.panel(14, 389, 362, 564);
        for (x, a, i, t) in [
            (325, "next:prev", "ChevronRight", "القائمة السابقة"),
            (27, "next:next", "ChevronLeft", "القائمة التالية"),
        ] {
            f.rect(x, 405, 38, 38, 19, p.well, "");
            f.ib(x, 405, 38, a, i, t, p.hot)
        }
        f.text(69, 399, 252, 28, &l.title, 17, 800, p.text, 0);
        let mut subtitle = format!("{} تلميذًا · الصف {}", ar(count), GR[self.g()]);
        if !l.section.is_empty() {
            subtitle += &format!(" · {}", l.section)
        }
        f.text(70, 426, 250, 23, &subtitle, 12, 600, p.sub, 0);
        f.rect(27, 456, 336, 475, 7, WHITE, p.line);
        let y =
            456 + f.sheet(
                28,
                457,
                334,
                self.paper(l, self.u.page, false, false),
                100,
                "next",
            ) + 9;
        let mut y = self.pager(f, 27, y, 336) + 7;
        f.ops[card][4] = json!(y - 389);
        y += 20;
        f.title(14, y, 362, "أدوات سريعة");
        y += 45;
        self.quick(
            f,
            y,
            [
                ("tab:seats", "LayoutGrid", "خارطة الجلوس"),
                ("open:exam", "FolderOpen", "ملف الامتحان"),
                ("open:printer", "Printer", "مركز الطباعة"),
            ],
        );
        y += 84;
        f.title(150, y, 226, "تصاميم القائمة");
        f.btn(14, y, 104, 35, "tab:themes", "ArrowLeft", "عرض الكل", CLEAR);
        for (i, k) in [36, 33, 24].iter().enumerate() {
            self.design(f, 262 - 124 * i as i32, y + 47, 114, *k, true)
        }
        f.h = y + 243
    }
    fn design(&self, f: &mut Frame, x: i32, y: i32, w: i32, k: usize, short: bool) {
        let t = &self.themes[k];
        let selected = self.s.current().style.top == k;
        let p = f.p;
        let h = w * 53 / 100;
        let title = if short { &t.group } else { &t.name };
        f.rect(
            x,
            y,
            w,
            h + 35,
            13,
            if selected { p.mint } else { p.paper },
            if selected { p.hot } else { p.line },
        );
        f.rect(x + 1, y + 1, w - 2, h, 10, WHITE, "");
        f.img(x + 1, y + 1, w - 2, w * 13 / 100, &format!("t{k}"), "");
        f.img(x + w / 2 - w / 20, y + w / 16, w / 10, w / 10, "logo", "");
        f.text(
            x + 4,
            y + w * 17 / 100,
            w - 8,
            w / 11,
            "قائمة الامتحان",
            w / 20,
            800,
            &t.accent,
            0,
        );
        let top = y + w * 27 / 100;
        let ww = w * 86 / 100;
        f.rect(x + w * 7 / 100, top, ww, w * 22 / 100, 0, WHITE, &t.grid);
        f.rect(x + w * 7 / 100, top, ww, w * 7 / 100, 0, &t.head, &t.grid);
        for a in [23, 40, 78] {
            f.rect(x + w * a / 100, top, 1, w * 22 / 100, 0, &t.grid, "")
        }
        f.rect(x + w * 7 / 100, top + w * 14 / 100, ww, 1, 0, &t.grid, "");
        f.ops.push(json!([
            "b",
            x,
            y + h,
            w,
            34,
            title,
            12,
            800,
            if selected { p.hot } else { p.text },
            if selected { "CircleCheck" } else { "" }
        ]));
        f.hit(x, y, w, h + 35, &format!("theme:{k}"), title)
    }
    fn gallery(&self, f: &mut Frame) {
        f.text(152, 79, 224, 43, "معرض التصاميم", 22, 800, f.p.text, 1);
        f.btn(
            14,
            79,
            117,
            43,
            "open:style",
            "SlidersHorizontal",
            "تخصيص",
            SOLID,
        );
        self.pickers(f, 14, 134, 362);
        let card = f.ops.len();
        f.panel(14, 200, 362, 500);
        f.text(
            140,
            215,
            220,
            43,
            "اختر تصميمًا لتطبيقه",
            14,
            800,
            f.p.text,
            1,
        );
        f.btn(30, 215, 98, 43, "open:full", "Expand", "معاينة", SOFT);
        let mut x = 360;
        let mut y = 270;
        for (i, name) in std::iter::once("الكل").chain(self.groups()).enumerate() {
            let w = 24 + name.chars().count() as i32 * 8;
            if x - w < 29 {
                x = 360;
                y += 40
            }
            let active = if i == 0 {
                self.u.group.is_empty()
            } else {
                self.u.group == name
            };
            f.btn(
                x - w,
                y,
                w,
                34,
                if i == 0 {
                    "group:all".into()
                } else {
                    format!("group:{}", i - 1)
                }
                .as_str(),
                "",
                name,
                on(active),
            );
            x -= w + 6
        }
        y += 49;
        let mut col = 0;
        for (k, t) in self.themes.iter().enumerate() {
            if !self.u.group.is_empty() && self.u.group != t.group {
                continue;
            }
            self.design(f, 201 - col * 171, y, 159, k, false);
            col += 1;
            if col == 2 {
                col = 0;
                y += 132
            }
        }
        if col > 0 {
            y += 132
        }
        f.ops[card][4] = json!(y + 7 - 200);
        f.h = y + 110
    }
    pub fn search_box(&self, f: &mut Frame, x: i32, y: i32, w: i32, hint: &str) {
        f.field(x + 48, y, w - 48, 45, "q", &self.u.query, hint, "search");
        f.ib(x, y, 44, "query", "Search", "بحث", f.p.hot)
    }
    fn library(&self, f: &mut Frame) {
        let p = f.p;
        f.text(151, 79, 225, 43, "مكتبة القوائم", 22, 800, p.text, 1);
        f.btn(
            14,
            79,
            132,
            43,
            "open:printer",
            "Printer",
            "مركز الطباعة",
            SOLID,
        );
        self.grade_drop(f, 199, 134, 177, 54);
        f.btn(
            14,
            134,
            176,
            54,
            "open:teachers",
            "UsersRound",
            "معلمو الصف",
            FLAT,
        );
        self.search_box(f, 65, 200, 311, "بحث في القوائم");
        f.ib(14, 200, 44, "open:new", "Plus", "إضافة قائمة", p.hot);
        f.row(
            14,
            257,
            362,
            &[
                ("filter:0", "", "القوائم", on(self.u.filter == 0)),
                ("filter:1", "", "المخفية", on(self.u.filter == 1)),
                ("filter:2", "", "المحذوفات", on(self.u.filter == 2)),
            ],
        );
        let mut y = 313;
        for l in &self.s.lists {
            if self.grade(l) != self.g()
                || !l.title.contains(&self.u.query)
                || self.u.filter
                    != if l.trash {
                        2
                    } else if l.hidden {
                        1
                    } else {
                        0
                    }
            {
                continue;
            }
            let active = l.id == self.s.active;
            f.rect(
                14,
                y,
                362,
                68,
                17,
                if active { p.mint } else { p.paper },
                if active { p.hot } else { p.line },
            );
            let (c, bg) = COLORS[l.layout % 6];
            f.rect(325, y + 14, 39, 39, 12, bg, "");
            f.ic(334, y + 23, 21, self.icon_for(l), c);
            f.text(
                103,
                y + 8,
                212,
                26,
                &l.title,
                14,
                800,
                if active { p.hot } else { p.text },
                1,
            );
            f.text(
                103,
                y + 33,
                212,
                24,
                &format!(
                    "{} · {} تلميذًا",
                    self.themes[l.style.top].name,
                    ar(self.pupils(l).len())
                ),
                11,
                600,
                p.sub,
                1,
            );
            f.hit(
                102,
                y,
                274,
                68,
                &format!(
                    "{}:{}",
                    if l.accessible() { "visit" } else { "manage" },
                    l.id
                ),
                &l.title,
            );
            if l.trash {
                f.ib(
                    58,
                    y + 13,
                    41,
                    &format!("restore:{}", l.id),
                    "ArchiveRestore",
                    "استعادة",
                    p.hot,
                );
                f.ib(
                    17,
                    y + 13,
                    41,
                    &format!("purge:{}", l.id),
                    "Trash2",
                    "حذف نهائي",
                    "#c94345",
                )
            } else if l.hidden {
                f.btn(
                    23,
                    y + 13,
                    77,
                    41,
                    &format!("restore:{}", l.id),
                    "Eye",
                    "إظهار",
                    SOFT,
                )
            } else {
                f.ib(
                    21,
                    y + 13,
                    41,
                    &format!("manage:{}", l.id),
                    "EllipsisVertical",
                    "إدارة القائمة",
                    p.hot,
                )
            }
            y += 76
        }
        if y == 313 {
            f.text(14, y, 362, 80, "لا توجد قوائم هنا", 14, 600, p.sub, 0)
        }
        f.h = y + 120
    }
    fn people(&self, f: &mut Frame) {
        let p = f.p;
        let people = &self.s.students[self.g()];
        f.text(152, 79, 224, 43, "سجل التلاميذ", 22, 800, p.text, 1);
        f.btn(14, 79, 127, 43, "pupil:0", "Plus", "إضافة تلميذ", PRIMARY);
        self.grade_drop(f, 199, 134, 177, 54);
        f.btn(
            14,
            134,
            176,
            54,
            "open:teachers",
            "UsersRound",
            "المعلمون والمرشد",
            FLAT,
        );
        self.quick(
            f,
            200,
            [
                ("file:xlsx", "FileSpreadsheet", "استيراد Excel"),
                ("open:bulk", "PenLine", "إدخال أسماء"),
                ("tab:seats", "LayoutGrid", "خارطة الجلوس"),
            ],
        );
        let card = f.ops.len();
        f.panel(14, 284, 362, 240);
        self.search_box(f, 30, 300, 330, "ابحث بالاسم أو رقم القيد");
        f.text(
            169,
            357,
            191,
            42,
            &format!("{} تلميذًا", ar(people.len())),
            14,
            800,
            p.text,
            1,
        );
        f.btn(
            30,
            357,
            130,
            42,
            "sort",
            "ListOrdered",
            "ترتيب الأسماء",
            SOFT,
        );
        let mut y = 411;
        for (j, pupil) in people.iter().enumerate() {
            if !pupil.name.contains(&self.u.query) && !pupil.code.contains(&self.u.query) {
                continue;
            }
            f.rect(30, y, 330, 68, 17, p.paper, p.line);
            f.rect(309, y + 14, 39, 39, 12, p.well, "");
            f.text(309, y + 14, 39, 39, &ar(j + 1), 14, 800, p.hot, 0);
            f.text(118, y + 8, 181, 26, &pupil.name, 14, 800, p.text, 1);
            f.text(
                118,
                y + 33,
                181,
                24,
                &format!("رقم القيد  {}  {}", pupil.code, pupil.section),
                11,
                600,
                p.sub,
                1,
            );
            f.hit(118, y, 242, 68, &format!("pupil:{}", pupil.id), &pupil.name);
            f.ib(
                74,
                y + 13,
                40,
                &format!("pupil:{}", pupil.id),
                "PenLine",
                "تعديل",
                p.hot,
            );
            f.ib(
                33,
                y + 13,
                40,
                &format!("erase:{}", pupil.id),
                "Trash2",
                "حذف التلميذ",
                "#c94345",
            );
            y += 76
        }
        if y == 411 {
            f.text(
                30,
                y,
                330,
                66,
                "لا توجد أسماء في هذا الصف. أضف تلميذًا أو استورد ملفًا.",
                13,
                600,
                p.sub,
                0,
            );
            y += 66
        }
        f.ops[card][4] = json!(y + 8 - 284);
        f.h = y + 115
    }
    fn editor(&self, f: &mut Frame) {
        let l = self.s.current();
        let p = f.p;
        f.panel(14, 79, 362, 514);
        f.text(203, 94, 157, 43, "المحرّر", 22, 800, p.text, 1);
        for (x, a, i, t) in [
            (143, "undo", "Undo2", "تراجع"),
            (87, "redo", "Redo2", "إعادة"),
            (
                30,
                "lock",
                if l.locked { "Lock" } else { "LockOpen" },
                "قفل القائمة",
            ),
        ] {
            f.ib(x, 94, 42, a, i, t, p.hot)
        }
        self.pickers(f, 30, 149, 330);
        f.row(
            30,
            215,
            330,
            &[
                ("open:print", "Printer", "طباعة", SOLID),
                ("open:share", "Download", "تحميل", PRIMARY),
            ],
        );
        for (j, (a, ic, t)) in [
            ("open:grid", "Table2", "إدخال الدرجات"),
            ("open:identity", "Stamp", "هوية المدرسة"),
            ("open:style", "SlidersHorizontal", "تخصيص الورقة"),
            ("tab:themes", "Palette", "التصاميم"),
            ("mode:size", "Ruler", "تعديل المقاسات"),
            ("mode:move", "Move", "تحريك العناصر"),
            ("mode:range", "Merge", "دمج خلايا"),
            ("mode:brush", "Paintbrush", "فرشاة التنسيق"),
        ]
        .iter()
        .enumerate()
        {
            let active = *a == format!("mode:{}", self.u.mode);
            f.btn(
                199 - 169 * (j % 2) as i32,
                271 + 53 * (j / 2) as i32,
                161,
                44,
                a,
                ic,
                if active { "إنهاء" } else { t },
                if active { ACTIVE } else { FLAT },
            )
        }
        let hint = if l.locked {
            "القائمة مقفلة. اضغط القفل لتعديلها."
        } else {
            match self.u.mode.as_str() {
                "size" => "اسحب الفواصل الخضراء لضبط المقاسات.",
                "move" => "اسحب الترويسة أو الشعار أو التواقيع إلى موضعها.",
                "range" => "اختر أول وآخر خليتين في صف واحد لدمجهما. يظل محتواهما محفوظًا.",
                "brush" => "اختر خلية ثم انقر على الخلايا التي تريد نسخ التنسيق إليها.",
                _ => "اضغط على خلية لتعديل النص وتنسيقه.\nتُحفظ التعديلات على هذا الجهاز.",
            }
        };
        f.rect(
            30,
            486,
            330,
            if self.u.mode.is_empty() { 86 } else { 47 },
            13,
            p.well,
            "",
        );
        f.text(
            41,
            488,
            308,
            if self.u.mode.is_empty() { 82 } else { 43 },
            hint,
            13,
            600,
            p.sub,
            1,
        );
        if !self.u.mode.is_empty() {
            f.btn(30, 539, 330, 40, "resetmode", "RotateCcw", "استعادة", SOFT)
        }
        let card = f.ops.len();
        f.panel(14, 607, 362, 551);
        f.title(144, 622, 216, &l.title);
        f.ib(30, 620, 40, "open:full", "Expand", "ملء الشاشة", p.hot);
        f.ib(84, 620, 40, "zoom", "ZoomIn", "تكبير", p.hot);
        let y = 675
            + f.sheet(
                30,
                672,
                330,
                self.paper(l, self.u.page, true, false),
                self.u.zoom,
                "edit",
            );
        let y = self.pager(f, 30, y, 330);
        f.ops[card][4] = json!(y - 607 + 16);
        f.h = y + 116
    }
}
