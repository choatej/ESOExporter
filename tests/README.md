# Tests

Offline Lua tests run under LuaJIT, and under stock Lua 5.1, which is closer to the game: the two
differ, so CI runs both. No game and no libraries are needed.

```sh
task test              # run every spec under LuaJIT
lua5.1 tests/lua/run.lua   # and under stock Lua 5.1
task test -- export    # only specs whose file name contains "export"
task check             # formatting, lint, every test and the packaging check
```

Specs live in `tests/lua/spec/*_spec.lua` and use `describe`, `it`, `before_each`
and the assertions `eq` (deep equality), `truthy`, `falsy` and `raises`. The runner
(`tests/lua/run.lua`) provides them as globals and restores the global table after
each spec, so a spec cannot leak state into the next.

`tests/lua/eso_stubs.lua` holds `Load(path)` for loading project source and any
stand-ins for the game environment. Add a stub only when a module needs one.

Python tests (`task test:python`) live in `exporters/python/tests/` and run under pytest
through uv; see `exporters/python/README.md`.

What cannot be tested offline (the settings panel, the login reminder, real
extraction, the SavedVariables round trip) is verified in game and described in the
pull request.
