/// Fills `{name}` placeholders in a translated template.
///
/// The template lives in the translation table, so the translator decides
/// where the number or the name goes, not the code.
String fillTemplate(String template, Map<String, String> values) {
  String result = template;
  for (final MapEntry<String, String> entry in values.entries) {
    result = result.replaceAll('{${entry.key}}', entry.value);
  }
  return result;
}
