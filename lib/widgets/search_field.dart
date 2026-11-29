import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../search.dart';
import '../theme.dart';

/// Большая строка поиска с подсказками.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.places,
    required this.onSubmit,
    this.initial = '',
  });

  final List<Place> places;
  final ValueChanged<String> onSubmit;
  final String initial;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _controller = TextEditingController(text: widget.initial);
  final _focus = FocusNode();

  @override
  void didUpdateWidget(SearchField old) {
    super.didUpdateWidget(old);
    if (old.initial != widget.initial) _controller.text = widget.initial;
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _submit(String value) {
    _focus.unfocus();
    widget.onSubmit(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final height = context.isPhone ? 56.0 : 64.0;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(height),
      borderSide: BorderSide(color: color, width: width),
    );

    return LayoutBuilder(
      builder: (context, box) => RawAutocomplete<String>(
        textEditingController: _controller,
        focusNode: _focus,
        optionsBuilder: (value) => suggestions(widget.places, value.text),
        onSelected: _submit,
        fieldViewBuilder: (context, controller, focus, _) => TextField(
          controller: controller,
          focusNode: focus,
          textInputAction: TextInputAction.search,
          onSubmitted: _submit,
          style: context.body,
          decoration: InputDecoration(
            hintText: S.searchHint,
            hintStyle: context.body.copyWith(color: c.text2),
            semanticCounterText: S.searchLabel,
            constraints: BoxConstraints(minHeight: height),
            contentPadding: EdgeInsets.symmetric(vertical: (height - 26) / 2),
            enabledBorder: border(c.line, 1.5),
            focusedBorder: border(c.accent, 2),
            prefixIcon: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: IconButton(
                tooltip: S.find,
                onPressed: () => _submit(controller.text),
                icon: Icon(Icons.search, size: 28, color: c.accent),
              ),
            ),
            suffixIcon: ListenableBuilder(
              listenable: controller,
              builder: (_, _) => controller.text.isEmpty
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: IconButton(
                        tooltip: S.clear,
                        onPressed: () {
                          controller.clear();
                          focus.requestFocus();
                        },
                        icon: const Icon(Icons.close),
                      ),
                    ),
            ),
          ),
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: c.surface,
            elevation: 4,
            borderRadius: BorderRadius.circular(Radii.m),
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: box.maxWidth,
                maxHeight: 280,
              ),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final (i, option) in options.indexed)
                    ListTile(
                      selected: AutocompleteHighlightedOption.of(context) == i,
                      selectedTileColor: c.line,
                      leading: const Icon(Icons.north_west, size: 18),
                      title: Text(option),
                      onTap: () => onSelected(option),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
