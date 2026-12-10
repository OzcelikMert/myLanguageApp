import 'package:material_ui/material_ui.dart';
import 'package:mylanguageapp/models/services/language.model.dart';

class LanguageProviderModel extends ChangeNotifier {
  LanguageGetResultModel? _selectedLanguage;

  LanguageGetResultModel get selectedLanguage => _selectedLanguage!;

  void setSelectedLanguage(LanguageGetResultModel selectedLanguage) {
    _selectedLanguage = selectedLanguage;
    notifyListeners();
  }
}