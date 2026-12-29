/// Copy of [values] with [value] added, or removed if it was there.
///
/// The controllers keep their sets immutable and replace them on every
/// change: comparing two references with `identical` is then enough to know
/// whether something changed.
Set<T> toggled<T>(Set<T> values, T value) =>
    Set.unmodifiable(values.contains(value) ? values.where((v) => v != value) : [...values, value]);
