import 'dart:math';
import 'package:material_ui/material_ui.dart';
import 'package:mylanguageapp/components/elements/form.dart';
import 'package:mylanguageapp/components/elements/iconButton.dart';
import 'package:mylanguageapp/components/elements/progress.dart';
import 'package:mylanguageapp/components/elements/radio.dart';
import 'package:mylanguageapp/config/db/tables/words.dart';
import 'package:mylanguageapp/constants/audio.const.dart';
import 'package:mylanguageapp/constants/displayedLanguage.const.dart';
import 'package:mylanguageapp/constants/page.const.dart';
import 'package:mylanguageapp/constants/studyType.const.dart';
import 'package:mylanguageapp/constants/theme.const.dart';
import 'package:mylanguageapp/constants/wordType.const.dart';
import 'package:mylanguageapp/lib/audio.lib.dart';
import 'package:mylanguageapp/lib/dialog.lib.dart';
import 'package:mylanguageapp/lib/provider.lib.dart';
import 'package:mylanguageapp/lib/route.lib.dart';
import 'package:mylanguageapp/lib/voices.lib.dart';
import 'package:mylanguageapp/models/components/elements/dialog/options.model.dart';
import 'package:mylanguageapp/models/providers/language.provider.model.dart';
import 'package:mylanguageapp/models/providers/page.provider.model.dart';
import 'package:mylanguageapp/models/services/word.model.dart';
import 'package:mylanguageapp/myLib/variable/array.dart';
import 'package:mylanguageapp/myLib/variable/string.dart';
import 'package:mylanguageapp/services/word.service.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import '../components/elements/button.dart';

class PageStudy extends StatefulWidget {
  final int studyType;
  final int wordType;
  final BuildContext context;

  PageStudy({super.key, required this.context})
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
  State<StatefulWidget> createState() => _PageStudyState();
}

