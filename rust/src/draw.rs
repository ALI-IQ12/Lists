use super::*;
pub const BRAND: &str = "#143940";
pub const PEACH: &str = "#ffb078";
pub const WHITE: &str = "#ffffff";
pub const COLORS: [(&str, &str); 6] = [
    ("#a54919", "#ffecd9"),
    ("#077660", "#e0f5ee"),
    ("#395baf", "#e4ebff"),
    ("#7348a8", "#f2eaff"),
    ("#ae365d", "#fce5f0"),
    ("#057688", "#dff6f7"),
];
#[derive(Copy, Clone, Default)]
pub struct Palette {
    pub bg: &'static str,
    pub paper: &'static str,
    pub line: &'static str,
    pub text: &'static str,
    pub sub: &'static str,
    pub hot: &'static str,
    pub mint: &'static str,
    pub well: &'static str,
}
impl Palette {
    pub fn from(dark: bool) -> Self {
        if dark {
            Self {
                bg: "#0e2228",
                paper: "#192f37",
                line: "#315057",
                text: "#f1faf7",
                sub: "#aac4c0",
                hot: "#71e2c1",
                mint: "#204843",
                well: "#233e44",
            }
        } else {
            Self {
                bg: "#f1f6f5",
                paper: WHITE,
                line: "#dae5e2",
                text: "#17343a",
                sub: "#587477",
                hot: "#087766",
                mint: "#e0f3ed",
                well: "#f1f6f5",
            }
        }
    }
}
pub type Opt = (String, String, String);
pub const FLAT: i32 = 0;
pub const PRIMARY: i32 = 1;
pub const SOLID: i32 = 2;
pub const SOFT: i32 = 3;
pub const ACTIVE: i32 = 4;
pub const DANGER: i32 = 5;
pub const CLEAR: i32 = 6;
pub fn on(x: bool) -> i32 {
    if x {
        SOLID
    } else {
        FLAT
    }
}
#[derive(Serialize, Default)]
pub struct Frame {
    pub w: i32,
    pub h: i32,
    pub ops: Vec<Value>,
    #[serde(skip)]
    pub p: Palette,
}
impl Frame {
    pub fn new(w: i32, dark: bool) -> Self {
        Self {
            w,
            h: 0,
            p: Palette::from(dark),
            ops: vec![],
        }
    }
    pub fn rect(&mut self, x: i32, y: i32, w: i32, h: i32, r: i32, bg: &str, edge: &str) {
        self.ops.push(json!(["r", x, y, w, h, r, bg, edge]))
    }
    pub fn panel(&mut self, x: i32, y: i32, w: i32, h: i32) {
        self.rect(x, y, w, h, 21, self.p.paper, self.p.line)
    }
    pub fn text(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        s: &str,
        size: i32,
        weight: i32,
        color: &str,
        align: i32,
    ) {
        if !s.is_empty() {
            self.ops
                .push(json!(["t", x, y, w, h, s, size, weight, color, align]))
        }
    }
    pub fn img(&mut self, x: i32, y: i32, w: i32, h: i32, name: &str, color: &str) {
        self.ops.push(json!(["i", x, y, w, h, name, color]))
    }
    pub fn ic(&mut self, x: i32, y: i32, size: i32, name: &str, ink: &str) {
        if !name.is_empty() {
            self.img(x, y, size, size, &format!("i{name}"), ink)
        }
    }
    pub fn hit(&mut self, x: i32, y: i32, w: i32, h: i32, action: &str, title: &str) {
        if !action.is_empty() {
            self.ops.push(json!(["a", x, y, w, h, action, title]))
        }
    }
    pub fn ib(&mut self, x: i32, y: i32, sz: i32, a: &str, ico: &str, label: &str, ink: &str) {
        let n = sz.min(40) / 2 + 1;
        self.ic(x + (sz - n) / 2, y + (sz - n) / 2, n, ico, ink);
        self.hit(x, y, sz, sz, a, label)
    }
    pub fn btn(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        a: &str,
        ico: &str,
        label: &str,
        kind: i32,
    ) {
        let p = self.p;
        let (bg, edge, ink) = match kind {
            PRIMARY => (PEACH, "", BRAND),
            SOLID => (BRAND, "", WHITE),
            SOFT => (p.well, "", p.hot),
            ACTIVE => (p.mint, p.hot, p.hot),
            DANGER => ("#ffefee", "#f5d0cd", "#b53330"),
            CLEAR => ("", "", p.hot),
            _ => (p.paper, p.line, p.text),
        };
        if !bg.is_empty() {
            self.rect(x, y, w, h, if h < 40 { 10 } else { 14 }, bg, edge)
        }
        self.ops.push(json!([
            "b",
            x,
            y,
            w,
            h,
            label,
            if h < 40 || w < 96 { 12 } else { 13 },
            800,
            ink,
            ico
        ]));
        self.hit(x, y, w, h, a, label)
    }
    pub fn row(&mut self, x: i32, y: i32, w: i32, opts: &[(&str, &str, &str, i32)]) {
        let n = opts.len() as i32;
        let bw = (w + 8) / n - 8;
        for (j, (a, ico, t, k)) in opts.iter().enumerate() {
            self.btn(x + w - bw - j as i32 * (bw + 8), y, bw, 44, a, ico, t, *k)
        }
    }
    pub fn title(&mut self, x: i32, y: i32, w: i32, t: &str) {
        self.text(x, y, w, 35, t, 17, 800, self.p.text, 1)
    }
    pub fn field(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        k: &str,
        v: &str,
        hint: &str,
        input: &str,
    ) {
        let p = self.p;
        self.rect(x, y, w, h, 12, p.paper, p.line);
        self.ops
            .push(json!(["e", x, y, w, h, k, v, hint, input, p.text, p.sub]))
    }
    pub fn tick(&mut self, x: i32, y: i32, w: i32, key: &str, label: &str, selected: bool) {
        self.ops.push(json!([
            "c",
            x,
            y,
            w,
            43,
            key,
            label,
            selected,
            self.p.text,
            self.p.hot
        ]))
    }
    pub fn drop(&mut self, x: i32, y: i32, w: i32, h: i32, k: &str, current: &str, opts: Vec<Opt>) {
        self.rect(x, y, w, h, 14, self.p.paper, self.p.line);
        self.ops.push(json!([
            "d",
            x,
            y,
            w,
            h,
            k,
            current,
            opts,
            self.p.text,
            self.p.hot,
            self.p.paper,
            self.p.mint
        ]))
    }
    pub fn sheet(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        frame: Frame,
        zoom: usize,
        gesture: &str,
    ) -> i32 {
        let h = (w * frame.h + frame.w / 2) / frame.w;
        self.ops
            .push(json!(["v", x, y, w, h, frame, zoom, gesture]));
        h
    }
    pub fn stamp(
        &mut self,
        x: i32,
        y: i32,
        w: i32,
        h: i32,
        text: &str,
        size: i32,
        bold: bool,
        ink: &str,
        align: usize,
        vertical: bool,
    ) {
        if !text.is_empty() {
            self.ops.push(json!([
                "p",
                x,
                y,
                w,
                h,
                text,
                size,
                if bold { 700 } else { 400 },
                ink,
                align,
                vertical
            ]))
        }
    }
}
