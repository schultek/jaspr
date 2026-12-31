import 'package:jaspr/dom.dart';

import '../../constants/theme.dart';

final jasprTheme = {
  'root': Styles(color: textDark),
  'keyword': Styles(color: Color('#5d48d5')),
  'literal': Styles(color: Color('#5d48d5')),
  'string': Styles(color: Color('#60a15f')),
  'code': Styles(color: Color('#60a15f')),
  'attr': Styles(color: Color('#c36077')),
  'number': Styles(color: Color('#c36077')),
  'type': Styles(color: Color('#c36077')),
  'bullet': Styles(color: Color('#c36077')),
  'symbol': Styles(color: Color('#c36077')),
  'section': Styles(color: primaryMidLow, fontWeight: .w600),
  'name': Styles(color: primaryMidLow, fontWeight: .w500),
  'built_in': Styles(color: primaryMidLow),
  'link': Styles(
    color: primaryMidLow,
    textDecoration: .new(line: .underline),
  ),
  'strong': Styles(color: textBlack, fontWeight: .w700),
  'emphasis': Styles(fontStyle: .italic),
  'comment': Styles(color: textDim, fontStyle: .italic),
  'quote': Styles(color: textDim, fontStyle: .italic),
  'tag': Styles(color: textDim),
  'meta': Styles(color: textDim),
};
