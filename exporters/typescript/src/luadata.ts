/**
 * Read a SavedVariables file as data.
 *
 * The game writes SavedVariables as Lua source: `Name = { ... }` assignments whose values are
 * tables, strings, numbers and booleans. A file from another person is untrusted input, so this
 * module never runs it. It is a small parser for that subset of Lua and throws `LuaDataError` on
 * anything else. It follows exporters/python's `luadata.py`.
 *
 * Conversion to JavaScript values:
 *
 * - a table whose keys are exactly 1..n becomes an array;
 * - any other table becomes an object with string keys (numeric keys are written out as text);
 * - an empty table becomes `{}`, since Lua cannot tell an empty list from an empty object;
 * - `nil` values are dropped, as they are in Lua.
 *
 * One difference from the Python reader: a JavaScript number cannot hold every integer beyond
 * 2^53, so such a literal is refused instead of being rounded. The game's ids are far smaller.
 */

export type LuaValue = string | number | boolean | LuaValue[] | LuaTable;
export interface LuaTable {
  [key: string]: LuaValue;
}

/** The text is not a SavedVariables file this parser understands. */
export class LuaDataError extends Error {
  override name = "LuaDataError";
}

const MAX_DEPTH = 64;

// All sticky: each one matches only at its lastIndex.
const NUMBER = /-?(?:0[xX][0-9a-fA-F]+|(?:\d+\.?\d*|\.\d+)(?:[eE][+-]?\d+)?)/y;
const NAME = /[A-Za-z_][A-Za-z0-9_]*/y;
const LONG_OPEN = /\[(=*)\[/y;
const ASSIGNMENT = /[ \t\r\n]*=(?!=)/y;
const DECIMAL_ESCAPE = /\d{1,3}/y;

const ESCAPES = new Map([
  ["n", "\n"],
  ["t", "\t"],
  ["r", "\r"],
  ["a", "\x07"],
  ["b", "\b"],
  ["f", "\f"],
  ["v", "\v"],
  ["\\", "\\"],
  ['"', '"'],
  ["'", "'"],
  ["\n", "\n"],
]);

const utf8 = new TextDecoder("utf-8", { ignoreBOM: true });

/** One character per byte. (TextDecoder's "latin1" is windows-1252, which is not that.) */
function binaryString(bytes: Uint8Array): string {
  const chunks: string[] = [];
  for (let start = 0; start < bytes.length; start += 0x8000) {
    chunks.push(String.fromCharCode(...bytes.subarray(start, start + 0x8000)));
  }
  return chunks.join("");
}

/** The file was read one character per byte; the game writes UTF-8. */
function decode(raw: string): string {
  return utf8.decode(Uint8Array.from(raw, (char) => char.charCodeAt(0)));
}

class Parser {
  private pos = 0;

  constructor(private readonly text: string) {}

  private fail(message: string): LuaDataError {
    let line = 1;
    for (let at = this.text.indexOf("\n"); at >= 0 && at < this.pos; ) {
      line += 1;
      at = this.text.indexOf("\n", at + 1);
    }
    return new LuaDataError(`line ${line}: ${message}`);
  }

  private match(pattern: RegExp, at = this.pos): RegExpExecArray | null {
    pattern.lastIndex = at;
    return pattern.exec(this.text);
  }

  private skip(): void {
    const text = this.text;
    while (this.pos < text.length) {
      const char = text.charAt(this.pos);
      if (" \t\r\n".includes(char)) {
        this.pos += 1;
      } else if (text.startsWith("--", this.pos)) {
        const opening = this.match(LONG_OPEN, this.pos + 2);
        if (opening) {
          const close = `]${opening[1]}]`;
          const end = text.indexOf(close, this.pos + 2 + opening[0].length);
          if (end < 0) throw this.fail("unterminated comment");
          this.pos = end + close.length;
        } else {
          const end = text.indexOf("\n", this.pos);
          this.pos = end < 0 ? text.length : end;
        }
      } else {
        return;
      }
    }
  }

  private peek(): string {
    this.skip();
    return this.text.charAt(this.pos);
  }

  private expect(char: string): void {
    if (this.peek() !== char) throw this.fail(`expected '${char}'`);
    this.pos += 1;
  }

  parseFile(): LuaTable {
    const globals: [string, LuaValue][] = [];
    while (this.peek()) {
      const name = this.match(NAME)?.[0];
      if (name === undefined) throw this.fail("expected a global name");
      this.pos += name.length;
      this.expect("=");
      const value = this.parseValue(0);
      if (value !== null) globals.push([name, value]);
      if (this.peek() === ";") this.pos += 1;
    }
    // fromEntries defines own properties, so a key such as __proto__ is only a key.
    return Object.fromEntries(globals);
  }

  private parseValue(depth: number): LuaValue | null {
    if (depth > MAX_DEPTH) throw this.fail(`tables nested deeper than ${MAX_DEPTH}`);
    const char = this.peek();
    if (char === "{") return this.parseTable(depth);
    if (char === '"' || char === "'") return this.parseQuoted(char);
    if (char === "[") return this.parseLongString();
    const number = this.match(NUMBER)?.[0];
    if (number !== undefined) {
      const value = this.toNumber(number);
      this.pos += number.length;
      return value;
    }
    const word = this.match(NAME)?.[0];
    if (word === "true" || word === "false" || word === "nil") {
      this.pos += word.length;
      return word === "nil" ? null : word === "true";
    }
    throw this.fail("expected a value");
  }

  private toNumber(literal: string): number {
    const negative = literal.startsWith("-");
    const digits = negative ? literal.slice(1) : literal;
    const integer = /^(?:0[xX][0-9a-fA-F]+|\d+)$/.test(digits);
    const value = negative ? -Number(digits) : Number(digits);
    if (integer && !Number.isSafeInteger(value)) {
      throw this.fail("integer too large to read exactly");
    }
    return value;
  }

  private parseQuoted(quote: string): string {
    const text = this.text;
    this.pos += 1;
    const out: string[] = [];
    for (;;) {
      if (this.pos >= text.length) throw this.fail("unterminated string");
      const char = text.charAt(this.pos);
      if (char === quote) {
        this.pos += 1;
        break;
      }
      if (char === "\n") throw this.fail("newline in string");
      if (char !== "\\") {
        out.push(char);
        this.pos += 1;
        continue;
      }
      this.pos += 1;
      const escaped = text.charAt(this.pos);
      const simple = ESCAPES.get(escaped);
      if (simple !== undefined) {
        out.push(simple);
        this.pos += 1;
        continue;
      }
      const digits = this.match(DECIMAL_ESCAPE)?.[0];
      if (digits === undefined) throw this.fail(`unknown escape \\${escaped}`);
      if (Number(digits) > 255) throw this.fail("escape \\ddd above 255");
      out.push(String.fromCharCode(Number(digits)));
      this.pos += digits.length;
    }
    return decode(out.join(""));
  }

  private parseLongString(): string {
    const opening = this.match(LONG_OPEN);
    if (!opening) throw this.fail("expected a value");
    const close = `]${opening[1]}]`;
    const start = this.pos + opening[0].length;
    const end = this.text.indexOf(close, start);
    if (end < 0) throw this.fail("unterminated long string");
    this.pos = end + close.length;
    const body = this.text.slice(start, end);
    return decode(body.startsWith("\n") ? body.slice(1) : body);
  }

  private parseTable(depth: number): LuaValue {
    this.expect("{");
    const items: [string | number, LuaValue][] = [];
    let position = 0;
    while (this.peek() !== "}") {
      let key: string | number;
      let value: LuaValue | null;
      const name = this.match(NAME)?.[0];
      if (this.peek() === "[" && !this.match(LONG_OPEN)) {
        this.pos += 1;
        const parsed = this.parseValue(depth + 1);
        if (typeof parsed !== "string" && typeof parsed !== "number") {
          throw this.fail("table keys must be strings or numbers");
        }
        key = parsed;
        this.expect("]");
        this.expect("=");
        value = this.parseValue(depth + 1);
      } else if (name !== undefined && this.match(ASSIGNMENT, this.pos + name.length)) {
        key = name;
        this.pos += name.length;
        this.expect("=");
        value = this.parseValue(depth + 1);
      } else {
        position += 1;
        key = position;
        value = this.parseValue(depth + 1);
      }
      if (value !== null) items.push([key, value]);
      const next = this.peek();
      if (next === "," || next === ";") this.pos += 1;
      else if (next !== "}") throw this.fail("expected ',' or '}'");
    }
    this.pos += 1;
    return build(items);
  }
}

function build(items: [string | number, LuaValue][]): LuaValue {
  if (items.length === 0) return {};
  if (items.every(([key]) => typeof key === "number" && Number.isInteger(key))) {
    const sorted = [...items].sort((a, b) => (a[0] as number) - (b[0] as number));
    if (sorted.every(([key], index) => key === index + 1)) return sorted.map(([, value]) => value);
  }
  return Object.fromEntries(items.map(([key, value]) => [String(key), value]));
}

/** Parse SavedVariables text and return `{ global name: value }`. */
export function parseSavedVariables(source: Uint8Array | string): LuaTable {
  const bytes = typeof source === "string" ? new TextEncoder().encode(source) : source;
  return new Parser(binaryString(bytes)).parseFile();
}
