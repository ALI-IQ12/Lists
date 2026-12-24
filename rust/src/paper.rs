use super::*;
fn weights(v: &[i32], total: i32) -> Vec<i32> {
    let sum: i32 = v.iter().sum();
    let mut start = 0;
    std::iter::once(0)
        .chain(v.iter().map(|n| {
            start += n;
            start * total / sum
        }))
        .collect()
}
impl App {
    pub fn measures(&self, l: &List) -> (Vec<i32>, Vec<i32>, Vec<i32>, Vec<i32>, usize) {
        let t = &self.t[l.layout];
        let margin = 30 + 3 * l.style.margin as i32;
        let width = 794 - 2 * margin;
        let vert = t.cells.iter().any(|c| c.5 != 0);
        let mut hs = vec![24; t.h];
        if vert {
            hs[t.h - 1] = if t.en { 132 } else { 85 };
        }
        let header = hs.iter().sum::<i32>();
        let h = weights(&hs, header)
            .into_iter()
            .map(|n| n + 190)
            .collect::<Vec<_>>();
        let mut widths = if l.style.widths.len() == t.cols {
            l.style.widths.clone()
        } else if t.cols == 6 && t.name == 2 {
            vec![52, 110, 350, 75, 190, 223]
        } else {
            let mut ws = vec![if t.cols > 9 { 43 } else { 100 }; t.cols];
            ws[0] = 32;
            if t.name > 1 {
                ws[1] = 58
            }
            ws[t.name] = if t.cols > 9 { 180 } else { 227 };
            ws
        };
        let mut heights = if l.style.heights.len() == l.style.rows {
            l.style.heights.clone()
        } else {
            vec![30; l.style.rows]
        };
        let x = weights(&widths, width)
            .into_iter()
            .map(|n| if t.en { margin + n } else { 794 - margin - n })
            .collect::<Vec<_>>();
        let height = (797 - header).min(50 * l.style.rows as i32);
        let y = weights(&heights, height)
            .into_iter()
            .map(|n| 190 + header + n)
            .collect::<Vec<_>>();
        widths = x.windows(2).map(|w| (w[1] - w[0]).abs().max(1)).collect();
        heights = y.windows(2).map(|w| w[1] - w[0]).collect();
        (x, y, widths, heights, h.len())
    }
    pub fn val(&self, l: &List, p: &Pupil, col: usize, idx: usize) -> String {
        let t = &self.t[l.layout];
        if col == 0 {
            (idx + 1).to_string()
        } else if col == t.name {
            if t.en && !p.english.is_empty() {
                p.english.clone()
            } else {
                p.name.clone()
            }
        } else if col < t.name {
            p.code.clone()
        } else {
            l.cells
                .get(&format!("{}_{}", p.id, col))
                .cloned()
                .unwrap_or_default()
        }
    }
}

