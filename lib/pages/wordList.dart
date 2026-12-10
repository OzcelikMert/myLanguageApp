import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:mylanguageapp/components/elements/dataTable/index.dart';
import 'package:mylanguageapp/components/elements/iconButton.dart';
import 'package:mylanguageapp/config/db/tables/words.dart';
import 'package:mylanguageapp/constants/page.const.dart';
import 'package:mylanguageapp/constants/studyType.const.dart';
import 'package:mylanguageapp/constants/theme.const.dart';
import 'package:mylanguageapp/constants/wordType.const.dart';
import 'package:mylanguageapp/lib/dialog.lib.dart';
import 'package:mylanguageapp/lib/provider.lib.dart';
import 'package:mylanguageapp/lib/route.lib.dart';
import 'package:mylanguageapp/lib/voices.lib.dart';
import 'package:mylanguageapp/models/components/elements/dataTable/dataCell.model.dart';
import 'package:mylanguageapp/models/components/elements/dataTable/dataColumn.model.dart';
import 'package:mylanguageapp/models/components/elements/dialog/options.model.dart';
import 'package:mylanguageapp/models/providers/language.provider.model.dart';
import 'package:mylanguageapp/models/providers/page.provider.model.dart';
import 'package:mylanguageapp/models/services/word.model.dart';
import 'package:mylanguageapp/myLib/variable/array.dart';
import 'package:mylanguageapp/services/word.service.dart';
import 'package:permission_handler/permission_handler.dart';

import '../components/elements/button.dart';

class PageWordList extends StatefulWidget {
  final int studyType;
  final int wordType;
  final BuildContext context;

  PageWordList({super.key, required this.context})
      : studyType = _routeInt(context, DBTableWords.columnStudyType),
        wordType = _routeInt(context, DBTableWords.columnType);

  static int _routeInt(BuildContext context, String key) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! Map) {
      return 0;
    }

    return int.tryParse(arguments[key]?.toString() ?? '') ?? 0;
  }

  @override
  State<StatefulWidget> createState() => _PageWordListState();
}

