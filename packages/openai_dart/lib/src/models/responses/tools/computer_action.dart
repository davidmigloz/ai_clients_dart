import 'package:meta/meta.dart';

import '../../common/equality_helpers.dart';
import '../../common/json_helpers.dart';
import '../config/click_button.dart';
import '../responses_wire_data.dart';

List<String> _actionKeys(Object? keys, String context) {
  if (keys is! List) throw FormatException('$context.keys: expected a list');
  return List.unmodifiable([
    for (var i = 0; i < keys.length; i++)
      requireJsonString(keys[i], '$context.keys[$i]'),
  ]);
}

List<Map<String, dynamic>> _dragPath(Object? path) =>
    responseRows(path, 'DragAction.path', (point) {
      requireJsonInt(point['x'], 'x');
      requireJsonInt(point['y'], 'y');
      return freezeJsonObject(point);
    });

/// An action performed by the computer use tool.
///
/// ## Supported Actions
///
/// - [ClickAction] - Click at coordinates
/// - [DoubleClickAction] - Double-click at coordinates
/// - [DragAction] - Drag along a path
/// - [KeyPressAction] - Press keyboard keys
/// - [MoveAction] - Move cursor to coordinates
/// - [ScreenshotAction] - Take a screenshot
/// - [ScrollAction] - Scroll at coordinates
/// - [TypeAction] - Type text
/// - [WaitAction] - Wait for a duration
sealed class ComputerAction {
  /// Creates a [ComputerAction].
  const ComputerAction();

  /// Creates a [ComputerAction] from JSON.
  factory ComputerAction.fromJson(Map<String, dynamic> json) {
    final type = requireResponsesType(json, 'ComputerAction');
    return switch (type) {
      'click' => ClickAction.fromJson(json),
      'double_click' => DoubleClickAction.fromJson(json),
      'drag' => DragAction.fromJson(json),
      'keypress' => KeyPressAction.fromJson(json),
      'move' => MoveAction.fromJson(json),
      'screenshot' => const ScreenshotAction(),
      'scroll' => ScrollAction.fromJson(json),
      'type' => TypeAction.fromJson(json),
      'wait' => const WaitAction(),
      _ => throw const UnsupportedResponsesDiscriminator('ComputerAction'),
    };
  }

  /// Converts to JSON.
  Map<String, dynamic> toJson();
}

/// A click action at specific coordinates.
@immutable
class ClickAction extends ComputerAction {
  /// The mouse button to click.
  final ClickButton button;

  /// The x coordinate.
  final int x;

  /// The y coordinate.
  final int y;

  /// The keys being held while performing the action.
  final List<String>? keys;

  /// Creates a [ClickAction].
  const ClickAction({
    required this.button,
    required this.x,
    required this.y,
    this.keys,
  });

