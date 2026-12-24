use super::*;
#[derive(Default, Serialize, Deserialize, Clone)]
pub struct Room {
    pub no: usize,
    pub ids: Vec<usize>,
}
#[derive(Serialize, Deserialize, Clone)]
pub struct Plan {
    pub ids: Set<usize>,
    pub rooms: Vec<Room>,
    pub capacity: usize,
    pub start: usize,
    pub columns: usize,
    pub pair: bool,
    pub landscape: bool,
    pub mix: bool,
    pub gaps: bool,
    pub swaps: Vec<(usize, usize, usize)>,
}
impl Default for Plan {
    fn default() -> Self {
        Self {
            ids: Set::new(),
            rooms: vec![],
            capacity: 20,
            start: 1,
            columns: 3,
            pair: false,
            landscape: false,
            mix: true,
            gaps: false,
            swaps: vec![],
        }
    }
}
impl Plan {
    pub fn valid(&self) -> bool {
        (1..=4).contains(&self.columns)
            && (1..=80).contains(&self.capacity)
            && (1..=9999).contains(&self.start)
            && self.rooms.len() < 1000
            && self
                .rooms
                .iter()
                .all(|r| (1..=9999).contains(&r.no) && r.ids.len() <= 80)
    }
    pub fn remove(&mut self, id: usize) {
        self.ids.remove(&id);
        for r in &mut self.rooms {
            r.ids.retain(|i| *i != id)
        }
        self.rooms.retain(|r| !r.ids.is_empty());
        self.swaps.clear()
    }
}
pub struct Page {
    rows: usize,
    pub no: usize,
    pub ids: Vec<usize>,
}
fn interleave(mut by_grade: [Vec<usize>; 6], gaps: bool) -> Vec<usize> {
    for v in &mut by_grade {
        v.reverse()
    }
    let mut last = 6;
    let mut order = vec![];
    loop {
        let next = (0..6)
            .filter(|i| *i != last && !by_grade[*i].is_empty())
            .max_by_key(|i| (by_grade[*i].len(), 6 - i));
        if let Some(i) = next {
            order.push(by_grade[i].pop().unwrap());
            last = i
        } else if last < 6 && !by_grade[last].is_empty() {
            if gaps {
                order.push(0)
            }
            last = 6
        } else {
            break;
        }
    }
    order
}
impl App {
    pub fn sectors(&self) -> Vec<Page> {
        let plan = &self.s.seating;
        let mut used = Set::new();
        let mut nums = Set::new();
        let mut pages = vec![];
        let mut add = |seq: Vec<usize>, no| {
            let mut ids: [Vec<usize>; 6] = Default::default();
            for id in seq {
                if plan.ids.contains(&id) && !used.contains(&id) {
                    if let Some((g, _)) = self.s.lookup(id) {
                        ids[g].push(id);
                        used.insert(id);
                    }
                }
            }
            if ids.iter().any(|v| !v.is_empty()) && nums.insert(no) {
                pages.push(Page {
                    rows: 0,
                    no,
                    ids: if plan.mix {
                        interleave(ids, plan.gaps)
                    } else {
                        ids.concat()
                    },
                })
            }
        };
        for room in &plan.rooms {
            add(room.ids.clone(), room.no)
        }
        let mut rest: [Vec<usize>; 6] = std::array::from_fn(|g| {
            self.s.students[g]
                .iter()
                .map(|p| p.id)
                .filter(|i| plan.ids.contains(i) && !used.contains(i))
                .collect()
        });
        let mut no = plan.start;
        let mut group = |q: Vec<usize>| {
            for part in q.chunks(plan.capacity) {
                while nums.contains(&no) {
                    no += 1
                }
                let ids = if plan.mix && plan.gaps {
                    let mut v: [Vec<usize>; 6] = Default::default();
                    for i in part {
                        if let Some((g, _)) = self.s.lookup(*i) {
                            v[g].push(*i)
                        }
                    }
                    interleave(v, true)
                } else {
                    part.to_vec()
                };
                pages.push(Page { rows: 0, no, ids });
                no += 1;
            }
        };
        if plan.mix {
            group(interleave(rest, false))
        } else {
            for r in &mut rest {
                group(std::mem::take(r))
            }
        }
        pages.sort_by_key(|p| p.no);
        let seats = if plan.pair { 2 } else { 1 };
        let rows = pages
            .iter()
            .map(|p| p.ids.len().div_ceil(plan.columns * seats))
            .max()
            .unwrap_or(1);
        for p in &mut pages {
            p.rows = rows
        }

        for &(room, a, b) in &plan.swaps {
            if let Some(p) = pages.iter_mut().find(|p| p.no == room) {
                if a < p.ids.len() && b < p.ids.len() {
                    p.ids.swap(a, b)
                }
            }
        }
        pages
    }
}

