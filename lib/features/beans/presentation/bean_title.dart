import 'package:brewdex/features/beans/domain/bean.dart';
import 'package:brewdex/features/beans/domain/bean_rules.dart';
import 'package:material_ui/material_ui.dart';

/// O nome do grão com a variedade em outra cor (#111): "Varietais Acauã".
/// No card da lista, no detalhe e nos arquivados; nos textos corridos vai
/// [beanTitle], sem a cor.
class BeanTitleText extends StatelessWidget {
  const BeanTitleText(this.bean, {super.key, this.style, this.textAlign});

  final Bean bean;
  final TextStyle? style;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(
      text: bean.name,
      children: [
        if (shownVariety(bean) case final variety?)
          TextSpan(
            text: ' $variety',
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
      ],
    ),
    style: style,
    textAlign: textAlign,
  );
}
