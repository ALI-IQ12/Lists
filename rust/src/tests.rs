use super::*;
fn submit(a: &mut App, key: &str, f: &[(&str, &str)]) -> Output {
    a.dispatch(Event {
        a: key.into(),
        f: f.iter()
            .map(|(k, v)| (k.to_string(), v.to_string()))
            .collect(),
        data: String::new(),
    })
}
fn fire(a: &mut App, key: &str) -> Output {
    submit(a, key, &[])
}
fn has(f: &Frame, t: &str) -> bool {
    serde_json::to_string(f).unwrap().contains(t)
}
#[test]
fn home() {
    let mut app = App::default();
    let o = fire(&mut app, "init");
    for t in [
        "قوائمي",
        "أحمد علي سالم",
        "الرياضيات",
        "الصف الخامس",
        "النخيل الابتدائية",
        "إضافة قائمة",
        "خارطة الجلوس",
        "تحرير",
        "طباعة",
        "مشاركة",
    ] {
        assert!(has(&o.screen, t), "{t}")
    }
    for (_, _, label) in views::TABS {
        assert!(has(&o.dock, label));
    }
    assert!(app.s.valid(&app.t));
}
#[test]
fn all_lists_and_designs() {
    let mut a = App::default();
    assert_eq!(a.t.len(), 51);
    assert_eq!(a.themes.len(), 45);
    for i in 0..51 {
        a.s.active = i;
        let l = a.s.current();
        let sheet = a.paper(l, 0, false, false);
        assert!(has(&sheet, &a.s.students[a.g()][0].name));
        assert!(has(&sheet, &l.title));
        for op in sheet.ops {
            assert!(op[3].as_i64().unwrap() > 0, "{i} {op}");
            assert!(op[4].as_i64().unwrap() > 0, "{i} {op}")
        }
    }
    for i in 0..45 {
        fire(&mut a, &format!("theme:{i}"));
        assert!(a.s.valid(&a.t))
    }
}
#[test]
fn bold_defaults_to_on_and_prints_until_disabled() {
    let mut a = App::default();
    assert!(a.s.lists.iter().all(|l| l.style.bold));
    assert!(a.default_face("177_3").bold);
    let checked = |out: &Output| {
        out.dialog.ops.iter().find(|op| op[5] == "bold").unwrap()[7]
            .as_bool()
            .unwrap()
    };
    assert!(checked(&fire(&mut a, "open:style")));
    let print_weight = |out: &Output| {
        out.pages[0]
            .ops
            .iter()
            .find(|op| op[5] == "أحمد علي سالم")
            .unwrap()[7]
            .as_i64()
            .unwrap()
    };
    assert_eq!(
        print_weight(&submit(
            &mut a,
            "printer",
            &[("l36", "on"), ("copies", "1")]
        )),
        700
    );
    submit(&mut a, "style", &[("font", "14"), ("rows", "25")]);
    assert!(!a.s.current().style.bold);
    assert!(!checked(&fire(&mut a, "open:style")));
    assert_eq!(
        print_weight(&submit(
            &mut a,
            "printer",
            &[("l36", "on"), ("copies", "1")]
        )),
        400
    );
    submit(
        &mut a,
        "style",
        &[("font", "14"), ("rows", "25"), ("bold", "on")],
    );
    assert!(a.s.current().style.bold);
}
#[test]
fn existing_bold_preference_survives_restore_and_legacy_styles_use_bold() {
    let mut v = serde_json::to_value(Style::default()).unwrap();
    v.as_object_mut().unwrap().remove("bold");
    assert!(serde_json::from_value::<Style>(v.clone()).unwrap().bold);
    v["bold"] = json!(false);
    assert!(!serde_json::from_value::<Style>(v).unwrap().bold);
}
#[test]
fn print_copies() {
    let mut a = App::default();
    let o = submit(
        &mut a,
        "printer",
        &[("l33", "on"), ("l36", "on"), ("l41", "on"), ("copies", "2")],
    );
    assert_eq!(o.pages.len(), 6);
    for title in ["التربية الإسلامية", "الرياضيات", "النتائج العامة"]
    {
        assert_eq!(o.pages.iter().filter(|p| has(p, title)).count(), 2);
    }
    for p in o.pages {
        assert!(has(&p, "أحمد علي سالم"))
    }
}
#[test]
fn dialogs() {
    let mut a = App::default();
    for k in [
        "settings", "exam", "identity", "teachers", "print", "printer", "new", "search", "bulk",
        "full", "grid", "style", "share", "rooms", "reset",
    ] {
        let o = fire(&mut a, &format!("open:{k}"));
        assert!(!o.dialog.ops.is_empty(), "{k}");
        fire(&mut a, "close");
    }
    for (k, _, _) in views::TABS {
        let o = fire(&mut a, &format!("tab:{k}"));
        assert!(o.screen.h > 390)
    }
}
#[test]
fn pdf_pages() {
    let mut a = App::default();
    a.s.current_mut().style.rows = 10;
    let o = submit(&mut a, "print", &[("copies", "2")]);
    assert_eq!(o.pages.len(), 6);
    for student in &a.s.students[4] {
        assert_eq!(o.pages.iter().filter(|p| has(p, &student.name)).count(), 2)
    }
}

