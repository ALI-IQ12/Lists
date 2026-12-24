use super::*;
struct Form<'a> {
    f: &'a mut Frame,
    y: i32,
}
impl Form<'_> {
    fn label(&mut self, t: &str) {
        self.f
            .text(16, self.y, 334, 26, t, 13, 800, self.f.p.text, 1);
        self.y += 29
    }
    fn note(&mut self, t: &str) {
        let h = 16 + t.lines().count() as i32 * 23;
        self.f.text(16, self.y, 334, h, t, 12, 600, self.f.p.sub, 1);
        self.y += h + 6
    }
    fn field(&mut self, k: &str, t: &str, v: &str) {
        self.label(t);
        self.f.field(16, self.y, 334, 45, k, v, t, "text");
        self.y += 56
    }
    fn num(&mut self, k: &str, t: &str, v: usize, lo: usize, hi: usize) {
        self.label(t);
        self.f.field(
            16,
            self.y,
            334,
            45,
            k,
            &v.to_string(),
            t,
            &format!("num:{lo}:{hi}"),
        );
        self.y += 56
    }
    fn btn(&mut self, a: &str, ico: &str, t: &str, kind: i32) {
        self.f.btn(16, self.y, 334, 44, a, ico, t, kind);
        self.y += 54
    }
    fn row(&mut self, opts: &[(&str, &str, &str, i32)]) {
        self.f.row(16, self.y, 334, opts);
        self.y += 54
    }
    fn save(&mut self, a: &str, t: &str) {
        self.btn(&format!("!{a}"), "Check", t, PRIMARY)
    }
    fn check(&mut self, k: &str, t: &str, b: bool) {
        self.f.tick(16, self.y, 334, k, t, b);
        self.y += 44
    }
    fn select(&mut self, key: &str, title: &str, cur: usize, opts: Vec<Opt>) {
        self.label(title);
        self.f
            .drop(16, self.y, 334, 46, key, &cur.to_string(), opts);
        self.y += 58
    }
}
impl App {
    pub fn dialog(&self, f: &mut Frame) -> String {
        let s = &self.s;
        let l = s.current();
        let g = self.g();
        let t = &self.t[l.layout];
        let idx = self.u.index;
        let p = f.p;
        let mut d = Form { f, y: 16 };
        let mode = self.u.modal.as_str();
        let title = match mode {
            "settings" => {
                for (a, i, label) in [
                    ("open:exam", "School", "ملف المدرسة والامتحان"),
                    ("open:identity", "Stamp", "هوية المدرسة والتواقيع"),
                    ("open:teachers", "UsersRound", "المعلمون ومرشد الصف"),
                    ("tab:seats", "LayoutGrid", "خارطة الجلوس"),
                    ("open:printer", "Printer", "مركز الطباعة"),
                    ("backup", "Download", "حفظ نسخة احتياطية"),
                    ("file:restore", "Upload", "استعادة نسخة Rust"),
                    ("file:roster", "UsersRound", "نقل الأسماء من نسخة قوائمي ١٨"),
                    ("open:reset", "RotateCcw", "بدء سجل فارغ"),
                ] {
                    d.btn(a, i, label, FLAT)
                }
                d.note("قوائمي · نسخة Rust لنظام Android\nالبيانات محلية على هذا الجهاز. احتفظ بنسخة من بياناتك\nقبل تغيير الجهاز أو مسح بيانات التطبيق.");
                "الإعدادات"
            }
            "exam" => {
                for (k, t, v) in [
                    ("school", "اسم المدرسة", &s.school),
                    ("district", "مديرية التربية", &s.district),
                    ("principal", "مدير المدرسة", &s.principal),
                    ("year", "العام الدراسي", &s.year),
                    ("exam", "الامتحان", &s.exam),
                    ("round", "الدور", &s.round),
                    ("date", "تاريخ الامتحان", &s.date),
                ] {
                    d.field(k, t, v)
                }
                d.save("exam", "حفظ البيانات");
                "ملف الامتحان"
            }
            "identity" => {
                for (k, name) in [
                    ("logo", "شعار المدرسة"),
                    ("stamp", "الختم"),
                    ("teacher", "توقيع المعلم"),
                    ("manager", "توقيع المدير"),
                ] {
                    if s.images.contains_key(k) {
                        d.f.img(292, d.y, 55, 55, &format!("@{k}"), "")
                    }
                    d.f.btn(
                        69,
                        d.y + 6,
                        214,
                        43,
                        &format!("file:{k}"),
                        "ImagePlus",
                        name,
                        SOFT,
                    );
                    d.f.ib(
                        16,
                        d.y + 6,
                        42,
                        &format!("removeimg:{k}"),
                        "Trash2",
                        "إزالة",
                        p.hot,
                    );
                    d.y += 71
                }
                d.note(
                    "تُحفظ صور التواقيع محليًا وتُضمَّن في النسخة الاحتياطية.\nاحفظ الملف في مكان خاص.",
                );
                "هوية المدرسة"
            }
            "teachers" => {
                self.grade_drop(d.f, 16, d.y, 334, 54);
                d.y += 66;
                d.field("mentor", "مرشد الصف", &s.mentors[g]);
                let mut j = 0;
                for other in self.lists(g) {
                    if !self.t[other.layout].title.contains("العامة") {
                        let x = 188 - 172 * (j % 2);
                        d.f.text(x, d.y, 162, 25, &other.title, 13, 800, p.text, 1);
                        d.f.field(
                            x,
                            d.y + 26,
                            162,
                            45,
                            &format!("t{}", other.id),
                            &other.teacher,
                            "",
                            "text",
                        );
                        if j % 2 == 1 {
                            d.y += 83
                        }
                        j += 1
                    }
                }
                if j % 2 != 0 {
                    d.y += 83
                }
                d.save("teachers", "حفظ للصف");
                "المعلمون والمرشد"
            }
            "search" => {
                self.search_box(d.f, 16, d.y, 334, "اسم تلميذ أو قائمة");
                d.y += 55;
                for l in s
                    .lists
                    .iter()
                    .filter(|l| l.accessible() && l.title.contains(&self.u.query))
                {
                    d.btn(
                        &format!("visit:{}", l.id),
                        self.icon_for(l),
                        &format!("{} · {}", l.title, GR[self.grade(l)]),
                        FLAT,
                    )
                }
                for (i, v) in s.students.iter().enumerate() {
                    for p in v.iter().filter(|p| {
                        p.name.contains(&self.u.query) || p.code.contains(&self.u.query)
                    }) {
                        d.btn(
                            &format!("find:{}", p.id),
                            "UserRound",
                            &format!("{} · {}", p.name, GR[i]),
                            FLAT,
                        )
                    }
                }
                "البحث"
            }
            "transfer" => {
                let mut n = 0;
                for (i, v) in self.u.transfer.iter().enumerate() {
                    d.label(&format!("الصف {}    {} تلميذًا", GR[i], ar(v.len())));
                    n += v.len()
                }
                d.note("يُنشئ النقل سجلًا جديدًا بالأسماء وأرقام القيد فقط.\nسيحل محل بيانات نسخة Rust الحالية، وستبدأ القوائم بلا درجات.\nاحتفظ بنسخة قبل المتابعة.");
                d.btn("backup", "Download", "حفظ نسخة احتياطية", SOFT);
                d.btn("transfer", "Check", &format!("نقل {} اسمًا", ar(n)), PRIMARY);
                "مراجعة نقل الأسماء"
            }
            "pupil" => {
                let student = s.lookup(idx).map(|x| x.1.clone()).unwrap_or_default();
                for (k, t, v) in [
                    ("name", "اسم التلميذ", &student.name),
                    ("code", "رقم القيد", &student.code),
                    ("section", "الشعبة", &student.section),
                    ("en", "الاسم بالإنجليزية", &student.english),
                ] {
                    d.field(k, t, v)
                }
                d.save("pupil", "حفظ في سجل الصف");
                if idx == 0 {
                    "إضافة تلميذ"
                } else {
                    "تعديل التلميذ"
                }
            }
            "bulk" => {
                d.label("اسم في كل سطر، ويمكن إضافة رقم القيد بعد فاصلة");
                d.f.field(16, d.y, 334, 230, "names", "", "", "multi");
                d.y += 245;
                d.save("bulk", "إضافة الأسماء");
                "إدخال أسماء"
            }
            "import" => {
                d.note(&format!(
                    "سيُضاف {} تلميذًا إلى الصف {}.\nتأكد من صحة الأسماء وأرقام القيد.",
                    ar(self.u.draft.len()),
                    GR[g]
                ));
                for (n, c) in self.u.draft.iter().take(15) {
                    d.label(&format!("{n}    {c}"))
                }
                d.btn("import", "Check", "اعتماد الاستيراد", PRIMARY);
                "مراجعة الأسماء"
            }
            "pick" | "room" => {
                let grade = mode == "pick";
                let plan = &s.seating;
                let room = plan.rooms.get(idx);
                if grade {
                    d.row(&[
                        ("#all:1", "CheckCheck", "تحديد الكل", SOFT),
                        ("#all:0", "X", "إلغاء التحديد", SOFT),
                    ])
                } else {
                    d.num(
                        "no",
                        "رقم القطاع",
                        room.map_or_else(
                            || {
                                (1..=9999)
                                    .find(|n| !plan.rooms.iter().any(|r| r.no == *n))
                                    .unwrap_or(1)
                            },
                            |r| r.no,
                        ),
                        1,
                        9999,
                    );
                    d.num(
                        "max",
                        "سعة القطاع",
                        room.map_or(plan.capacity, |r| r.ids.len().max(plan.capacity)),
                        1,
                        80,
                    );
                    d.note(
                        "اختر التلاميذ المخصصين لهذا القطاع.\nالأسماء المحجوزة لقطاعات أخرى مستبعدة.",
                    )
                }
                for (gg, v) in s.students.iter().enumerate() {
                    if grade && idx != gg {
                        continue;
                    }
                    let mut count = 0;
                    for p in v {
                        let selected = if grade {
                            plan.ids.contains(&p.id)
                        } else {
                            if !plan.ids.contains(&p.id)
                                || plan
                                    .rooms
                                    .iter()
                                    .enumerate()
                                    .any(|(i, r)| i != idx && r.ids.contains(&p.id))
                            {
                                continue;
                            }
                            room.is_some_and(|r| r.ids.contains(&p.id))
                        };
                        if count == 0 {
                            d.label(&format!("الصف {}", GR[gg]))
                        }
                        d.f.tick(
                            188 - 172 * (count % 2),
                            d.y,
                            162,
                            &format!("p{}", p.id),
                            &p.name,
                            selected,
                        );
                        if count % 2 == 1 {
                            d.y += 45
                        }
                        count += 1;
                    }
                    if count % 2 == 1 {
                        d.y += 45
                    }
                }
                d.save(if grade { "picks" } else { "roomSave" }, "اعتماد التلاميذ");
                if grade {
                    d.f.h = d.y + 8;
                    return format!("اختيار تلاميذ الصف {}", GR[idx]);
                } else {
                    "تخصيص قطاع"
                }
            }
            "rooms" => {
                for (j, r) in s.seating.rooms.iter().enumerate() {
                    d.row(&[
                        (
                            &format!("room:{j}"),
                            "PenLine",
                            &format!("قطاع {} · {} تلميذًا", ar(r.no), ar(r.ids.len())),
                            SOFT,
                        ),
                        (&format!("unroom:{j}"), "X", "إلغاء التخصيص", FLAT),
                    ])
                }
                d.btn("room:9999", "Plus", "تخصيص قطاع جديد", PRIMARY);
                d.note("يُوزّع باقي التلاميذ على القطاعات التلقائية بحسب السعة المختارة.");
                "القطاعات المخصّصة"
            }
            "selectsector" => {
                for (j, p) in self.sectors().iter().enumerate() {
                    d.btn(
                        &format!("sector:{j}"),
                        "LayoutGrid",
                        &format!("قطاع {} · الورقة {}", ar(p.no), ar(j + 1)),
                        on(j == self.u.sector),
                    )
                }
                "اختر قطاعًا"
            }
            "mapfull" => {
                d.y = self.sector_strip(d.f, 16, d.y, 334, true);
                "خارطة الجلوس"
            }
            "new" => {
                self.grade_drop(d.f, 16, d.y, 334, 54);
                d.y += 66;
                d.select(
                    "tpl",
                    "نموذج القائمة",
                    l.layout,
                    self.t
                        .iter()
                        .filter(|t| t.grade == g)
                        .map(|t| (t.id.to_string(), t.title.clone(), "BookOpen".into()))
                        .collect(),
                );
                d.field("title", "اسم القائمة، اختياري", "");
                d.field("section", "الشعبة، اتركها فارغة لكل الصف", "");
                d.save("new", "إضافة قائمة");
                "قائمة جديدة"
            }
            "manage" => {
                let x = s.lists.iter().find(|x| x.id == idx).unwrap_or(l);
                if x.trash || x.hidden {
                    d.btn(
                        &format!("restore:{idx}"),
                        "ArchiveRestore",
                        "استعادة",
                        PRIMARY,
                    );
                    if x.trash {
                        d.btn(&format!("purge:{idx}"), "Trash2", "حذف نهائي", DANGER)
                    }
                } else {
                    d.field("title", "اسم القائمة", &x.title);
                    d.field("section", "الشعبة", &x.section);
                    d.save("rename", "حفظ");
                    d.btn(&format!("clone:{idx}"), "Copy", "نسخ القائمة", SOFT);
                    d.btn(&format!("hide:{idx}"), "EyeOff", "إخفاء", FLAT);
                    d.btn(
                        &format!("trash:{idx}"),
                        "Trash2",
                        "نقل إلى المحذوفات",
                        DANGER,
                    )
                }
                "إدارة القائمة"
            }
            "style" => {
                let a = &l.style;
                for (k, t, current) in [
                    ("top", "أعلى الورقة", a.top),
                    ("bottom", "أسفل الورقة", a.bottom),
                    ("tint", "ألوان الجدول", a.tint),
                ] {
                    d.select(
                        k,
                        t,
                        current,
                        self.themes
                            .iter()
                            .enumerate()
                            .map(|(i, t)| (i.to_string(), t.name.clone(), "Palette".into()))
                            .collect(),
                    )
                }
                for (j, (k, t, val, limits)) in [
                    ("rows", "تلاميذ الورقة", a.rows, "num:1:40"),
                    ("font", "حجم الخط", a.font, "num:8:22"),
                    ("margin", "الهامش الإضافي (مم)", a.margin, "num:0:20"),
                ]
                .iter()
                .enumerate()
                {
                    let x = 188 - (j % 2) as i32 * 172;
                    let y = d.y + (j / 2) as i32 * 79;
                    d.f.text(x, y, 162, 24, t, 13, 800, p.text, 1);
                    d.f.field(x, y + 26, 162, 44, k, &val.to_string(), t, limits)
                }
                d.f.tick(16, d.y + 99, 163, "stats", "الإحصاءات", a.stats);
                d.y += 156;
                d.f.tick(188, d.y, 162, "sign", "التواقيع", a.sign);
                d.f.tick(16, d.y, 162, "bold", "خط عريض", a.bold);
                d.y += 54;
                d.field("heading", "ترويسة بديلة", &a.title);
                d.field("preset", "حفظ التصميم باسم، اختياري", "");
                d.save("style", "تطبيق التصميم");
                for (i, n) in s.custom.keys().enumerate() {
                    d.btn(&format!("preset:{i}"), "PaintRoller", n, SOFT)
                }
                "تخصيص الورقة"
            }
            "cell" => {
                let k = &self.u.cell;
                let value = if let Some(h) = k.strip_prefix('h') {
                    l.headers
                        .get(k)
                        .cloned()
                        .unwrap_or_else(|| t.cells[h.parse::<usize>().unwrap()].4.clone())
                } else {
                    let (id, c) = actions::coord(k);
                    s.lookup(id)
                        .map(|(_, p)| self.val(l, p, c, 0))
                        .unwrap_or_default()
                };
                let face = l
                    .formats
                    .get(k)
                    .cloned()
                    .unwrap_or_else(|| self.default_face(k));
                d.field("val", "النص", &value);
                for (x, k, t, color) in [
                    (188, "ink", "لون النص", &face.ink),
                    (16, "bg", "الخلفية", &face.background),
                ] {
                    d.f.text(x, d.y, 162, 26, t, 13, 800, p.text, 1);
                    d.f.field(x, d.y + 26, 162, 46, k, color, t, "color")
                }
                d.y += 81;
                d.num("size", "حجم الخط", face.size, 7, 26);
                d.check("bold", "خط عريض", face.bold);
                d.select(
                    "align",
                    "المحاذاة",
                    face.align,
                    vec![
                        ("0".into(), "الوسط".into(), "AlignCenter".into()),
                        ("1".into(), "اليمين".into(), "AlignRight".into()),
                        ("2".into(), "اليسار".into(), "AlignLeft".into()),
                    ],
                );
                d.save("cell", "حفظ الخلية");
                if l.merges.contains_key(k) {
                    d.btn("split", "Split", "فك الدمج", SOFT)
                }
                if !k.starts_with('h') && actions::coord(k).1 <= t.name {
                    d.note("يتغير الاسم أو القيد في جميع قوائم الصف.")
                }
                "تحرير الخلية"
            }
            "grid" => {
                let cols = t.cols - t.name - 1;
                let students = self.pupils(l);
                let start = self.u.page * l.style.rows;
                let n = students.len().saturating_sub(start).min(l.style.rows);
                d.y = self.pager(d.f, 16, d.y, 334);
                let mut table = Frame::new(133 + 92 * cols as i32, s.dark);
                table.h = 68 + 45 * n as i32;
                table.rect(0, 0, table.w, 68, 0, BRAND, "");
                table.text(table.w - 130, 0, 130, 68, "اسم التلميذ", 13, 800, WHITE, 0);
                for c in t.name + 1..t.cols {
                    let text = t
                        .cells
                        .iter()
                        .enumerate()
                        .filter(|(_, h)| h.0 <= c && h.0 + h.2 > c)
                        .map(|(i, h)| l.headers.get(&format!("h{i}")).unwrap_or(&h.4).as_str())
                        .filter(|s| !s.is_empty())
                        .collect::<Vec<_>>()
                        .join("\n");
                    table.text(
                        (t.cols - 1 - c) as i32 * 92 + 2,
                        0,
                        88,
                        68,
                        &text,
                        11,
                        700,
                        WHITE,
                        0,
                    )
                }
                for (r, person) in students.iter().skip(start).take(n).enumerate() {
                    let y = 68 + r as i32 * 45;
                    table.rect(table.w - 133, y, 133, 45, 0, p.well, p.line);
                    table.text(table.w - 130, y, 127, 45, &person.name, 12, 700, p.text, 0);
                    for col in t.name + 1..t.cols {
                        table.field(
                            (t.cols - 1 - col) as i32 * 92,
                            y,
                            91,
                            44,
                            &format!("{}_{}", person.id, col),
                            &self.val(l, person, col, start + r),
                            "",
                            "text",
                        );
                        if let Some(Value::Array(field)) = table.ops.last_mut() {
                            field.push(json!(format!("{}، العمود {}", person.name, col + 1)));
                        }
                    }
                }
                let h = table.h;
                d.f.ops.push(json!(["grid", 16, d.y, 334, h, table]));
                d.y += h + 15;
                d.save("grid", "اعتماد الدرجات");
                "جدول الدرجات"
            }
            "print" | "share" => {
                for (a, ic, t) in [
                    ("do:docx", "FileText", "Word قابل للتحرير"),
                    ("do:png", "ImageDown", "صورة الورقة الحالية"),
                    ("do:csv", "FileSpreadsheet", "تصدير البيانات CSV"),
                ] {
                    d.btn(a, ic, t, SOFT)
                }
                d.num("copies", "نسخ القائمة الكاملة", 1, 1, 25);
                d.check("ink", "توفير الحبر", false);
                d.save("print", "طباعة أو حفظ PDF");
                d.btn("open:printer", "Printer", "مركز طباعة القوائم", SOLID);
                "الطباعة والمشاركة"
            }
            "printer" => {
                d.num("copies", "عدد النسخ من كل قائمة", 1, 1, 20);
                d.check("ink", "توفير الحبر", false);
                d.select(
                    "order",
                    "ترتيب الطباعة",
                    0,
                    ["حسب المكتبة", "حسب المادة", "من السادس إلى الأول"]
                        .iter()
                        .enumerate()
                        .map(|(i, n)| (i.to_string(), n.to_string(), "ListOrdered".into()))
                        .collect(),
                );
                d.row(&[
                    ("#all:1", "CheckCheck", "تحديد الكل", SOFT),
                    ("#all:0", "X", "إلغاء التحديد", SOFT),
                ]);
                for (gg, title) in GR.iter().enumerate() {
                    let lists = self.lists(gg);
                    d.label(&format!("الصف {title} · {} قوائم", ar(lists.len())));
                    d.row(&[
                        (&format!("#g{gg}:1"), "", "كل الصف", SOFT),
                        (&format!("#g{gg}:0"), "", "إلغاء", FLAT),
                    ]);
                    for l in lists {
                        d.check(&format!("g{gg}/l{}", l.id), &l.title, gg == g)
                    }
                }
                d.save("printer", "طباعة القوائم المختارة أو حفظ PDF");
                "مركز الطباعة"
            }
            "full" => {
                d.f.ib(309, d.y, 39, "zoom", "ZoomIn", "تكبير", p.hot);
                d.f.text(
                    63,
                    d.y,
                    232,
                    39,
                    &self.themes[l.style.top].name,
                    14,
                    800,
                    p.text,
                    0,
                );
                d.f.ib(16, d.y, 39, "open:print", "Printer", "طباعة", p.hot);
                d.y += 48;
                d.y += d.f.sheet(
                    16,
                    d.y,
                    334,
                    self.paper(l, self.u.page, self.u.tab == "edit", false),
                    self.u.zoom,
                    if self.u.tab == "edit" { "edit" } else { "full" },
                ) + 8;
                d.y = self.pager(d.f, 16, d.y, 334);
                d.f.h = d.y + 10;
                return l.title.clone();
            }
            "reset" | "purge" | "erase" => {
                let(title,msg)=match mode{"reset"=>("بدء سجل فارغ","سيُمسح محتوى نسخة Android المحلية بما فيه التلاميذ والدرجات.\n احفظ نسخة احتياطية أولًا."),"erase"=>("حذف التلميذ","سيُحذف التلميذ ودرجاته من قوائم هذا الصف."),_=>("حذف نهائي","لن تتمكن من استعادة هذه القائمة بعد حذفها نهائيًا.")};
                d.note(msg);
                d.btn("confirm", "Trash2", "تأكيد الحذف", DANGER);
                d.btn("close", "", "إلغاء", FLAT);
                title
            }
            _ => "قوائمي",
        };
        d.f.h = d.y + 7;
        title.into()
    }
}
