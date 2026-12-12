import { describe, expect, test } from "vitest";
import { LuaDataError, parseSavedVariables } from "../src/luadata.ts";

const bytes = (...values: number[]) => Uint8Array.from(values);

test("nested tables, strings, numbers and booleans", () => {
  const source =
    '-- comment\nG =\n{\n\t["a"] = { ["b"] = "x\\"y\\n", ["c"] = -1.5e2, ["d"] = true },\n' +
    "\t[7] = 0x10,\n}\n";
  expect(parseSavedVariables(source)).toEqual({
    G: { a: { b: 'x"y\n', c: -150, d: true }, "7": 16 },
  });
});

test("sequential keys become a list and empty tables an object", () => {
  const data = parseSavedVariables(
    'G = { ["l"] = { "a", "b", [3] = "c" }, ["e"] = {}, ["h"] = { [2] = "x" } }',
  );
  expect(data).toEqual({ G: { l: ["a", "b", "c"], e: {}, h: { "2": "x" } } });
});

test("nil values are dropped and bare names are keys", () => {
  expect(parseSavedVariables("G = { a = nil, b = 1; }\nH = nil")).toEqual({ G: { b: 1 } });
});

test("strings are UTF-8 and support decimal escapes and long brackets", () => {
  const source = 'G = { "é€", "\\195\\169", [==[\nline]]x]==] }';
  expect(parseSavedVariables(source)).toEqual({ G: ["é€", "é", "line]]x"] });
});

test("reads bytes, replacing what is not UTF-8", () => {
  const source = bytes(...new TextEncoder().encode('G = "'), 0x80, 0xc3, 0xa9, 0x22);
  expect(parseSavedVariables(source)).toEqual({ G: "�é" });
});

test("comments can be long", () => {
  expect(parseSavedVariables("--[[ a\nb ]] G = 1 --[=[ c ]=]")).toEqual({ G: 1 });
});

test("a __proto__ key is only a key", () => {
  const data = parseSavedVariables('G = { ["__proto__"] = { ["polluted"] = true } }');
  expect(Object.keys(data["G"] as object)).toEqual(["__proto__"]);
  expect(({} as Record<string, unknown>)["polluted"]).toBeUndefined();
});

describe("rejects code and malformed input", () => {
  test.each([
    "G = os.execute('x')",
    "G = { f = function() end }",
    "G = 1 + 2",
    "G = {",
    'G = "x',
    'G = "\\q"',
    'G = "\\256"',
    "G = 9007199254740993",
    "G = { [true] = 1 }",
    "G = [[x",
  ])("%s", (source) => {
    expect(() => parseSavedVariables(source)).toThrow(LuaDataError);
  });
});

test("rejects deep nesting without overflowing the stack", () => {
  const source = `G = ${"{".repeat(5000)}${"}".repeat(5000)}`;
  expect(() => parseSavedVariables(source)).toThrow(/nested deeper/);
});

test("an error names its line", () => {
  expect(() => parseSavedVariables("G = {\n\n  ?")).toThrow("line 3: expected a value");
});