#[test]
fn sectors_are_unique_and_swaps_persist() {
    let mut a = App::default();
    fire(&mut a, "tab:seats");
    submit(&mut a, "capacity", &[("n", "8"), ("start", "1")]);
    fire(&mut a, "room:9999");
    submit(
        &mut a,
        "roomSave",
        &[("no", "2"), ("max", "5"), ("p177", "on"), ("p179", "on")],
    );
    let pg = a.sectors();
    assert_eq!(pg.len(), 4);
    assert_eq!(pg[1].ids, [177, 179]);
    assert_eq!(
        pg.iter().flat_map(|p| p.ids.clone()).collect::<Set<_>>(),
        a.s.seating.ids
    );
    fire(&mut a, "sector:1");
    let s = fire(&mut a, "swap:0_1").save;
    let mut other = App::default();
    other.dispatch(Event {
        a: "init".into(),
        data: s,
        ..Default::default()
    });
    assert_eq!(other.sectors()[1].ids, [179, 177]);
}
#[test]
fn registration_grades_after_sort() {
    let mut a = App::default();
    submit(&mut a, "grid", &[("177_3", "99")]);
    fire(&mut a, "sort");
    let p = a.s.lookup(177).unwrap().1;
    assert_eq!(a.val(a.s.current(), p, 3, 0), "99");
    fire(&mut a, "list:33");
    assert!(a.s.current().cells.is_empty());
    fire(&mut a, "list:36");
    fire(&mut a, "lock");
    submit(&mut a, "grid", &[("177_3", "0")]);
    assert_eq!(a.s.current().cells["177_3"], "99");
}
#[test]
fn trash_restore_purge() {
    let mut a = App::default();
    fire(&mut a, "trash:36");
    assert_ne!(a.s.active, 36);
    fire(&mut a, "restore:36");
    assert!(!a.s.lists[36].trash);
    fire(&mut a, "trash:36");
    fire(&mut a, "purge:36");
    fire(&mut a, "confirm");
    assert_eq!(a.s.lists.len(), 50);
    assert!(a.s.valid(&a.t));
}
#[test]
fn invalid_state_keeps_current_data() {
    let mut a = App::default();
    let mut s = a.s.clone();
    s.current_mut().style.rows = 0;
    let r = a.dispatch(Event {
        a: "restorefile".into(),
        data: serde_json::to_string(&s).unwrap(),
        ..Default::default()
    });
    assert!(!r.toast.is_empty());
    assert!(a.s.valid(&a.t));
}
#[test]
fn legacy_names_and_codes() {
    let m=files::native_roster(r#"{"version":19,"nativeDraft":{"pupils":[[],[],[],[],[{"name":"علي كريم","code":"005"}],[]]}}"#).unwrap();
    assert_eq!(m[4][0].1, "005");
    let m =
        files::native_roster(r#"{"version":18,"roster":[[],[],[],[{"n":"يوسف","no":51}],[],[]]}"#)
            .unwrap();
    assert_eq!(m[3][0].1, "51");
}
#[test]
fn sorted_csv_input_handles_arabic() {
    let data = files::parse("رقم القيد,اسم التلميذ\n001,ليلى محمد\n002,عمر سعيد");
    assert_eq!(data.len(), 2);
    assert_eq!(data[1], ("عمر سعيد".into(), "002".into()));
}

#[test]
fn all_buttons_have_commands_and_renderable_icons() {
    fn walk(frame: &Frame, commands: &mut Set<String>) {
        let next = |name: &str| {
            if name.is_empty() {
                return;
            }
            assert!(
                std::path::Path::new(&format!("assets/i{name}.png")).exists(),
                "missing {name}"
            );
        };
        for op in &frame.ops {
            match op[0].as_str().unwrap() {
                "a" => {
                    commands.insert(op[5].as_str().unwrap().into());
                }
                "b" => next(op[9].as_str().unwrap()),
                "i" => {
                    let img = op[5].as_str().unwrap();
                    assert!(
                        std::path::Path::new(&format!("assets/{img}.png")).exists(),
                        "missing {img}"
                    );
                }
                "d" => {
                    for choice in op[7].as_array().unwrap() {
                        next(choice[2].as_str().unwrap());
                        if op[5] == "" {
                            commands.insert(choice[0].as_str().unwrap().into());
                        }
                    }
                }
                "t" | "stat" | "r" | "hero" | "v" | "c" | "e" | "grid" | "p" => (),
                _ => panic!("{}", op[0]),
            }
        }
    }
    let mut actions = Set::new();
    let mut a = App::default();
    for tab in ["home", "lists", "edit", "people", "themes", "seats"] {
        let v = fire(&mut a, &format!("tab:{tab}"));
        walk(&v.screen, &mut actions);
        walk(&v.dock, &mut actions);
    }
    for q in [
        "open:settings",
        "open:exam",
        "open:identity",
        "open:teachers",
        "open:search",
        "open:new",
        "open:style",
        "open:printer",
        "open:share",
        "open:full",
        "open:bulk",
        "open:grid",
        "pupil:0",
        "pick:0",
        "open:rooms",
        "room:9999",
        "open:selectsector",
        "open:mapfull",
        "manage:36",
        "cell:177_3",
        "open:reset",
    ] {
        walk(&fire(&mut a, q).dialog, &mut actions);
        fire(&mut a, "close");
    }
    for key in [
        "tab:home",
        "tab:people",
        "tab:themes",
        "tab:edit",
        "tab:lists",
        "tab:seats",
        "!style",
        "!cell",
        "!print",
        "!picks",
        "!capacity",
        "!grid",
        "!printer",
        "!roomSave",
        "!teachers",
        "!exam",
        "!new",
        "!pupil",
        "!bulk",
        "do:docx",
        "do:png",
        "do:csv",
        "backup",
        "file:restore",
        "file:roster",
        "file:xlsx",
    ] {
        assert!(actions.contains(key), "missing {key}")
    }
    println!("{} accessible actions", actions.len());
}
#[test]
fn mixed_seating_when_unbalanced_and_single_column() {
    let mut a = App::default();
    a.s.seating.ids = (177..184).chain(std::iter::once(201)).collect();
    fire(&mut a, "cols:1");
    let groups = a.sectors();
    assert_eq!(groups[0].ids, vec![177, 201, 178, 179, 180, 181, 182, 183]);
    let map = a.map_paper(&groups[0], true);
    let hits = map.ops.iter().filter(|o| o[0] == "a").collect::<Vec<_>>();
    assert!(hits.windows(2).all(|w| w[0][2].as_i64() < w[1][2].as_i64()));
    fire(&mut a, "cols:2");
    fire(&mut a, "pair:1");
    let map = a.map_paper(&a.sectors()[0], true);
    let hits = map.ops.iter().filter(|o| o[0] == "a").collect::<Vec<_>>();
    assert_eq!(hits[0][2], hits[1][2]);
    assert!(hits[0][1].as_i64() > hits[1][1].as_i64());
    assert!(hits[4][2].as_i64() > hits[6][2].as_i64());
    fire(&mut a, "gaps");
    assert!(a.sectors()[0].ids.contains(&0));
}
#[test]
fn grades_when_switching_sheets() {
    let mut a = App::default();
    a.s.current_mut().style.rows = 5;
    fire(&mut a, "open:grid");
    submit(&mut a, "grid:next", &[("177_3", "95")]);
    assert_eq!(a.u.page, 1);
    assert_eq!(a.u.modal, "grid");
    submit(&mut a, "grid:prev", &[("182_3", "64")]);
    assert_eq!(a.u.page, 0);
    assert_eq!(a.s.current().cells["177_3"], "95");
    assert_eq!(a.s.current().cells["182_3"], "64");
}
#[test]
fn text_edit_brush_resize_and_undo() {
    let mut a = App::default();
    fire(&mut a, "tab:edit");
    fire(&mut a, "cell:177_3");
    submit(
        &mut a,
        "cell",
        &[
            ("val", "90"),
            ("ink", "#045505"),
            ("bg", "#abcdef"),
            ("bold", "on"),
            ("size", "14"),
        ],
    );
    fire(&mut a, "mode:brush");
    fire(&mut a, "cell:177_3");
    fire(&mut a, "cell:178_3");
    assert!(a.s.current().formats["178_3"].bold);
    assert!(!a.s.current().cells.contains_key("178_3"));
    fire(&mut a, "mode:size");
    let old = a.measures(a.s.current()).2;
    submit(&mut a, "resize:x_2", &[("dx", "-14")]);
    let new = a.measures(a.s.current()).2;
    assert_eq!(old[1] + old[2], new[1] + new[2]);
    assert_ne!(old, new);
    fire(&mut a, "undo");
    assert_eq!(a.measures(a.s.current()).2, old);
    fire(&mut a, "redo");
    assert_eq!(a.measures(a.s.current()).2, new)
}
#[test]
fn word_and_csv_and_backup() {
    let mut a = App::default();
    let name = a.s.students[4][0].name.clone();
    assert!(
        String::from_utf8(B64.decode(fire(&mut a, "do:csv").data).unwrap())
            .unwrap()
            .contains(&name)
    );
    let doc = B64.decode(fire(&mut a, "do:docx").data).unwrap();
    let mut z = zip::ZipArchive::new(std::io::Cursor::new(doc)).unwrap();
    let mut xml = String::new();
    std::io::Read::read_to_string(&mut z.by_name("word/document.xml").unwrap(), &mut xml).unwrap();
    assert!(roxmltree::Document::parse(&xml).is_ok() && xml.contains(&name));
    let saved = B64.decode(fire(&mut a, "backup").data).unwrap();
    fire(&mut a, "open:reset");
    fire(&mut a, "confirm");
    assert!(a.s.students[4].is_empty());
    a.dispatch(Event {
        a: "restorefile".into(),
        data: String::from_utf8(saved).unwrap(),
        ..Default::default()
    });
    assert_eq!(a.s.students[4][0].name, name);
}