class _PageWordListState extends State<PageWordList> {
  late List<WordGetResultModel> _stateWords = [];
  late int _stateStudyState = 1;
  late bool _stateIsThereStudyType = false;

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
      _stateIsThereStudyType = widget.studyType > 0;
    });

    await setPageTitle();

    await VoicesLib.setVoiceSaved(context);

    await getWords();

    pageProviderModel.setIsLoading(false);
  }

  Future<void> setPageTitle() async {
    final pageProviderModel = ProviderLib.get<PageProviderModel>(context);
    if (_stateIsThereStudyType) {
      pageProviderModel.setTitle(
          "List of Words (${_stateStudyState == 0 ? "Unstudied" : "Studied"})");
    } else {
      pageProviderModel.setTitle("List of Words");
    }
  }

  Future<void> getWords() async {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    List<WordGetResultModel> words = [];

    if (_stateIsThereStudyType) {
      words = await WordService.get(WordGetParamModel(
          wordLanguageId: languageProviderModel.selectedLanguage.languageId,
          wordStudyType: widget.studyType,
          wordType: widget.wordType));
    } else {
      words = await WordService.get(WordGetParamModel(
          wordLanguageId: languageProviderModel.selectedLanguage.languageId));
    }

    setState(() {
      _stateWords = MyLibArray.sort(
          array: words,
          key: DBTableWords.columnCreatedAt,
          sortType: SortType.desc);
    });
  }

  void onClickTTS(String text) async {
    if (await Permission.speech.request() != PermissionStatus.granted) {
      return;
    }
    await (await VoicesLib.flutterTts).speak(text);
  }

  void onClickEdit(WordGetResultModel row) async {
    WordGetResultModel? updateData =
        await RouteLib.change<WordGetResultModel>(
        context: context,
        target: PageConst.routeNames.wordEdit,
        arguments: {DBTableWords.columnId: row.wordId},
        safeHistory: true);
    if (updateData != null) {
      await DialogLib.show(
          context,
          ComponentDialogOptions(
              content: "Loading...", icon: ComponentDialogIcon.loading));

      setState(() {
        _stateWords = _stateWords.map((word) {
          if (word.wordId == updateData.wordId) {
            word = updateData;
          }
          return word;
        }).toList();
      });

      DialogLib.hide(context);
    }
  }

  void onClickDelete(WordGetResultModel row) {
    DialogLib.show(
        context,
        ComponentDialogOptions(
            title: "Are you sure?",
            content: "Are you sure want to delete '${row.wordTextNative}'?",
            icon: ComponentDialogIcon.confirm,
            showCancelButton: true,
            onPressed: (bool isConfirm) async {
              if (isConfirm) {
                await DialogLib.show(
                    context,
                    ComponentDialogOptions(
                        content: "Deleting...",
                        icon: ComponentDialogIcon.loading));
                var result = await WordService.delete(
                    WordDeleteParamModel(wordId: row.wordId));
                if (result > 0) {
                  setState(() {
                    _stateWords = MyLibArray.findMulti(
                        array: _stateWords,
                        key: DBTableWords.columnId,
                        value: row.wordId,
                        isLike: false);
                  });
                  DialogLib.show(
                      context,
                      ComponentDialogOptions(
                          content:
                              "'${row.wordTextNative}' has successfully deleted!",
                          icon: ComponentDialogIcon.success));
                } else {
                  DialogLib.show(
                      context,
                      ComponentDialogOptions(
                          content: "It couldn't delete!",
                          icon: ComponentDialogIcon.error));
                }
                return false;
              }
              return null;
            }));
  }

  Future<void> onClickChangeStudyState(int state) async {
    if (state == _stateStudyState) return;

    await DialogLib.show(
        context,
        ComponentDialogOptions(
            content: "Loading...", icon: ComponentDialogIcon.loading));

    setState(() {
      _stateStudyState = state;
    });

    await setPageTitle();

    DialogLib.hide(context);
  }

  Widget StudyNav() {
    return Row(
      children: [
        Expanded(
            child: ComponentButton(
          text: "Unstudied",
          onPressed: () => onClickChangeStudyState(0),
          bgColor: _stateStudyState == 0 ? ThemeConst.colors.success : null,
        )),
        Padding(padding: EdgeInsets.all(ThemeConst.paddings.md)),
        Expanded(
            child: ComponentButton(
          text: "Studied",
          onPressed: () => onClickChangeStudyState(1),
          bgColor: _stateStudyState == 1 ? ThemeConst.colors.success : null,
        )),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final pageProviderModel =
        ProviderLib.get<PageProviderModel>(context, listen: true);
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context, listen: true);

    return pageProviderModel.isLoading
        ? Container()
        : Column(
            children: [
              ComponentDataTable<WordGetResultModel>(
                data: (_stateIsThereStudyType) ? MyLibArray.findMulti(
                    array: _stateWords,
                    key: DBTableWords.columnIsStudy,
                    value: _stateStudyState) : _stateWords,
                selectedColor: ThemeConst.colors.info,
                isSearchable: true,
                searchableKeys: [
                  DBTableWords.columnTextTarget,
                  DBTableWords.columnTextNative
                ],
                columns: [
                  ComponentDataColumnModule(
                    title: "",
                  ),
                  ComponentDataColumnModule(
                    title:
                        "Target (${languageProviderModel.selectedLanguage.languageName})",
                    sortKeyName: DBTableWords.columnTextTarget,
                    sortable: true,
                  ),
                  const ComponentDataColumnModule(
                    title: "Native",
                    sortKeyName: DBTableWords.columnTextNative,
                    sortable: true,
                  ),
                  const ComponentDataColumnModule(
                    title: "Create Date",
                    sortKeyName: DBTableWords.columnCreatedAt,
                    sortable: true,
                  ),
                  const ComponentDataColumnModule(
                    title: "Word Type",
                    sortKeyName: DBTableWords.columnType,
                    sortable: true,
                  ),
                  const ComponentDataColumnModule(
                    title: "Study Type",
                    sortKeyName: DBTableWords.columnStudyType,
                    sortable: true,
                  ),
                  const ComponentDataColumnModule(
                    title: "Is Studied",
                    sortKeyName: DBTableWords.columnIsStudy,
                    sortable: true,
                  ),
                  ComponentDataColumnModule(
                    title: "",
                  ),
                  ComponentDataColumnModule(
                    title: "",
                  ),
                ],
                cells: [
                  ComponentDataCellModule(
                    child: (row) => ComponentIconButton(
                        onPressed: () => onClickTTS(row.wordTextTarget),
                        color: ThemeConst.colors.primary,
                        icon: Icons.volume_up),
                  ),
                  ComponentDataCellModule(
                    child: (row) => Text(row.wordTextTarget),
                  ),
                  ComponentDataCellModule(
                    child: (row) => Text(row.wordTextNative),
                  ),
                  ComponentDataCellModule(
                    child: (row) => Text(DateFormat.yMd()
                        .add_Hm()
                        .format(DateTime.parse(row.wordCreatedAt).toLocal())),
                  ),
                  ComponentDataCellModule(
                    child: (row) =>
                        Text(WordTypeConst.getTypeName(row.wordType)),
                  ),
                  ComponentDataCellModule(
                    child: (row) =>
                        Text(StudyTypeConst.getTypeName(row.wordStudyType)),
                  ),
                  ComponentDataCellModule(
                    child: (row) => Text(row.wordIsStudy == 1 ? "Yes" : "No"),
                  ),
                  ComponentDataCellModule(
                    child: (row) => (_stateIsThereStudyType) ? Container() : ComponentIconButton(
                      onPressed: () => onClickEdit(row),
                      color: ThemeConst.colors.warning,
                      icon: Icons.edit,
                    ),
                  ),
                  ComponentDataCellModule(
                    child: (row) => (_stateIsThereStudyType) ? Container() : ComponentIconButton(
                      onPressed: () => onClickDelete(row),
                      icon: Icons.delete_forever,
                      color: ThemeConst.colors.danger,
                    ),
                  ),
                ],
              )
            ],
          );
  }
}