impl App {
    pub fn map_paper(&self, page: &Page, edit: bool) -> Frame {
        let s = &self.s.seating;
        let cols = s.columns;
        let per = if s.pair { 2 } else { 1 };
        let count = page.ids.len().div_ceil(per);
        let mut f = Frame::new(1000, false);
        f.h = if s.landscape { 707 } else { 1414 };
        f.rect(0, 0, 1000, f.h, 0, WHITE, "");
        f.stamp(665, 29, 305, 45, &self.s.school, 18, true, BRAND, 0, false);
        f.rect(359, 22, 282, 62, 18, BRAND, "");
        f.stamp(
            366,
            22,
            268,
            62,
            &format!("قطاع رقم {}", ar(page.no)),
            30,
            true,
            WHITE,
            0,
            false,
        );
        f.stamp(
            35,
            29,
            294,
            45,
            &format!(
                "{} تلميذًا",
                ar(page.ids.iter().filter(|id| **id != 0).count())
            ),
            18,
            true,
            BRAND,
            0,
            false,
        );
        f.rect(300, 99, 400, 30, 7, PEACH, "");
        f.rect(300, 98, 400, 27, 6, "#e6f2ef", "");
        f.stamp(300, 98, 400, 27, "السبورة", 15, true, BRAND, 0, false);
        let colw = (960 / cols as i32) - 15;
        let stride = ((f.h - 212) / page.rows.max(1) as i32).min(164);
        let gap = (stride / 9).clamp(1, 13);
        let h = stride - gap;
        let mut index = 0;
        for col in 0..cols {
            let x = 974 - (colw + 15) * (col + 1) as i32 + 15;
            for d in 0..count / cols + usize::from(col < count % cols) {
                let row = if col % 2 == 0 {
                    d
                } else {
                    count.div_ceil(cols) - 1 - d
                };
                let y = 145 + row as i32 * stride;
                f.rect(x, y, colw, h, 11, WHITE, "#afc8c6");
                let pad = (h / 12).clamp(0, 4);
                let w = (colw - pad * (1 + per as i32)) / per as i32;
                for k in 0..per {
                    let xx = x + colw - (w + pad) * (1 + k as i32);
                    if let Some(&id) = page.ids.get(index) {
                        if let Some((g, p)) = self.s.lookup(id) {
                            let (c, bg) = COLORS[g];
                            let font = (w / 9).min(h / 4).clamp(3, 24);
                            f.rect(xx, y + pad, w, h - 2 * pad, 8, bg, "");
                            let badge = (font * 2).min(h - 2 * pad);
                            let cx = xx + w - badge - pad;
                            f.rect(cx, y + (h - badge) / 2, badge, badge, 6, c, "");
                            f.stamp(
                                cx,
                                y,
                                badge,
                                h,
                                &ar(index + 1),
                                font * 9 / 10,
                                true,
                                WHITE,
                                0,
                                false,
                            );
                            f.stamp(
                                xx + pad,
                                y + h / 2 - font * 3 / 2,
                                w - badge - 3 * pad,
                                font * 17 / 10,
                                &p.name,
                                font,
                                true,
                                BRAND,
                                0,
                                false,
                            );
                            f.stamp(
                                xx + pad,
                                y + h / 2,
                                w - badge - 3 * pad,
                                font * 14 / 10,
                                &format!("الصف {}", GR[g]),
                                font * 9 / 10,
                                true,
                                c,
                                0,
                                false,
                            )
                        } else {
                            f.rect(xx, y + pad, w, h - 2 * pad, 8, "#f1f6f5", "");
                            f.stamp(xx, y, w, h, "شاغر", 15, true, BRAND, 0, false)
                        }
                        if edit {
                            f.hit(xx, y, w, h, &format!("seat:{index}"), "تبديل مقعد")
                        }
                        index += 1;
                    } else if s.gaps {
                        f.stamp(xx, y, w, h, "شاغر", 15, true, BRAND, 0, false)
                    }
                }
            }
        }
        f.stamp(
            40,
            f.h - 49,
            450,
            38,
            &format!("مدير المدرسة    {}", self.s.principal),
            17,
            true,
            BRAND,
            2,
            false,
        );
        f
    }
    pub fn sector_strip(&self, f: &mut Frame, x: i32, y: i32, w: i32, full: bool) -> i32 {
        let pages = self.sectors();
        let page = self.u.sector.min(pages.len().saturating_sub(1));
        if let Some(p) = pages.get(page) {
            let hot = f.p.hot;
            f.ib(
                x + w - 32,
                y + 4,
                32,
                "sector:prev",
                "ChevronRight",
                "السابق",
                hot,
            );
            f.btn(
                x + if full { 35 } else { 70 },
                y,
                if full { w - 114 } else { w - 149 },
                42,
                "open:selectsector",
                "ChevronDown",
                &format!(
                    "قطاع {} · الورقة {} من {}",
                    ar(p.no),
                    ar(page + 1),
                    ar(pages.len())
                ),
                SOFT,
            );
            f.ib(
                x + w - 71,
                y + 4,
                32,
                "sector:next",
                "ChevronLeft",
                "التالي",
                hot,
            );
            f.ib(x, y + 4, 32, "zoom", "ZoomIn", "تكبير", hot);
            if !full {
                f.ib(
                    x + 34,
                    y + 4,
                    32,
                    "open:mapfull",
                    "Expand",
                    "ملء الشاشة",
                    hot,
                )
            }
            let y = y + 55;
            let h = f.sheet(x, y, w, self.map_paper(p, true), self.u.zoom, "sector");
            y + h + 8
        } else {
            f.text(
                x,
                y,
                w,
                66,
                "اختر تلاميذ أحد الصفوف لتظهر خارطة الجلوس هنا.",
                13,
                600,
                f.p.sub,
                0,
            );
            y + 69
        }
    }
    pub fn seating_view(&self, f: &mut Frame) {
        let a = &self.s.seating;
        let p = f.p;
        f.panel(14, 79, 362, 743);
        f.title(64, 94, 295, "خارطة الجلوس");
        f.ib(29, 94, 34, "tab:home", "X", "الرئيسية", p.hot);
        let mut y = 137;
        f.text(30, y, 330, 28, "طريقة التوزيع", 14, 800, p.text, 1);
        y += 35;
        f.row(
            30,
            y,
            330,
            &[
                ("mix:0", "", "كل صف لوحده", on(!a.mix)),
                ("mix:1", "", "دمج الصفوف", on(a.mix)),
            ],
        );
        y += 55;
        f.text(
            30,
            y,
            330,
            28,
            &format!("اختيار التلاميذ · {}", ar(a.ids.len())),
            14,
            800,
            p.text,
            1,
        );
        y += 34;
        for g in 0..6 {
            let n = self.s.students[g]
                .iter()
                .filter(|x| a.ids.contains(&x.id))
                .count();
            let (c, bg) = COLORS[g];
            let x = 256 - 113 * (g % 3) as i32;
            let yy = y + 52 * (g / 3) as i32;
            f.rect(
                x,
                yy,
                104,
                43,
                14,
                if n == 0 { p.paper } else { bg },
                if n == 0 { p.line } else { c },
            );
            f.ic(
                x + 80,
                yy + 13,
                16,
                if n == 0 { "CirclePlus" } else { "CircleCheck" },
                c,
            );
            let label = format!("{} · {}", GR[g], ar(n));
            f.text(
                x + 3,
                yy,
                76,
                43,
                &label,
                12,
                800,
                if n == 0 { p.text } else { c },
                0,
            );
            f.hit(x, yy, 104, 43, &format!("pick:{g}"), &label)
        }
        y += 105;
        f.text(30, y, 330, 25, "عدد الأعمدة", 14, 800, p.text, 1);
        y += 34;
        f.row(
            30,
            y,
            330,
            &[
                ("cols:1", "", "عمود", on(a.columns == 1)),
                ("cols:2", "", "عمودان", on(a.columns == 2)),
                ("cols:3", "", "٣ أعمدة", on(a.columns == 3)),
                ("cols:4", "", "٤ أعمدة", on(a.columns == 4)),
            ],
        );
        y += 55;
        f.text(30, y, 330, 25, "في كل رحلة", 14, 800, p.text, 1);
        y += 34;
        f.row(
            30,
            y,
            330,
            &[
                ("pair:0", "", "تلميذ واحد", on(!a.pair)),
                ("pair:1", "", "تلميذان", on(a.pair)),
            ],
        );
        y += 55;
        f.text(30, y, 330, 25, "اتجاه الورقة", 14, 800, p.text, 1);
        y += 34;
        f.row(
            30,
            y,
            330,
            &[
                ("orient:0", "RectangleVertical", "عمودي", on(!a.landscape)),
                ("orient:1", "RectangleHorizontal", "أفقي", on(a.landscape)),
            ],
        );
        y += 55;
        f.btn(
            30,
            y,
            330,
            43,
            "gaps",
            if a.gaps { "SquareCheckBig" } else { "Square" },
            "السماح بمقاعد شاغرة",
            on(a.gaps),
        );
        y += 46;
        f.text(
            30,
            y,
            330,
            32,
            if a.gaps {
                "عند الحاجة إلى الفصل بين تلاميذ الصف الواحد."
            } else {
                "يتناوب تلاميذ الصفوف المختلفة ثم يجلس الباقون بالتتابع."
            },
            12,
            600,
            p.sub,
            1,
        );
        y += 36;
        for (x, key, label, n) in [
            (199, "n", "التلاميذ في كل قاعة", a.capacity),
            (30, "start", "أول قطاع تلقائي", a.start),
        ] {
            f.text(x, y, 161, 24, label, 13, 700, p.text, 1);
            f.field(x, y + 27, 161, 44, key, &n.to_string(), label, "num")
        }
        y += 83;
        f.btn(30, y, 330, 43, "!capacity", "Check", "تطبيق السعة", PRIMARY);
        y += 54;
        f.btn(
            30,
            y,
            330,
            43,
            "open:rooms",
            "ListChecks",
            "تخصيص طلاب القطاعات",
            SOLID,
        );
        y += 59;
        f.ops[0].as_array_mut().unwrap()[4] = json!(y - 79);
        y += 14;
        let idx = f.ops.len();
        f.panel(14, y, 362, 10);
        let start = y;
        y = self.sector_strip(f, 30, y + 16, 330, false);
        if !a.ids.is_empty() {
            f.text(
                30,
                y,
                330,
                31,
                "اضغط مطولًا على البطاقة واسحبها إلى بطاقة أخرى لتبادل المقعدين.",
                12,
                600,
                p.sub,
                1,
            );
            y += 39;
            f.row(
                30,
                y,
                330,
                &[
                    ("printmap:one", "Printer", "هذا القطاع", PRIMARY),
                    ("printmap:all", "Files", "كل القطاعات", SOLID),
                ],
            );
            y += 53
        }
        f.ops[idx][4] = json!(y + 10 - start);
        f.h = y + 107
    }
}
