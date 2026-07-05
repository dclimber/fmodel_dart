// Value objects.
extension type const StateDescription._(String value) {
  factory StateDescription(String value) => StateDescription._(value);

  StateDescription operator +(StateDescription other) =>
      StateDescription._("$value + ${other.value}");
  StateDescription operator -(StateDescription other) =>
      StateDescription._("$value - ${other.value}");
}

extension type const NumberValue._(int value) {
  factory NumberValue(int raw) => NumberValue._(raw);

  NumberValue operator +(NumberValue other) =>
      NumberValue._(value + other.value);
  NumberValue operator -(NumberValue other) =>
      NumberValue._(value - other.value);
}

// States.
sealed class NumberState {
  final StateDescription description;
  final NumberValue value;

  const NumberState(this.description, this.value);

  @override
  bool operator ==(Object other) =>
      other is NumberState &&
      other.runtimeType == runtimeType &&
      (description == other.description && value == other.value);

  @override
  int get hashCode => Object.hash(runtimeType, description, value);

  @override
  String toString() =>
      'NumberState(description: ${description.value}, value: ${value.value})';
}

class EvenNumberState extends NumberState {
  const EvenNumberState(super.description, super.value);
}

class OddNumberState extends NumberState {
  const OddNumberState(super.description, super.value);
}

// Commands.
abstract class NumberCommand {
  final StateDescription description;
  final NumberValue value;

  const NumberCommand(this.description, this.value);

  @override
  bool operator ==(Object other) =>
      other is NumberCommand &&
      other.runtimeType == runtimeType &&
      (description == other.description && value == other.value);

  @override
  int get hashCode => Object.hash(runtimeType, description, value);

  @override
  String toString() =>
      '$runtimeType (description: ${description.value}, value: ${value.value})';
}

sealed class EvenNumberCommand extends NumberCommand {
  const EvenNumberCommand(super.description, super.value);
}

final class AddEvenNumber extends EvenNumberCommand {
  const AddEvenNumber(super.description, super.value);
}

final class SubtractEvenNumber extends EvenNumberCommand {
  const SubtractEvenNumber(super.description, super.value);
}

sealed class OddNumberCommand extends NumberCommand {
  const OddNumberCommand(super.description, super.value);
}

final class AddOddNumber extends OddNumberCommand {
  const AddOddNumber(super.description, super.value);
}

final class SubtractOddNumber extends OddNumberCommand {
  const SubtractOddNumber(super.description, super.value);
}

// Events.
abstract class NumberEvent {
  final StateDescription description;
  final NumberValue value;

  const NumberEvent(this.description, this.value);

  @override
  bool operator ==(Object other) =>
      other is NumberEvent &&
      other.runtimeType == runtimeType &&
      (description == other.description && value == other.value);

  @override
  int get hashCode => Object.hash(runtimeType, description, value);

  @override
  String toString() =>
      '$runtimeType (description: ${description.value}, value: ${value.value})';
}

sealed class EvenNumberEvent extends NumberEvent {
  const EvenNumberEvent(super.description, super.value);
}

final class EvenNumberAdded extends EvenNumberEvent {
  const EvenNumberAdded(super.description, super.value);
}

final class EvenNumberSubtracted extends EvenNumberEvent {
  const EvenNumberSubtracted(super.description, super.value);
}

sealed class OddNumberEvent extends NumberEvent {
  const OddNumberEvent(super.description, super.value);
}

final class OddNumberAdded extends OddNumberEvent {
  const OddNumberAdded(super.description, super.value);
}

final class OddNumberSubtracted extends OddNumberEvent {
  const OddNumberSubtracted(super.description, super.value);
}
