use super::*;
use std::io::{Cursor, Read, Write};
use zip::{write::FileOptions, ZipArchive, ZipWriter};
type Rows = Vec<(String, String)>;
fn organize(rows: Vec<Vec<String>>) -> Rows {
    let mut name = None;
    let mut code = None;
    let mut start = 0;
    for (i, row) in rows.iter().enumerate().take(8) {
        for (j, col) in row.iter().enumerate() {
            let c = col.trim().to_lowercase();
            if c.contains("اسم") || c == "name" || c == "student name" {
                name = Some(j)
            }
            if c.contains("قيد") || c.contains("تسجيل") || c == "id" || c == "code" {
                code = Some(j)
            }
        }
        if name.is_some() {
            start = i + 1;
            break;
        }
    }
    let mut out = Vec::new();
    for row in rows.into_iter().skip(start) {
        let val = |i: usize| {
            row.get(i)
                .map(|s| s.trim().trim_matches('"').trim_start_matches('\u{feff}'))
                .unwrap_or_default()
        };
        let j = name.unwrap_or_else(|| {
            usize::from(!val(1).is_empty() && val(0).chars().all(|c| c.is_numeric()))
        });
        let n = val(j);
        if n.is_empty() {
            continue;
        }
        let c = if let Some(k) = code {
            val(k)
        } else if name.is_some() {
            ""
        } else {
            val(1 - j)
        };
        out.push((n.chars().take(150).collect(), c.chars().take(50).collect()))
    }
    out
}
pub fn parse(s: &str) -> Rows {
    let lines = s
        .lines()
        .take(3002)
        .map(|line| {
            let mut fields = vec![];
            let mut text = String::new();
            let mut quote = false;
            for ch in line.chars() {
                match ch {
                    '"' => quote = !quote,
                    ',' | '،' | ';' | '\t' if !quote => fields.push(std::mem::take(&mut text)),
                    _ => text.push(ch),
                }
            }
            fields.push(text);
            fields
        })
        .collect();
    organize(lines)
}
fn xml(z: &mut ZipArchive<Cursor<Vec<u8>>>, name: &str) -> Result<String, ()> {
    let mut f = z.by_name(name).map_err(|_| ())?;
    if f.size() > 12 * 1024 * 1024 {
        return Err(());
    }
    let mut buf = String::new();
    f.read_to_string(&mut buf).map_err(|_| ())?;
    Ok(buf)
}
pub fn read(data: &str) -> Result<Rows, ()> {
    let bytes = B64.decode(data).map_err(|_| ())?;
    if !bytes.starts_with(b"PK") {
        return std::str::from_utf8(&bytes).map(parse).map_err(|_| ());
    }
    let mut archive = ZipArchive::new(Cursor::new(bytes)).map_err(|_| ())?;
    let mut strings: Vec<String> = Vec::new();
    if let Ok(raw) = xml(&mut archive, "xl/sharedStrings.xml") {
        let doc = roxmltree::Document::parse(&raw).map_err(|_| ())?;
        for n in doc.descendants().filter(|x| x.has_tag_name("si")) {
            strings.push(
                n.descendants()
                    .filter(|x| x.has_tag_name("t"))
                    .filter_map(|x| x.text())
                    .collect(),
            )
        }
    }
    let raw = xml(&mut archive, "xl/worksheets/sheet1.xml")?;
    let doc = roxmltree::Document::parse(&raw).map_err(|_| ())?;
    let mut rows = vec![];
    for r in doc
        .descendants()
        .filter(|n| n.has_tag_name("row"))
        .take(3002)
    {
        let mut row = Vec::new();
        for c in r.children().filter(|n| n.has_tag_name("c")).take(60) {
            let col = c
                .attribute("r")
                .unwrap_or("")
                .bytes()
                .take_while(u8::is_ascii_uppercase)
                .take(3)
                .fold(0usize, |a, b| a * 26 + usize::from(b - 64));
            if col > 60 {
                continue;
            }
            if col > 0 {
                row.resize(col - 1, String::new())
            }
            let val = c
                .descendants()
                .find(|n| n.has_tag_name("v") || n.has_tag_name("t"))
                .and_then(|n| n.text())
                .unwrap_or("");
            row.push(if c.attribute("t") == Some("s") {
                val.parse::<usize>()
                    .ok()
                    .and_then(|i| strings.get(i))
                    .cloned()
                    .unwrap_or_default()
            } else {
                val.into()
            })
        }
        rows.push(row)
    }
    Ok(organize(rows))
}
fn csvval(s: &str) -> String {
    format!(
        "\"{}{}\"",
        if s.starts_with(['+', '-', '@', '=']) {
            "'"
        } else {
            ""
        },
        s.replace('"', "\"\"")
    )
}
impl App {
    fn data_rows(&self, l: &List) -> Vec<Vec<String>> {
        let t = &self.t[l.layout];
        let mut rows = vec![(0..t.cols)
            .map(|j| {
                t.cells
                    .iter()
                    .enumerate()
                    .filter(|(_, c)| c.0 <= j && c.0 + c.2 > j)
                    .map(|(i, c)| l.headers.get(&format!("h{i}")).unwrap_or(&c.4).clone())
                    .filter(|s| !s.is_empty())
                    .collect::<Vec<_>>()
                    .join(" ")
            })
            .collect()];
        for (idx, p) in self.pupils(l).iter().enumerate() {
            rows.push((0..t.cols).map(|c| self.val(l, p, c, idx)).collect())
        }
        rows
    }
    pub fn word(&self, l: &List) -> Vec<u8> {
        let mut doc = String::from(
            r#"<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>"#,
        );
        let t = &self.t[l.layout];
        let theme = &self.themes[l.style.tint];
        let paragraph = |v: &str, bold: bool, size: usize| {
            format!("<w:p><w:pPr><w:bidi/><w:spacing w:before='0' w:after='0'/><w:jc w:val='center'/></w:pPr><w:r><w:rPr><w:rFonts w:ascii='Arial' w:cs='Arial'/>{}<w:sz w:val='{size}'/><w:szCs w:val='{size}'/><w:rtl/></w:rPr><w:t xml:space='preserve'>{}</w:t></w:r></w:p>",if bold{"<w:b/><w:bCs/>"}else{""},esc(v))
        };
        let (_, _, widths, _, _) = self.measures(l);
        let rows = self.data_rows(l);
        for page in 0..self.pages(l) {
            if page > 0 {
                doc += "<w:p><w:r><w:br w:type='page'/></w:r></w:p>"
            }
            doc += &paragraph(
                &format!(
                    "{}     •     {}      •     {}",
                    self.s.school, self.s.year, self.s.exam
                ),
                true,
                24,
            );
            doc += &paragraph(
                &format!(
                    "الصف {}   —   {}     •     {}",
                    GR[t.grade], l.title, self.s.round
                ),
                true,
                22,
            );
            doc += "<w:tbl><w:tblPr>";
            if !t.en {
                doc += "<w:bidiVisual/>"
            }
            doc += "<w:tblW w:w='10500' w:type='dxa'/><w:tblBorders>";
            for edge in ["top", "left", "bottom", "right", "insideH", "insideV"] {
                write!(
                    doc,
                    "<w:{edge} w:val='single' w:sz='5' w:color='{}'/>",
                    &theme.grid[1..]
                )
                .unwrap()
            }
            doc += "</w:tblBorders><w:tblLayout w:type='fixed'/></w:tblPr><w:tblGrid>";
            for w in &widths {
                write!(
                    doc,
                    "<w:gridCol w:w='{}'/>",
                    w * 10500 / widths.iter().sum::<i32>()
                )
                .unwrap()
            }
            doc += "</w:tblGrid>";
            for j in 0..=l.style.rows {
                doc += "<w:tr>";
                let r = if j == 0 { 0 } else { page * l.style.rows + j };
                for c in 0..t.cols {
                    doc += "<w:tc><w:tcPr>";
                    if j == 0 {
                        write!(doc, "<w:shd w:fill='{}'/>", &theme.head[1..]).unwrap()
                    }
                    doc += "</w:tcPr>";
                    doc += &paragraph(
                        rows.get(r).map(|v| v[c].as_str()).unwrap_or(""),
                        j == 0 || l.style.bold,
                        if j == 0 { 16 } else { 18 },
                    );
                    doc += "</w:tc>"
                }
                doc += "</w:tr>";
            }
            doc += "</w:tbl>";
            doc += &paragraph(
                &format!(
                    "معلم المادة   {}                     مدير المدرسة   {}",
                    l.teacher, self.s.principal
                ),
                true,
                20,
            )
        }
        doc+="<w:sectPr><w:pgSz w:w='11906' w:h='16838'/><w:pgMar w:top='650' w:left='650' w:bottom='650' w:right='650'/></w:sectPr></w:body></w:document>";
        let mut writer = ZipWriter::new(Cursor::new(Vec::new()));
        for (path, content) in [
            (
                "[Content_Types].xml",
                r#"<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/><Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>"#,
            ),
            (
                "_rels/.rels",
                r#"<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/></Relationships>"#,
            ),
            ("word/document.xml", doc.as_str()),
        ] {
            writer.start_file(path, FileOptions::default()).unwrap();
            writer.write_all(content.as_bytes()).unwrap()
        }
        writer.finish().unwrap().into_inner()
    }
    pub fn export(&self, e: &Event, op: &str, arg: &str, out: &mut Output) {
        let l = self.s.current();
        let title = format!("{} - {}", l.title, GR[self.g()]);
        match op {
            "backup" => {
                out.task = "download".into();
                out.filename = "قوائمي-Rust.json".into();
                out.data = B64.encode(serde_json::to_vec(&self.s).unwrap())
            }
            "do" => {
                out.filename = format!("{title}.{arg}");
                out.task = "download".into();
                out.data = match arg {
                    "docx" => B64.encode(self.word(l)),
                    "csv" => B64.encode(format!(
                        "\u{feff}{}",
                        self.data_rows(l)
                            .iter()
                            .map(|r| r.iter().map(|v| csvval(v)).collect::<Vec<_>>().join(","))
                            .collect::<Vec<_>>()
                            .join("\r\n")
                    )),
                    _ => {
                        out.task = "png".into();
                        out.pages.push(self.paper(l, self.u.page, false, false));
                        String::new()
                    }
                }
            }
            "printmap" => {
                out.task = if self.s.seating.landscape {
                    "land"
                } else {
                    "print"
                }
                .into();
                for (i, p) in self.sectors().iter().enumerate() {
                    if arg == "all" || self.u.sector == i {
                        out.pages.push(self.map_paper(p, false))
                    }
                }
            }
            _ => {
                let copies = e.n("copies", 1, 25);
                let mut selected = self
                    .s
                    .lists
                    .iter()
                    .filter(|x| {
                        x.accessible()
                            && if op == "print" {
                                x.id == l.id
                            } else {
                                e.has(&format!("l{}", x.id))
                            }
                    })
                    .collect::<Vec<_>>();
                match e.n("order", 0, 2) {
                    1 => selected.sort_by_key(|l| &l.title),
                    2 => selected.sort_by_key(|l| std::cmp::Reverse(self.grade(l))),
                    _ => {}
                }
                if selected.is_empty() {
                    out.toast = "حدّد قائمة واحدة على الأقل".into();
                    out.task = "notice".into();
                    return;
                }
                let total = selected.iter().map(|l| self.pages(l)).sum::<usize>() * copies;
                if total > 400 {
                    out.toast = "قسّم الطباعة إلى دفعات لا تزيد على ٤٠٠ ورقة".into();
                    out.task = "notice".into();
                    return;
                }
                out.task = "print".into();
                for list in selected {
                    for _ in 0..copies {
                        for page in 0..self.pages(list) {
                            out.pages.push(self.paper(list, page, false, e.has("ink")))
                        }
                    }
                }
            }
        }
    }
}

