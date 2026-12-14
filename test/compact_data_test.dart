import 'dart:convert';
import 'dart:io';

import 'package:exam_lists/compact_data.dart';
import 'package:exam_lists/model.dart';
import 'package:exam_lists/studio_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final templates = (jsonDecode(File('assets/templates.json').readAsStringSync()) as List)
      .cast<StudioJson>().map(Template.new).toList();

  StudioJson fresh() => makeApprovedStudioDraft(
      templates:templates,values:defaults(),edits:{},rosters:{},hasSavedDraft:false);

  test('The first compact launch imports all real templates without sample names',(){
    final draft=fresh();
    final original=jsonEncode(draft);
    final source=compactSource(draft);
    final lists=(source['lists'] as List).cast<StudioJson>();
    expect(lists,hasLength(51));
    expect(lists.every((l)=>(l['roster'] as List).isEmpty),isTrue);
    expect(lists.firstWhere((l)=>l['sourceId']==source['selected'])['title'],'الرياضيات');
    expect(jsonEncode(draft),original);
    for (final list in lists) {
      final template=templates.singleWhere((t)=> t.grade==grades[list['g']] && t.subject==list['title']);
      expect(list['heads'],hasLength(template.cells.length));
      expect(list['h'],template.h);
    }
  });

  test('Existing marks, continuation rows, print settings and teacher data follow their list',(){
    final draft=fresh();
    migrateStudioPrintSettings(draft);
    draft['gradeAdvisors']={'الخامس':'مرشد'};
    draft['gradeTeachers']={'الخامس':{'subjects':{'الرياضيات':'مدرّس'}}};
    draft['printMargins']={'top':10,'right':7,'bottom':5,'left':1};
    final items=(draft['lists'] as List).cast<StudioJson>();
    final list=StudioList(items.singleWhere((x)=>x['id']==draft['selected']));
    list.data.addAll({'pages':2,'printCopies':3,'paperStyle':'style-19',
      'director':'المديرية','principal':'المدير','school':'المدرسة'});
    list.setCell(0,2,'تلميذ');
    list.setCell(0,1,'٢٩');
    list.setCell(0,3,'٩٨');
    list.setCell(list.rowsPerSheet,3,'٨٧');
    final deleted=items.removeLast();
    draft['trash']=[{'list':deleted}];
    final input=jsonEncode(draft);
    final source=compactSource(draft);
    final migrated=(source['lists'] as List).cast<StudioJson>();
    final math=migrated.singleWhere((l)=>l['sourceId']==list.id);
    expect(source['advisors'][4],'مرشد');
    expect(source['margins'],[10,7,5,1]);
    expect(math['teacher'],'مدرّس');
    expect(math['theme'],18);
    expect(math['copies'],3);
    expect(math['meta']['director'],'المدير');
    expect(math['meta']['area'],'المديرية');
    expect(math['roster'][0],{'n':'تلميذ','no':'٢٩'});
    expect(math['values']['0']['3'],'٩٨');
    expect(math['values']['${list.rowsPerSheet}']['3'],'٨٧');
    expect(migrated.last['status'],'trash');
    expect(jsonEncode(draft),input);
  });
}
