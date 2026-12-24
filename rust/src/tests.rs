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
fn bold_is_opt_in() {
    let mut a = App::default();
    assert!(a.s.lists.iter().all(|l| !l.style.bold));
    let out = fire(&mut a, "open:style");
    assert_eq!(
        out.dialog.ops.iter().find(|op| op[5] == "bold").unwrap()[7],
        false
    );
    assert!(!a.default_face("177_3").bold);
    submit(
        &mut a,
        "style",
        &[("font", "14"), ("rows", "25"), ("bold", "on")],
    );
    assert!(a.s.current().style.bold);
    submit(&mut a, "style", &[("font", "14"), ("rows", "25")]);
    assert!(!a.s.current().style.bold)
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
