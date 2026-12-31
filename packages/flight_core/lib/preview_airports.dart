typedef PreviewRunway = ({String designators, int lengthFeet, String surface});

class PreviewAirport {
  const PreviewAirport({required this.id, required this.name, this.runway});

  final String id;
  final String name;
  final PreviewRunway? runway;

  bool matches(String query) {
    final String index = '$id $name'.toLowerCase();
    return query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .every(index.contains);
  }
}