impl App {
    pub fn paper(&self, l: &List, page: usize, edit: bool, ink_saver: bool) -> Frame {
        let mut f = Frame::new(794, false);
        f.h = 1123;
        f.rect(0, 0, 794, 1123, 0, WHITE, "");
        let a = &l.style;
        let t = &self.t[l.layout];
        let theme = &self.themes[a.tint];
        let g = t.grade;
        let ink = if ink_saver { "#152027" } else { &theme.ink };
        let accent = if ink_saver { ink } else { &theme.accent };
        let grid = if ink_saver { "#889194" } else { &theme.grid };
        if !ink_saver {
            f.img(0, 0, 794, 102, &format!("t{}", a.top), "");
            let h = if a.bottom < 30 { 104 } else { 70 };
            f.img(0, 1123 - h, 794, h, &format!("b{}", a.bottom), "")
        }
        f.stamp(
            230,
            10,
            334,
            25,
            "بسم الله الرحمن الرحيم",
            15,
            true,
            if ink_saver {
                ink
            } else {
                &self.themes[a.top].bism
            },
            0,
            false,
        );
        let edit = edit && !l.locked;
        let pos = |key: &str| a.offsets.get(key).copied().unwrap_or_default();
        let hot = |f: &mut Frame, k: &str, x: i32, y: i32, w: i32, h: i32| {
            if edit && self.u.mode == "move" {
                f.rect(x, y, w, h, 8, "#1600ac94", "#249e86");
                f.hit(x, y, w, h, &format!("move:{k}"), "تحريك")
            }
        };
        let (dx, dy) = pos("logo");
        f.rect(365 + dx, 43 + dy, 64, 64, 32, WHITE, "");
        f.img(
            370 + dx,
            48 + dy,
            54,
            54,
            if self.s.images.contains_key("logo") {
                "@logo"
            } else {
                "logo"
            },
            "",
        );
        hot(&mut f, "logo", 363 + dx, 40 + dy, 68, 68);
        let heading = if a.title.is_empty() {
            format!("قائمة امتحان {}", self.s.exam)
        } else {
            a.title.clone()
        };
        let mut line =
            |key: &str, cx: i32, cy: i32, width: i32, text: &str, sz: i32, bold: bool, fg: &str| {
                let (x, y) = pos(key);
                f.stamp(
                    cx - width / 2 + x,
                    cy - 17 + y,
                    width,
                    24,
                    text,
                    sz,
                    bold,
                    fg,
                    0,
                    false,
                )
            };
        line("school", 668, 117, 212, "وزارة التربية", 14, true, ink);
        line(
            "school",
            668,
            144,
            212,
            &format!("تربية {}", self.s.district),
            14,
            false,
            ink,
        );
        line("school", 668, 173, 218, &self.s.school, 16, true, accent);
        line("title", 397, 126, 285, &heading, 16, true, ink);
        line(
            "title",
            397,
            151,
            264,
            &format!("العام الدراسي {}", self.s.year),
            14,
            true,
            ink,
        );
        line("title", 397, 175, 245, &self.s.round, 14, true, ink);
        line(
            "info",
            139,
            107,
            226,
            &format!("الصف {} الابتدائي {}", GR[g], l.section),
            14,
            true,
            ink,
        );
        line("info", 139, 133, 235, &l.title, 16, true, accent);
        line("info", 139, 160, 190, &self.s.date, 13, false, ink);
        for (k, x, w) in [("school", 551, 226), ("title", 254, 285), ("info", 20, 230)] {
            let (dx, dy) = pos(k);
            hot(&mut f, k, x + dx, 100 + dy, w, 82)
        }
        let (xs, ys, _, _, _) = self.measures(l);
        let mut hy = (0..=t.h).map(|r| 190 + 24 * r as i32).collect::<Vec<_>>();
        hy[t.h] = ys[0];
        let vertical = t.cells.iter().any(|c| c.5 == 1);
        let cells = edit && !matches!(self.u.mode.as_str(), "move" | "size");
        for (i, (c, r, cw, rh, label, rot)) in t.cells.iter().enumerate() {
            let key = format!("h{i}");
            let face = l.formats.get(&key);
            let title = l.headers.get(&key).unwrap_or(label);
            let x = xs[*c].min(xs[c + cw]);
            let w = (xs[*c] - xs[c + cw]).abs();
            let y = hy[*r];
            let h = hy[r + rh] - y;
            let bg = if ink_saver {
                WHITE
            } else {
                face.map_or(theme.head.as_str(), |v| &v.background)
            };
            let fg = if ink_saver {
                ink
            } else {
                face.map_or(theme.hink.as_str(), |v| &v.ink)
            };
            f.rect(x, y, w, h, 0, bg, grid);
            f.stamp(
                x + 2,
                y,
                w - 4,
                h,
                title,
                face.map_or(if vertical { 11 } else { 12 }, |v| v.size as i32),
                face.is_none_or(|v| v.bold),
                fg,
                face.map_or(0, |v| v.align),
                *rot == 1,
            );
            if cells {
                f.hit(x, y, w, h, &format!("cell:{key}"), title)
            }
        }
        let people = self.pupils(l);
        for row in 0..a.rows {
            let n = page * a.rows + row;
            let p = people.get(n);
            let y = ys[row];
            let h = ys[row + 1] - y;
            let mut col = 0;
            while col < t.cols {
                let key = format!("{}_{}", p.map_or(0, |p| p.id), col);
                let span = l.merges.get(&key).copied().unwrap_or(1).min(t.cols - col);
                let x = xs[col].min(xs[col + span]);
                let w = (xs[col] - xs[col + span]).abs();
                let face = l.formats.get(&key);
                let bg = if ink_saver {
                    WHITE
                } else if edit && key == self.u.selection {
                    "#ffca98"
                } else {
                    face.map_or(if row % 2 == 0 { WHITE } else { "#f3f6f7" }, |v| {
                        &v.background
                    })
                };
                let fg = if ink_saver {
                    ink
                } else {
                    face.map_or(ink, |v| &v.ink)
                };
                f.rect(x, y, w, h, if theme.dot { -1 } else { 0 }, bg, grid);
                if let Some(p) = p {
                    let val = self.val(l, p, col, n);
                    f.stamp(
                        x + 2,
                        y,
                        w - 4,
                        h,
                        &val,
                        (face.map_or(a.font, |v| v.size) as i32).min((h - 2).max(6)),
                        face.map_or(a.bold, |v| v.bold),
                        fg,
                        face.map_or(0, |v| v.align),
                        false,
                    );
                    if cells && col > 0 {
                        f.hit(
                            x,
                            y,
                            w,
                            h,
                            &format!("cell:{key}"),
                            if val.is_empty() {
                                "تعديل الخلية"
                            } else {
                                &val
                            },
                        )
                    }
                }
                col += span;
            }
        }
        if a.sign {
            let general = t.title.contains("العامة");
            let teacher = if l.teacher.is_empty() || general {
                &self.s.mentors[g]
            } else {
                &l.teacher
            };
            for (k, x, s) in [
                (
                    "teacher",
                    645,
                    format!(
                        "{}  {}",
                        if general {
                            "مرشد الصف"
                        } else {
                            "معلم المادة"
                        },
                        teacher
                    ),
                ),
                (
                    "manager",
                    153,
                    format!("مدير المدرسة  {}", self.s.principal),
                ),
                ("stamp", 397, String::new()),
            ] {
                let (dx, dy) = pos(k);
                let x = x + dx;
                f.stamp(x - 128, 994 + dy, 256, 25, &s, 14, true, ink, 0, false);
                if self.s.images.contains_key(k) {
                    f.img(
                        x - 53,
                        1014 + dy,
                        106,
                        if k == "stamp" { 70 } else { 46 },
                        &format!("@{k}"),
                        "",
                    )
                }
                hot(&mut f, k, x - 103, 995 + dy, 206, 64)
            }
        }
        if a.stats {
            f.stamp(
                290,
                990,
                213,
                25,
                &format!(
                    "{} تلميذًا  •  الورقة {} من {}",
                    ar(people.len()),
                    ar(page + 1),
                    ar(self.pages(l))
                ),
                12,
                true,
                ink,
                0,
                false,
            )
        }
        if edit && self.u.mode == "size" {
            for (j, x) in xs.iter().enumerate().skip(1).take(t.cols - 1) {
                f.rect(*x - 3, 190, 6, ys[a.rows] - 190, 2, "#a009ac8a", "");
                f.hit(
                    *x - 8,
                    190,
                    16,
                    ys[a.rows] - 190,
                    &format!("resize:x_{j}"),
                    "عرض العمود",
                )
            }
            for (j, y) in ys.iter().enumerate().skip(1).take(a.rows - 1) {
                f.rect(30, *y - 3, 734, 6, 2, "#a009ac8a", "");
                f.hit(30, *y - 7, 734, 14, &format!("resize:y_{j}"), "ارتفاع الصف")
            }
        }
        f
    }
}
