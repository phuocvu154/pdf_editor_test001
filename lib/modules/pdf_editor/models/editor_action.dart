abstract class EditorAction {}

class AddDrawAction extends EditorAction {
  // store minimal data to undo draw (index)
  final int index;
  AddDrawAction(this.index);
}

class AddTextAction extends EditorAction {
  final String id;
  AddTextAction(this.id);
}

class RemoveTextAction extends EditorAction {
  final String id;
  RemoveTextAction(this.id);
}

class AddImageAction extends EditorAction {
  final String id;
  AddImageAction(this.id);
}

class RemoveImageAction extends EditorAction {
  final String id;
  RemoveImageAction(this.id);
}
