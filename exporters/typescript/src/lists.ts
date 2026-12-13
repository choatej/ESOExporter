/**
 * A list in a normalized export. The generated types also allow an object, because an empty Lua
 * table can be saved as one; normalization has turned each of those into an empty list.
 */
export function list<T>(value: T[] | Record<string, unknown>): T[] {
  return value as T[];
}

/** Compare two strings by code point, as Python does (JavaScript compares UTF-16 units). */
export function compareText(a: string, b: string): number {
  const left = Array.from(a, (char) => char.codePointAt(0)!);
  const right = Array.from(b, (char) => char.codePointAt(0)!);
  const at = left.findIndex((point, index) => point !== right[index]);
  if (at === -1) return left.length - right.length;
  return at < right.length ? left[at]! - right[at]! : 1;
}