  /// Creates a [ClickAction] from JSON.
  factory ClickAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) requireJsonType(json, 'click', 'ClickAction');
    return ClickAction(
      button: ClickButton.fromJson(
        requireJsonString(json['button'], 'ClickAction.button'),
      ),
      x: requireJsonInt(json['x'], 'ClickAction.x'),
      y: requireJsonInt(json['y'], 'ClickAction.y'),
      keys: json['keys'] == null
          ? null
          : _actionKeys(json['keys'], 'ClickAction'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'click',
    'button': button.toJson(),
    'x': x,
    'y': y,
    if (keys != null) 'keys': keys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ClickAction &&
          runtimeType == other.runtimeType &&
          button == other.button &&
          x == other.x &&
          y == other.y &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode =>
      Object.hash(button, x, y, keys != null ? Object.hashAll(keys!) : null);

  @override
  String toString() =>
      'ClickAction(button: $button, x: $x, y: $y, keys: $keys)';
}

/// A double-click action at specific coordinates.
@immutable
class DoubleClickAction extends ComputerAction {
  /// The x coordinate.
  final int x;

  /// The y coordinate.
  final int y;

  /// The keys being held while performing the action.
  ///
  /// This required nullable wire field is emitted as null when no keys are set.
  final List<String>? keys;

  /// Creates a [DoubleClickAction].
  const DoubleClickAction({required this.x, required this.y, this.keys});

  /// Creates a [DoubleClickAction] from JSON.
  factory DoubleClickAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) {
      requireJsonType(json, 'double_click', 'DoubleClickAction');
    }
    return DoubleClickAction(
      x: requireJsonInt(json['x'], 'DoubleClickAction.x'),
      y: requireJsonInt(json['y'], 'DoubleClickAction.y'),
      keys: json['keys'] == null
          ? null
          : _actionKeys(json['keys'], 'DoubleClickAction'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'double_click',
    'x': x,
    'y': y,
    'keys': keys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DoubleClickAction &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode =>
      Object.hash(x, y, keys != null ? Object.hashAll(keys!) : null);

  @override
  String toString() => 'DoubleClickAction(x: $x, y: $y, keys: $keys)';
}

/// A drag action along a path of coordinates.
@immutable
class DragAction extends ComputerAction {
  /// The path of coordinates to drag along.
  final List<Map<String, dynamic>> path;

  /// The keys being held while performing the action.
  final List<String>? keys;

  /// Creates a [DragAction].
  const DragAction({required this.path, this.keys});

  /// Creates a [DragAction] from JSON.
  factory DragAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) requireJsonType(json, 'drag', 'DragAction');
    return DragAction(
      path: _dragPath(json['path']),
      keys: json['keys'] == null
          ? null
          : _actionKeys(json['keys'], 'DragAction'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'drag',
    'path': _dragPath(path),
    if (keys != null) 'keys': keys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DragAction &&
          runtimeType == other.runtimeType &&
          listOfMapsDeepEqual(path, other.path) &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode => Object.hash(
    listOfMapsHashCode(path),
    keys != null ? Object.hashAll(keys!) : null,
  );

  @override
  String toString() => 'DragAction(path: $path, keys: $keys)';
}

/// A keypress action to press keyboard keys.
@immutable
class KeyPressAction extends ComputerAction {
  /// The keys to press.
  final List<String> keys;

  /// Creates a [KeyPressAction].
  const KeyPressAction({required this.keys});

  /// Creates a [KeyPressAction] from JSON.
  factory KeyPressAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) {
      requireJsonType(json, 'keypress', 'KeyPressAction');
    }
    return KeyPressAction(keys: _actionKeys(json['keys'], 'KeyPressAction'));
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'keypress', 'keys': keys};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KeyPressAction &&
          runtimeType == other.runtimeType &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode => Object.hashAll(keys);

  @override
  String toString() => 'KeyPressAction(keys: $keys)';
}

/// A move action to move the cursor to coordinates.
@immutable
class MoveAction extends ComputerAction {
  /// The x coordinate.
  final int x;

  /// The y coordinate.
  final int y;

  /// The keys being held while performing the action.
  final List<String>? keys;

  /// Creates a [MoveAction].
  const MoveAction({required this.x, required this.y, this.keys});

  /// Creates a [MoveAction] from JSON.
  factory MoveAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) requireJsonType(json, 'move', 'MoveAction');
    return MoveAction(
      x: requireJsonInt(json['x'], 'MoveAction.x'),
      y: requireJsonInt(json['y'], 'MoveAction.y'),
      keys: json['keys'] == null
          ? null
          : _actionKeys(json['keys'], 'MoveAction'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'move',
    'x': x,
    'y': y,
    if (keys != null) 'keys': keys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MoveAction &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode =>
      Object.hash(x, y, keys != null ? Object.hashAll(keys!) : null);

  @override
  String toString() => 'MoveAction(x: $x, y: $y, keys: $keys)';
}

/// A screenshot action to capture the current screen.
@immutable
class ScreenshotAction extends ComputerAction {
  /// Creates a [ScreenshotAction].
  const ScreenshotAction();

  @override
  Map<String, dynamic> toJson() => const {'type': 'screenshot'};

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ScreenshotAction;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'ScreenshotAction()';
}

/// A scroll action at specific coordinates.
@immutable
class ScrollAction extends ComputerAction {
  /// The x coordinate.
  final int x;

  /// The y coordinate.
  final int y;

  /// The horizontal scroll amount.
  final int scrollX;

  /// The vertical scroll amount.
  final int scrollY;

  /// The keys being held while performing the action.
  final List<String>? keys;

  /// Creates a [ScrollAction].
  const ScrollAction({
    required this.x,
    required this.y,
    required this.scrollX,
    required this.scrollY,
    this.keys,
  });

  /// Creates a [ScrollAction] from JSON.
  factory ScrollAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) {
      requireJsonType(json, 'scroll', 'ScrollAction');
    }
    return ScrollAction(
      x: requireJsonInt(json['x'], 'ScrollAction.x'),
      y: requireJsonInt(json['y'], 'ScrollAction.y'),
      scrollX: requireJsonInt(json['scroll_x'], 'ScrollAction.scroll_x'),
      scrollY: requireJsonInt(json['scroll_y'], 'ScrollAction.scroll_y'),
      keys: json['keys'] == null
          ? null
          : _actionKeys(json['keys'], 'ScrollAction'),
    );
  }

  @override
  Map<String, dynamic> toJson() => {
    'type': 'scroll',
    'x': x,
    'y': y,
    'scroll_x': scrollX,
    'scroll_y': scrollY,
    if (keys != null) 'keys': keys,
  };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ScrollAction &&
          runtimeType == other.runtimeType &&
          x == other.x &&
          y == other.y &&
          scrollX == other.scrollX &&
          scrollY == other.scrollY &&
          listsEqual(keys, other.keys);

  @override
  int get hashCode => Object.hash(
    x,
    y,
    scrollX,
    scrollY,
    keys != null ? Object.hashAll(keys!) : null,
  );

  @override
  String toString() =>
      'ScrollAction(x: $x, y: $y, scrollX: $scrollX, scrollY: $scrollY, keys: $keys)';
}

/// A type action to type text.
@immutable
class TypeAction extends ComputerAction {
  /// The text to type.
  final String text;

  /// Creates a [TypeAction].
  const TypeAction({required this.text});

  /// Creates a [TypeAction] from JSON.
  factory TypeAction.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('type')) requireJsonType(json, 'type', 'TypeAction');
    return TypeAction(text: requireJsonString(json['text'], 'TypeAction.text'));
  }

  @override
  Map<String, dynamic> toJson() => {'type': 'type', 'text': text};

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TypeAction &&
          runtimeType == other.runtimeType &&
          text == other.text;

  @override
  int get hashCode => text.hashCode;

  @override
  String toString() => 'TypeAction(text: $text)';
}

/// A wait action to pause execution.
@immutable
class WaitAction extends ComputerAction {
  /// Creates a [WaitAction].
  const WaitAction();

  @override
  Map<String, dynamic> toJson() => const {'type': 'wait'};

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is WaitAction;

  @override
  int get hashCode => runtimeType.hashCode;

  @override
  String toString() => 'WaitAction()';
}