class _PageStudyState extends State<PageStudy> {
  late bool _stateIsStudied = false;
  late bool _stateIsCorrect = false;
  late List<WordGetResultModel> _stateWords = [];
  late List<WordGetResultModel> _stateStudiedWords = [];
  late List<WordGetResultModel> _stateStudiedWordsForToday = [];
  WordGetResultModel? _stateCurrentWord;
  late String _stateTextDisplayed = "";
  late String _stateTextAnswer = "";
  late bool _stateIsDisplayedTarget = false;
  final _controllerText = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      _pageInit();
    });
  }

  Future<void> _pageInit() async {
    if (widget.studyType == 0 || widget.wordType == 0) {
      await RouteLib.change(
          context: context, target: PageConst.routeNames.studyPlan);
      return;
    }
    final pageProviderModel = ProviderLib.get<PageProviderModel>(context);
    pageProviderModel.setTitle("Study");

    await VoicesLib.setVoiceSaved(context);

    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    var words = await WordService.get(WordGetParamModel(
        wordLanguageId: languageProviderModel.selectedLanguage.languageId,
        wordStudyType: widget.studyType,
        wordType: widget.wordType));

    String today = DateTime.now().toUtc().toIso8601String().split('T').first;

    setState(() {
      _stateWords = MyLibArray.findMulti(
          array: words, key: DBTableWords.columnIsStudy, value: 0);
      _stateStudiedWords = MyLibArray.findMulti(
          array: words, key: DBTableWords.columnIsStudy, value: 1);
      _stateStudiedWordsForToday = _stateStudiedWords
          .where((element) =>
              DateTime.parse(element.wordUpdatedAt)
                  .toUtc()
                  .toIso8601String()
                  .split('T')
                  .first ==
              today)
          .toList();
    });
    setCurrentWord();

    setTextDisplayedAndAnswer();

    pageProviderModel.setIsLoading(false);
  }

  void setTextDisplayedAndAnswer({bool setTTS = true}) {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    int displayedLanguage =
        languageProviderModel.selectedLanguage.languageDisplayedLanguage;

    bool isDisplayedTarget = false;

    if ([
      DisplayedLanguageConst.targetToNative,
      DisplayedLanguageConst.random,
      DisplayedLanguageConst.targetVoiceToNative,
      DisplayedLanguageConst.targetVoiceToTarget
    ].contains(displayedLanguage)) {
      isDisplayedTarget = true;

      if (displayedLanguage == DisplayedLanguageConst.random) {
        var random = Random();
        int randomNumber = random.nextInt(2);
        if (randomNumber == 0) {
          isDisplayedTarget = false;
        }
      }
    }

    setState(() {
      _stateTextDisplayed = isDisplayedTarget
          ? _stateCurrentWord!.wordTextTarget
          : _stateCurrentWord!.wordTextNative;
      _stateTextAnswer = isDisplayedTarget &&
              displayedLanguage != DisplayedLanguageConst.targetVoiceToTarget
          ? _stateCurrentWord!.wordTextNative
          : _stateCurrentWord!.wordTextTarget;
      _stateIsDisplayedTarget = isDisplayedTarget;
    });

    if (isDisplayedTarget &&
        languageProviderModel.selectedLanguage.languageIsAutoVoice == 1 &&
        setTTS == true) {
      onClickTTS();
    }
  }

  void setCurrentWord() {
    var random = Random();
    int randomNumber = random.nextInt(_stateWords.length);

    if (_stateCurrentWord != null &&
        _stateWords.length > 1 &&
        _stateWords[randomNumber].wordId == _stateCurrentWord!.wordId) {
      setCurrentWord();
      return;
    }

    setState(() {
      _stateCurrentWord = _stateWords[randomNumber];
      _stateIsCorrect = false;
      _stateIsStudied = false;
    });
  }

  int get getTodayAimMax {
    int totalWords = _stateWords.length + _stateStudiedWords.length;
    int division = 1;
    switch (widget.studyType) {
      case StudyTypeConst.weekly:
        division = 7;
        break;
      case StudyTypeConst.monthly:
        division = 30;
        break;
    }

    int max = (totalWords / division).round();

    return _stateWords.length >= max ? max : _stateWords.length + _stateStudiedWordsForToday.length;
  }

  void onClickCheck({correctStatus}) async {
    await DialogLib.show(
        context,
        ComponentDialogOptions(
            content: "Checking...", icon: ComponentDialogIcon.loading));

    setState(() {
      _stateIsStudied = true;
      _stateIsCorrect = correctStatus ??
           MyLibString.removePunctuation(
                  _stateTextAnswer.toString().toLowerCase()) ==
              MyLibString.removePunctuation(
                  _controllerText.text.toString().toLowerCase().trim());

      if (_stateIsCorrect == true &&
          MyLibArray.findSingle(
                  array: _stateStudiedWords,
                  key: DBTableWords.columnId,
                  value: _stateCurrentWord!.wordId) ==
              null) {
        _stateWords = MyLibArray.findMulti(
            array: _stateWords,
            key: DBTableWords.columnId,
            value: _stateCurrentWord!.wordId,
            isLike: false);
        _stateStudiedWords.add(_stateCurrentWord!);
        _stateStudiedWordsForToday.add(_stateCurrentWord!);
      } else if (_stateIsCorrect == false &&
          MyLibArray.findSingle(
                  array: _stateWords,
                  key: DBTableWords.columnId,
                  value: _stateCurrentWord!.wordId) ==
              null) {
        _stateStudiedWords = MyLibArray.findMulti(
            array: _stateStudiedWords,
            key: DBTableWords.columnId,
            value: _stateCurrentWord!.wordId,
            isLike: false);
        _stateStudiedWordsForToday = MyLibArray.findMulti(
            array: _stateStudiedWordsForToday,
            key: DBTableWords.columnId,
            value: _stateCurrentWord!.wordId,
            isLike: false);
        _stateWords.add(_stateCurrentWord!);
      }
    });

    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    if (_stateIsCorrect) {
      var updateWord = await WordService.update(WordUpdateParamModel(
          whereWordLanguageId:
              languageProviderModel.selectedLanguage.languageId,
          whereWordId: _stateCurrentWord!.wordId,
          wordIsStudy: 1));
      if (updateWord > 0) {
        if (languageProviderModel
                .selectedLanguage.languageIsActiveSuccessVoice ==
            1) {
          AudioLib.play(AudioConst.positive);
        }
        if (_stateWords.isEmpty) {
          AudioLib.play(AudioConst.positive_2);
          DialogLib.show(
              context,
              ComponentDialogOptions(
                  title: "🤩 Finally Over! 🤩",
                  content:
                      "Congratulations, you have mastered all the words. 🤩",
                  icon: ComponentDialogIcon.success));
        }else {
          DialogLib.hide(context);
        }
      } else {
        DialogLib.show(
            context,
            ComponentDialogOptions(
                content: "It' couldn't be update!",
                icon: ComponentDialogIcon.error));
      }
    } else {
      if (languageProviderModel.selectedLanguage.languageIsActiveSuccessVoice ==
          1) {
        AudioLib.play(AudioConst.negative);
      }
      DialogLib.hide(context);
    }
  }

  void onClickBack() async {
    if (_stateWords.isNotEmpty) {
      DialogLib.show(
          context,
          ComponentDialogOptions(
              title: "Are you sure?",
              content: "You will go back, do you want to exit study page?",
              showCancelButton: true,
              icon: ComponentDialogIcon.confirm,
              onPressed: (bool isConfirm) async {
                if (isConfirm) {
                  await RouteLib.change(
                      context: context,
                      target: PageConst.routeNames.studyPlan,
                      arguments: {DBTableWords.columnType: widget.wordType});
                }
                return null;
              }));
    } else {
      await RouteLib.change(
          context: context,
          target: PageConst.routeNames.studyPlan,
          arguments: {DBTableWords.columnType: widget.wordType});
    }
  }

  void onClickSettings() async {
    var isUpdated = await RouteLib.change(
        context: context,
        target: PageConst.routeNames.studySettings,
        safeHistory: true);
    if (isUpdated == true) {
      await DialogLib.show(
          context, ComponentDialogOptions(icon: ComponentDialogIcon.loading));
      setTextDisplayedAndAnswer();
      DialogLib.hide(context);
    }
  }

  void onClickNext() async {
    await DialogLib.show(
        context,
        ComponentDialogOptions(
            content: "Loading...", icon: ComponentDialogIcon.loading));

    setCurrentWord();
    setTextDisplayedAndAnswer();
    _controllerText.text = "";

    DialogLib.hide(context);
  }

  void onClickTTS() async {
    if (await Permission.speech.request() != PermissionStatus.granted) {
      return;
    }
    await (await VoicesLib.flutterTts).speak(
        _stateIsDisplayedTarget ? _stateTextDisplayed : _stateTextAnswer);
  }

  void onClickComment() async {
    DialogLib.show(
        context,
        ComponentDialogOptions(
            title: "🧐 Comment 🧐", content: _stateCurrentWord!.wordComment));
  }

  void onClickEdit() async {
    WordGetResultModel? updateData =
        await RouteLib.change<WordGetResultModel>(
        context: context,
        target: PageConst.routeNames.wordEdit,
        arguments: {DBTableWords.columnId: _stateCurrentWord!.wordId},
        safeHistory: true);

    if (updateData != null) {
      await DialogLib.show(
          context,
          ComponentDialogOptions(
              content: "Loading...", icon: ComponentDialogIcon.loading));

      setState(() {
        if (_stateIsCorrect) {
          _stateStudiedWords = _stateStudiedWords.map((word) {
            if (word.wordId == updateData.wordId) {
              word = updateData;
            }
            return word;
          }).toList();
        } else {
          _stateWords = _stateWords.map((word) {
            if (word.wordId == updateData.wordId) {
              word = updateData;
            }
            return word;
          }).toList();
        }
        _stateCurrentWord = updateData;
      });

      setTextDisplayedAndAnswer(setTTS: false);

      DialogLib.hide(context);
    }
  }

  void onClickChangeCorrectStatus({correctStatus = true}) async {
    DialogLib.show(
        context,
        ComponentDialogOptions(
          title: "🤔 Are you sure about that? 🤔",
          content:
              "Do you want to change this '${WordTypeConst.getTypeName(widget.wordType)}' status to '${correctStatus == true ? "Correct" : "Wrong"}'? 😶",
          showCancelButton: true,
          icon: ComponentDialogIcon.confirm,
          onPressed: (isConfirm) async {
            if (isConfirm) {
              onClickCheck(correctStatus: correctStatus);
              return false;
            }
            return null;
          },
        ));
  }

  void onClickProgress() async {
    await RouteLib.change(
        context: context,
        target: PageConst.routeNames.wordListStudied,
        arguments: {
          DBTableWords.columnStudyType: widget.studyType,
          DBTableWords.columnType: widget.wordType
        },
        safeHistory: true);
  }

  String? onValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter some text';
    }
    return null;
  }

  void onChangeStudyType(int value) async {
    if(_stateCurrentWord!.wordStudyType == value) return;
    await DialogLib.show(
        context,
        ComponentDialogOptions(
            content: "Changing...", icon: ComponentDialogIcon.loading));

    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context);

    final updateWord = await WordService.update(WordUpdateParamModel(
        whereWordLanguageId: languageProviderModel.selectedLanguage.languageId,
        whereWordId: _stateCurrentWord!.wordId,
        wordStudyType: value));

    if (updateWord <= 0) {
      await DialogLib.show(
        context,
        ComponentDialogOptions(
          title: "Update failed",
          content: "The word study type could not be updated.",
          icon: ComponentDialogIcon.error,
        ),
      );
      return;
    }

    setState(() {
      _stateCurrentWord = WordGetResultModel(
          wordId: _stateCurrentWord!.wordId,
          wordLanguageId: _stateCurrentWord!.wordLanguageId,
          wordTextTarget: _stateCurrentWord!.wordTextTarget,
          wordTextNative: _stateCurrentWord!.wordTextNative,
          wordComment: _stateCurrentWord!.wordComment,
          wordCreatedAt: _stateCurrentWord!.wordCreatedAt,
          wordUpdatedAt: _stateCurrentWord!.wordUpdatedAt,
          wordStudyType: value,
          wordIsStudy: _stateCurrentWord!.wordIsStudy,
          wordType: _stateCurrentWord!.wordType);

      _stateStudiedWords = _stateStudiedWords.map((word) {
        if (word.wordId == _stateCurrentWord!.wordId) {
          word = _stateCurrentWord!;
        }
        return word;
      }).toList();
    });

    DialogLib.hide(context);
  }

  Widget _componentAnswer() {
    return ComponentForm(
      formKey: _formKey,
      onSubmit: onClickCheck,
      submitButtonText: "Check",
      children: <Widget>[
        Consumer<LanguageProviderModel>(
          builder: (context, model, child) {
            return Text(!_stateIsDisplayedTarget
                ? model.selectedLanguage.languageName
                : "Native");
          },
        ),
        TextFormField(
            controller: _controllerText,
            validator: onValidator,
            decoration: const InputDecoration(
              hintText: '...',
            ))
      ],
    );
  }

  Widget _componentCorrectWord() {
    return Column(
      children: [
        Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
        Row(
          children: [
            Icon(Icons.check,
                size: ThemeConst.fontSizes.xlg,
                color: ThemeConst.colors.success),
            Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: ThemeConst.paddings.xsm)),
            Expanded(
                child: Text(
              _stateTextAnswer,
              style: TextStyle(
                fontSize: ThemeConst.fontSizes.md,
                color: ThemeConst.colors.success,
                fontWeight: FontWeight.bold,
              ),
            ))
          ],
        ),
      ],
    );
  }

  Widget _componentWrongWord() {
    return Column(
      children: [
        Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
        Row(
          children: [
            Icon(Icons.close,
                size: ThemeConst.fontSizes.xlg,
                color: ThemeConst.colors.danger),
            Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: ThemeConst.paddings.xsm)),
            Expanded(
                child: Text(
              _controllerText.text,
              style: TextStyle(
                fontSize: ThemeConst.fontSizes.md,
                color: ThemeConst.colors.danger,
                fontWeight: FontWeight.bold,
              ),
            ))
          ],
        ),
      ],
    );
  }

  Widget _componentInfo() {
    Widget componentVoice() {
      return _stateIsDisplayedTarget || _stateIsStudied
          ? ComponentIconButton(
              onPressed: onClickTTS,
              icon: Icons.volume_up,
              color: ThemeConst.colors.info,
            )
          : Container();
    }

    Widget componentComment() {
      return ComponentIconButton(
        onPressed: onClickComment,
        icon: Icons.lightbulb,
        color: ThemeConst.colors.success,
      );
    }

    Widget componentEdit() {
      return ComponentIconButton(
        onPressed: onClickEdit,
        icon: Icons.edit,
        color: ThemeConst.colors.warning,
      );
    }

    Widget componentPadding() {
      return Padding(
          padding: EdgeInsets.symmetric(horizontal: ThemeConst.paddings.sm));
    }

    List<Widget> children = [
      ...(_stateIsDisplayedTarget || _stateIsStudied
          ? [componentVoice(), componentPadding()]
          : []),
      ...(_stateCurrentWord!.wordComment.toString().isNotEmpty
          ? [componentComment(), componentPadding()]
          : []),
      ...(_stateIsStudied ? [componentEdit(), componentPadding()] : []),
    ];

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: children.isNotEmpty
          ? children.sublist(0, children.length - 1)
          : children,
    );
  }

  Widget _componentProgress() {
    var totalWords = _stateWords.length + _stateStudiedWords.length;
    var todayAimMax = getTodayAimMax;
    var studiedTodayAim = _stateStudiedWordsForToday.length;
    return Column(
      children: [
        GestureDetector(
          onTap: onClickProgress,
          child: ComponentProgress(
              maxValue: totalWords.toDouble(),
              currentValue: _stateStudiedWords.length.toDouble()),
        ),
        Padding(
            padding: EdgeInsets.symmetric(vertical: ThemeConst.paddings.sm)),
        ComponentProgress(
            maxValue: todayAimMax.toDouble(),
            currentValue:
                (studiedTodayAim > todayAimMax ? todayAimMax : studiedTodayAim)
                    .toDouble(),
            text: "Today's Aim",
        ),
      ],
    );
  }

  Widget _componentStatusMessage() {
    return Column(
      children: [
        Padding(
            padding: EdgeInsets.symmetric(vertical: ThemeConst.paddings.md)),
        Text(
          _stateIsCorrect ? "🤗 Correct! 🤗" : "😥 Wrong! 😥",
          style: TextStyle(
              fontSize: ThemeConst.fontSizes.md,
              color: _stateIsCorrect
                  ? ThemeConst.colors.success
                  : ThemeConst.colors.danger),
        ),
      ],
    );
  }

  Widget _componentNavbar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.max,
      children: [
        ComponentIconButton(
          onPressed: onClickBack,
          icon: Icons.arrow_back,
        ),
        Text(
            "${StudyTypeConst.getTypeName(widget.studyType)} (${WordTypeConst.getTypeName(widget.wordType)})",
            style: TextStyle(fontSize: ThemeConst.fontSizes.md)),
        ComponentIconButton(
            onPressed: onClickSettings, icon: Icons.settings)
      ],
    );
  }

  Widget _componentStudyType() {
    var currentItem = _stateCurrentWord!;

    return Column(
      children: [
        Padding(padding: EdgeInsets.all(ThemeConst.paddings.md)),
        const Text("Study Type"),
        ComponentRadio<int>(
          title: StudyTypeConst.getTypeName(StudyTypeConst.daily),
          value: StudyTypeConst.daily,
          groupValue: currentItem.wordStudyType,
          onChanged: (a) => onChangeStudyType(StudyTypeConst.daily),
        ),
        ComponentRadio<int>(
          title: StudyTypeConst.getTypeName(StudyTypeConst.weekly),
          value: StudyTypeConst.weekly,
          groupValue: currentItem.wordStudyType,
          onChanged: (a) => onChangeStudyType(StudyTypeConst.weekly),
        ),
        ComponentRadio<int>(
          title: StudyTypeConst.getTypeName(StudyTypeConst.monthly),
          value: StudyTypeConst.monthly,
          groupValue: currentItem.wordStudyType,
          onChanged: (a) => onChangeStudyType(StudyTypeConst.monthly),
        )
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final languageProviderModel =
        ProviderLib.get<LanguageProviderModel>(context, listen: true);
    final pageProviderModel =
        ProviderLib.get<PageProviderModel>(context, listen: true);
    final selectedLanguage =
        languageProviderModel.selectedLanguage.languageDisplayedLanguage;

    return pageProviderModel.isLoading
        ? Container()
        : Column(
            children: <Widget>[
              Padding(
                  padding:
                      EdgeInsets.symmetric(vertical: ThemeConst.paddings.md)),
              _componentNavbar(),
              Padding(
                  padding:
                      EdgeInsets.symmetric(vertical: ThemeConst.paddings.sm)),
              Text(
                languageProviderModel.selectedLanguage.languageName,
                style: TextStyle(fontSize: ThemeConst.fontSizes.md),
              ),
              Padding(
                  padding:
                  EdgeInsets.symmetric(vertical: ThemeConst.paddings.sm)),
              _componentProgress(),
              Padding(padding: EdgeInsets.all(ThemeConst.paddings.xlg)),
              [
                        DisplayedLanguageConst.targetVoiceToNative,
                        DisplayedLanguageConst.targetVoiceToTarget
                      ].contains(selectedLanguage) &&
                      !_stateIsStudied
                  ? Container()
                  : Text(
                      _stateTextDisplayed,
                      style: TextStyle(fontSize: ThemeConst.fontSizes.lg),
                    ),
              Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
              _componentInfo(),
              _stateIsStudied ? _componentStatusMessage() : Container(),
              Padding(padding: EdgeInsets.all(ThemeConst.paddings.md)),
              !_stateIsStudied ? _componentAnswer() : Container(),
              _stateIsStudied && !_stateIsCorrect
                  ? _componentWrongWord()
                  : Container(),
              _stateIsStudied ? _componentCorrectWord() : Container(),
              Padding(padding: EdgeInsets.all(ThemeConst.paddings.md)),
              _stateIsStudied && _stateWords.isNotEmpty
                  ? ComponentButton(
                      text: "Next",
                      onPressed: onClickNext,
                      bgColor: ThemeConst.colors.success,
                    )
                  : Container(),
              Padding(padding: EdgeInsets.all(ThemeConst.paddings.sm)),
              _stateIsStudied
                  ? ComponentButton(
                      text: "Set `${_stateIsCorrect ? "Wrong" : "Correct"}`",
                      onPressed: () => onClickChangeCorrectStatus(
                          correctStatus: !_stateIsCorrect),
                      bgColor: _stateIsCorrect
                          ? ThemeConst.colors.danger
                          : ThemeConst.colors.warning,
                    )
                  : Container(),
              _stateIsStudied ? _componentStudyType() : Container()
            ],
          );
  }
}
