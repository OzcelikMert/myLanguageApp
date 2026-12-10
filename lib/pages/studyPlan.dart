import 'package:material_ui/material_ui.dart';
import 'package:mylanguageapp/components/elements/button.dart';
import 'package:mylanguageapp/components/pages/studyPlan/studyTypeButton.dart';
import 'package:mylanguageapp/config/db/tables/words.dart';
import 'package:mylanguageapp/constants/page.const.dart';
import 'package:mylanguageapp/constants/studyType.const.dart';
import 'package:mylanguageapp/constants/theme.const.dart';
import 'package:mylanguageapp/constants/wordType.const.dart';
import 'package:mylanguageapp/lib/dialog.lib.dart';
import 'package:mylanguageapp/lib/provider.lib.dart';
import 'package:mylanguageapp/lib/route.lib.dart';
import 'package:mylanguageapp/models/components/elements/dialog/options.model.dart';
import 'package:mylanguageapp/models/providers/language.provider.model.dart';
import 'package:mylanguageapp/models/providers/page.provider.model.dart';
import 'package:mylanguageapp/models/services/language.model.dart';
import 'package:mylanguageapp/models/services/word.model.dart';
import 'package:mylanguageapp/myLib/variable/array.dart';
import 'package:mylanguageapp/services/language.service.dart';
import 'package:mylanguageapp/services/word.service.dart';

class PageStudyPlan extends StatefulWidget {
  final BuildContext context;
  final int wordType;

  PageStudyPlan({super.key, required this.context})
      : wordType = _routeInt(context, DBTableWords.columnType);

  static int _routeInt(BuildContext context, String key) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Map) {
      return WordTypeConst.word;
    }

    return int.tryParse(arguments[key]?.toString() ?? '') ?? WordTypeConst.word;
  }

  @override
  State<StatefulWidget> createState() => _PageStudyPlanState();
}