pub fn native_roster(data: &str) -> Option<[Rows; 6]> {
    let doc: serde_json::Value = serde_json::from_str(data).ok()?;
    let root = doc
        .get("nativeDraft")
        .or_else(|| doc.get("approvedStudio"))
        .unwrap_or(&doc);
    let people = root
        .get("pupils")
        .or_else(|| root.get("roster"))?
        .as_array()?;
    if people.len() != 6 {
        return None;
    }
    let mut result: [Rows; 6] = Default::default();
    for (g, group) in people.iter().enumerate() {
        let fallback;
        let list = if group.is_null() {
            let lists = root.get("lists")?.as_array()?;
            fallback = lists
                .iter()
                .filter(|x| x["grade"] == GR[g] && x["detached"] != true)
                .filter_map(|x| x["students"].as_array())
                .max_by_key(|v| v.len());
            if let Some(v) = fallback {
                v
            } else {
                continue;
            }
        } else {
            group.as_array()?
        };
        if list.len() > 3000 {
            return None;
        }
        for pupil in list {
            let name = pupil
                .get("name")
                .or_else(|| pupil.get("n"))
                .and_then(|n| n.as_str())
                .unwrap_or("")
                .trim();
            if name.is_empty() {
                continue;
            }
            let code = pupil
                .get("code")
                .or_else(|| pupil.get("no"))
                .map(|v| {
                    v.as_str()
                        .map(str::to_owned)
                        .or_else(|| v.as_u64().map(|n| n.to_string()))
                        .unwrap_or_default()
                })
                .unwrap_or_default();
            result[g].push((name.to_string(), code));
        }
    }
    if result.iter().all(Vec::is_empty) {
        None
    } else {
        Some(result)
    }
}