class _PageStudyPlanState extends State<PageStudyPlan> {
  late List<WordGetCountReportResultModel> _stateWordCountReports = [];
  late int _stateWordType = WordTypeConst.word;
  late List<WordGetCountReportResultModel> _stateWordCountReportsForToday = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _pageInit();
    });
  }

  Future<void> _pageInit() async {
    final pageProviderModel = ProviderLib.get<PageProviderModel>(context);

    setState(() {
      _stateWordType =
          widget.wordType != 0 ? widget.wordType : WordTypeConst.word;
    });

    await setWordCountReports();
    await setPageTitle();

    pageProviderModel.setIsLoading(false);
  }

  Future<void> setPageTitle() async {
    final pageProviderModel = ProviderLib.get<PageProviderModel>(context);
    pageProviderModel
        .setTitle("Study Plan (${WordTypeConst.getTypeName(_stateWordType)})");
  }

  Future<void> setWordCountReports() async {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    var wordCountReports = await WordService.getCountReport(
        WordGetCountReportParamModel(
            wordLanguageId: languageProviderModel.selectedLanguage.languageId,
            wordType: _stateWordType));

    var wordCountReportsForToday = await WordService.getCountReport(
        WordGetCountReportParamModel(
            wordLanguageId: languageProviderModel.selectedLanguage.languageId,
            wordType: _stateWordType,
            wordUpdatedAt:
                DateTime.now().toUtc().toIso8601String().split('T').first));

    setState(() {
      _stateWordCountReports = wordCountReports;
      _stateWordCountReportsForToday = wordCountReportsForToday;
    });
  }

  void onClickStudy(int type) async {
    var reports = MyLibArray.findMulti(
        array: _stateWordCountReports,
        key: DBTableWords.columnStudyType,
        value: type);
    var unstudiedReports = MyLibArray.findMulti(
        array: reports, key: DBTableWords.columnIsStudy, value: 0);

    int totalWordCount = reports.isNotEmpty
        ? reports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    int unstudiedWordCount = unstudiedReports.isNotEmpty
        ? unstudiedReports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;

    if (totalWordCount == 0) {
      DialogLib.show(
          context,
          ComponentDialogOptions(
              content:
                  "There are no words. Please firstly you must add a word.",
              icon: ComponentDialogIcon.error));
    } else {
      DialogLib.show(
          context,
          ComponentDialogOptions(
              title: "Are you sure?",
              content:
                  "You have selected '${StudyTypeConst.getTypeName(type)}'. ${unstudiedWordCount == 0 ? "If you continue your all words in '${StudyTypeConst.getTypeName(type)}' will set is 'unstudied'." : ""} Are you sure you want to continue?",
              showCancelButton: true,
              icon: ComponentDialogIcon.confirm,
              onPressed: (bool isConfirm) async {
                if (isConfirm) {
                  await DialogLib.show(
                      context,
                      ComponentDialogOptions(
                          content: "Loading...",
                          icon: ComponentDialogIcon.loading));

                  final languageProviderModel =
                      ProviderLib.get<LanguageProviderModel>(context);

                  bool changeRoute = true;

                  if (unstudiedWordCount == 0) {
                    var wordUpdate = await WordService.update(
                        WordUpdateParamModel(
                            whereWordLanguageId: languageProviderModel
                                .selectedLanguage.languageId,
                            whereWordStudyType: type,
                            whereWordType: _stateWordType,
                            wordIsStudy: 0));
                    if (wordUpdate < 1) {
                      changeRoute = false;
                    }
                  }

                  var date = DateTime.now().toUtc().toString();
                  var languageUpdate = await LanguageService.update(
                      LanguageUpdateParamModel(
                        whereLanguageId:
                            languageProviderModel.selectedLanguage.languageId,
                        languageDailyWordUpdatedAt:
                            _stateWordType == WordTypeConst.word &&
                                    type == StudyTypeConst.daily
                                ? date
                                : null,
                        languageWeeklyWordUpdatedAt:
                            _stateWordType == WordTypeConst.word &&
                                    type == StudyTypeConst.weekly
                                ? date
                                : null,
                        languageMonthlyWordUpdatedAt:
                            _stateWordType == WordTypeConst.word &&
                                    type == StudyTypeConst.monthly
                                ? date
                                : null,
                        languageDailySentenceUpdatedAt:
                            _stateWordType == WordTypeConst.sentence &&
                                    type == StudyTypeConst.daily
                                ? date
                                : null,
                        languageWeeklySentenceUpdatedAt:
                            _stateWordType == WordTypeConst.sentence &&
                                    type == StudyTypeConst.weekly
                                ? date
                                : null,
                        languageMonthlySentenceUpdatedAt:
                            _stateWordType == WordTypeConst.sentence &&
                                    type == StudyTypeConst.monthly
                                ? date
                                : null,
                      ),
                      context);

                  if (languageUpdate < 1) {
                    changeRoute = false;
                  }

                  if (changeRoute) {
                    await RouteLib.change(
                        context: context,
                        target: PageConst.routeNames.study,
                        arguments: {
                          DBTableWords.columnStudyType: type,
                          DBTableWords.columnType: _stateWordType
                        });
                  } else {
                    DialogLib.show(
                        context,
                        ComponentDialogOptions(
                            content: "It couldn't continue!",
                            icon: ComponentDialogIcon.error));
                  }
                  return false;
                }
                return null;
              }));
    }
  }

  void onClickRestart(int type, bool dailyAim) async {
    DialogLib.show(
        context,
        ComponentDialogOptions(
            title: "Are you sure? ${dailyAim == true ? "(Today's Aim)" : ""}",
            content:
                "You have selected '${StudyTypeConst.getTypeName(type)}'. Are you sure you want to restart your progress?",
            showCancelButton: true,
            icon: ComponentDialogIcon.confirm,
            onPressed: (bool isConfirm) async {
              if (isConfirm) {
                await DialogLib.show(
                    context,
                    ComponentDialogOptions(
                        content: "Loading...",
                        icon: ComponentDialogIcon.loading));

                final languageProviderModel =
                    ProviderLib.get<LanguageProviderModel>(context);

                var wordUpdate = await WordService.update(WordUpdateParamModel(
                  whereWordLanguageId:
                      languageProviderModel.selectedLanguage.languageId,
                  whereWordStudyType: type,
                  whereWordType: _stateWordType,
                  whereWordUpdatedAt: dailyAim == true
                      ? DateTime.now()
                          .toUtc()
                          .toIso8601String()
                          .split('T')
                          .first
                      : null,
                  wordIsStudy: 0,
                ));

                if (wordUpdate > 0) {
                  await setWordCountReports();
                  DialogLib.show(
                      context,
                      ComponentDialogOptions(
                          content: "Restart is successful!",
                          icon: ComponentDialogIcon.success));
                } else {
                  DialogLib.show(
                      context,
                      ComponentDialogOptions(
                          content: "It couldn't update!",
                          icon: ComponentDialogIcon.error));
                }
                return false;
              }
              return null;
            }));
  }

  Future<void> onClickChangeWordType(int type) async {
    if (type == _stateWordType) return;

    await DialogLib.show(
        context,
        ComponentDialogOptions(
            content: "Loading...", icon: ComponentDialogIcon.loading));

    setState(() {
      _stateWordType = type;
    });

    await setWordCountReports();
    await setPageTitle();

    DialogLib.hide(context);
  }

  Widget componentDaily() {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context, listen: true);
    var lastStudyDate = _stateWordType == WordTypeConst.word
        ? languageProviderModel.selectedLanguage.languageDailyWordUpdatedAt
        : languageProviderModel.selectedLanguage.languageDailySentenceUpdatedAt;
    var reports = MyLibArray.findMulti(
        array: _stateWordCountReports,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.daily);
    var studiedReports = MyLibArray.findMulti(
        array: reports, key: DBTableWords.columnIsStudy, value: 1);

    int totalWords = reports.isNotEmpty
        ? reports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    int studiedWords = studiedReports.isNotEmpty
        ? studiedReports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;

    var reportsForToday = MyLibArray.findMulti(
        array: _stateWordCountReportsForToday,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.daily);
    var studiedReportsForToday = MyLibArray.findMulti(
        array: reportsForToday, key: DBTableWords.columnIsStudy, value: 1);
    int todayAimMax = totalWords;
    int studiedTodayAim = studiedReportsForToday.isNotEmpty
        ? studiedReportsForToday.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;

    return ComponentStudyTypeButton(
      bgColor: ThemeConst.colors.success,
      title: StudyTypeConst.getTypeName(StudyTypeConst.daily),
      onStartPressed: () => onClickStudy(StudyTypeConst.daily),
      onRestartPressed: () => onClickRestart(StudyTypeConst.daily, false),
      onRestartTodayPressed: () => onClickRestart(StudyTypeConst.daily, true),
      lastStudyDate: DateTime.parse(lastStudyDate.toString()),
      totalWords: totalWords,
      studiedWords: studiedWords,
      todayAimMax: todayAimMax,
      studiedTodayAim: studiedTodayAim,
    );
  }

  Widget componentWeekly() {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context, listen: true);
    var lastStudyDate = _stateWordType == WordTypeConst.word
        ? languageProviderModel.selectedLanguage.languageWeeklyWordUpdatedAt
        : languageProviderModel
            .selectedLanguage.languageWeeklySentenceUpdatedAt;
    var reports = MyLibArray.findMulti(
        array: _stateWordCountReports,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.weekly);
    var studiedReports = MyLibArray.findMulti(
        array: reports, key: DBTableWords.columnIsStudy, value: 1);
    int totalWords = reports.isNotEmpty
        ? reports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    int studiedWords = studiedReports.isNotEmpty
        ? studiedReports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    var reportsForToday = MyLibArray.findMulti(
        array: _stateWordCountReportsForToday,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.weekly);
    var studiedReportsForToday = MyLibArray.findMulti(
        array: reportsForToday, key: DBTableWords.columnIsStudy, value: 1);
    int todayAimMax = (totalWords / 7).round();
    int todayAimMaxLimit = totalWords - studiedWords;
    todayAimMax = todayAimMaxLimit >= todayAimMax ? todayAimMax : todayAimMaxLimit;
    int studiedTodayAim = studiedReportsForToday.isNotEmpty
        ? studiedReportsForToday.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;

    return ComponentStudyTypeButton(
      bgColor: ThemeConst.colors.danger,
      title: StudyTypeConst.getTypeName(StudyTypeConst.weekly),
      onStartPressed: () => onClickStudy(StudyTypeConst.weekly),
      onRestartPressed: () => onClickRestart(StudyTypeConst.weekly, false),
      onRestartTodayPressed: () => onClickRestart(StudyTypeConst.weekly, true),
      lastStudyDate: DateTime.parse(lastStudyDate.toString()),
      totalWords: totalWords,
      studiedWords: studiedWords,
      todayAimMax: todayAimMax,
      studiedTodayAim: studiedTodayAim,
    );
  }

  Widget componentMonthly() {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context, listen: true);
    var lastStudyDate = _stateWordType == WordTypeConst.word
        ? languageProviderModel.selectedLanguage.languageMonthlyWordUpdatedAt
        : languageProviderModel
            .selectedLanguage.languageMonthlySentenceUpdatedAt;
    var reports = MyLibArray.findMulti(
        array: _stateWordCountReports,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.monthly);
    var studiedReports = MyLibArray.findMulti(
        array: reports, key: DBTableWords.columnIsStudy, value: 1);
    int totalWords = reports.isNotEmpty
        ? reports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    int studiedWords = studiedReports.isNotEmpty
        ? studiedReports.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;
    var reportsForToday = MyLibArray.findMulti(
        array: _stateWordCountReportsForToday,
        key: DBTableWords.columnStudyType,
        value: StudyTypeConst.monthly);
    var studiedReportsForToday = MyLibArray.findMulti(
        array: reportsForToday, key: DBTableWords.columnIsStudy, value: 1);
    int todayAimMax = (totalWords / 30).round();
    int todayAimMaxLimit = totalWords - studiedWords;
    todayAimMax = todayAimMaxLimit >= todayAimMax ? todayAimMax : todayAimMaxLimit;
    int studiedTodayAim = studiedReportsForToday.isNotEmpty
        ? studiedReportsForToday.map((e) => e.wordCount).reduce((a, b) => a + b)
        : 0;

    return ComponentStudyTypeButton(
        bgColor: ThemeConst.colors.info,
        title: StudyTypeConst.getTypeName(StudyTypeConst.monthly),
        onStartPressed: () => onClickStudy(StudyTypeConst.monthly),
        onRestartPressed: () => onClickRestart(StudyTypeConst.monthly, false),
        onRestartTodayPressed: () =>
            onClickRestart(StudyTypeConst.monthly, true),
        lastStudyDate: DateTime.parse(lastStudyDate.toString()),
        totalWords: totalWords,
        studiedWords: studiedWords,
        todayAimMax: todayAimMax,
        studiedTodayAim: studiedTodayAim);
  }

  @override
  Widget build(BuildContext context) {
    final pageProviderModel =
        ProviderLib.get<PageProviderModel>(context, listen: true);

    return pageProviderModel.isLoading
        ? Container()
        : Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                        child: ComponentButton(
                      text: WordTypeConst.getTypeName(WordTypeConst.word),
                      onPressed: () =>
                          onClickChangeWordType(WordTypeConst.word),
                      bgColor: _stateWordType == WordTypeConst.word
                          ? ThemeConst.colors.success
                          : null,
                    )),
                    Padding(padding: EdgeInsets.all(ThemeConst.paddings.md)),
                    Expanded(
                        child: ComponentButton(
                      text: WordTypeConst.getTypeName(WordTypeConst.sentence),
                      onPressed: () =>
                          onClickChangeWordType(WordTypeConst.sentence),
                      bgColor: _stateWordType == WordTypeConst.sentence
                          ? ThemeConst.colors.success
                          : null,
                    )),
                  ],
                ),
                Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
                componentDaily(),
                Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
                componentWeekly(),
                Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
                componentMonthly(),
              ],
            ),
          );
  }
}
